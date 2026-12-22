///|
test "keyboard row: falls back to the first listed row and wraps" {
  let ids = ["a", "b", "c"]
  assert_eq(active_row(ids, "b"), "b")
  assert_eq(active_row(ids, "gone"), "a")
  assert_eq(active_row([], "a"), "")
  assert_eq(move_row(ids, "a", 1), "b")
  assert_eq(move_row(ids, "c", 1), "a")
  assert_eq(move_row(ids, "a", -1), "c")
  assert_eq(move_row([], "a", 1), "")
}

///|
test "list keys stop at the ends" {
  assert_eq(step_list("ArrowDown", None, 3), Some(0))
  assert_eq(step_list("ArrowDown", Some(0), 3), Some(1))
  assert_eq(step_list("ArrowDown", Some(2), 3), None)
  assert_eq(step_list("ArrowUp", Some(0), 3), None)
  assert_eq(step_list("End", Some(0), 3), Some(2))
  assert_eq(step_list("a", Some(0), 3), None)
  assert_eq(step_list("ArrowDown", None, 0), None)
}

///|
test "table cells sort alphabetically, numbers by value" {
  assert_true(compare_cells("Core", "Pro") < 0)
  assert_true(compare_cells("DataTable", "TreeView") < 0)
  assert_true(compare_cells("9", "10") < 0)
  assert_true(compare_cells("apple", "Banana") < 0)
  assert_eq(compare_cells("x", "x"), 0)
}

///|
test "a popup list of up to eight rows is as tall as its rows, a longer one scrolls" {
  let rows = fn(n : Int32) -> Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] {
    Array::makei(n, fn(_) { @Ui.ViewNode::empty() })
  }
  assert_eq(menu_rows(rows(8)).length(), 8)
  assert_eq(menu_rows(rows(9)).length(), 1)
}
