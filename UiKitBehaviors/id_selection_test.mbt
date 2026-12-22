///|
test "IdSelection: click, Command, Shift" {
  let order = ["a", "b", "c", "d"]
  let s = @state.IdSelection::empty().pick(order, "b")
  assert_eq(s.ids, ["b"])
  let s = s.pick(order, "d", range=true)
  assert_eq(s.ids, ["b", "c", "d"])
  // The range turns around its anchor.
  let s = s.pick(order, "a", range=true)
  assert_eq(s.ids, ["a", "b"])
  let s = s.pick(order, "d", toggle=true)
  assert_eq(s.ids, ["a", "b", "d"])
  let s = s.pick(order, "a", toggle=true)
  assert_eq(s.ids, ["b", "d"])
  assert_eq(s.all(order).ids, order)
  assert_eq(s.pick(order, "c").ids, ["c"])
}

///|
test "IdSelection: sorting keeps the rows, a range follows the new order" {
  let s = @state.IdSelection::only("a")
  let sorted = ["c", "a", "b"]
  assert_eq(s.pick(sorted, "b", range=true).ids, ["a", "b"])
  // A row that is gone cannot be picked, a lost anchor starts anew.
  assert_eq(s.pick(["b", "c"], "x"), s)
  assert_eq(s.pick(["b", "c"], "c", range=true).ids, ["c"])
  let outside = s.set(["b", "c"])
  assert_eq(outside.lead, Some("c"))
}
