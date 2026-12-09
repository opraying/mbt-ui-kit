///|
/// Host ops a mounted dynamic region sends: rows are created, inserted,
/// deleted on `set`, and removed with their element.
fn region_sink(ops : Array[@element.TreeOp]) -> @element.MountSink {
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
fn region_row(cx : @element.Scope, label : String) -> @element.Element {
  @element.Element::text_node(cx).text(() => label)
}

///|
test "region rows created before mount are inserted at mount" {
  let cx = @element.Scope::new()
  let root = @element.Element::new(cx)
  let region = root.region()
  region.set([region_row(cx, "a"), region_row(cx, "b")])
  let ops : Array[@element.TreeOp] = []
  root.mount(region_sink(ops), id=1, Map([]))
  assert_eq(ops, [
    @element.TreeOp::Create(id=11, kind=@element.Text),
    @element.TreeOp::SetText(id=11, text="a"),
    @element.TreeOp::Insert(parent=1, child=11, before=-1),
    @element.TreeOp::Create(id=12, kind=@element.Text),
    @element.TreeOp::SetText(id=12, text="b"),
    @element.TreeOp::Insert(parent=1, child=12, before=-1),
  ])
  assert_eq(root.parts().length(), 2)
}

///|
test "region set on a mounted tree deletes old rows then inserts new ones" {
  let cx = @element.Scope::new()
  let root = @element.Element::new(cx)
  let region = root.region()
  region.set([region_row(cx, "a")])
  let ops : Array[@element.TreeOp] = []
  root.mount(region_sink(ops), id=1, Map([]))
  ops.clear()
  region.set([region_row(cx, "x"), region_row(cx, "y")])
  assert_eq(ops, [
    @element.TreeOp::Delete(id=11),
    @element.TreeOp::Create(id=12, kind=@element.Text),
    @element.TreeOp::SetText(id=12, text="x"),
    @element.TreeOp::Insert(parent=1, child=12, before=-1),
    @element.TreeOp::Create(id=13, kind=@element.Text),
    @element.TreeOp::SetText(id=13, text="y"),
    @element.TreeOp::Insert(parent=1, child=13, before=-1),
  ])
  assert_eq(root.part_ids(), [12, 13])
}

///|
test "unmounting an element deletes its region rows and stops region ops" {
  let cx = @element.Scope::new()
  let root = @element.Element::new(cx)
  let region = root.region()
  region.set([region_row(cx, "a")])
  let ops : Array[@element.TreeOp] = []
  root.mount(region_sink(ops), id=1, Map([]))
  ops.clear()
  root.unmount()
  assert_eq(ops, [@element.TreeOp::Delete(id=11)])
  ops.clear()
  region.set([region_row(cx, "b")])
  assert_eq(ops, [])
}
