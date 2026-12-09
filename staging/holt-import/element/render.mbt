///|
/// The app's render functions: a component places a placeholder part where
/// the app's content goes (`Element::render`), under a key and with a value
/// (a JSON object: the item, and the state the row shows). The guest keeps
/// the function; the prop the instance holds only says whether one is set
/// (`Props::bool`), so a component shows its own row without one.
/// The book (`RenderBook`, one per registry, in `HostBook::renders`) tracks
/// which placeholder places each (component root, prop, key) and the value
/// sent last. After each batch of tree ops (`ComponentSurface::take_ops`) it
/// asks the guest to render each (prop, key) placed with a value it did not
/// send yet (a `"__render"` event on the component's root carrying
/// `{prop, key, value}`), and tells it when none is placed any more
/// (`"__unrender"`, `{prop, key}`). The guest renders once per (prop, key)
/// into a holder node of its own, with the value as a signal (a later value
/// updates the content in place), and inserts the holder with
/// `insertSlot(root, render_slot_name(prop, key), holder)`; the book makes
/// the holder the placeholder's child, and moves it when another
/// placeholder places the same key (a row made again in one batch).

///|
/// The slot name the guest inserts the holder of (prop, key) under: U+001F,
/// the prop, U+001F, the key (no declared slot starts with U+001F).
pub fn render_slot_name(prop : String, key : String) -> String {
  "\u{1f}\{prop}\u{1f}\{key}"
}

///|
/// Whether slot name `name` is a render's holder (`render_slot_name`).
pub fn is_render_slot_name(name : String) -> Bool {
  name.has_prefix("\u{1f}")
}

///|
/// What one placeholder places.
priv struct RenderPlace {
  slot : String
  value : Json
}

///|
/// A (component root, prop, key) and its state.
priv struct RenderSlot {
  root : Int32
  prop : String
  key : String
  /// The placeholders placing it, oldest first: the last one shows it.
  places : Array[Int32]
  /// The value the guest was asked to render last.
  mut sent : Json?
  /// The guest's holder of what it rendered (`0`: none yet).
  mut holder : Int32
  /// The placeholder the holder is in (`0`: none).
  mut shown : Int32
}

///|
/// The renders placed in the components' trees (see the module comment).
pub struct RenderBook {
  priv places : Map[Int32, RenderPlace]
  priv slots : Map[String, RenderSlot]
  /// Slots whose placeholders or values changed since the last flush.
  priv mut dirty : Array[String]
  /// Render and unrender requests for the guest, oldest first.
  priv mut events : Array[(Int32, EmittedEvent)]
}

///|
pub fn RenderBook::new() -> RenderBook {
  { places: Map([]), slots: Map([]), dirty: [], events: [], }
}

///|
fn render_slot_key(root : Int32, prop : String, key : String) -> String {
  "\{root}" + render_slot_name(prop, key)
}

///|
/// Placeholder `id` (of the component on host node `root`) places the
/// render of `prop` for `key` with `value`, or places it again with another
/// value.
pub fn RenderBook::place(
  self : RenderBook,
  root~ : Int32,
  prop~ : String,
  key~ : String,
  id~ : Int32,
  value~ : Json,
) -> Unit {
  let k = render_slot_key(root, prop, key)
  match self.places.get(id) {
    Some(p) if p.slot != k => self.unplace(id)
    _ => ()
  }
  self.places[id] = { slot: k, value, }
  let slot = match self.slots.get(k) {
    Some(s) => s
    None => {
      let s = { root, prop, key, places: [], sent: None, holder: 0, shown: 0, }
      self.slots[k] = s
      s
    }
  }
  if slot.places.last() != Some(id) {
    slot.places.retain(p => p != id)
    slot.places.push(id)
  }
  self.dirty.push(k)
}

///|
/// Placeholder `id` places nothing any more (its row went).
pub fn RenderBook::unplace(self : RenderBook, id : Int32) -> Unit {
  guard self.places.get(id) is Some(p) else { return }
  self.places.remove(id)
  match self.slots.get(p.slot) {
    Some(slot) => {
      slot.places.retain(x => x != id)
      if slot.shown == id {
        slot.shown = 0
      }
    }
    None => ()
  }
  self.dirty.push(p.slot)
}

///|
/// Whether no placeholder is placed.
pub fn RenderBook::is_empty(self : RenderBook) -> Bool {
  self.places.is_empty()
}

///|
/// The placeholder showing the render of `prop` for `key` of the component
/// on `root`, if one is placed.
pub fn RenderBook::placeholder(
  self : RenderBook,
  root : Int32,
  prop : String,
  key : String,
) -> Int32? {
  match self.slots.get(render_slot_key(root, prop, key)) {
    Some(s) => s.places.last()
    None => None
  }
}

///|
/// The guest inserts its holder `child` of slot `name`
/// (`render_slot_name`) into the component on `root`: where it goes (the
/// placeholder showing it), or `None` while none is placed (an
/// `"__unrender"` is on its way; the holder stays out of the tree).
pub fn RenderBook::insert_holder(
  self : RenderBook,
  root : Int32,
  name : String,
  child : Int32,
) -> SlotTarget? {
  guard self.slots.get("\{root}" + name) is Some(slot) else { return None }
  slot.holder = child
  match slot.places.last() {
    Some(place) => {
      slot.shown = place
      Some({ parent: place, before: -1, })
    }
    None => {
      slot.shown = 0
      None
    }
  }
}

///|
/// After a batch of tree ops: queues a render request for each (prop, key)
/// placed with a value not sent yet, an unrender request for each placed no
/// more, and moves holders whose placeholder changed (`emit`).
pub fn RenderBook::flush(self : RenderBook, emit : (TreeOp) -> Unit) -> Unit {
  if self.dirty.is_empty() {
    return
  }
  let dirty = self.dirty
  self.dirty = []
  let done : Set[String] = Set([])
  for k in dirty {
    if done.contains(k) {
      continue
    }
    done.add(k)
    guard self.slots.get(k) is Some(slot) else { continue }
    match slot.places.last() {
      None => {
        self.slots.remove(k)
        if slot.sent is Some(_) {
          self.events.push(
            (
              slot.root,
              EmittedEvent::named_json("__unrender", {
                "prop": Json::string(slot.prop),
                "key": Json::string(slot.key),
              }),
            ),
          )
        }
      }
      Some(place) => {
        let value = match self.places.get(place) {
          Some(p) => p.value
          None => Json::null()
        }
        if slot.sent != Some(value) {
          slot.sent = Some(value)
          self.events.push(
            (
              slot.root,
              EmittedEvent::named_json("__render", {
                "prop": Json::string(slot.prop),
                "key": Json::string(slot.key),
                "value": value,
              }),
            ),
          )
        }
        if slot.holder > 0 && slot.shown != place {
          slot.shown = place
          emit(Insert(parent=place, child=slot.holder, before=-1))
        }
      }
    }
  }
}

///|
/// Takes the render and unrender requests queued since the last call, as
/// `(component root, event)`.
pub fn RenderBook::take_events(
  self : RenderBook,
) -> Array[(Int32, EmittedEvent)] {
  let out = self.events
  self.events = []
  out
}

///|
/// What a placeholder part places (`Element::render`).
priv struct RenderPart {
  book : RenderBook
  cx : Scope
  prop : String
  key : String
  mut value : Json
}

///|
/// A placeholder part for the app's render function `prop` (a
/// `PropSpec::renderer`): the guest's content for `key` goes in it, rendered
/// with `value` (tracked: a change updates the content the guest rendered,
/// it does not render it again). `key` is unique among the component's
/// renders of `prop`. It is a view the component styles and places like any
/// part; while it is mounted the render stays, and once no part places the
/// key the guest disposes it.
pub fn Element::render(
  cx : Scope,
  prop : String,
  key : String,
  value : () -> Json,
) -> Element {
  let el = Element::new(cx)
  let part : RenderPart = {
    book: cx.host.renders,
    cx,
    prop,
    key,
    value: Json::null(),
  }
  el.render = Some(part)
  el.bind(() => {
    let v = value()
    part.value = v
    if el.sink is Some(_) && el.id > 0 {
      part.book.place(root=cx.root, prop~, key~, id=el.id, value=v)
    }
  })
  el
}

///|
/// Mounted at host id `id`: the placeholder places its render.
fn Element::place_render(self : Element, id : Int32) -> Unit {
  match self.render {
    Some(p) =>
      p.book.place(root=p.cx.root, prop=p.prop, key=p.key, id~, value=p.value)
    None => ()
  }
}

///|
/// Unmounted: the placeholder places nothing.
fn Element::unplace_render(self : Element) -> Unit {
  match self.render {
    Some(p) if self.id > 0 => p.book.unplace(self.id)
    _ => ()
  }
}

///|
/// The app's render of `prop` for `key` as this element's content while
/// `on` (the app set the render function: `props.bool(prop)`), with `value`
/// (tracked); nothing in its place otherwise, so the element shows its own
/// content (a text it binds to `""` while `on`). The placeholder fills the
/// element (`flex_1`); it goes, and the guest disposes the render, when `on`
/// turns false or the element goes.
pub fn Element::render_child(
  self : Element,
  cx : Scope,
  prop~ : String,
  key~ : String,
  on~ : () -> Bool,
  value~ : () -> Json,
) -> Element {
  let g = cx.graph
  let region = self.region()
  ignore(
    g.render_effect(() => {
      let shown = on()
      g.untrack(() => {
        region.set(
          if shown {
            [Element::render(cx, prop, key, value).flex_1()]
          } else {
            []
          },
        )
      })
    }),
  )
  self
}
