///|
/// Wall time of `iso` at noon UTC.
fn cal_wall(iso : String) -> Double {
  let d = @element.CalDate::parse(iso).unwrap()
  d.days().to_double() * 86400000.0 + 43200000.0
}

///|
/// A surface with a Calendar at node 90, today `today`, and `props` set
/// after it is made.
fn cal_surface(
  today : String,
  props : Array[(String, @element.PropValue)],
) -> @element.ComponentSurface raise {
  let s = @element.ComponentSurface::empty()
  let now = cal_wall(today)
  s.set_wall_clock(() => now, _ => 0.0)
  match @element.Calendar::register(s.registry) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.create(90, "Calendar") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  for p in props {
    match s.set_prop(90, p.0, Some(p.1)) {
      Err(e) => fail(e)
      Ok(_) => ()
    }
  }
  s
}

///|
fn cal_find(
  el : @element.Element,
  f : (@element.Element) -> Bool,
) -> @element.Element? {
  for p in el.parts() {
    if f(p) {
      return Some(p)
    }
    match cal_find(p, f) {
      Some(found) => return Some(found)
      None => ()
    }
  }
  None
}

///|
fn cal_all(
  el : @element.Element,
  f : (@element.Element) -> Bool,
  out : Array[@element.Element],
) -> Unit {
  for p in el.parts() {
    if f(p) {
      out.push(p)
    }
    cal_all(p, f, out)
  }
}

///|
/// The visible day cell of `iso` (its own month's, not an outside one).
fn cal_day(
  s : @element.ComponentSurface,
  iso : String,
) -> @element.Element raise {
  let root = s.nodes.get(90).unwrap().element
  match cal_find(root, p => p.ax_label == iso && !p.data.contains("outside")) {
    Some(el) => el
    None => fail("no day \{iso}")
  }
}

///|
fn cal_text(
  s : @element.ComponentSurface,
  text : String,
) -> @element.Element raise {
  let root = s.nodes.get(90).unwrap().element
  match cal_find(root, p => p.text == text && !p.hidden) {
    Some(el) => el
    None => fail("no item \{text}")
  }
}

///|
fn cal_change(iso : Json) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json("change", iso)
}

///|
test "dates: days, weekdays, months and weeks" {
  let d = @element.CalDate::parse("2025-08-01").unwrap()
  assert_eq(@element.CalDate::from_days(d.days()), d)
  assert_eq(d.weekday(), 5)
  assert_eq(@element.CalDate::parse("1970-01-01").unwrap().days(), 0)
  assert_eq(@element.CalDate::from_days(-1).iso(), "1969-12-31")
  assert_eq(
    @element.CalDate::parse("2024-01-31").unwrap().add_months(1).iso(),
    "2024-02-29",
  )
  assert_eq(
    @element.CalDate::parse("2024-01-15").unwrap().add_months(-13).iso(),
    "2022-12-15",
  )
  // August 2025 starts on a Friday: six weeks from Sunday.
  let w = @element.calendar_weeks(d, 0)
  assert_eq(w.length(), 6)
  assert_eq(w[0][0].iso(), "2025-07-27")
  assert_eq(w[5][0].iso(), "2025-08-31")
  // From Monday the same month takes five.
  let w = @element.calendar_weeks(d, 1)
  assert_eq(w.length(), 5)
  assert_eq(w[0][0].iso(), "2025-07-28")
  assert_eq(w[4][6].iso(), "2025-08-31")
  assert_eq(
    @element.CalDate::at_wall(cal_wall("2026-03-01"), -86400.0).iso(),
    "2026-02-28",
  )
}

///|
test "a range starts, ends, and starts again" {
  let a = @element.CalDate::parse("2025-02-10").unwrap()
  let b = @element.CalDate::parse("2025-02-12").unwrap()
  let v = @element.CalendarDate::Range(None, None).picked(a)
  assert_eq(v, Range(Some(a), None))
  let v = v.picked(b)
  assert_eq(v, Range(Some(a), Some(b)))
  assert_eq(v.picked(a), Range(Some(a), None))
  assert_eq(
    @element.CalendarDate::Range(Some(b), None).picked(a),
    Range(Some(a), None),
  )
  assert_eq(v.to_json(), ["2025-02-10", "2025-02-12"])
  assert_eq(@element.CalendarDate::from_json(v.to_json()), Ok(v))
  assert_eq(@element.CalendarDate::from_json(Json::null()), Ok(Single(None)))
  assert_true(@element.CalendarDate::from_json(Json::string("x")) is Err(_))
}

///|
test "matchers disable what they say" {
  let d = (s : String) => @element.CalDate::parse(s).unwrap()
  let sunday = d("2026-10-25")
  assert_true(@element.DateMatcher::DayOfWeek([0, 6]).matched(sunday))
  assert_false(@element.DateMatcher::DayOfWeek([6]).matched(sunday))
  let i = @element.DateMatcher::from_json({
    "before": "2026-10-10",
    "after": "2026-10-20",
  }).unwrap()
  assert_true(i.matched(d("2026-10-09")))
  assert_false(i.matched(d("2026-10-10")))
  assert_true(i.matched(d("2026-10-21")))
  let r = @element.DateMatcher::from_json({ "from": "2026-10-10" }).unwrap()
  assert_false(r.matched(d("2026-10-09")))
  assert_true(r.matched(d("2030-01-01")))
  assert_true(@element.DateMatcher::from_json([7]) is Err(_))
}

///|
test "a press picks the day; today and the months around show as data" {
  let s = cal_surface("2026-02-10", [])
  // Opens on today's month: February 2026, from Sunday Feb 1.
  let today = cal_day(s, "2026-02-10")
  assert_eq(today.data, ["today"])
  let root = s.nodes.get(90).unwrap().element
  let outside : Array[@element.Element] = []
  cal_all(root, p => p.data.contains("outside") && !p.hidden, outside)
  // Feb 2026 is four whole weeks from Sunday: rows five and six hide.
  let hidden_weeks : Array[@element.Element] = []
  cal_all(root, p => p.hidden, hidden_weeks)
  assert_eq(hidden_weeks.length(), 2)
  ignore(s.take_ops())
  assert_eq(s.press(cal_day(s, "2026-02-20").id), [
    cal_change(Json::string("2026-02-20")),
  ])
  assert_true((cal_day(s, "2026-02-20").states & @element.STATE_SELECTED) != 0)
  // Only the hidden weeks hold March's days.
  assert_eq(outside.length(), 14)
}

///|
test "previous and next turn the month and keep the value" {
  let s = cal_surface("2026-03-15", [])
  ignore(s.press(cal_day(s, "2026-03-15").id))
  ignore(s.press(cal_text(s, "›").id))
  assert_eq(cal_text(s, "4").text, "4")
  let apr1 = cal_day(s, "2026-04-01")
  assert_eq(apr1.states & @element.STATE_SELECTED, 0)
  // March's last days show before April (a Wednesday), as outside days.
  let root = s.nodes.get(90).unwrap().element
  match cal_find(root, p => p.ax_label == "2026-03-31") {
    Some(p) => assert_eq(p.data, ["outside"])
    None => fail("no Mar 31")
  }
  ignore(s.press(cal_text(s, "‹").id))
  assert_true((cal_day(s, "2026-03-15").states & @element.STATE_SELECTED) != 0)
}

///|
test "range: the first press starts, the second ends and reports" {
  let s = cal_surface("2026-03-01", [("range", Bool(true))])
  assert_eq(s.press(cal_day(s, "2026-03-05").id), [])
  assert_true((cal_day(s, "2026-03-05").states & @element.STATE_SELECTED) != 0)
  // A half range's start is selected alone: no range data.
  assert_eq(cal_day(s, "2026-03-05").data, [])
  assert_eq(s.press(cal_day(s, "2026-03-08").id), [
    cal_change(["2026-03-05", "2026-03-08"]),
  ])
  assert_eq(cal_day(s, "2026-03-05").data, ["range-start"])
  assert_eq(cal_day(s, "2026-03-06").data, ["range-middle"])
  assert_eq(cal_day(s, "2026-03-08").data, ["range-end"])
  assert_true((cal_day(s, "2026-03-07").states & @element.STATE_SELECTED) != 0)
}

///|
test "controlled: a press reports, the app's value shows" {
  let s = cal_surface("2026-04-01", [("value", String("\"2026-04-02\""))])
  assert_true((cal_day(s, "2026-04-02").states & @element.STATE_SELECTED) != 0)
  assert_eq(s.press(cal_day(s, "2026-04-09").id), [
    cal_change(Json::string("2026-04-09")),
  ])
  ignore(s.set_prop(90, "value", Some(String("\"2026-06-03\""))))
  // The app's value turns the page to it.
  assert_true((cal_day(s, "2026-06-03").states & @element.STATE_SELECTED) != 0)
}

///|
test "disabled dates take no press" {
  let s = cal_surface("2026-10-01", [("disabled_matcher", String("[0, 6]"))])
  let sunday = cal_day(s, "2026-10-25")
  assert_true(sunday.disabled)
  assert_eq(s.press(sunday.id), [])
  assert_false(cal_day(s, "2026-10-26").disabled)
}

///|
test "keys move the keyboard among the days and turn the months" {
  let s = cal_surface("2026-01-30", [])
  let start = cal_day(s, "2026-01-30")
  assert_true(start.focusable)
  ignore(s.focus(start.id, true))
  ignore(s.take_ops())
  assert_eq(s.key(start.id, "ArrowRight"), (true, []))
  let jan31 = cal_day(s, "2026-01-31")
  assert_true(jan31.focusable)
  assert_false(start.focusable)
  assert_true(s.take_ops().contains(Focus(id=jan31.id)))
  ignore(s.focus(start.id, false))
  ignore(s.focus(jan31.id, true))
  // Past the month: February shows, and its first day takes the focus.
  assert_eq(s.key(jan31.id, "ArrowDown").0, true)
  let feb7 = cal_day(s, "2026-02-07")
  assert_true(feb7.focusable)
  assert_true(s.take_ops().contains(Focus(id=feb7.id)))
  ignore(s.focus(jan31.id, false))
  ignore(s.focus(feb7.id, true))
  assert_eq(s.key(feb7.id, "Shift+PageDown").0, true)
  assert_true(cal_day(s, "2027-02-07").focusable)
  // Return picks the day with the keyboard.
  let pick = cal_day(s, "2027-02-07")
  assert_eq(
    s.key(pick.id, "Enter"),
    (true, [cal_change(Json::string("2027-02-07"))]),
  )
}

///|
test "the month and year toggles open their views and pick" {
  let s = cal_surface("2026-05-20", [])
  let month_toggle = cal_text(s, "5")
  ignore(s.press(month_toggle.id))
  // The month view: 12 months, May selected.
  let may = cal_text(s, "5")
  ignore(may)
  let root = s.nodes.get(90).unwrap().element
  let sept = match cal_find(root, p => p.text == "9" && p.ax_label == "") {
    Some(p) => p
    None => fail("no September")
  }
  ignore(s.press(sept.id))
  assert_true(cal_day(s, "2026-09-01").ax_label == "2026-09-01")
  // The year view pages twenty years from the range's start.
  ignore(s.press(cal_text(s, "2026").id))
  ignore(s.press(cal_text(s, "2030").id))
  assert_eq(cal_day(s, "2030-09-15").text, "15")
}

///|
test "several months show their titles and share the keyboard" {
  let s = cal_surface("2026-01-10", [("number_of_months", Number(2.0))])
  ignore(cal_text(s, "1 2026"))
  ignore(cal_text(s, "2 2026"))
  ignore(cal_day(s, "2026-02-14"))
}

///|
/// The guest calls `s` routed, as `(id, iso date)`.
fn cal_calls(s : @element.ComponentSurface) -> Array[(Int32, String)] raise {
  let out = []
  for r in s.take_routed_events() {
    let (root, ev) = r
    assert_eq(root, 90)
    assert_eq(ev.name, @element.GUEST_CALL_EVENT)
    match ev.json {
      Some(
        {
          "id": Number(id, ..),
          "prop": "disabled_matcher",
          "args": [String(d)],
          ..
        },
      ) => out.push((id.to_int(), d))
      _ => {
        let s = match ev.json {
          Some(j) => j.stringify()
          None => "None"
        }
        fail("call \{s}")
      }
    }
  }
  out
}

///|
test "a JS date matcher is asked once per shown date, its answers disable" {
  let s = cal_surface("2026-10-01", [])
  // The first flush mounts the root: the calls go out.
  match s.set_prop(90, "disabled_matcher", Some(String("{\"$fn\":1}"))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  ignore(s.take_ops())
  ignore(s.run_after_flush())
  let calls = cal_calls(s)
  // Five weeks of October 2026, from Sunday the 27th of September.
  assert_eq(calls.length(), 35)
  assert_eq(calls[0].1, "2026-09-27")
  let sunday = cal_day(s, "2026-10-25")
  assert_false(sunday.disabled)
  // Nothing shows until every date answered.
  for c in calls {
    let d = @element.CalDate::parse(c.1).unwrap()
    let answer = if d.weekday() == 0 { Some(Json::boolean(true)) } else { None }
    assert_true(s.answer_call(c.0, answer))
  }
  assert_true(sunday.disabled)
  assert_false(cal_day(s, "2026-10-26").disabled)
  assert_eq(s.press(sunday.id), [])
  // An answered call is gone.
  assert_false(s.answer_call(calls[0].0, Some(Json::boolean(true))))
  // The next month asks only the dates not asked yet.
  ignore(s.press(cal_text(s, "›").id))
  let more = cal_calls(s)
  assert_true(more.length() > 0)
  assert_true(more.iter().all(c => c.1 >= "2026-11-01"))
  // A plain matcher drops the JS answers.
  match s.set_prop(90, "disabled_matcher", Some(String("[1]"))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  for c in more {
    assert_false(s.answer_call(c.0, Some(Json::boolean(true))))
  }
}

///|
test "a turn that keeps the keyboard's cell does not swallow the next blur" {
  // February and March 2026 both start on a Sunday: Page Down from the
  // 10th lands on the same cell.
  let s = cal_surface("2026-02-10", [])
  let cell = cal_day(s, "2026-02-10")
  ignore(s.focus(cell.id, true))
  assert_eq(s.key(cell.id, "PageDown").0, true)
  assert_eq(cal_day(s, "2026-03-10").id, cell.id)
  assert_true(cell.focusable)
  // Tab away: the keyboard's day goes, the stop is the month's first day.
  ignore(s.focus(cell.id, false))
  assert_true(cal_day(s, "2026-03-01").focusable)
  assert_false(cell.focusable)
}

///|
test "a held Return or Space picks once" {
  let s = cal_surface("2026-03-01", [("range", Bool(true))])
  let day = cal_day(s, "2026-03-05")
  ignore(s.focus(day.id, true))
  assert_eq(s.key(day.id, "Enter"), (true, []))
  // The repeat does not end the range on the same day.
  assert_eq(s.key(day.id, "Enter", repeat=true), (true, []))
  assert_eq(s.key(day.id, "ArrowRight"), (true, []))
  assert_eq(
    s.key(cal_day(s, "2026-03-06").id, "Space"),
    (true, [cal_change(["2026-03-05", "2026-03-06"])]),
  )
}

///|
test "previous and next show the labels the app gives" {
  let s = cal_surface("2026-03-15", [
    ("previous_accessibility_label", String("Previous month")),
  ])
  let prev = cal_text(s, "Previous month")
  assert_eq(prev.ax_label, "Previous month")
  assert_eq(cal_text(s, "›").ax_label, "›")
}

///|
test "render_item draws every item of the calendar, with its kind" {
  let s = cal_surface("2026-02-10", [("render_item", Bool(true))])
  ignore(s.take_ops())
  let events = s.take_routed_events()
  let kind = (key : String) => render_field(render_value(events, key), "kind")
  assert_eq(kind("previous"), Some(Json::string("previous")))
  assert_eq(kind("next"), Some(Json::string("next")))
  assert_eq(kind("month-toggle"), Some(Json::string("monthToggle")))
  assert_eq(kind("year-toggle"), Some(Json::string("yearToggle")))
  let toggle = render_value(events, "month-toggle")
  assert_eq(render_field(toggle, "value"), Some(Json::number(2)))
  assert_eq(render_field(toggle, "year"), Some(Json::number(2026)))
  // The weekdays from the week's first day: the app draws their names.
  let sat = render_value(events, "weekday-0-6")
  assert_eq(render_field(sat, "kind"), Some(Json::string("weekday")))
  assert_eq(render_field(sat, "value"), Some(Json::number(6)))
  // February 2026 is four weeks: the hidden rows' days are not drawn.
  let days = render_reqs(events).filter(r => r.2.has_prefix("day:"))
  assert_eq(days.length(), 28)
  assert_eq(render_value(events, "day:28"), None)
  // Items show no text of their own.
  assert_eq(cal_day(s, "2026-02-10").text, "")
}
