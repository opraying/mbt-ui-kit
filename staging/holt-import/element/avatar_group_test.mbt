///|
/// Index of the first op in `ops` matching `f` (`-1`: none).
fn op_at(ops : Array[@element.TreeOp], f : (@element.TreeOp) -> Bool) -> Int32 {
  for i, op in ops {
    if f(op) {
      return i
    }
  }
  -1
}

///|
fn group_insert(
  s : @element.ComponentSurface,
  root : Int32,
  kid : Int32,
  before : Int32,
) -> Unit raise {
  let (target, changed) = s.insert_child(root, kid, before)
  assert_eq(target, None)
  assert_true(changed)
}

///|
test "avatar group: each child in an item of its own, the ones past limit hidden, then +N" {
  let s = kit()
  make(s, 9, "AvatarGroup")
  let overflow = @element.FIRST_PART_ID
  let ops = s.take_ops()
  assert_true(ops.contains(SetRole(id=9, role=@core.AX_ROLE_GROUP)))
  // No children: no overflow.
  assert_eq(hidden_now(ops, overflow), Some(true))
  for kid in [101, 102, 103, 104] {
    group_insert(s, 9, kid, 0)
  }
  let ops = s.take_ops()
  let list = s.child_list(9, "children").unwrap()
  assert_eq(list.slot(), "children")
  assert_eq(list.children(), [101, 102, 103, 104])
  let items = list.children().map(k => list.wrapper_of(k))
  for i, item in items {
    assert_true(item > 0)
    // The items go before the overflow part.
    assert_true(ops.contains(Insert(parent=9, child=item, before=overflow)))
    assert_true(
      ops.contains(Insert(parent=item, child=list.children()[i], before=-1)),
    )
  }
  // Limit 3 by default: the fourth item is hidden, the overflow says +1.
  assert_eq(hidden_now(ops, items[3]), Some(true))
  assert_eq(hidden_now(ops, items[0]), None)
  assert_eq(hidden_now(ops, overflow), Some(false))
  assert_true(ops.contains(SetText(id=overflow, text="+1")))
  // A total beyond the children counts the people not passed.
  set(s, 9, "total", Some(Number(10.0)))
  assert_true(s.take_ops().contains(SetText(id=overflow, text="+7")))
  set(s, 9, "total", None)
  set(s, 9, "limit", Some(Number(5.0)))
  let ops = s.take_ops()
  assert_eq(hidden_now(ops, items[3]), Some(false))
  assert_eq(hidden_now(ops, overflow), Some(true))
}

///|
test "avatar group: an inserted child takes its index's item, the others move up one" {
  let s = kit()
  make(s, 9, "AvatarGroup")
  for kid in [101, 102] {
    group_insert(s, 9, kid, 0)
  }
  let list = s.child_list(9, "children").unwrap()
  let w0 = list.wrapper_of(101)
  let w1 = list.wrapper_of(102)
  ignore(s.take_ops())
  // Before the first: it goes into item 0, the others one item on, and a
  // third item holds the last.
  group_insert(s, 9, 100, 101)
  assert_eq(list.children(), [100, 101, 102])
  let ops = s.take_ops()
  let w2 = list.wrapper_of(102)
  assert_true(w2 != w0 && w2 != w1)
  assert_eq(list.wrapper_of(100), w0)
  assert_eq(list.wrapper_of(101), w1)
  assert_true(ops.contains(Insert(parent=w0, child=100, before=-1)))
  assert_true(ops.contains(Insert(parent=w1, child=101, before=-1)))
  assert_true(ops.contains(Insert(parent=w2, child=102, before=-1)))
  // Moved to the end: the children after it move up.
  group_insert(s, 9, 100, 0)
  assert_eq(list.children(), [101, 102, 100])
  assert_eq(list.wrapper_of(100), w2)
  ignore(s.take_ops())
  // Removed: the children after it move up before the last item goes.
  assert_true(s.remove_child(101))
  assert_eq(list.children(), [102, 100])
  let ops = s.take_ops()
  let moved = op_at(ops, op => op == Insert(parent=w0, child=102, before=-1))
  let gone = op_at(ops, op => op == Delete(id=w2))
  assert_true(moved >= 0 && gone > moved)
  assert_false(s.remove_child(101))
  // Inserted elsewhere: it leaves the group.
  let (target, changed) = s.insert_child(1, 100, 0)
  assert_eq(target, Some({ parent: 1, before: 0, }))
  assert_true(changed)
  assert_eq(list.children(), [102])
  // Destroyed: its children leave the books.
  assert_true(s.destroy(9))
  assert_false(s.remove_child(102))
}

///|
test "avatar group: a named insertSlot into the wrapped slot places it too" {
  let s = kit()
  make(s, 9, "AvatarGroup")
  assert_eq(s.insert_slot(9, "children", 101), Ok(None))
  let list = s.child_list(9, "children").unwrap()
  assert_eq(list.children(), [101])
  assert_true(list.wrapper_of(101) > 0)
  // A component that does not wrap: the slot as before.
  make(s, 10, "Button")
  let (target, changed) = s.insert_child(10, 200, 0)
  assert_false(changed)
  assert_eq(target, s.slot(10, "children"))
}

///|
test "children_each: wrappers read their index and the count" {
  let s = kit()
  make(s, 9, "AvatarGroup")
  let list = s.child_list(9, "children").unwrap()
  assert_eq(list.count(), 0)
  group_insert(s, 9, 101, 0)
  group_insert(s, 9, 102, 0)
  assert_eq(list.count(), 2)
}
