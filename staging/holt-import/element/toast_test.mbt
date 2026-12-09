///|
fn toast_swipe_surface() -> @element.ComponentSurface raise {
  match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
}

///|
fn toast_swipe_make(s : @element.ComponentSurface, id : Int32) -> Unit raise {
  match s.create(id, "Toast") {
    Ok(_) => ()
    Err(e) => fail(e)
  }
}

///|
fn toast_swipe_set(
  s : @element.ComponentSurface,
  id : Int32,
  name : String,
  v : @element.PropValue?,
) -> Unit raise {
  match s.set_prop(id, name, v) {
    Ok(_) => ()
    Err(e) => fail(e)
  }
}

///|
/// One swipe gesture: down → move `(dx, dy)` → up. Events come from `"up"`.
fn toast_pan_swipe(
  s : @element.ComponentSurface,
  id : Int32,
  dx : Double,
  dy : Double,
) -> Array[@element.EmittedEvent] {
  ignore(s.pan(id, "down", 0.0, 0.0))
  ignore(s.pan(id, "move", dx, dy))
  s.pan(id, "up", 0.0, 0.0)
}

///|
fn toast_dismissed(reason : String) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json("dismiss_request", Json::string(reason))
}

///|
test "toast swipe default direction past threshold dismisses; short does not" {
  let s = toast_swipe_surface()
  toast_swipe_make(s, 1)
  assert_eq(toast_pan_swipe(s, 1, 50.0, 0.0), [toast_dismissed("swipe")])
  assert_eq(toast_pan_swipe(s, 1, 10.0, 0.0), [])
}

///|
test "toast swipe direction left: negative dx dismisses; positive does not" {
  let s = toast_swipe_surface()
  toast_swipe_make(s, 2)
  toast_swipe_set(s, 2, "swipe_direction", Some(@element.String("left")))
  assert_eq(toast_pan_swipe(s, 2, -50.0, 0.0), [toast_dismissed("swipe")])
  assert_eq(toast_pan_swipe(s, 2, 50.0, 0.0), [])
}

///|
test "toast swipe direction empty disables swipe" {
  let s = toast_swipe_surface()
  toast_swipe_make(s, 3)
  toast_swipe_set(s, 3, "swipe_direction", Some(@element.String("")))
  assert_eq(toast_pan_swipe(s, 3, 100.0, 0.0), [])
}

///|
test "toast swipe disabled: long pan does not dismiss; press still dismisses when enabled" {
  let s = toast_swipe_surface()
  toast_swipe_make(s, 4)
  toast_swipe_set(s, 4, "disabled", Some(@element.Bool(true)))
  assert_eq(toast_pan_swipe(s, 4, 100.0, 0.0), [])
  // Press-to-dismiss still works once enabled again.
  toast_swipe_set(s, 4, "disabled", Some(@element.Bool(false)))
  assert_eq(s.press(4), [toast_dismissed("press")])
}

///|
test "toast swipe ToastStack create still succeeds" {
  let s = toast_swipe_surface()
  match s.create(5, "ToastStack") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(s.contains(5), true)
}

///|
test "toast: timeout dismisses, holding while hovered or paused" {
  let s = toast_swipe_surface()
  let now : Ref[Double] = { val: 0.0, }
  s.set_clock(() => now.val)
  toast_swipe_make(s, 60)
  // No timeout: it stays.
  assert_eq(s.timer_wait_ms(0.0), None)
  toast_swipe_set(s, 60, "timeout", Some(Number(1000.0)))
  assert_eq(s.timer_wait_ms(0.0), Some(1000.0))
  // Hovered at 400 ms: holds with 600 ms left.
  now.val = 400.0
  ignore(s.hover(60, true))
  assert_eq(s.timer_wait_ms(400.0), None)
  now.val = 5000.0
  assert_false(s.tick_timers(5000.0))
  ignore(s.hover(60, false))
  assert_eq(s.timer_wait_ms(5000.0), Some(600.0))
  // Paused by the stack: holds again.
  now.val = 5100.0
  toast_swipe_set(s, 60, "paused", Some(Bool(true)))
  assert_eq(s.timer_wait_ms(5100.0), None)
  toast_swipe_set(s, 60, "paused", Some(Bool(false)))
  assert_eq(s.timer_wait_ms(5100.0), Some(500.0))
  now.val = 5600.0
  assert_true(s.tick_timers(5600.0))
  assert_eq(s.take_routed_events(), [(60, toast_dismissed("timeout"))])
  assert_eq(s.timer_wait_ms(5600.0), None)
}

///|
test "toast: destroying it cancels its timeout" {
  let s = toast_swipe_surface()
  toast_swipe_make(s, 61)
  toast_swipe_set(s, 61, "timeout", Some(Number(100.0)))
  assert_true(s.destroy(61))
  assert_false(s.tick_timers(1000.0))
  assert_eq(s.take_routed_events(), [])
}

///|
test "toast: data-starting in its first display frame only, data-ending while ending" {
  let s = toast_swipe_surface()
  toast_swipe_make(s, 70)
  assert_eq(last_data(s.take_ops(), 70), Some(["starting"]))
  // The next display frame: it entered.
  assert_true(s.step_frame())
  assert_eq(last_data(s.take_ops(), 70), Some([]))
  toast_swipe_set(s, 70, "transition_status", Some(String("\"ending\"")))
  assert_eq(last_data(s.take_ops(), 70), Some(["ending"]))
  // Under reduced motion it never shows the starting look.
  ignore(s.set_reduce_motion(true))
  toast_swipe_make(s, 71)
  assert_eq(last_data(s.take_ops(), 71), None)
}

///|
test "toast: the swipe follows past the slop, along more than across; not while ending" {
  let s = toast_swipe_surface()
  toast_swipe_make(s, 72)
  ignore(s.take_ops())
  ignore(s.pan(72, "down", 0.0, 0.0))
  // Short of the slop: a press stays a press.
  ignore(s.pan(72, "move", 6.0, 0.0))
  assert_eq(last_data(s.take_ops(), 72), None)
  // More across than along: no swipe.
  ignore(s.pan(72, "move", 6.0, 30.0))
  assert_eq(last_data(s.take_ops(), 72), None)
  assert_eq(s.pan(72, "up", 0.0, 0.0), [])
  ignore(s.pan(72, "down", 0.0, 0.0))
  ignore(s.pan(72, "move", 12.0, 2.0))
  let shown = last_data(s.take_ops(), 72).unwrap()
  assert_true(shown.contains("swiping") && shown.contains("starting"))
  assert_eq(s.pan(72, "up", 0.0, 0.0), [])
  assert_eq(last_data(s.take_ops(), 72), Some(["starting"]))
  // A flick dismisses short of the threshold.
  ignore(s.pan(72, "down", 0.0, 0.0))
  ignore(s.pan(72, "move", 20.0, 0.0))
  assert_eq(
    s.pan_sample(
      72,
      @element.PanSample::make(
        "up", 0.0, 0.0, 20.0, 0.0, 900.0, 0.0, 200.0, 60.0,
      ),
    ),
    [toast_dismissed("swipe")],
  )
  // Ending: no swipe.
  toast_swipe_set(s, 72, "transition_status", Some(String("\"ending\"")))
  assert_eq(toast_pan_swipe(s, 72, 100.0, 0.0), [])
}

///|
test "toast: the timeout holds while the focus is in it" {
  let s = toast_swipe_surface()
  let now : Ref[Double] = { val: 0.0, }
  s.set_clock(() => now.val)
  toast_swipe_make(s, 73)
  toast_swipe_set(s, 73, "timeout", Some(Number(1000.0)))
  now.val = 300.0
  ignore(s.focus_within(73, true))
  assert_eq(s.timer_wait_ms(300.0), None)
  ignore(s.focus_within(73, false))
  assert_eq(s.timer_wait_ms(300.0), Some(700.0))
}

///|
test "toast stack geometry: the newest at the edge, any heights" {
  let heights = [40.0, 60.0, 80.0]
  assert_eq(@element.ToastStack::heights(heights, 12.0, 12.0), (104.0, 204.0))
  assert_eq(
    @element.ToastStack::distance(heights, 0, 12.0, 12.0),
    (24.0, 164.0),
  )
  assert_eq(@element.ToastStack::distance(heights, 1, 12.0, 12.0), (12.0, 92.0))
  assert_eq(@element.ToastStack::distance(heights, 2, 12.0, 12.0), (0.0, 0.0))
  assert_eq(@element.ToastStack::heights([], 12.0, 12.0), (0.0, 0.0))
  assert_eq(@element.ToastStack::swipe_direction("bottom", "center"), "down")
  assert_eq(@element.ToastStack::swipe_direction("top", "center"), "up")
  assert_eq(@element.ToastStack::swipe_direction("top", "end"), "right")
  assert_eq(@element.ToastStack::swipe_direction("bottom", "start"), "left")
}

///|
/// The stack's panel part (the toasts' parent).
fn toast_stack_panel(
  s : @element.ComponentSurface,
  id : Int32,
) -> @element.Element raise {
  match s.nodes.get(id) {
    Some(inst) => inst.element.parts()[0].parts()[0]
    None => fail("no stack")
  }
}

///|
fn toast_stack_settle(s : @element.ComponentSurface) -> Unit {
  for _ in 0..<600 {
    if !s.tick_motion(1.0 / 60.0) {
      break
    }
  }
}

///|
test "toast stack: each toast in an item over the others, expanded on hover" {
  let s = toast_swipe_surface()
  match s.create(5, "ToastStack") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  ignore(s.take_ops())
  for kid in [101, 102, 103] {
    let (target, _) = s.insert_child(5, kid, 0)
    assert_eq(target, None)
  }
  let panel = toast_stack_panel(s, 5)
  let items = panel.parts()
  assert_eq(items.length(), 3)
  let ops = s.take_ops()
  for i, item in items {
    assert_true(ops.contains(Insert(parent=item.id, child=101 + i, before=-1)))
    assert_eq(
      item.layout_value(@core.PROP_POS_TYPE),
      Some(@spec.ENUMS_POS_TYPE_ABSOLUTE.to_double()),
    )
    // Anchored to the bottom by default.
    assert_eq(item.layout_value(@core.PROP_INSET_B), Some(0.0))
    assert_eq(item.layout_value(@core.PROP_INSET_T), None)
  }
  // Measured: 40, 60 and 80 tall.
  ignore(
    s.deliver_layouts(
      [40.0, 60.0, 80.0].mapi((i, h) => {
        (
          items[i].id,
          @element.LayoutFrame::new(x=0.0, y=0.0, width=300.0, height=h),
        )
      }),
    ),
  )
  toast_stack_settle(s)
  // Collapsed: 14 apart upward, the stack as tall as the layers.
  assert_eq(items[0].translation(), (0.0, -28.0))
  assert_eq(items[1].translation(), (0.0, -14.0))
  assert_eq(items[2].translation(), (0.0, 0.0))
  assert_eq(panel.layout_value(@core.PROP_HEIGHT), Some(108.0))
  // The pointer on it: a list, the stack as tall as all of it.
  let events = s.hover(panel.id, true)
  assert_true(
    events
    .iter()
    .any(e => e.name == "expanded_change" && e.checked == Some(true)),
  )
  toast_stack_settle(s)
  assert_eq(items[0].translation(), (0.0, -168.0))
  assert_eq(items[1].translation(), (0.0, -94.0))
  assert_eq(panel.layout_value(@core.PROP_HEIGHT), Some(208.0))
  let events = s.hover(panel.id, false)
  assert_true(
    events
    .iter()
    .any(e => e.name == "expanded_change" && e.checked == Some(false)),
  )
  toast_stack_settle(s)
  // A fourth: only the newest three show while collapsed.
  ignore(s.insert_child(5, 104, 0))
  let items = panel.parts()
  assert_true(items[0].hidden)
  assert_false(items[1].hidden)
  ignore(s.hover(panel.id, true))
  assert_false(items[0].hidden)
  ignore(s.hover(panel.id, false))
  toast_stack_settle(s)
  // The oldest goes: the others move down one item each, from where they
  // were.
  let was = items[1].translation()
  assert_true(s.remove_child(101))
  assert_eq(panel.parts().length(), 3)
  assert_eq(items[0].translation(), was)
  assert_false(items[0].hidden)
}

///|
test "toast stack: a toast in a top stack swipes up unless it says otherwise" {
  let s = toast_swipe_surface()
  match s.create(5, "ToastStack") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  toast_swipe_set(s, 5, "placement", Some(@element.String("top")))
  toast_swipe_make(s, 7)
  assert_eq(toast_pan_swipe(s, 7, 60.0, 0.0), [])
  assert_eq(toast_pan_swipe(s, 7, 0.0, -60.0), [toast_dismissed("swipe")])
  toast_swipe_set(s, 7, "swipe_direction", Some(@element.String("right")))
  assert_eq(toast_pan_swipe(s, 7, 60.0, 0.0), [toast_dismissed("swipe")])
}
