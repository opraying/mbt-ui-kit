///|
/// Layout feedback on the element side: `on_layout` watches a part and runs
/// its listener with the host's frames, `follow` tracks another node, the
/// pan listener is the nearest node up with a pan listener.

///|
fn layout_sink(ops : Array[@element.TreeOp]) -> @element.MountSink {
  let next : Ref[Int32] = { val: 20, }
  {
    alloc: () => {
      next.val = next.val + 1
      next.val
    },
    emit: op => ops.push(op),
  }
}

///|
test "on_layout watches the part and runs with the host's frames" {
  let cx = @element.Scope::new()
  let seen : Array[Double] = []
  let width = cx.graph.signal(0.0)
  let writes : Ref[Int32] = { val: 0, }
  ignore(
    cx.graph.render_effect(() => {
      ignore(width.get())
      writes.val += 1
    }),
  )
  let watched = @element.Element::new(cx).on_layout(f => {
    seen.push(f.width)
    ignore(width.set(f.width))
  })
  let inner = @element.Element::new(cx)
  let root = @element.Element::new(cx).child(watched.child(inner))
  let ops : Array[@element.TreeOp] = []
  root.mount(layout_sink(ops), id=1, Map([]))
  assert_true(
    ops.contains(@element.TreeOp::WatchLayout(id=watched.id, on=true)),
  )
  let frame = @element.LayoutFrame::new(x=4.0, y=0.0, width=120.0, height=8.0)
  assert_true(root.deliver_layout_at(cx.graph, watched.id, frame))
  assert_eq(seen, [120.0])
  // The effect that reads the signal the listener wrote ran again.
  assert_eq(writes.val, 2)
  // A node without a listener takes nothing.
  assert_false(root.deliver_layout_at(cx.graph, inner.id, frame))
}

///|
test "follow sends the target at mount and when it changes" {
  let cx = @element.Scope::new()
  let target = cx.graph.signal(7)
  let indicator = @element.Element::new(cx).follow(() => target.get())
  let root = @element.Element::new(cx).child(indicator)
  let ops : Array[@element.TreeOp] = []
  root.mount(layout_sink(ops), id=1, Map([]))
  assert_true(
    ops.contains(
      @element.TreeOp::Follow(
        id=indicator.id,
        target=7,
        vertical=false,
        transition=true,
      ),
    ),
  )
  ops.clear()
  ignore(target.set(9))
  assert_eq(ops, [
    @element.TreeOp::Follow(
      id=indicator.id,
      target=9,
      vertical=false,
      transition=true,
    ),
  ])
  ops.clear()
  ignore(target.set(0))
  assert_eq(ops, [
    @element.TreeOp::Follow(
      id=indicator.id,
      target=0,
      vertical=false,
      transition=true,
    ),
  ])
}

///|
test "the pan listener is the nearest node up that listens" {
  let cx = @element.Scope::new()
  let leaf = @element.Element::new(cx)
  let track = @element.Element::new(cx)
    .on_pan_sample(_ => ())
    .child(@element.Element::new(cx).child(leaf))
  let root = @element.Element::new(cx).child(track)
  root.mount(layout_sink([]), id=1, Map([]))
  assert_eq(root.pan_listener_at(leaf.id), Some(track.id))
  assert_eq(root.pan_listener_at(track.id), Some(track.id))
  assert_eq(root.pan_listener_at(1), None)
}

///|
test "overlay room is the space on the chosen side inside the margin" {
  // Anchor 100..140 tall at y 100 in a 400x300 window, offset 4, margin 8.
  let below = @element.overlay_room(
    50.0,
    100.0,
    80.0,
    40.0,
    400.0,
    300.0,
    side="bottom",
    offset=4.0,
    margin=8.0,
  )
  assert_eq(below, (384.0, 300.0 - 8.0 - 140.0 - 4.0))
  let above = @element.overlay_room(
    50.0,
    100.0,
    80.0,
    40.0,
    400.0,
    300.0,
    side="top",
    offset=4.0,
    margin=8.0,
  )
  assert_eq(above, (384.0, 100.0 - 4.0 - 8.0))
  let right = @element.overlay_room(
    50.0,
    100.0,
    80.0,
    40.0,
    400.0,
    300.0,
    side="right",
    offset=4.0,
    margin=8.0,
  )
  assert_eq(right, (400.0 - 8.0 - 130.0 - 4.0, 284.0))
}
