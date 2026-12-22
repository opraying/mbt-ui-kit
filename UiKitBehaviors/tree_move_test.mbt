///|
fn drop_rows() -> Array[@state.TreeViewRow] {
  let row = fn(id, depth, open) {
    @state.TreeViewRow::new(
      id,
      id,
      depth~,
      has_children=open is Some(_),
      expanded=open == Some(true),
    )
  }
  [
    row("a", 0, Some(true)),
    row("a1", 1, None),
    row("a2", 1, Some(false)),
    row("b", 0, None),
    row("c", 0, Some(true)),
    row("c1", 1, None),
  ]
}

///|
test "tree_drop_at: before, inside and after a row, never into itself" {
  let rows = drop_rows()
  let at = fn(y : Double) { @state.tree_drop_at(rows, ["b"], y) }
  assert_eq(at(-3.0), Some(("a", Before)))
  assert_eq(at(0.5), Some(("a", Inside)))
  // Under an open folder: before the first thing in it.
  assert_eq(at(0.9), Some(("a1", Before)))
  assert_eq(at(1.4), Some(("a1", Before)))
  assert_eq(at(1.6), Some(("a1", After)))
  assert_eq(at(2.9), Some(("a2", After)))
  assert_eq(at(3.2), None)
  assert_eq(at(5.9), Some(("c1", After)))
  // Below everything: the end of the top level.
  assert_eq(at(9.0), Some(("c", After)))
  let into = fn(y : Double) { @state.tree_drop_at(rows, ["a"], y) }
  assert_eq(into(1.4), None)
  assert_eq(into(2.5), None)
  assert_eq(into(3.4), Some(("b", Before)))
}

///|
test "move_tree_items: several, a folder with what is in it, no way into itself" {
  let leaf = fn(id : String) { @state.TreeItem::new(id, id, ()) }
  let items = [
    @state.TreeItem::new("a", "a", (), children=[leaf("a1"), leaf("a2")]),
    leaf("b"),
    @state.TreeItem::new("c", "c", (), children=[leaf("c1")]),
  ]
  fn show(list : Array[@state.TreeItem[Unit]]) -> String {
    list
    .map(fn(i) {
      if i.children.is_empty() {
        i.id
      } else {
        i.id + "(" + show(i.children) + ")"
      }
    })
    .join(" ")
  }

  let after = fn(ids, target, drop) {
    show(@state.move_tree_items(items, ids, target, drop))
  }
  assert_eq(after(["b"], "a1", After), "a(a1 b a2) c(c1)")
  assert_eq(after(["b", "a1"], "c", Inside), "a(a2) c(c1 a1 b)")
  assert_eq(after(["a", "a2"], "c", After), "b c(c1) a(a1 a2)")
  assert_eq(after(["a"], "a2", Before), show(items))
  assert_eq(after(["b"], "none", Before), show(items))
}

///|
test "list_drop_at, move_rows: rows of a list" {
  let ids = ["a", "b", "c", "d"]
  assert_eq(@state.list_drop_at(ids, ["a"], 1.2), Some(("b", Before)))
  assert_eq(@state.list_drop_at(ids, ["a"], 9.0), Some(("d", After)))
  assert_eq(@state.list_drop_at(ids, ["a"], -1.0), None)
  let after = fn(moving, to, drop) {
    @state.move_rows(ids, fn(s) { s }, moving, to, drop).join("")
  }
  assert_eq(after(["d", "a"], "b", After), "badc")
  assert_eq(after(["c"], "a", Before), "cabd")
  assert_eq(after(["a"], "a", After), "abcd")
}

///|
test "step_drop: past the next row of the same folder" {
  let rows = drop_rows()
  assert_eq(@state.step_drop(rows, ["b"], up=true), Some(("a", Before)))
  assert_eq(@state.step_drop(rows, ["a"], up=false), Some(("b", After)))
  assert_eq(@state.step_drop(rows, ["a1"], up=true), None)
  assert_eq(@state.step_drop(rows, ["a1"], up=false), Some(("a2", After)))
  assert_eq(@state.step_drop(rows, ["a2"], up=false), None)
  assert_eq(@state.step_drop(rows, ["b", "c"], up=true), Some(("a", Before)))
}
