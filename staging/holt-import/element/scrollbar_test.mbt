///|
/// Scrollbar: thumb length and place from the watched scroll view's state,
/// drag and track press scroll the view, visibility by mode and idle.

///|
/// `(surface, clock)`: a Scrollbar at node 3 watching scroll view 9, its
/// rail laid out `rail` long.
fn sb_setup(
  rail~ : Double = 100.0,
  axis~ : String = "vertical",
  mode~ : String = "scrolling",
) -> (@element.ComponentSurface, Ref[Double]) raise {
  let surface = @element.ComponentSurface::empty()
  let clock = Ref(0.0)
  surface.set_clock(() => clock.val)
  match @element.Scrollbar::register(surface.registry) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.create(3, "Scrollbar") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  ignore(surface.set_prop(3, "axis", Some(@element.String(axis))))
  ignore(surface.set_prop(3, "mode", Some(@element.String(mode))))
  ignore(surface.set_prop(3, "min_thumb_length", Some(@element.Number(10.0))))
  ignore(surface.set_prop(3, "scroll", Some(@element.Number(9.0))))
  let horizontal = axis == "horizontal"
  let rail_id = sb_parts(surface).0.id
  ignore(
    surface.deliver_layouts([
      (
        rail_id,
        @element.LayoutFrame::new(
          x=if horizontal { 4.0 } else { 0.0 },
          y=if horizontal { 0.0 } else { 4.0 },
          width=if horizontal { rail } else { 8.0 },
          height=if horizontal { 8.0 } else { rail },
        ),
      ),
    ]),
  )
  ignore(surface.take_ops())
  (surface, clock)
}

///|
/// `(rail, holder, thumb)` of the Scrollbar at node 3.
fn sb_parts(
  surface : @element.ComponentSurface,
) -> (@element.Element, @element.Element, @element.Element) raise {
  match surface.nodes.get(3) {
    Some(inst) => {
      let rail = inst.element.parts()[0]
      let holder = rail.parts()[0]
      (rail, holder, holder.parts()[0])
    }
    None => fail("no scrollbar")
  }
}

///|
fn sb_root(surface : @element.ComponentSurface) -> @element.Element raise {
  match surface.nodes.get(3) {
    Some(inst) => inst.element
    None => fail("no scrollbar")
  }
}

///|
fn sb_state(offset : Double, content~ : Double = 400.0) -> @element.ScrollState {
  @element.ScrollState::new(
    offset_y=offset,
    content_height=content,
    viewport_width=200.0,
    viewport_height=100.0,
  )
}

///|
test "scrollbar register name and parts" {
  let (surface, _) = sb_setup()
  let root = sb_root(surface)
  assert_eq(surface.spec_of(3).unwrap().js_name, "Scrollbar")
  assert_eq(root.role, @core.AX_ROLE_SCROLLBAR)
  let (_, _, thumb) = sb_parts(surface)
  assert_eq(thumb.role, @core.AX_ROLE_BUTTON)
  // Nothing reported yet: hidden.
  assert_false(root.data.contains("visible"))
}

///|
test "scrollbar thumb follows the watched view's viewport, content and offset" {
  let (surface, _) = sb_setup()
  let (_, holder, _) = sb_parts(surface)
  ignore(surface.deliver_scrolls([(3, sb_state(0.0))]))
  // Rail 100, viewport 100 of content 400: a 25-point thumb at the start.
  assert_eq(holder.layout_value(@core.PROP_HEIGHT), Some(25.0))
  assert_eq(holder.translation(), (0.0, 0.0))
  // Halfway through the 300-point range: halfway along the 75-point travel.
  ignore(surface.deliver_scrolls([(3, sb_state(150.0))]))
  assert_eq(holder.translation(), (0.0, 37.5))
  assert_eq(sb_root(surface).value, Some(@element.Number(150.0)))
  // An overscroll leaves it at the end.
  ignore(surface.deliver_scrolls([(3, sb_state(340.0))]))
  assert_eq(holder.translation(), (0.0, 75.0))
  // The content grows: the thumb shortens.
  ignore(surface.deliver_scrolls([(3, sb_state(0.0, content=1000.0))]))
  assert_eq(holder.layout_value(@core.PROP_HEIGHT), Some(10.0))
}

///|
test "scrollbar shows while the view scrolls and hides after idle" {
  let (surface, clock) = sb_setup()
  let root = sb_root(surface)
  // The first report is no scroll.
  ignore(surface.deliver_scrolls([(3, sb_state(0.0))]))
  assert_false(root.data.contains("visible"))
  ignore(surface.deliver_scrolls([(3, sb_state(20.0))]))
  assert_true(root.data.contains("visible"))
  clock.val = 1000.0
  ignore(surface.tick_timers(clock.val))
  assert_true(root.data.contains("visible"))
  // Scrolled again at 1500: stays until 3500.
  clock.val = 1500.0
  ignore(surface.deliver_scrolls([(3, sb_state(40.0))]))
  clock.val = 2000.0
  ignore(surface.tick_timers(clock.val))
  assert_true(root.data.contains("visible"))
  clock.val = 3500.0
  ignore(surface.tick_timers(clock.val))
  assert_false(root.data.contains("visible"))
}

///|
test "scrollbar never shows while the content fits, always mode otherwise" {
  let (surface, _) = sb_setup(mode="always")
  let root = sb_root(surface)
  ignore(surface.deliver_scrolls([(3, sb_state(0.0, content=100.0))]))
  assert_false(root.data.contains("visible"))
  ignore(surface.deliver_scrolls([(3, sb_state(0.0))]))
  assert_true(root.data.contains("visible"))
}

///|
test "scrollbar thumb drag scrolls the target in proportion" {
  let (surface, _) = sb_setup()
  let (_, holder, thumb) = sb_parts(surface)
  // Scrolled after the first report: shown, so it takes the press.
  ignore(surface.deliver_scrolls([(3, sb_state(0.0))]))
  ignore(surface.deliver_scrolls([(3, sb_state(150.0))]))
  ignore(surface.take_ops())
  ignore(
    surface.pan_sample(thumb.id, @element.PanSample::delta("down", 0.0, 0.0)),
  )
  // 15 points of the 75-point travel: 60 of the 300-point range.
  ignore(
    surface.pan_sample(
      thumb.id,
      @element.PanSample::make("move", 0.0, 15.0, 0.0, 15.0, 0.0, 0.0, 0.0, 0.0),
    ),
  )
  let ops = surface.take_ops()
  assert_true(
    ops.contains(ScrollTo(id=9, x=None, y=Some(210.0), animated=false)),
  )
  // The thumb moves with the command, not a frame later.
  assert_eq(holder.translation(), (0.0, 52.5))
  assert_true(sb_root(surface).data.contains("dragging"))
  // The platform's report of an older command does not pull it back.
  ignore(surface.deliver_scrolls([(3, sb_state(180.0))]))
  assert_eq(holder.translation(), (0.0, 52.5))
  ignore(
    surface.pan_sample(thumb.id, @element.PanSample::delta("up", 0.0, 0.0)),
  )
  assert_false(sb_root(surface).data.contains("dragging"))
}

///|
test "scrollbar track press centers the thumb on the pointer" {
  let (surface, _) = sb_setup()
  let root = sb_root(surface)
  ignore(surface.deliver_scrolls([(3, sb_state(0.0))]))
  ignore(surface.deliver_scrolls([(3, sb_state(1.0))]))
  ignore(surface.take_ops())
  // Rail starts 4 into the track; 4 + 50 is the rail's middle: the thumb's
  // middle there puts its start at 37.5 of 75: half the range.
  ignore(
    surface.pan_sample(
      root.id,
      @element.PanSample::make(
        "down",
        0.0,
        0.0,
        0.0,
        0.0,
        0.0,
        0.0,
        8.0,
        108.0,
        local_y=54.0,
      ),
    ),
  )
  assert_true(
    surface
    .take_ops()
    .contains(ScrollTo(id=9, x=None, y=Some(150.0), animated=false)),
  )
  ignore(surface.pan_sample(root.id, @element.PanSample::delta("up", 0.0, 0.0)))
}

///|
test "scrollbar horizontal axis reads x and scrolls x" {
  let (surface, _) = sb_setup(axis="horizontal")
  let (_, holder, thumb) = sb_parts(surface)
  let s = @element.ScrollState::new(
    offset_x=100.0,
    content_width=400.0,
    viewport_width=100.0,
    viewport_height=50.0,
  )
  // Scrolled after the first report: shown, so it takes the press.
  ignore(surface.deliver_scrolls([(3, { ..s, offset_x: 0.0, })]))
  ignore(surface.deliver_scrolls([(3, s)]))
  assert_eq(holder.layout_value(@core.PROP_WIDTH), Some(25.0))
  assert_eq(holder.translation(), (25.0, 0.0))
  ignore(surface.take_ops())
  ignore(
    surface.pan_sample(thumb.id, @element.PanSample::delta("down", 0.0, 0.0)),
  )
  ignore(
    surface.pan_sample(
      thumb.id,
      @element.PanSample::make("move", 7.5, 30.0, 7.5, 30.0, 0.0, 0.0, 0.0, 0.0),
    ),
  )
  assert_true(
    surface
    .take_ops()
    .contains(ScrollTo(id=9, x=Some(130.0), y=None, animated=false)),
  )
}

///|
test "a hidden scrollbar lets the pointer through and takes no press or hover" {
  let (surface, _) = sb_setup()
  let root = sb_root(surface)
  let (_, _, thumb) = sb_parts(surface)
  ignore(surface.deliver_scrolls([(3, sb_state(0.0))]))
  assert_eq(root.pointer_events, @core.POINTER_EVENTS_NONE)
  // Leaving a bar the pointer never came onto does not show it.
  ignore(surface.hover(root.id, false))
  assert_false(root.data.contains("visible"))
  // A press on the hidden thumb does not start a drag.
  ignore(
    surface.pan_sample(thumb.id, @element.PanSample::delta("down", 0.0, 0.0)),
  )
  assert_false(root.data.contains("dragging"))
  // Scrolled: it shows and takes the pointer.
  ignore(surface.deliver_scrolls([(3, sb_state(20.0))]))
  assert_eq(root.pointer_events, @core.POINTER_EVENTS_AUTO)
  assert_true(
    surface.take_ops().iter().any(op => op is SetPointerEvents(mode=0, ..)),
  )
}

///|
test "a hover scrollbar takes the pointer while hidden on a desktop" {
  let (surface, _) = sb_setup(mode="hover")
  let root = sb_root(surface)
  ignore(surface.deliver_scrolls([(3, sb_state(0.0))]))
  assert_eq(root.pointer_events, @core.POINTER_EVENTS_AUTO)
  ignore(surface.hover(root.id, true))
  assert_true(root.data.contains("visible"))
}
