///|
/// Tree-scoped groups: an item joins the nearest group above it in the
/// host tree, whenever it is inserted or moved, and members step in
/// document order (`context.mbt`). A small host tree stands in for the
/// host's (`HostTree`), fed by the guest's inserts and the parts' ops.

///|
priv struct FakeTree {
  parent : Map[Int32, Int32]
  kids : Map[Int32, Array[Int32]]
}

///|
fn FakeTree::new() -> FakeTree {
  { parent: Map([]), kids: Map([]), }
}

///|
fn FakeTree::detach(self : FakeTree, child : Int32) -> Unit {
  match self.parent.get(child) {
    Some(p) =>
      match self.kids.get(p) {
        Some(list) => list.retain(k => k != child)
        None => ()
      }
    None => ()
  }
  self.parent.remove(child)
}

///|
fn FakeTree::insert(
  self : FakeTree,
  parent : Int32,
  child : Int32,
  before : Int32,
) -> Unit {
  self.detach(child)
  let list = match self.kids.get(parent) {
    Some(l) => l
    None => {
      let l : Array[Int32] = []
      self.kids[parent] = l
      l
    }
  }
  match list.search(before) {
    Some(at) if before > 0 => list.insert(at, child)
    _ => list.push(child)
  }
  self.parent[child] = parent
}

///|
fn FakeTree::host(self : FakeTree) -> @element.HostTree {
  {
    parent: id => {
      match self.parent.get(id) {
        Some(p) => p
        None => 0
      }
    },
    children: id => {
      match self.kids.get(id) {
        Some(l) => l
        None => []
      }
    },
  }
}

///|
/// Applies the surface's ops to the tree until the contexts settle (as the
/// host does: its part inserts are tree changes too).
fn pump(s : @element.ComponentSurface, t : FakeTree) -> Unit {
  for _ in 0..<8 {
    let ops = s.take_ops()
    for op in ops {
      match op {
        Insert(parent~, child~, before~) => {
          t.insert(parent, child, before)
          s.note_tree_change()
        }
        Delete(id~) => {
          t.detach(id)
          s.note_tree_change()
        }
        _ => ()
      }
    }
    if !s.context_dirty() {
      break
    }
  }
}

///|
/// The guest's `insertBefore(parent, child, before)` (`0`: append).
fn guest_insert(
  s : @element.ComponentSurface,
  t : FakeTree,
  parent : Int32,
  child : Int32,
  before~ : Int32 = 0,
) -> Unit {
  let target = s.insert_target(parent, before)
  t.insert(target.parent, child, target.before)
  s.note_tree_change()
}

///|
fn tree_kit() -> (@element.ComponentSurface, FakeTree) raise {
  let s = kit()
  let t = FakeTree::new()
  s.set_tree(t.host())
  (s, t)
}

///|
fn make_tab(
  s : @element.ComponentSurface,
  t : FakeTree,
  id : Int32,
  value : String,
) -> Unit raise {
  make(s, id, "Tab")
  set(s, id, "value", Some(String(value)))
  pump(s, t)
}

///|
fn focus_stop(s : @element.ComponentSurface, id : Int32) -> Bool {
  match s.nodes.get(id) {
    Some(inst) => inst.element.focusable
    None => false
  }
}

///|
/// The item under `group` in the tree that is its stop of the focus (the
/// one Tab enters at), if any.
fn stop_under(
  s : @element.ComponentSurface,
  t : FakeTree,
  group : Int32,
) -> Int32? {
  let todo = [group]
  while todo.pop() is Some(id) {
    for
      k in (match t.kids.get(id) {
        Some(l) => l
        None => []
      }) {
      if k != group && s.nodes.get(k) is Some(inst) && inst.element.focusable {
        return Some(k)
      }
      todo.push(k)
    }
  }
  None
}

///|
/// Key `key` on the stop of `group` (roving: the keys are its items'); the
/// value the group's `change` reports, if any.
fn step(
  s : @element.ComponentSurface,
  t : FakeTree,
  group : Int32,
  key : String,
) -> String? {
  ignore(s.take_routed_events())
  match stop_under(s, t, group) {
    None => None
    Some(item) => {
      ignore(s.key(item, key))
      let mut out = None
      for r in s.take_routed_events() {
        if r.0 == group && r.1.name == "change" {
          out = r.1.string
        }
      }
      out
    }
  }
}

///|
test "a tab inserted later under the first of two lists joins that list" {
  let (s, t) = tree_kit()
  make(s, 10, "Tabs")
  guest_insert(s, t, 1, 10)
  make(s, 20, "Tabs")
  guest_insert(s, t, 1, 20)
  pump(s, t)
  make_tab(s, t, 11, "a1")
  guest_insert(s, t, 10, 11)
  make_tab(s, t, 21, "b1")
  guest_insert(s, t, 20, 21)
  // Made after the second list, inserted under the first.
  make_tab(s, t, 12, "a2")
  assert_true(focus_stop(s, 12))
  guest_insert(s, t, 10, 12)
  pump(s, t)
  assert_false(focus_stop(s, 12))
  assert_eq(step(s, t, 10, "ArrowRight"), Some("a1"))
  assert_eq(step(s, t, 10, "ArrowRight"), Some("a2"))
  pump(s, t)
  assert_eq(s.nodes.get(12).unwrap().element.value, Some(Bool(true)))
  // The second list has only its own tab.
  assert_eq(step(s, t, 20, "End"), Some("b1"))
  assert_eq(step(s, t, 20, "ArrowRight"), None)
  // A press on the late tab asks its own list.
  ignore(s.take_routed_events())
  assert_eq(names(s.press(11)), ["press"])
  assert_eq(s.take_routed_events(), [
    (10, @element.EmittedEvent::named_string("change", "a1")),
  ])
}

///|
test "tabs step in tree order after a reorder, and follow a move and a delete" {
  let (s, t) = tree_kit()
  make(s, 30, "Tabs")
  guest_insert(s, t, 1, 30)
  make(s, 40, "Tabs")
  guest_insert(s, t, 1, 40)
  for pair in [(31, "x"), (32, "y"), (33, "z")] {
    make_tab(s, t, pair.0, pair.1)
    guest_insert(s, t, 30, pair.0)
  }
  pump(s, t)
  assert_eq(step(s, t, 30, "Home"), Some("x"))
  assert_eq(step(s, t, 30, "End"), Some("z"))
  // Moved first: z, x, y.
  guest_insert(s, t, 30, 33, before=31)
  pump(s, t)
  assert_eq(step(s, t, 30, "End"), Some("y"))
  assert_eq(step(s, t, 30, "Home"), Some("z"))
  assert_eq(step(s, t, 30, "ArrowRight"), Some("x"))
  // Moved to the other list: it leaves this one.
  guest_insert(s, t, 40, 31)
  pump(s, t)
  assert_eq(step(s, t, 30, "Home"), Some("z"))
  assert_eq(step(s, t, 30, "ArrowRight"), Some("y"))
  assert_eq(step(s, t, 40, "Home"), Some("x"))
  // Removed (detached) and destroyed.
  t.detach(32)
  s.note_tree_change()
  pump(s, t)
  assert_true(focus_stop(s, 32))
  assert_eq(step(s, t, 30, "End"), Some("z"))
  assert_true(s.destroy(33))
  pump(s, t)
  assert_eq(step(s, t, 30, "End"), None)
}

///|
test "a tab joins the nearest of two nested lists, past plain nodes" {
  let (s, t) = tree_kit()
  make(s, 50, "Tabs")
  guest_insert(s, t, 1, 50)
  make_tab(s, t, 51, "outer1")
  guest_insert(s, t, 50, 51)
  // A plain node under the outer list holds the inner list.
  guest_insert(s, t, 50, 55)
  make(s, 60, "Tabs")
  guest_insert(s, t, 55, 60)
  make_tab(s, t, 61, "inner")
  guest_insert(s, t, 60, 61)
  // Made after the inner list, inserted under the outer one.
  make_tab(s, t, 52, "outer2")
  guest_insert(s, t, 50, 52)
  pump(s, t)
  assert_eq(step(s, t, 50, "Home"), Some("outer1"))
  assert_eq(step(s, t, 50, "End"), Some("outer2"))
  assert_eq(step(s, t, 60, "Home"), Some("inner"))
  assert_eq(step(s, t, 60, "End"), None)
  // A subtree inserted after its items: they join once it is attached.
  make(s, 70, "Tabs")
  make_tab(s, t, 71, "late")
  guest_insert(s, t, 70, 71)
  pump(s, t)
  assert_eq(step(s, t, 70, "Home"), Some("late"))
  guest_insert(s, t, 72, 73)
  make_tab(s, t, 74, "deep")
  guest_insert(s, t, 73, 74)
  pump(s, t)
  assert_true(focus_stop(s, 74))
  guest_insert(s, t, 70, 72)
  pump(s, t)
  assert_false(focus_stop(s, 74))
  assert_eq(step(s, t, 70, "End"), Some("deep"))
}

///|
test "a menu item in the menu's popup joins it when the host hangs the popup off the root" {
  let (s, t) = tree_kit()
  make(s, 80, "Menu")
  guest_insert(s, t, 1, 80)
  pump(s, t)
  // The host moves the popup (a part of the menu) under the root.
  let popup = s.slot(80, "children").unwrap().parent
  t.insert(1, popup, 0)
  s.note_tree_change()
  make(s, 81, "MenuItem")
  guest_insert(s, t, 80, 81)
  pump(s, t)
  assert_false(focus_stop(s, 81))
  // A radio group and an accordion resolve the same way.
  make(s, 90, "RadioGroup")
  guest_insert(s, t, 1, 90)
  make(s, 91, "Radio")
  set(s, 91, "value", Some(String("r")))
  pump(s, t)
  assert_true(focus_stop(s, 91))
  guest_insert(s, t, 90, 91)
  pump(s, t)
  // Its group's stop now: the arrows check it.
  assert_true(focus_stop(s, 91))
  assert_false(focus_stop(s, 90))
  assert_eq(step(s, t, 90, "ArrowDown"), Some("r"))
}
