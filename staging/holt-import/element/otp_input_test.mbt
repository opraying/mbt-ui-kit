///|
/// A surface with an OtpInput at node 93 and `props` set after it is made.
fn otp_surface(
  props : Array[(String, @element.PropValue)],
) -> @element.ComponentSurface raise {
  let s = @element.ComponentSurface::empty()
  match @element.OtpInput::register(s.registry) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.create(93, "OtpInput") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  for p in props {
    match s.set_prop(93, p.0, Some(p.1)) {
      Err(e) => fail(e)
      Ok(_) => ()
    }
  }
  s
}

///|
fn otp_root(s : @element.ComponentSurface) -> @element.Element {
  s.nodes.get(93).unwrap().element
}

///|
fn otp_field(s : @element.ComponentSurface) -> @element.Element raise {
  match cal_find(otp_root(s), p => p.kind == Input) {
    Some(p) => p
    None => fail("no text field")
  }
}

///|
/// The cells, group by group.
fn otp_cells(s : @element.ComponentSurface) -> Array[@element.Element] {
  let out = []
  for grp in otp_root(s).parts() {
    if grp.kind == View {
      out.push_iter(grp.parts().iter())
    }
  }
  out
}

///|
/// What the cells show: a digit, `_` for an empty one, `[..]` around the
/// `focus:` one, `|` for a shown caret.
fn otp_shown(s : @element.ComponentSurface) -> String {
  let sb = StringBuilder()
  for c in otp_cells(s) {
    let inner = if c.text != "" {
      c.text
    } else if !c.parts()[0].hidden {
      "|"
    } else {
      "_"
    }
    if (c.states & @element.STATE_FOCUSED) != 0 {
      sb.write_string("[\{inner}]")
    } else {
      sb.write_string(inner)
    }
  }
  sb.to_string()
}

///|
fn otp_complete(code : String) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json("complete", { "value": Json::string(code) })
}

///|
test "otp: a reported code coming back late is an echo" {
  let echoes = ["1", "13", "135"]
  // The app took "1" while "13" and "135" were typed.
  assert_true(@element.OtpInput::echoed(echoes, "1"))
  assert_eq(echoes, ["13", "135"])
  assert_true(@element.OtpInput::echoed(echoes, "135"))
  assert_eq(echoes, [])
  // A code the app sets itself is none.
  assert_false(@element.OtpInput::echoed(echoes, ""))
}

///|
test "otp: keys append digits up to the length and backspace removes the last" {
  assert_eq(@element.OtpInput::edit("12", 1, "", 4), "1")
  assert_eq(@element.OtpInput::edit("12", 0, "３", 4), "123")
  assert_eq(@element.OtpInput::edit("1234", 0, "5", 4), "1234")
  assert_eq(@element.OtpInput::edit("12", 0, "a", 4), "12")
  assert_eq(@element.OtpInput::edit("", 1, "", 4), "")
  // A whole code at once replaces the code; fewer digits are appended.
  assert_eq(@element.OtpInput::edit("12", 0, "987-654", 6), "987654")
  assert_eq(@element.OtpInput::edit("123456", 0, "9876543", 6), "987654")
  assert_eq(@element.OtpInput::edit("12", 0, "3-4", 6), "1234")
  assert_eq(@element.OtpInput::edit("1234", 0, "5678", 6), "123456")
}

///|
test "otp: full-width digits are ASCII and nothing else is a digit" {
  assert_eq(@element.OtpInput::digit('０'), Some('0'))
  assert_eq(@element.OtpInput::digit('９'), Some('9'))
  assert_eq(@element.OtpInput::digit('7'), Some('7'))
  assert_eq(@element.OtpInput::digit('a'), None)
  assert_eq(@element.OtpInput::digit('٣'), None)
  assert_eq(@element.OtpInput::digit('-'), None)
}

///|
test "otp: the field reports what it lost and gained at its end" {
  assert_eq(@element.OtpInput::diff("12", "123"), (0, "3"))
  assert_eq(@element.OtpInput::diff("123", "12"), (1, ""))
  assert_eq(@element.OtpInput::diff("12", "12"), (0, ""))
  assert_eq(@element.OtpInput::diff("123", ""), (3, ""))
  assert_eq(@element.OtpInput::diff("1２", "1２3"), (0, "3"))
  assert_eq(@element.OtpInput::diff("1２", "13"), (1, "3"))
  // A secure field typed in again starts over.
  assert_eq(@element.OtpInput::diff("1234", "5"), (4, "5"))
}

///|
test "otp: group counts are clamped and cells split evenly" {
  assert_eq(@element.OtpInput::group_count(6, 0), 1)
  assert_eq(@element.OtpInput::group_count(6, 20), 6)
  assert_eq(@element.OtpInput::group_count(0, 0), 1)
  assert_eq(@element.OtpInput::group_count(5, 2), 2)
  assert_eq(@element.OtpInput::groups_of(6, 2), [(0, 3), (3, 3)])
  assert_eq(@element.OtpInput::groups_of(5, 2), [(0, 3), (3, 2)])
  assert_eq(@element.OtpInput::groups_of(0, 1), [])
  assert_eq(@element.OtpInput::cell_count(-1.0), 0)
  assert_eq(@element.OtpInput::cell_count(4.0), 4)
}

///|
test "otp: typing fills the cells, drops what is no digit, completes once full" {
  let s = otp_surface([("length", @element.Number(4.0))])
  let field = otp_field(s)
  assert_eq(otp_cells(s).length(), 4)
  assert_eq(
    s.change_text(field.id, "1"),
    (true, [@element.EmittedEvent::change_string("1")]),
  )
  assert_eq(s.change_text(field.id, "12").1, [
    @element.EmittedEvent::change_string("12"),
  ])
  // A letter is dropped, and taken out of the field again.
  ignore(s.take_ops())
  assert_eq(s.change_text(field.id, "12a").1, [])
  assert_eq(field.text, "12")
  assert_true(
    s
    .take_ops()
    .iter()
    .any(op => op is SetText(id~, text="12") && id == field.id),
  )
  assert_eq(s.change_text(field.id, "12３").1, [
    @element.EmittedEvent::change_string("123"),
  ])
  assert_eq(field.text, "123")
  assert_eq(s.change_text(field.id, "1234").1, [
    @element.EmittedEvent::change_string("1234"),
    otp_complete("1234"),
  ])
  assert_eq(otp_shown(s), "1234")
  // Past the length nothing changes.
  assert_eq(s.change_text(field.id, "12345").1, [])
  assert_eq(field.text, "1234")
  // Backspace removes the last digit.
  assert_eq(s.change_text(field.id, "123").1, [
    @element.EmittedEvent::change_string("123"),
  ])
  assert_eq(otp_shown(s), "123_")
}

///|
test "otp: a pasted code replaces the code" {
  let s = otp_surface([])
  let field = otp_field(s)
  ignore(s.change_text(field.id, "1"))
  assert_eq(s.change_text(field.id, "1987-654").1, [
    @element.EmittedEvent::change_string("987654"),
    otp_complete("987654"),
  ])
  assert_eq(field.text, "987654")
  assert_eq(otp_shown(s), "987654")
}

///|
test "otp: a controlled value coming back late is not set again" {
  let s = otp_surface([
    ("length", @element.Number(4.0)),
    ("value", @element.String("12")),
  ])
  let field = otp_field(s)
  assert_eq(field.text, "12")
  assert_eq(s.change_text(field.id, "123").1, [
    @element.EmittedEvent::change_string("123"),
  ])
  // The app has not taken it yet: the cells show its value.
  assert_eq(otp_shown(s), "12__")
  // The next key builds on what the user typed.
  assert_eq(s.change_text(field.id, "1234").1, [
    @element.EmittedEvent::change_string("1234"),
    otp_complete("1234"),
  ])
  ignore(s.set_prop(93, "value", Some(@element.String("123"))))
  assert_eq(field.text, "1234")
  assert_eq(otp_shown(s), "123_")
  ignore(s.set_prop(93, "value", Some(@element.String("1234"))))
  assert_eq(field.text, "1234")
  // A value the app sets itself is the code.
  ignore(s.set_prop(93, "value", Some(@element.String(""))))
  assert_eq(field.text, "")
  assert_eq(otp_shown(s), "____")
  assert_eq(s.change_text(field.id, "5").1, [
    @element.EmittedEvent::change_string("5"),
  ])
}

///|
test "otp: focus marks the next cell and blinks the caret there" {
  let s = otp_surface([("length", @element.Number(4.0))])
  let now = Ref(0.0)
  s.set_clock(() => now.val)
  let field = otp_field(s)
  assert_eq(otp_shown(s), "____")
  assert_eq(s.focus(field.id, true), [@element.EmittedEvent::focus()])
  assert_eq(otp_shown(s), "[|]___")
  now.val = 500.0
  ignore(s.tick_timers(now.val))
  assert_eq(otp_shown(s), "[_]___")
  now.val = 1000.0
  ignore(s.tick_timers(now.val))
  assert_eq(otp_shown(s), "[|]___")
  // An edit shows the caret in the next cell and holds it.
  now.val = 1200.0
  ignore(s.change_text(field.id, "1"))
  assert_eq(otp_shown(s), "1[|]__")
  now.val = 1500.0
  ignore(s.tick_timers(now.val))
  assert_eq(otp_shown(s), "1[_]__")
  // Full, the last cell keeps the focus and no caret shows.
  ignore(s.change_text(field.id, "1234"))
  assert_eq(otp_shown(s), "123[4]")
  assert_eq(s.focus(field.id, false), [@element.EmittedEvent::blur()])
  assert_eq(otp_shown(s), "1234")
}

///|
test "otp: masked cells show bullets; groups split the cells" {
  let s = otp_surface([
    ("value", @element.String("1234")),
    ("masked", @element.Bool(true)),
    ("groups", @element.Number(2.0)),
  ])
  assert_eq(otp_shown(s), "\u{2022}\u{2022}\u{2022}\u{2022}__")
  let groups = otp_root(s).parts().filter(p => p.kind == View)
  assert_eq(groups.map(g => g.parts().length()), [3, 3])
  ignore(s.set_prop(93, "length", Some(@element.Number(4.0))))
  let groups = otp_root(s).parts().filter(p => p.kind == View)
  assert_eq(groups.map(g => g.parts().length()), [2, 2])
}

///|
test "otp: disabled takes no edits and no focus; the focus method focuses" {
  let s = otp_surface([("disabled", @element.Bool(true))])
  let field = otp_field(s)
  assert_eq(s.change_text(field.id, "1"), (false, []))
  assert_true(otp_cells(s).iter().all(c => c.disabled))
  let inst = s.nodes.get(93).unwrap()
  ignore(s.take_ops())
  ignore(inst.call_method("focus", []))
  assert_false(s.take_ops().iter().any(op => op is Focus(..)))
  ignore(s.set_prop(93, "disabled", Some(@element.Bool(false))))
  ignore(inst.call_method("focus", []))
  assert_true(s.take_ops().iter().any(op => op is Focus(id~) && id == field.id))
  let spec = @element.OtpInput::component_spec()
  assert_true(spec.has_event("complete"))
  assert_true(spec.has_event("focus"))
}

///|
test "otp: the field is secure while masked and its caret stays at the end" {
  let s = otp_surface([])
  let field = otp_field(s)
  ignore(s.take_ops())
  ignore(s.set_prop(93, "masked", Some(@element.Bool(true))))
  assert_true(
    s
    .take_ops()
    .iter()
    .any(op => op is SetInputOption(id=i, option=Secure(true)) && i == field.id),
  )
  ignore(s.change_text(field.id, "12"))
  ignore(s.take_ops())
  // A caret the user moved into the code goes back to its end.
  assert_eq(s.selection_change(field.id, 0, 1), (true, []))
  assert_eq(s.take_ops(), [
    @element.TreeOp::SetSelection(id=field.id, start=2, end=2),
  ])
  assert_eq(s.selection_change(field.id, 2, 2), (true, []))
  assert_eq(s.take_ops(), [])
  // A letter the field dropped: the code comes back, the caret at its end.
  ignore(s.change_text(field.id, "12a"))
  assert_true(
    s
    .take_ops()
    .iter()
    .any(op => op is SetSelection(id=i, start=2, end=2) && i == field.id),
  )
}
