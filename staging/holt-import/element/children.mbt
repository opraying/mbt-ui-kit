///|
/// Wrapping the guest's children one by one. A slot is a host mount point: the guest inserts its nodes
/// there and the view never sees them. `Element::children_each` makes a
/// slot whose children the component wraps instead: the surface keeps the
/// slot's guest children in order (`ChildList`, fed by
/// `ComponentSurface::insert_child` / `insert_slot` / `remove_child`), the
/// view builds one wrapper part per index (a dynamic region over
/// `0..count`, `Region::each` keyed by index), and the surface places child
/// `i` as the last child of wrapper `i`. A child inserted, moved or removed
/// changes the count (a wrapper made or dropped at the end) and moves the
/// children whose index changed into their new wrapper; a wrapper keeps its
/// bindings as its child changes.

///|
/// Where a wrapped child is: its index among the
/// slot's children (fixed for its wrapper) and how many there are
/// (tracked).
pub struct ChildAt {
  index : Int32
  priv count_of : @reactive.Signal[Int32]
}

///|
/// The wrapper's index among the slot's children.
pub fn ChildAt::index(self : ChildAt) -> Int32 {
  self.index
}

///|
/// How many children the slot holds (tracked).
pub fn ChildAt::count(self : ChildAt) -> Int32 {
  self.count_of.get()
}

///|
/// The first child.
pub fn ChildAt::is_first(self : ChildAt) -> Bool {
  self.index == 0
}

///|
/// The last child (tracked).
pub fn ChildAt::is_last(self : ChildAt) -> Bool {
  self.index == self.count() - 1
}

///|
/// The guest children of a wrapped slot and the wrappers placing them.
pub struct ChildList {
  priv slot : String
  /// Guest node ids, in order.
  priv kids : Array[Int32]
  /// `kids.length()`, tracked by the wrappers' region.
  priv count : @reactive.Signal[Int32]
  /// Mounted wrapper of each index.
  priv wrappers : Map[Int32, Element]
  /// Guest node id → host id of the wrapper it was placed in.
  priv placed : Map[Int32, Int32]
}

///|
/// The slot's name.
pub fn ChildList::slot(self : ChildList) -> String {
  self.slot
}

///|
/// The guest node ids in the slot, in order.
pub fn ChildList::children(self : ChildList) -> Array[Int32] {
  self.kids.copy()
}

///|
/// How many children the slot holds (tracked).
pub fn ChildList::count(self : ChildList) -> Int32 {
  self.count.get()
}

///|
/// Host id of the wrapper child `kid` is in (`0`: none yet).
pub fn ChildList::wrapper_of(self : ChildList, kid : Int32) -> Int32 {
  self.placed.get_or_default(kid, 0)
}

///|
/// Moves each child whose wrapper changed into the wrapper of its index
/// (as its last child). A wrapper not mounted yet takes its child when it
/// is.
fn ChildList::place(self : ChildList) -> Unit {
  for i, kid in self.kids {
    match self.wrappers.get(i) {
      Some(w) if w.id > 0 && self.placed.get(kid) != Some(w.id) => {
        w.send(Insert(parent=w.id, child=kid, before=-1))
        self.placed[kid] = w.id
      }
      _ => ()
    }
  }
}

///|
/// `kid` goes before child `before` (`<= 0` or not a child: at the end).
/// Inserting a child again moves it.
fn ChildList::insert(self : ChildList, kid : Int32, before : Int32) -> Unit {
  let had = self.kids.search(kid)
  match had {
    Some(i) => ignore(self.kids.remove(i))
    None => ()
  }
  let at = if before > 0 && before != kid {
    self.kids.search(before)
  } else {
    None
  }
  match at {
    Some(i) => self.kids.insert(i, kid)
    None => self.kids.push(kid)
  }
  // A wrapper for the new last index first, then the moves into it.
  if had is None {
    ignore(self.count.set(self.kids.length()))
  }
  self.place()
}

///|
/// `kid` leaves the slot: the children after it move up one wrapper, then
/// the last wrapper goes.
fn ChildList::remove(self : ChildList, kid : Int32) -> Bool {
  guard self.kids.search(kid) is Some(i) else { return false }
  ignore(self.kids.remove(i))
  self.placed.remove(kid)
  self.place()
  ignore(self.count.set(self.kids.length()))
  true
}

///|
/// The guest's children of slot `slot` (default `"children"`) go here one
/// by one, each in a wrapper part `wrap` builds for its index
/// (`ChildAt`): child `i` becomes the last child of wrapper `i`, and the
/// wrappers sit where this call puts them among the element's children (a
/// dynamic region: a slot cannot follow it, a part can). `wrap` runs once
/// per index under its own owner; the wrapper of an index stays while
/// there are that many children, and reads the count tracked
/// (`ChildAt::count`). The slot takes no other content.
pub fn Element::children_each(
  self : Element,
  cx : Scope,
  slot~ : String = "children",
  wrap : (ChildAt) -> Element,
) -> Element {
  let g = cx.graph
  let list : ChildList = {
    slot,
    kids: [],
    count: g.signal(0),
    wrappers: {},
    placed: {},
  }
  cx.child_lists[slot] = list
  let region = self.region()
  region.each(
    cx,
    () => Array::makei(list.count.get(), i => i),
    key=i => i.to_string(),
    row=(_, index) => {
      let i = g.untrack(index)
      let el = wrap({ index: i, count_of: list.count, })
      list.wrappers[i] = el
      g.on_cleanup(() => {
        match list.wrappers.get(i) {
          Some(w) if physical_equal(w, el) => list.wrappers.remove(i)
          _ => ()
        }
      })
      el
    },
  )
  // Wrappers mount inside `each`: place the children they take.
  ignore(
    g.render_effect(() => {
      if list.count.get() >= 0 {
        g.untrack(() => list.place())
      }
    }),
  )
  self
}

///|
/// The wrapped slot `slot` the view made (`Element::children_each`), if
/// any: its children's count, tracked, for parts outside the wrappers.
pub fn Scope::child_list(self : Scope, slot : String) -> ChildList? {
  self.child_lists.get(slot)
}

///|
/// The wrapped slot `slot` of the component on `root`, if its view made one.
pub fn ComponentSurface::child_list(
  self : ComponentSurface,
  root : Int32,
  slot : String,
) -> ChildList? {
  match self.nodes.get(root) {
    Some(inst) => inst.scope.child_lists.get(slot)
    None => None
  }
}

///|
fn ComponentSurface::list_insert(
  self : ComponentSurface,
  list : ChildList,
  child : Int32,
  before : Int32,
) -> Unit {
  match self.child_of.get(child) {
    Some(old) if !physical_equal(old, list) => ignore(old.remove(child))
    _ => ()
  }
  self.child_of[child] = list
  list.insert(child, before)
}

///|
/// A guest `insertBefore(parent, child, before)`: where the host puts
/// `child` (`insert_target`), or `None` when `parent` wraps its children
/// (`Element::children_each`) and placed it itself. The flag says whether
/// a wrapped slot changed (its tree ops wait in `take_ops`), the slot
/// `child` leaves included.
pub fn ComponentSurface::insert_child(
  self : ComponentSurface,
  parent : Int32,
  child : Int32,
  before : Int32,
) -> (SlotTarget?, Bool) {
  match self.child_list(parent, "children") {
    Some(list) => {
      self.list_insert(list, child, before)
      (None, true)
    }
    None => {
      let left = self.remove_child(child)
      (Some(self.insert_target(parent, before)), left)
    }
  }
}

///|
/// Guest node `child` left its parent (removed, destroyed or moved): it
/// leaves the wrapped slot it was in, if any. Whether it was in one.
pub fn ComponentSurface::remove_child(
  self : ComponentSurface,
  child : Int32,
) -> Bool {
  match self.child_of.get(child) {
    Some(list) => {
      self.child_of.remove(child)
      list.remove(child)
    }
    None => false
  }
}
