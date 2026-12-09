///|
/// Image parts: a native image view a component
/// owns. `source` binds what it shows; the host loads it through the same
/// pipeline as the guest's `<Image>` (`@core.ImagePipeline`), and the load
/// events of the part (`loadStart`, `load`, `error`) come back to the
/// component's `on_load_state` (`ComponentSurface::image_load`
/// `Core::deliver_image_event`) instead of going to the guest.

///|
/// Where an image part's picture is.
#derive(Eq, Debug)
pub(all) enum ImageLoad {
  /// No source.
  Idle
  /// The source is loading.
  Loading
  /// The picture loaded and shows.
  Loaded
  /// The source failed to load.
  Error
}

///|
/// The state's name: `"idle"`, `"loading"`, `"loaded"`, `"error"`.
pub fn ImageLoad::name(self : ImageLoad) -> String {
  match self {
    Idle => "idle"
    Loading => "loading"
    Loaded => "loaded"
    Error => "error"
  }
}

///|
/// Emits `ev` as a routed event of the instance's root: the host's next
/// drain delivers it whatever call is running, a prop change's effect
/// included (whose own emits no call waits for). Not before mount.
pub fn Scope::emit_routed(self : Scope, ev : EmittedEvent) -> Unit {
  if self.root > 0 {
    self.groups.outbox.push((self.root, ev))
  }
}

///|
/// An image part's source and listener.
priv struct ImagePart {
  mut source : String
  mut on_state : ((ImageLoad) -> Unit)?
}

///|
/// How an image part's picture fits its box.
#derive(Eq, Debug)
pub(all) enum ImageFit {
  /// Fills the box, cropped to keep its aspect (`cover`, the default).
  Cover
  /// Wholly inside the box, keeping its aspect (`contain`).
  Contain
  /// Stretched to the box (`fill`).
  Stretch
  /// Its own size, centered (`none`).
  Center
  /// `Center` when it fits, else `Contain` (`scale-down`).
  ScaleDown
}

///|
/// The fit's `ENUMS.ObjectFit` value (what an `object-*` class sets).
pub fn ImageFit::object_fit(self : ImageFit) -> Int32 {
  match self {
    Cover => @spec.ENUMS_OBJECT_FIT_COVER
    Contain => @spec.ENUMS_OBJECT_FIT_CONTAIN
    Stretch => @spec.ENUMS_OBJECT_FIT_FILL
    Center => @spec.ENUMS_OBJECT_FIT_NONE
    ScaleDown => @spec.ENUMS_OBJECT_FIT_SCALE_DOWN
  }
}

///|
/// The fit a CSS `object-fit` name names (`"cover"`, `"contain"`,
/// `"fill"`, `"none"`, `"scale-down"`).
pub fn ImageFit::parse(name : String) -> ImageFit? {
  match name {
    "cover" => Some(Cover)
    "contain" => Some(Contain)
    "fill" => Some(Stretch)
    "none" => Some(Center)
    "scale-down" => Some(ScaleDown)
    _ => None
  }
}

///|
/// The image part's own fit, sent with its own
/// layout (`TreeOp::SetBaseLayout`): the app's `object-*` class on the part
/// wins over it, and without either the picture covers its box.
pub fn Element::fit(self : Element, fit : ImageFit) -> Element {
  self.layout(@core.PROP_OBJECT_FIT, fit.object_fit().to_double())
}

///|
/// A native image view part. Its picture is `source` (`Element::source`);
/// it shows nothing without one. The part is a view the component styles
/// and places like any other; its fit is an `object-*` class on it, else
/// its own (`Element::fit`), else cover.
pub fn Element::image(cx : Scope) -> Element {
  let el = Element::make(Some(cx.graph), Image)
  el.image = Some({ source: "", on_state: None, })
  el
}

///|
fn Element::image_part(self : Element) -> ImagePart {
  match self.image {
    Some(p) => p
    None => {
      let p : ImagePart = { source: "", on_state: None, }
      self.image = Some(p)
      p
    }
  }
}

///|
/// Tells the part's listener its state, untracked.
fn Element::report_image(self : Element, state : ImageLoad) -> Unit {
  match self.image {
    Some({ on_state: Some(f), .. }) =>
      match self.graph {
        Some(g) => g.untrack(() => f(state))
        None => f(state)
      }
    _ => ()
  }
}

///|
/// The picture the image part shows follows `f` (a URL, an `asset:/` URI,
/// a `data:` URI; empty: none). Each new source reports `Loading` (`Idle`
/// for none) to `on_load_state` before the host's events for it.
pub fn Element::source(self : Element, f : () -> String) -> Element {
  let part = self.image_part()
  self.bind(() => {
    let uri = f()
    if uri == part.source {
      return
    }
    part.source = uri
    self.report_image(if uri == "" { Idle } else { Loading })
    if self.id > 0 {
      self.send(SetImageSource(id=self.id, uri~))
    }
  })
  self
}

///|
/// `f` hears the image part's state: `Loading` when a source is set or
/// starts loading, `Loaded` once its picture shows, `Error` when it fails,
/// `Idle` without a source. Runs batched and untracked.
pub fn Element::on_load_state(
  self : Element,
  f : (ImageLoad) -> Unit,
) -> Element {
  let part = self.image_part()
  part.on_state = Some(f)
  // A source bound before the listener is loading already.
  if part.source != "" {
    self.report_image(Loading)
  }
  self
}

///|
/// The source the image part shows now (`""`: none).
pub fn Element::image_source(self : Element) -> String {
  match self.image {
    Some(p) => p.source
    None => ""
  }
}

///|
/// Mounted: an image part sends its source.
fn Element::mount_image(self : Element) -> Unit {
  match self.image {
    Some(p) if p.source != "" =>
      self.send(SetImageSource(id=self.id, uri=p.source))
    _ => ()
  }
}

///|
/// The host reports image part `id`'s state (`Loading`, `Loaded`, `Error`):
/// its `on_load_state` runs. False when `id` is no image part of this tree
/// or nothing listens.
pub fn Element::deliver_image_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  state : ImageLoad,
) -> Bool {
  match self.find(id) {
    Some({ image: Some({ on_state: Some(f), .. }), .. }) => {
      graph.batch(() => graph.untrack(() => f(state)))
      true
    }
    _ => false
  }
}

///|
/// Image part `id`'s state from the host: whether a listener took it, and
/// what the component emitted.
pub fn Instance::image_load(
  self : Instance,
  id : Int32,
  state : ImageLoad,
) -> (Bool, Array[EmittedEvent]) {
  if !self.is_live() {
    return (false, [])
  }
  let before = self.scope.events().length()
  if !self.element.deliver_image_at(self.graph, id, state) {
    return (false, [])
  }
  (true, self.scope.events()[before:].to_owned())
}

///|
/// The host's load event for image part `id` (a component's, not a guest
/// `<Image>`): its `on_load_state` runs (`Instance::image_load`). `(false,
/// [])` when `id` is no component part.
pub fn ComponentSurface::image_load(
  self : ComponentSurface,
  id : Int32,
  state : ImageLoad,
) -> (Bool, Array[EmittedEvent]) {
  match self.owner_of(id) {
    Some(root) if root != id =>
      match self.nodes.get(root) {
        Some(inst) => inst.image_load(id, state)
        None => (false, [])
      }
    _ => (false, [])
  }
}
