///|
test "open change reasons: the guest's camelCase names; only cancel and presses outside dismiss" {
  let all : Array[@element.OpenChangeReason] = [
    TriggerPress,
    PressOutside,
    BackdropPress,
    Swipe,
    Cancel,
    Select,
    Hover,
    Focus,
    LongPress,
    ContextMenu,
    InputChange,
  ]
  assert_eq(all.map(r => r.name()), [
    "triggerPress", "pressOutside", "backdropPress", "swipe", "cancel", "select",
    "hover", "focus", "longPress", "contextMenu", "inputChange",
  ])
  assert_eq(all.filter(r => r.dismisses()).map(r => r.name()), [
    "pressOutside", "backdropPress", "cancel",
  ])
}

///|
fn gesture_pan(
  phase : String,
  dx : Double,
  dy : Double,
  tx : Double,
  ty : Double,
) -> @element.PanSample {
  @element.PanSample::make(phase, dx, dy, tx, ty, 0.0, 0.0, 0.0, 0.0)
}

///|
test "pan claim: a horizontal carousel waits out the slop, takes a drag along its axis, declines one across it" {
  let s = carousel_surface()
  let track = carousel_surface_track(s)
  // Within the slop: held back, still nobody's.
  assert_eq(s.pan_sample(track.id, gesture_pan("down", 0.0, 0.0, 0.0, 0.0)), [])
  assert_eq(s.pan_sample(track.id, gesture_pan("move", -3.0, 1.0, -3.0, 1.0)), [])
  assert_false(s.pan_claimed(track.id))
  // Past it along the axis: claimed, the held-back moves arrive as one.
  assert_eq(
    s.pan_sample(track.id, gesture_pan("move", -9.0, 0.0, -12.0, 1.0)),
    [@element.EmittedEvent::named("drag_start")],
  )
  assert_true(s.pan_claimed(track.id))
  assert_eq(track.translation(), (-12.0, 0.0))
  ignore(s.pan_sample(track.id, gesture_pan("up", 0.0, 0.0, -12.0, 1.0)))
  assert_false(s.pan_claimed(track.id))
  carousel_settle(track)
  assert_eq(track.translation(), (0.0, 0.0))
  // Across the axis: declined; the scroll view around it has the drag.
  ignore(s.pan_sample(track.id, gesture_pan("down", 0.0, 0.0, 0.0, 0.0)))
  assert_eq(
    s.pan_sample(track.id, gesture_pan("move", 1.0, -20.0, 1.0, -20.0)),
    [],
  )
  assert_eq(
    s.pan_sample(track.id, gesture_pan("move", -40.0, -5.0, -39.0, -25.0)),
    [],
  )
  assert_false(s.pan_claimed(track.id))
  assert_eq(track.translation(), (0.0, 0.0))
  assert_eq(s.pan_sample(track.id, gesture_pan("up", 0.0, 0.0, -39.0, -25.0)), [])
  assert_eq(s.number_value(90), 0.0)
}

///|
fn carousel_viewport(s : @element.ComponentSurface) -> Int32 raise {
  match s.nodes.get(90) {
    Some(inst) => inst.element.parts()[0].id
    None => fail("no carousel")
  }
}

///|
test "carousel wheel: one slide per touchpad scroll along the axis, none for the glide or across it" {
  let s = carousel_surface()
  let viewport = carousel_viewport(s)
  assert_eq(s.wheel_axis_at(viewport), Some("horizontal"))
  // The app follows each change.
  let answer = (index : Double) => {
    match s.set_prop(90, "index", Some(Number(index))) {
      Ok(_) => ()
      Err(e) => fail(e)
    }
    s.note_delivered()
    ignore(s.run_after_answer())
  }
  let pad = (dx : Double, phase : String) => {
    @element.WheelSample::new(dx, 0.0, phase~, precise=true)
  }
  assert_eq(s.wheel(viewport, pad(20.0, "began")), [])
  assert_eq(s.wheel(viewport, pad(30.0, "changed")), [
    @element.EmittedEvent::change_number(1.0),
  ])
  // The rest of the same scroll and its glide step no more.
  assert_eq(s.wheel(viewport, pad(80.0, "changed")), [])
  assert_eq(s.wheel(viewport, pad(0.0, "ended")), [])
  assert_eq(s.wheel(viewport, pad(200.0, "momentum")), [])
  answer(1.0)
  // The next scroll steps back.
  assert_eq(s.wheel(viewport, pad(-10.0, "began")), [])
  assert_eq(s.wheel(viewport, pad(-45.0, "changed")), [
    @element.EmittedEvent::change_number(0.0),
  ])
  ignore(s.wheel(viewport, pad(0.0, "ended")))
  answer(0.0)
  // A mouse wheel: the first notch steps; the next steps after a pause.
  let notch = @element.WheelSample::new(8.0, 0.0)
  assert_eq(s.wheel(viewport, notch), [
    @element.EmittedEvent::change_number(1.0),
  ])
  assert_eq(s.wheel(viewport, notch), [])
  answer(1.0)
  ignore(s.tick_timers(@element.LONG_PRESS_MS))
  assert_eq(s.wheel(viewport, notch), [
    @element.EmittedEvent::change_number(2.0),
  ])
}

///|
fn gesture_context_menu(desktop : Bool) -> @element.ComponentSurface raise {
  let s = match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
  ignore(s.set_desktop(desktop))
  match s.create(70, "ContextMenu") {
    Ok(_) => ()
    Err(e) => fail(e)
  }
  s
}

///|
test "context menu: a long press opens it on a touch screen, not on a desktop; its release is no click" {
  let touch = gesture_context_menu(false)
  assert_eq(touch.long_press_ms_at(70), Some(@element.LONG_PRESS_MS))
  touch.host_book().note_pointer(true, 0.0, hit=70)
  let (taken, events) = touch.long_press(70, 12.0, 34.0)
  assert_true(taken)
  let routed = touch.take_routed_events()
  assert_true(
    events.contains(
      @element.EmittedEvent::open_change(true, @element.LongPress),
    ) ||
    routed.contains(
      (70, @element.EmittedEvent::open_change(true, @element.LongPress)),
    ),
  )
  // The platform's press at the release ends the long press: no click,
  // once; a later press (a keyboard Return) is one.
  touch.host_book().note_pointer(false, 600.0)
  assert_true(touch.host_book().take_gesture_press(650.0))
  assert_false(touch.host_book().take_gesture_press(660.0))
  let desktop = gesture_context_menu(true)
  assert_eq(desktop.long_press_ms_at(70), None)
  assert_eq(desktop.long_press(70, 12.0, 34.0).0, false)
}
