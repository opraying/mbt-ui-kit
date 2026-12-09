///|
fn each_sink(ops : Array[@element.TreeOp]) -> @element.MountSink {
  let next : Ref[Int32] = { val: 10, }
  {
    alloc: () => {
      next.val = next.val + 1
      next.val
    },
    emit: op => ops.push(op),
  }
}

///|
fn each_label(cx : @element.Scope, label : String) -> @element.Element {
  @element.Element::text_node(cx).text(() => label)
}

///|
test "reconcile keeps rows, deletes gone ones and moves only what changed" {
  let cx = @element.Scope::new()
  let root = @element.Element::new(cx)
  let region = root.region()
  let a = each_label(cx, "a")
  let b = each_label(cx, "b")
  let c = each_label(cx, "c")
  region.set([a, b, c])
  let ops : Array[@element.TreeOp] = []
  root.mount(each_sink(ops), id=1, Map([]))
  assert_eq(root.part_ids(), [11, 12, 13])
  ops.clear()
  // c moves to the front, b goes, d is new at the end.
  let d = each_label(cx, "d")
  region.reconcile([c, a, d])
  assert_eq(ops, [
    @element.TreeOp::Delete(id=12),
    @element.TreeOp::Create(id=14, kind=@element.Text),
    @element.TreeOp::SetText(id=14, text="d"),
    @element.TreeOp::Insert(parent=1, child=14, before=-1),
    @element.TreeOp::Insert(parent=1, child=13, before=11),
  ])
  assert_eq(root.part_ids(), [13, 11, 14])
  // Same rows, same order: nothing to do.
  ops.clear()
  region.reconcile([c, a, d])
  assert_eq(ops, [])
}

///|
test "reconcile before mount only records the rows" {
  let cx = @element.Scope::new()
  let root = @element.Element::new(cx)
  let region = root.region()
  region.reconcile([each_label(cx, "x")])
  let ops : Array[@element.TreeOp] = []
  root.mount(each_sink(ops), id=1, Map([]))
  assert_eq(root.part_ids(), [11])
}

///|
#derive(Eq, Debug)
struct EachItem {
  id : String
  label : String
}

///|
test "each keeps a row per key and feeds it the new item and index" {
  let g = @reactive.Graph::new()
  let builds : Ref[Int32] = { val: 0, }
  let items : @reactive.Signal[Array[EachItem]] = g.signal([
    { id: "a", label: "A", },
    { id: "b", label: "B", },
  ])
  let (owner, root) = g.root(() => {
    let cx = @element.Scope::new(graph=g)
    let root = @element.Element::new(cx)
    root
    .region()
    .each(cx, () => items.get(), key=it => it.id, row=(item, index) => {
      builds.val += 1
      @element.Element::text_node(cx).text(() => "\{index()}:\{item().label}")
    })
    root
  })
  let ops : Array[@element.TreeOp] = []
  root.mount(each_sink(ops), id=1, Map([]))
  assert_eq(builds.val, 2)
  assert_eq(root.part_ids(), [11, 12])
  ops.clear()
  // b moves first and is renamed; a stays; c is new; a duplicate is skipped.
  ignore(
    items.set([
      { id: "b", label: "B2", },
      { id: "a", label: "A", },
      { id: "c", label: "C", },
      { id: "c", label: "C again", },
    ]),
  )
  assert_eq(builds.val, 3)
  assert_eq(root.part_ids(), [12, 11, 13])
  assert_true(ops.contains(@element.TreeOp::SetText(id=12, text="0:B2")))
  assert_true(ops.contains(@element.TreeOp::SetText(id=11, text="1:A")))
  assert_true(ops.contains(@element.TreeOp::SetText(id=13, text="2:C")))
  assert_false(ops.contains(@element.TreeOp::Delete(id=11)))
  assert_false(ops.contains(@element.TreeOp::Delete(id=12)))
  // A removed key's row is deleted and its bindings stop.
  ops.clear()
  ignore(items.set([{ id: "c", label: "C", }]))
  assert_true(ops.contains(@element.TreeOp::Delete(id=11)))
  assert_true(ops.contains(@element.TreeOp::Delete(id=12)))
  assert_eq(root.part_ids(), [13])
  // Disposing the instance stops the rows.
  owner.dispose()
  ops.clear()
  ignore(items.set([{ id: "c", label: "C3", }]))
  assert_eq(ops, [])
}

///|
test "a region between nodes puts its rows before the node after it" {
  let cx = @element.Scope::new()
  let root = @element.Element::new(cx)
  ignore(root.child(each_label(cx, "first")))
  let region = root.region()
  ignore(root.child(each_label(cx, "last")))
  region.set([each_label(cx, "a")])
  let ops : Array[@element.TreeOp] = []
  root.mount(each_sink(ops), id=1, Map([]))
  // first 11, a 12 (mounted with the region), last 13.
  assert_eq(root.part_ids(), [11, 12, 13])
  ops.clear()
  let b = each_label(cx, "b")
  region.set([each_label(cx, "a2"), b])
  assert_eq(ops, [
    @element.TreeOp::Delete(id=12),
    @element.TreeOp::Create(id=14, kind=@element.Text),
    @element.TreeOp::SetText(id=14, text="a2"),
    @element.TreeOp::Insert(parent=1, child=14, before=13),
    @element.TreeOp::Create(id=15, kind=@element.Text),
    @element.TreeOp::SetText(id=15, text="b"),
    @element.TreeOp::Insert(parent=1, child=15, before=13),
  ])
  ops.clear()
  let c = each_label(cx, "c")
  region.reconcile([b, c])
  assert_eq(ops, [
    @element.TreeOp::Delete(id=14),
    @element.TreeOp::Create(id=16, kind=@element.Text),
    @element.TreeOp::SetText(id=16, text="c"),
    @element.TreeOp::Insert(parent=1, child=16, before=13),
  ])
}
