///|
/// A surface with a DatePicker at node 91, today `today`, and `props` set
/// after it is made.
fn dp_surface(
  today : String,
  props : Array[(String, @element.PropValue)],
) -> @element.ComponentSurface raise {
  let s = @element.ComponentSurface::empty()
  let now = cal_wall(today)
  s.set_wall_clock(() => now, _ => 0.0)
  match @element.DatePicker::register(s.registry) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.create(91, "DatePicker") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  for p in props {
    match s.set_prop(91, p.0, Some(p.1)) {
      Err(e) => fail(e)
      Ok(_) => ()
    }
  }
  s
}

///|
fn dp_root(s : @element.ComponentSurface) -> @element.Element {
  s.nodes.get(91).unwrap().element
}

///|
fn dp_trigger(s : @element.ComponentSurface) -> @element.Element {
  dp_root(s).parts()[0]
}

///|
fn dp_clear(s : @element.ComponentSurface) -> @element.Element {
  dp_root(s).parts()[1]
}

///|
fn dp_day(
  s : @element.ComponentSurface,
  iso : String,
) -> @element.Element raise {
  match
    cal_find(dp_root(s), p => p.ax_label == iso && !p.data.contains("outside")) {
    Some(el) => el
    None => fail("no day \{iso}")
  }
}

///|
fn dp_find(
  s : @element.ComponentSurface,
  f : (@element.Element) -> Bool,
) -> @element.Element raise {
  match cal_find(dp_root(s), f) {
    Some(el) => el
    None => fail("no part")
  }
}

///|
fn dp_focused(ops : Array[@element.TreeOp], id : Int32) -> Bool {
  ops.iter().any(op => op is Focus(id=at) && at == id)
}

///|
fn dp_change(v : Json) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json("change", v)
}

///|
test "date picker values parse, show and go to the guest" {
  let v = @element.DateAt::parse("2026-10-28T09:05").unwrap()
  assert_eq(v.date.iso(), "2026-10-28")
  assert_eq(v.time.to_string(), "09:05")
  assert_eq(
    @element.DateAt::parse("2026-10-28 09:30:15").unwrap().time.to_string(),
    "09:30:15",
  )
  assert_eq(
    @element.DateAt::parse("2026-10-28").unwrap().time,
    @element.TimeOfDay::midnight(),
  )
  assert_eq(@element.DateAt::parse("2026-10-28T25:00"), None)
  assert_eq(@element.DateAt::parse("tomorrow"), None)
  assert_eq(v.text(None), "2026-10-28")
  assert_eq(v.text(Some(Minute)), "2026-10-28T09:05")
  assert_eq(v.text(Some(Second)), "2026-10-28T09:05:00")
  assert_eq(v.format("%Y/%m/%d %I:%M %p"), "2026/10/28 09:05 AM")
  let r = @element.DateTime::from_json(["2026-10-01", Json::null()]).unwrap()
  assert_eq(r.format("%Y"), None)
  assert_eq(r.to_json(None), ["2026-10-01", Json::null()])
  assert_eq(
    @element.DateTime::Single(Some(v)).to_json_as_given(),
    Json::string("2026-10-28T09:05:00"),
  )
  assert_true(@element.DateTime::from_json([Json::null()]) is Err(_))
}

///|
test "date picker: a press opens it on the days, a day picks and closes" {
  let s = dp_surface("2026-02-10", [])
  let trigger = dp_trigger(s)
  assert_eq(trigger.value, None)
  ignore(s.take_ops())
  assert_eq(s.press(trigger.id), [
    @element.EmittedEvent::open_change(true, @element.TriggerPress),
  ])
  assert_true((trigger.states & @element.STATE_EXPANDED) != 0)
  // The keyboard goes to today.
  assert_true(dp_focused(s.take_ops(), dp_day(s, "2026-02-10").id))
  assert_eq(s.press(dp_day(s, "2026-02-20").id), [
    dp_change(Json::string("2026-02-20")),
    @element.EmittedEvent::open_change(false, @element.Select),
  ])
  assert_eq(trigger.value, Some(@element.String("2026/02/20")))
  // And back to the trigger.
  assert_true(dp_focused(s.take_ops(), trigger.id))
  // Opening again shows the value's month.
  ignore(s.press(trigger.id))
  assert_true(dp_focused(s.take_ops(), dp_day(s, "2026-02-20").id))
}

///|
test "date picker: Escape and a press outside close it" {
  let s = dp_surface("2026-02-10", [])
  let trigger = dp_trigger(s)
  ignore(s.press(trigger.id))
  let part = s.overlay_of(dp_root(s).parts()[3].id).unwrap()
  assert_true((part.open)())
  ignore(s.take_ops())
  let (_, events) = s.overlay_dismiss(part, Cancel)
  assert_eq(events, [
    @element.EmittedEvent::open_change(false, @element.Cancel),
    @element.EmittedEvent::named_string("dismiss", "cancel"),
  ])
  assert_true(dp_focused(s.take_ops(), trigger.id))
  ignore(s.press(trigger.id))
  ignore(s.take_ops())
  ignore(s.overlay_dismiss(part, PressOutside))
  assert_false((part.open)())
  assert_false(dp_focused(s.take_ops(), trigger.id))
}

///|
test "date picker: a range picks two days, then closes" {
  let s = dp_surface("2026-02-10", [("range", @element.Bool(true))])
  ignore(s.press(dp_trigger(s).id))
  assert_eq(s.press(dp_day(s, "2026-02-03").id), [])
  assert_eq(s.press(dp_day(s, "2026-02-05").id), [
    dp_change(["2026-02-03", "2026-02-05"]),
    @element.EmittedEvent::open_change(false, @element.Select),
  ])
  assert_eq(
    dp_trigger(s).value,
    Some(@element.String("2026/02/03 - 2026/02/05")),
  )
}

///|
test "date picker: with a time precision the popup edits the time" {
  let s = dp_surface("2026-02-10", [
    ("time_precision", @element.Json(Json::string("minute"))),
    ("time_accessibility_label", @element.String("Time")),
    ("default_time", @element.String("08:00")),
  ])
  let trigger = dp_trigger(s)
  ignore(s.press(trigger.id))
  let field = dp_find(s, p => p.ax_label == "Time")
  assert_eq(field.value, Some(@element.String("08:00")))
  // A day picks at the default time and keeps the popup open.
  assert_eq(s.press(dp_day(s, "2026-02-20").id), [
    dp_change(Json::string("2026-02-20T08:00")),
  ])
  assert_eq(s.key_down(field.id, "9"), [
    dp_change(Json::string("2026-02-20T09:00")),
  ])
  assert_eq(trigger.value, Some(@element.String("2026/02/20 09:00")))
  // The selected day again closes it.
  assert_eq(s.press(dp_day(s, "2026-02-20").id), [
    @element.EmittedEvent::open_change(false, @element.Select),
  ])
  // A range edits no time: the field hides.
  ignore(s.set_prop(91, "range", Some(@element.Bool(true))))
  assert_true(
    dp_find(s, p => p.parts().iter().any(c => c.id == field.id)).hidden,
  )
}

///|
test "date picker: presets set the value and close" {
  let s = dp_surface("2026-02-10", [
    (
      "presets",
      @element.Json([
        { "label": "Launch", "value": "2026-03-01" },
        { "label": "Week", "value": ["2026-03-02", "2026-03-08"] },
      ]),
    ),
  ])
  ignore(s.press(dp_trigger(s).id))
  let launch = dp_find(s, p => p.text == "Launch")
  assert_eq(s.press(launch.id), [
    dp_change(Json::string("2026-03-01")),
    @element.EmittedEvent::open_change(false, @element.Select),
  ])
  assert_eq(dp_trigger(s).value, Some(@element.String("2026/03/01")))
}

///|
test "date picker: the clear button and Delete clear the value" {
  let s = dp_surface("2026-02-10", [("cleanable", @element.Bool(true))])
  let clear = dp_clear(s)
  assert_true(clear.hidden)
  ignore(s.press(dp_day(s, "2026-02-14").id))
  assert_false(clear.hidden)
  assert_eq(s.press(clear.id), [dp_change(Json::null())])
  assert_true(clear.hidden)
  assert_eq(dp_trigger(s).value, None)
  ignore(s.press(dp_day(s, "2026-02-14").id))
  assert_eq(
    s.key(dp_trigger(s).id, "Delete"),
    (true, [dp_change(Json::null())]),
  )
  // Not while the popup is open.
  ignore(s.press(dp_trigger(s).id))
  assert_eq(s.key(dp_trigger(s).id, "Backspace"), (false, []))
}

///|
test "date picker: the app's value stays until it sets another" {
  let s = dp_surface("2026-02-10", [
    ("value", @element.Json(Json::string("2026-02-14"))),
  ])
  ignore(s.press(dp_trigger(s).id))
  assert_eq(s.press(dp_day(s, "2026-02-20").id), [
    dp_change(Json::string("2026-02-20")),
    @element.EmittedEvent::open_change(false, @element.Select),
  ])
  assert_eq(dp_trigger(s).value, Some(@element.String("2026/02/14")))
  ignore(
    s.set_prop(91, "value", Some(@element.Json(Json::string("2026-02-20")))),
  )
  assert_eq(dp_trigger(s).value, Some(@element.String("2026/02/20")))
}
