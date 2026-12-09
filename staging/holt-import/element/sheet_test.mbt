///|
/// Overlay registered by the instance at `root` (same helper as overlay_test).
fn sheet_overlay_at(
  s : @element.ComponentSurface,
  root : Int32,
) -> @element.OverlayPart raise {
  for o in s.host_book().overlays() {
    if o.root == root && o.live {
      return o
    }
  }
  fail("no overlay for \{root}")
}

///|
fn sheet_open_change(
  open : Bool,
  reason : @element.OpenChangeReason,
) -> @element.EmittedEvent {
  @element.EmittedEvent::open_change(open, reason)
}

///|
fn pan_panel(
  s : @element.ComponentSurface,
  panel : Int32,
  dy : Double,
) -> Array[@element.EmittedEvent] {
  ignore(s.pan(panel, "down", 0.0, 0.0))
  ignore(s.pan(panel, "move", 0.0, dy))
  s.pan(panel, "up", 0.0, 0.0)
}

///|
fn sheet_swipeable(s : @element.ComponentSurface, id : Int32) -> Unit raise {
  make(s, id, "Sheet")
  set(s, id, "close_on_swipe", Some(Bool(true)))
  set(s, id, "open", Some(Bool(true)))
}

///|
test "sheet swipe: bottom pan past distance closes with reason swipe" {
  let s = kit()
  sheet_swipeable(s, 60)
  let part = sheet_overlay_at(s, 60)
  assert_true((part.open)())
  let panel = part.popup.id
  assert_eq(pan_panel(s, panel, 100.0), [
    @element.EmittedEvent::named("cancel"),
    sheet_open_change(false, @element.Swipe),
  ])
  // Controlled: still open until the app follows open_change, and the
  // panel springs back to its place.
  assert_true((part.open)())
  assert_true(part.popup.motion_springing())
  set(s, 60, "open", Some(Bool(false)))
  assert_eq((part.open)(), false)
}

///|
test "sheet swipe: short pan does not close" {
  let s = kit()
  sheet_swipeable(s, 61)
  let part = sheet_overlay_at(s, 61)
  let panel = part.popup.id
  assert_eq(pan_panel(s, panel, 10.0), [])
  assert_true((part.open)())
}

///|
test "sheet swipe: off by default (frame-host), a long pan does nothing" {
  let s = kit()
  make(s, 62, "Sheet")
  set(s, 62, "open", Some(Bool(true)))
  let part = sheet_overlay_at(s, 62)
  let panel = part.popup.id
  assert_eq(pan_panel(s, panel, 100.0), [])
  assert_true((part.open)())
}

///|
test "sheet swipe: side left ignores a long downward pan" {
  let s = kit()
  make(s, 63, "Sheet")
  set(s, 63, "close_on_swipe", Some(Bool(true)))
  set(s, 63, "side", Some(String("left")))
  set(s, 63, "open", Some(Bool(true)))
  let part = sheet_overlay_at(s, 63)
  let panel = part.popup.id
  assert_eq(pan_panel(s, panel, 100.0), [])
  assert_true((part.open)())
}

///|
test "sheet: Escape and the backdrop report cancel; the props decide" {
  let s = kit()
  make(s, 64, "Sheet")
  set(s, 64, "open", Some(Bool(true)))
  let part = sheet_overlay_at(s, 64)
  let cancel = @element.EmittedEvent::named("cancel")
  set(s, 64, "close_on_escape", Some(Bool(false)))
  // Escape still reaches it.
  assert_true((part.close_on_escape)())
  assert_eq(s.overlay_dismiss(part, Cancel), (64, [cancel]))
  assert_true((part.open)())
  assert_eq(
    s.overlay_dismiss(part, BackdropPress),
    (
      64,
      [
        cancel,
        sheet_open_change(false, @element.BackdropPress),
        @element.EmittedEvent::named_string("dismiss", "backdropPress"),
      ],
    ),
  )
  // Controlled: closed once the app follows `open_change`.
  set(s, 64, "open", Some(Bool(false)))
  assert_eq((part.open)(), false)
}

///|
test "sheet motion: comes in from its edge once laid out, goes back out" {
  let s = kit()
  make(s, 65, "Sheet")
  ignore(s.set_window_size(400.0, 600.0))
  let part = sheet_overlay_at(s, 65)
  let panel = part.popup
  set(s, 65, "open", Some(Bool(true)))
  // Size unknown: a window away, waiting for the layout.
  assert_eq(panel.translation(), (0.0, 600.0))
  assert_false(panel.motion_springing())
  ignore(
    s.deliver_layouts([
      (
        panel.id,
        @element.LayoutFrame::new(x=0.0, y=0.0, width=400.0, height=200.0),
      ),
    ]),
  )
  // Laid out at 200 high: from 200 below its place, springing up.
  assert_eq(panel.translation(), (0.0, 200.0))
  assert_true(panel.motion_springing())
  for _ in 0..<120 {
    if !panel.step_motion(1.0 / 60.0) {
      break
    }
  }
  assert_false(panel.motion_springing())
  let (_, y) = panel.translation()
  assert_true(y.abs() < 0.5)
  // Closing springs it down past its edge; the presence waits for it.
  set(s, 65, "open", Some(Bool(false)))
  assert_true(panel.motion_springing())
  assert_eq(part.presence.status(), Ending)
  for _ in 0..<120 {
    if !panel.step_motion(1.0 / 60.0) {
      break
    }
  }
  let (_, y) = panel.translation()
  assert_true((y - 200.0).abs() < 0.5)
  // Reopened: from out of sight again, the size known now.
  set(s, 65, "open", Some(Bool(true)))
  assert_eq(panel.translation(), (0.0, 200.0))
  assert_true(panel.motion_springing())
}

///|
test "sheet motion: reduced motion places it at once" {
  let s = kit()
  ignore(s.set_reduce_motion(true))
  make(s, 66, "Sheet")
  let part = sheet_overlay_at(s, 66)
  set(s, 66, "open", Some(Bool(true)))
  assert_eq(part.popup.translation(), (0.0, 0.0))
  assert_false(part.popup.motion_springing())
}
