///|
fn cancel() -> @element.EmittedEvent {
  @element.EmittedEvent::named("cancel")
}

///|
test "popover: trigger press toggles; Escape and a press outside cancel, then close" {
  let s = kit()
  make(s, 50, "Popover")
  let part = overlay_at(s, 50)
  assert_eq(s.press(50), [open_change(true, @element.TriggerPress)])
  assert_true((part.open)())
  assert_true(has_state(s.take_ops(), 50, @element.STATE_EXPANDED, true))
  assert_eq(s.key_down(50, "Escape"), [
    cancel(),
    open_change(false, @element.Cancel),
    dismiss("cancel"),
  ])
  // Closed: Escape is not the popover's.
  assert_eq(s.key_down(50, "Escape"), [])
  ignore(s.press(50))
  assert_eq(
    s.overlay_dismiss(part, PressOutside),
    (
      50,
      [
        cancel(),
        open_change(false, @element.PressOutside),
        dismiss("pressOutside"),
      ],
    ),
  )
  // Not allowed to close: the attempt is still reported.
  set(s, 50, "close_on_press_outside", Some(Bool(false)))
  set(s, 50, "close_on_escape", Some(Bool(false)))
  ignore(s.press(50))
  assert_eq(s.overlay_dismiss(part, PressOutside), (50, [cancel()]))
  assert_eq(s.overlay_dismiss(part, Cancel), (50, [cancel()]))
  assert_true((part.open)())
  // Every Escape reaches it; it decides.
  assert_true((part.close_on_escape)())
  let spec = @element.Popover::component_spec()
  assert_false(spec.events.iter().any(e => e.name == "change"))
}

///|
test "popover: each placement is reported as position" {
  let s = kit()
  make(s, 51, "Popover")
  let part = overlay_at(s, 51)
  let pos : @element.OverlayPosition = {
    side: "top",
    x: 10.0,
    y: 20.0,
    width: 100.0,
    height: 40.0,
    available_width: 300.0,
    available_height: 80.0,
  }
  let (root, events) = s.overlay_position(part, pos)
  assert_eq(root, 51)
  assert_eq(events, [
    @element.EmittedEvent::named_json("position", {
      "placement": "top",
      "x": 10,
      "y": 20,
      "width": 100,
      "height": 40,
      "availableWidth": 300,
      "availableHeight": 80,
    }),
  ])
  let spec = @element.Popover::component_spec()
  assert_true(
    spec.events.iter().any(e => e.name == "position" && e.payload != Void),
  )
}

///|
test "popover: in a toolbar the trigger is disabled with it, the content is not" {
  let s = kit()
  make(s, 10, "Toolbar")
  make(s, 11, "Popover")
  // Made after the popover: its content.
  make(s, 12, "Button")
  ignore(s.take_ops())
  set(s, 10, "disabled", Some(Bool(true)))
  let ops = s.take_ops()
  assert_true(has_state(ops, 11, @element.STATE_DISABLED, true))
  assert_false(has_state(ops, 12, @element.STATE_DISABLED, true))
  let part = overlay_at(s, 11)
  ignore(s.press(11))
  assert_false((part.open)())
  set(s, 10, "disabled", Some(Bool(false)))
  assert_true(has_state(s.take_ops(), 11, @element.STATE_DISABLED, false))
  assert_eq(s.press(11), [open_change(true, @element.TriggerPress)])
}
