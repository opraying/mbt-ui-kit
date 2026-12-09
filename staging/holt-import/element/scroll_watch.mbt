///|
/// Scroll views as a component sees them: a node hears what a
/// scroll view reports (`on_scroll` for a scroll part, `watch_scroll` for a
/// scroll view the app names), a scroll part takes its axis, indicator
/// bounce and snap (`scroll_options`), and a component scrolls a view
/// (`scroll_to`, `scroll_node_to`). The host reports a watched view after
/// every scroll and after a layout pass that changed its content
/// viewport (`ComponentSurface::deliver_scrolls`).

///|
/// What a scroll view shows: its content offset, the content's size
/// the viewport's. Points, Y down.
#derive(Eq, Debug)
pub(all) struct ScrollState {
  offset_x : Double
  offset_y : Double
  content_width : Double
  content_height : Double
  viewport_width : Double
  viewport_height : Double
}

///|
pub fn ScrollState::new(
  offset_x~ : Double = 0.0,
  offset_y~ : Double = 0.0,
  content_width~ : Double = 0.0,
  content_height~ : Double = 0.0,
  viewport_width~ : Double = 0.0,
  viewport_height~ : Double = 0.0,
) -> ScrollState {
  {
    offset_x,
    offset_y,
    content_width,
    content_height,
    viewport_width,
    viewport_height,
  }
}

///|
/// The offset along the axis (`horizontal` picks x).
pub fn ScrollState::offset_along(
  self : ScrollState,
  horizontal : Bool,
) -> Double {
  if horizontal {
    self.offset_x
  } else {
    self.offset_y
  }
}

///|
/// The content's length along the axis.
pub fn ScrollState::content_along(
  self : ScrollState,
  horizontal : Bool,
) -> Double {
  if horizontal {
    self.content_width
  } else {
    self.content_height
  }
}

///|
/// The viewport's length along the axis.
pub fn ScrollState::viewport_along(
  self : ScrollState,
  horizontal : Bool,
) -> Double {
  if horizontal {
    self.viewport_width
  } else {
    self.viewport_height
  }
}

///|
/// How far the view scrolls along the axis: `max(0, content - viewport)`.
pub fn ScrollState::range_along(
  self : ScrollState,
  horizontal : Bool,
) -> Double {
  let d = self.content_along(horizontal) - self.viewport_along(horizontal)
  if d > 0.0 {
    d
  } else {
    0.0
  }
}

///|
/// How a scroll part scrolls. The
/// host turns it into the scroll view's config and behavior.
#derive(Eq, Debug)
pub(all) struct ScrollConfig {
  /// Scrolls along x (default along y).
  horizontal : Bool
  /// Shows the platform's scroll indicator.
  indicator : Bool
  /// Rubber-bands past the edges.
  bounces : Bool
  /// Takes the user's scrolls at all.
  enabled : Bool
  /// Stops on viewport-long pages.
  paging : Bool
  /// Stops on multiples of this length (0: free).
  snap_interval : Double
}

///|
pub fn ScrollConfig::default() -> ScrollConfig {
  {
    horizontal: false,
    indicator: true,
    bounces: true,
    enabled: true,
    paging: false,
    snap_interval: 0.0,
  }
}

///|
/// One node's scroll listener and options (made on first use).
struct ScrollExt {
  mut on_scroll : ((ScrollState) -> Unit)?
  /// The scroll view heard: `0` this node (`on_scroll`), `> 0` a host node
  /// (`watch_scroll`), `< 0` none.
  mut target : Int32
  /// The target the host was last told (`< 0`: none).
  mut sent : Int32
  mut config : ScrollConfig?
}

///|
fn Element::scroll_ext_of(self : Element) -> ScrollExt {
  match self.scroll_ext {
    Some(x) => x
    None => {
      let x = { on_scroll: None, target: -1, sent: -1, config: None, }
      self.scroll_ext = Some(x)
      x
    }
  }
}

///|
/// Tells the host which scroll view this node hears, when that changed.
fn Element::send_scroll_watch(self : Element) -> Unit {
  guard self.scroll_ext is Some(ext) else { return }
  if self.id <= 0 || self.sink is None {
    return
  }
  let t = if ext.target == 0 { self.id } else { ext.target }
  let t = if t > 0 { t } else { -1 }
  if t != ext.sent {
    ext.sent = t
    self.send(WatchScroll(id=self.id, target=t))
  }
}

///|
/// At mount: the scroll watch and the scroll options.
fn Element::mount_scroll_ext(self : Element) -> Unit {
  guard self.scroll_ext is Some(ext) else { return }
  ext.sent = -1
  match ext.config {
    Some(config) if self.kind == Scroll =>
      self.send(SetScrollConfig(id=self.id, config~))
    _ => ()
  }
  self.send_scroll_watch()
}

///|
/// `f` runs with what this scroll part shows once it is laid out, after
/// every scroll, and after a layout pass that changed its content
/// viewport. It
/// runs batched and untracked, like `on_layout`.
pub fn Element::on_scroll(self : Element, f : (ScrollState) -> Unit) -> Element {
  let ext = self.scroll_ext_of()
  ext.on_scroll = Some(f)
  ext.target = 0
  self.send_scroll_watch()
  self
}

///|
/// `f` hears host scroll view `target` (a node the app passes, as a
/// `ref`): what it shows once laid out, after every scroll, and after a
/// layout pass that changed its content or viewport. `target` is tracked; `<= 0` hears nothing.
pub fn Element::watch_scroll(
  self : Element,
  target : () -> Int32,
  f : (ScrollState) -> Unit,
) -> Element {
  let ext = self.scroll_ext_of()
  ext.on_scroll = Some(f)
  self.bind(() => {
    let t = target()
    let next = if t > 0 { t } else { -1 }
    if next != ext.target {
      ext.target = next
      self.send_scroll_watch()
    }
  })
  self
}

///|
/// How this scroll part scrolls (read at mount; a later call after mount
/// is sent at once). `horizontal` scrolls along x, `indicator` shows the
/// platform's indicator (turn it off under a `Scrollbar`), `bounces`
/// rubber-bands at the edges, `paging` stops on viewport pages and
/// `snap_interval` (> 0) on multiples of it.
pub fn Element::scroll_options(
  self : Element,
  horizontal~ : Bool = false,
  indicator~ : Bool = true,
  bounces~ : Bool = true,
  enabled~ : Bool = true,
  paging~ : Bool = false,
  snap_interval~ : Double = 0.0,
) -> Element {
  let config : ScrollConfig = {
    horizontal,
    indicator,
    bounces,
    enabled,
    paging,
    snap_interval,
  }
  let ext = self.scroll_ext_of()
  ext.config = Some(config)
  if self.id > 0 && self.kind == Scroll {
    self.send(SetScrollConfig(id=self.id, config~))
  }
  self
}

///|
/// The options `scroll_options` set, if any.
pub fn Element::scroll_config(self : Element) -> ScrollConfig? {
  match self.scroll_ext {
    Some(ext) => ext.config
    None => None
  }
}

///|
/// Scrolls this mounted scroll part to `x` / `y` (an axis left out keeps
/// its offset), eased when `animated`.
pub fn Element::scroll_to(
  self : Element,
  x? : Double,
  y? : Double,
  animated~ : Bool = false,
) -> Unit {
  if self.id > 0 {
    self.send(ScrollTo(id=self.id, x~, y~, animated~))
  }
}

///|
/// Scrolls host scroll view `target` (one the app passed, as `watch_scroll`
/// hears) to `x` / `y`; an axis left out keeps its offset. Sent through
/// this mounted node's sink.
pub fn Element::scroll_node_to(
  self : Element,
  target : Int32,
  x? : Double,
  y? : Double,
  animated~ : Bool = false,
) -> Unit {
  if target > 0 && self.sink is Some(_) {
    self.send(ScrollTo(id=target, x~, y~, animated~))
  }
}

///|
/// Layout prop `prop` of this part follows `f` (points or an enum's
/// ordinal; `None` leaves it unset), under the app's class like `layout`:
/// a scrollbar thumb's length. Each change sends the part's whole base
/// layout again.
pub fn Element::layout_follows(
  self : Element,
  prop : Int32,
  f : () -> Double?,
) -> Element {
  self.bind(() => {
    let v = f()
    let mut at = -1
    for i, p in self.base_layout {
      if p.0 == prop {
        at = i
        break
      }
    }
    match (v, at >= 0) {
      (None, false) => return
      (Some(v), true) if self.base_layout[at].1 == v => return
      (None, true) => self.base_layout.remove(at) |> ignore
      (Some(v), true) => self.base_layout[at] = (prop, v)
      (Some(v), false) => self.base_layout.push((prop, v))
    }
    if self.id > 0 {
      self.send(SetBaseLayout(id=self.id, props=self.base_layout.copy()))
    }
    self.writes += 1
  })
  self
}

///|
/// The base layout value of `prop` on this part (`layout`,
/// `layout_follows`), if set.
pub fn Element::layout_value(self : Element, prop : Int32) -> Double? {
  for p in self.base_layout {
    if p.0 == prop {
      return Some(p.1)
    }
  }
  None
}

///|
/// Runs node `id`'s scroll listener (`on_scroll` / `watch_scroll`) with
/// `state`. Returns whether one ran.
pub fn Element::deliver_scroll_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  state : ScrollState,
) -> Bool {
  match self.find(id) {
    Some(node) =>
      match node.scroll_ext {
        Some({ on_scroll: Some(f), .. }) => {
          graph.batch(() => graph.untrack(() => f(state)))
          true
        }
        _ => false
      }
    None => false
  }
}

///|
/// What the scroll views watched (`TreeOp::WatchScroll`) show now, by
/// watching node: every listener runs inside one batch. Returns
/// `(root, event)` for what the components emitted meanwhile.
pub fn ComponentSurface::deliver_scrolls(
  self : ComponentSurface,
  states : Array[(Int32, ScrollState)],
) -> Array[(Int32, EmittedEvent)] {
  let out = []
  if states.length() == 0 {
    return out
  }
  let touched : Array[(Int32, Instance, Int32)] = []
  let g = self.registry.graph
  g.batch(() => {
    for pair in states {
      let (id, state) = pair
      let root = match self.owner_of(id) {
        Some(r) => r
        None => continue
      }
      let inst = match self.nodes.get(root) {
        Some(i) if i.is_live() => i
        _ => continue
      }
      if !touched.iter().any(t => t.0 == root) {
        touched.push((root, inst, inst.scope.events().length()))
      }
      ignore(inst.element.deliver_scroll_at(g, id, state))
    }
  })
  for t in touched {
    let (root, inst, before) = t
    for ev in inst.scope.events()[before:] {
      out.push((root, ev))
    }
  }
  out
}

///|
/// Delivers what the scroll view node `id` watches shows (`deliver_scrolls`
/// for one instance). Returns what the component emitted.
pub fn Instance::scroll_at(
  self : Instance,
  id : Int32,
  state : ScrollState,
) -> Array[EmittedEvent] {
  if !self.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_scroll_at(self.graph, id, state) {
    return []
  }
  self.scope.events()[before:].to_owned()
}
