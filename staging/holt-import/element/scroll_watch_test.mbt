///|
/// Scroll watching and scroll part options on the element side:
/// `on_scroll` / `watch_scroll` ask the host for a scroll view's state and
/// run with it, `scroll_options` and `scroll_to` become tree ops.

///|
fn sw_mount(el : @element.Element, ops : Array[@element.TreeOp]) -> Unit {
  let next_id = Ref(100)
  el.mount(
    {
      alloc: () => {
        next_id.val = next_id.val + 1
        next_id.val
      },
      emit: op => ops.push(op),
    },
    id=2,
    Map([]),
  )
}

///|
test "a scroll part's on_scroll watches itself and its options go out at mount" {
  let cx = @element.Scope::new(graph=@reactive.Graph::new())
  let heard : Array[@element.ScrollState] = []
  let scroll = @element.Element::scroll(cx)
    .scroll_options(horizontal=true, indicator=false, snap_interval=40.0)
    .on_scroll(s => heard.push(s))
  let root = @element.Element::new(cx).child(scroll)
  let ops = []
  sw_mount(root, ops)
  let id = scroll.id
  assert_true(ops.contains(WatchScroll(id~, target=id)))
  assert_true(
    ops.contains(
      SetScrollConfig(id~, config={
        ..@element.ScrollConfig::default(),
        horizontal: true,
        indicator: false,
        snap_interval: 40.0,
      }),
    ),
  )
  let s = @element.ScrollState::new(
    offset_x=30.0,
    content_width=500.0,
    viewport_width=100.0,
    viewport_height=50.0,
  )
  assert_true(root.deliver_scroll_at(cx.graph, id, s))
  assert_eq(heard, [s])
  assert_eq(s.range_along(true), 400.0)
  assert_eq(s.offset_along(true), 30.0)
  assert_eq(s.range_along(false), 0.0)
  // Nobody else listens.
  assert_false(root.deliver_scroll_at(cx.graph, 2, s))
  // A programmatic scroll of the part, one axis.
  ops.clear()
  scroll.scroll_to(x=120.0, animated=true)
  assert_eq(ops, [ScrollTo(id~, x=Some(120.0), y=None, animated=true)])
}

///|
test "watch_scroll follows its target and stops at none" {
  let g = @reactive.Graph::new()
  let cx = @element.Scope::new(graph=g)
  let target = g.signal(0)
  let el = @element.Element::new(cx).watch_scroll(() => target.get(), _ => ())
  let ops = []
  sw_mount(el, ops)
  // No target yet: nothing asked.
  assert_false(ops.iter().any(op => op is WatchScroll(..)))
  ignore(target.set(9))
  assert_true(ops.contains(WatchScroll(id=2, target=9)))
  ops.clear()
  ignore(target.set(12))
  assert_eq(ops, [WatchScroll(id=2, target=12)])
  ops.clear()
  ignore(target.set(0))
  assert_eq(ops, [WatchScroll(id=2, target=-1)])
  // Scrolling a view the app passed goes through the node's sink.
  ops.clear()
  el.scroll_node_to(12, y=40.0)
  assert_eq(ops, [ScrollTo(id=12, x=None, y=Some(40.0), animated=false)])
}

///|
test "layout_follows sends the part's base layout again on a change" {
  let g = @reactive.Graph::new()
  let cx = @element.Scope::new(graph=g)
  let len = g.signal(20.0)
  let el = @element.Element::new(cx)
    .layout(@core.PROP_SHRINK, 0.0)
    .layout_follows(@core.PROP_HEIGHT, () => {
      let v = len.get()
      if v > 0.0 {
        Some(v)
      } else {
        None
      }
    })
  let ops = []
  sw_mount(el, ops)
  assert_true(
    ops.contains(
      SetBaseLayout(id=2, props=[
        (@core.PROP_SHRINK, 0.0),
        (@core.PROP_HEIGHT, 20.0),
      ]),
    ),
  )
  ops.clear()
  ignore(len.set(35.0))
  assert_eq(ops, [
    SetBaseLayout(id=2, props=[
      (@core.PROP_SHRINK, 0.0),
      (@core.PROP_HEIGHT, 35.0),
    ]),
  ])
  assert_eq(el.layout_value(@core.PROP_HEIGHT), Some(35.0))
  // `None` drops it.
  ops.clear()
  ignore(len.set(0.0))
  assert_eq(ops, [SetBaseLayout(id=2, props=[(@core.PROP_SHRINK, 0.0)])])
  assert_eq(el.layout_value(@core.PROP_HEIGHT), None)
}

///|
test "deliver_scrolls runs the watching component's listener" {
  let surface = @element.ComponentSurface::empty()
  match @element.Scrollbar::register(surface.registry) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.create(3, "Scrollbar") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.set_prop(3, "scroll", Some(@element.Number(9.0))), Ok(true))
  assert_true(surface.take_ops().contains(WatchScroll(id=3, target=9)))
  let s = @element.ScrollState::new(
    offset_y=50.0,
    content_height=400.0,
    viewport_width=20.0,
    viewport_height=100.0,
  )
  assert_eq(surface.deliver_scrolls([(3, s)]), [])
  match surface.nodes.get(3) {
    Some(inst) =>
      // The bar reads the offset for screen readers.
      assert_eq(inst.element.value, Some(@element.Number(50.0)))
    None => fail("no scrollbar")
  }
  // Not a watched node of any component: ignored.
  assert_eq(surface.deliver_scrolls([(77, s)]), [])
}
