///|
fn time_field_t(h : Int32, m : Int32, s : Int32) -> @element.TimeOfDay {
  @element.TimeOfDay::new(h, m, s).unwrap()
}

///|
fn time_field_texts(inst : @element.Instance) -> Array[String] {
  inst.element.parts().map(p => p.text)
}

///|
fn time_field_inst() -> (@element.Registry, @element.Instance) {
  let reg = @element.Registry::new()
  guard @element.TimeField::register(reg) is Ok(_) else { panic() }
  guard reg.create("TimeField") is Ok(inst) else { panic() }
  (reg, inst)
}

///|
test "times parse and show" {
  assert_eq(@element.TimeOfDay::parse("09:30"), Some(time_field_t(9, 30, 0)))
  assert_eq(
    @element.TimeOfDay::parse(" 09:30:15"),
    Some(time_field_t(9, 30, 15)),
  )
  assert_eq(@element.TimeOfDay::parse("24:00"), None)
  assert_eq(@element.TimeOfDay::parse("9:30"), None)
  assert_eq(time_field_t(9, 5, 0).to_string(), "09:05")
  assert_eq(time_field_t(9, 5, 7).to_string(), "09:05:07")
  assert_eq(time_field_t(0, 15, 0).shown(Minute, H12), "12:15 AM")
  assert_eq(time_field_t(13, 15, 9).shown(Second, H12), "01:15:09 PM")
}

///|
test "digits fill a segment and move on once no digit fits" {
  let e = @element.SegmentEditor::new(time_field_t(9, 30, 0), Minute, H23)
  assert_true(e.input_digit(1))
  assert_eq((e.time(), e.segment()), (time_field_t(1, 30, 0), Hour))
  ignore(e.input_digit(4))
  assert_eq((e.time(), e.segment()), (time_field_t(14, 30, 0), Minute))
  // No minute is 7x: 7 completes it (the last segment: it stays).
  ignore(e.input_digit(7))
  assert_eq((e.time(), e.segment()), (time_field_t(14, 7, 0), Minute))
  // An hour digit above 2 completes the hour at once.
  ignore(e.select_segment(Hour))
  ignore(e.input_digit(5))
  assert_eq((e.time(), e.segment()), (time_field_t(5, 7, 0), Minute))
}

///|
test "steps wrap within a segment without carrying" {
  let e = @element.SegmentEditor::new(time_field_t(23, 59, 0), Minute, H23)
  ignore(e.select_segment(Minute))
  ignore(e.step(1))
  assert_eq(e.time(), time_field_t(23, 0, 0))
  ignore(e.select_segment(Hour))
  ignore(e.step(1))
  assert_eq(e.time(), time_field_t(0, 0, 0))
  ignore(e.step(-1))
  assert_eq(e.time(), time_field_t(23, 0, 0))
}

///|
test "a twelve-hour clock keeps noon and midnight apart" {
  let e = @element.SegmentEditor::new(time_field_t(0, 15, 0), Minute, H12)
  assert_eq(e.label(Hour), "12")
  assert_eq(e.label(Period), "AM")
  ignore(e.select_segment(Period))
  ignore(e.input_period(true))
  assert_eq(e.time(), time_field_t(12, 15, 0))
  ignore(e.select_segment(Hour))
  ignore(e.input_digit(1))
  ignore(e.input_digit(1))
  assert_eq(e.time(), time_field_t(23, 15, 0))
  ignore(e.select_segment(Hour))
  ignore(e.clear_segment())
  // 12 PM: the hour resets, PM stays.
  assert_eq(e.time(), time_field_t(12, 15, 0))
}

///|
test "segments follow the precision and the cycle" {
  let e = @element.SegmentEditor::new(time_field_t(9, 30, 0), Second, H12)
  assert_eq(e.segments(), [Hour, Minute, Second, Period])
  ignore(e.select_segment(Second))
  e.set_format(Minute, H23)
  // A segment gone selects the hour.
  assert_eq(e.segment(), Hour)
  assert_false(e.move_segment(2))
  assert_true(e.move_segment(1))
  assert_false(e.move_segment(1))
}

///|
test "time field keys edit the selected segment" {
  let (_, inst) = time_field_inst()
  assert_eq(inst.spec.js_name, "TimeField")
  assert_eq(inst.element.value, Some(@element.String("00:00")))
  assert_eq(time_field_texts(inst), ["00", ":", "00"])
  let root = inst.element.id
  assert_eq(inst.key_at(root, "ArrowUp"), [
    @element.EmittedEvent::change_string("01:00"),
  ])
  assert_eq(inst.element.value, Some(@element.String("01:00")))
  assert_eq(inst.key_at(root, "ArrowRight"), [])
  assert_eq(inst.key_at(root, "3"), [
    @element.EmittedEvent::change_string("01:03"),
  ])
  assert_eq(inst.key_at(root, "4"), [
    @element.EmittedEvent::change_string("01:34"),
  ])
  assert_eq(time_field_texts(inst), ["01", ":", "34"])
  assert_eq(inst.key_at(root, "Backspace"), [
    @element.EmittedEvent::change_string("01:00"),
  ])
  // No AM / PM on a 24-hour clock.
  assert_eq(inst.key_at(root, "a"), [])
}

///|
test "time field precision and hour cycle change its segments" {
  let (reg, inst) = time_field_inst()
  let root = inst.element.id
  assert_eq(
    inst.set_prop("precision", Some(@element.Json(Json::string("second")))),
    Ok(true),
  )
  assert_eq(time_field_texts(inst), ["00", ":", "00", ":", "00"])
  assert_eq(inst.element.value, Some(@element.String("00:00:00")))
  let parts = inst.element.parts()
  assert_true(parts[4].deliver_press(reg.graph))
  assert_eq(inst.key_at(root, "ArrowUp"), [
    @element.EmittedEvent::change_string("00:00:01"),
  ])
  assert_eq(
    inst.set_prop("hour_cycle", Some(@element.Json(Json::string("h12")))),
    Ok(true),
  )
  assert_eq(time_field_texts(inst), ["12", ":", "00", ":", "01", "AM"])
  assert_eq(inst.element.value, Some(@element.String("12:00:01 AM")))
  let parts = inst.element.parts()
  assert_true(parts[5].deliver_press(reg.graph))
  assert_eq(inst.key_at(root, "p"), [
    @element.EmittedEvent::change_string("12:00:01"),
  ])
  assert_eq(time_field_texts(inst), ["12", ":", "00", ":", "01", "PM"])
}

///|
test "time field shows the app's time, not its own change coming back" {
  let (_, inst) = time_field_inst()
  assert_eq(inst.set_prop("value", Some(@element.String("08:30"))), Ok(true))
  assert_eq(inst.element.value, Some(@element.String("08:30")))
  let root = inst.element.id
  assert_eq(inst.key_at(root, "1"), [
    @element.EmittedEvent::change_string("01:30"),
  ])
  // The change coming back keeps the half-typed hour.
  assert_eq(inst.set_prop("value", Some(@element.String("01:30"))), Ok(true))
  assert_eq(inst.key_at(root, "2"), [
    @element.EmittedEvent::change_string("12:30"),
  ])
  // A time of the app's own shows.
  assert_eq(inst.set_prop("value", Some(@element.String("07:05"))), Ok(true))
  assert_eq(inst.element.value, Some(@element.String("07:05")))
}

///|
test "time field disabled takes no keys" {
  let (_, inst) = time_field_inst()
  assert_eq(inst.set_prop("disabled", Some(@element.Bool(true))), Ok(true))
  assert_eq(inst.element.disabled, true)
  assert_eq(inst.key_at(inst.element.id, "ArrowUp"), [])
  assert_eq(inst.key_at(inst.element.id, "1"), [])
  assert_eq(inst.take_events(), [])
  assert_eq(inst.element.value, Some(@element.String("00:00")))
}

///|
test "Tab walks the segments and leaves the field from an end" {
  let (_, inst) = time_field_inst()
  let root = inst.element.id
  assert_eq(
    inst.set_prop("precision", Some(@element.Json(Json::string("second")))),
    Ok(true),
  )
  // On the hour: Shift+Tab is not bound, so the focus moves on.
  assert_eq(inst.key(root, "Shift+Tab", bindings_only=true).0, false)
  assert_eq(inst.key(root, "Tab", bindings_only=true).0, true)
  // The minute steps (the seconds, zero, are not written).
  assert_eq(inst.key_at(root, "ArrowUp"), [
    @element.EmittedEvent::change_string("00:01"),
  ])
  // A held Tab moves once per press: its auto-repeat is taken in place.
  assert_eq(inst.key(root, "Tab", repeat=true, bindings_only=true).0, true)
  assert_eq(inst.key_at(root, "ArrowUp"), [
    @element.EmittedEvent::change_string("00:02"),
  ])
  ignore(inst.key(root, "Tab", bindings_only=true))
  assert_eq(inst.key_at(root, "ArrowUp"), [
    @element.EmittedEvent::change_string("00:02:01"),
  ])
  // On the last segment Tab is not bound: the focus leaves the field.
  assert_eq(inst.key(root, "Tab", bindings_only=true).0, false)
  assert_eq(inst.key(root, "Shift+Tab", bindings_only=true).0, true)
  assert_eq(inst.key_at(root, "ArrowUp"), [
    @element.EmittedEvent::change_string("00:03:01"),
  ])
}
