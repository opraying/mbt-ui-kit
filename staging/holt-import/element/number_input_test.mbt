///|
/// The decrement button, the field and the increment button.
fn number_input_parts(
  inst : @element.Instance,
) -> (@element.Element, @element.Element, @element.Element) raise {
  let parts = inst.element.parts()
  assert_eq(parts.length(), 3)
  (parts[0], parts[1], parts[2])
}

///|
fn number_input_surface(
  id : Int32,
) -> (@element.ComponentSurface, @element.Instance) raise {
  let s = @element.ComponentSurface::empty()
  match @element.NumberInput::register(s.registry) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.create(id, "NumberInput") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  (s, s.nodes.get(id).unwrap())
}

///|
fn number_input_null(name : String) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json(name, Json::null())
}

///|
fn number_input_submit(v : Double) -> @element.EmittedEvent {
  { name: "submit", checked: None, number: Some(v), string: None, json: None, }
}

///|
test "number input starts empty; buttons step and stop at the bounds" {
  let (s, inst) = number_input_surface(90)
  assert_eq(inst.spec.js_name, "NumberInput")
  assert_eq(inst.spec.name, "element::NumberInput")
  let (dec, field, inc) = number_input_parts(inst)
  assert_eq(field.kind, @element.ElKind::Input)
  assert_eq(field.text, "")
  assert_eq(inst.element.value, None)
  // From empty: from 0.
  assert_eq(s.press(inc.id), [@element.EmittedEvent::change_number(1.0)])
  assert_eq(field.text, "1")
  assert_eq(inst.element.value, Some(@element.Number(1.0)))
  assert_eq(s.press(dec.id), [@element.EmittedEvent::change_number(0.0)])
  assert_eq(field.text, "0")
  ignore(s.set_prop(90, "min", Some(@element.Number(0.0))))
  ignore(s.set_prop(90, "max", Some(@element.Number(2.0))))
  ignore(s.set_prop(90, "step", Some(@element.Number(5.0))))
  // At min the decrement does nothing and is disabled.
  assert_true(dec.disabled)
  assert_eq(s.press(dec.id), [])
  assert_eq(s.press(inc.id), [@element.EmittedEvent::change_number(2.0)])
  assert_eq(field.text, "2")
  assert_true(inc.disabled)
  assert_false(dec.disabled)
  assert_eq(s.press(inc.id), [])
  assert_eq(s.press(dec.id), [@element.EmittedEvent::change_number(0.0)])
}

///|
test "number input non-positive step becomes 1; keys step and page from the field" {
  let (s, inst) = number_input_surface(91)
  ignore(s.set_prop(91, "step", Some(@element.Number(0.0))))
  let (_, field, _) = number_input_parts(inst)
  assert_eq(@element.NumberInput::effective_step(0.0), 1.0)
  assert_eq(@element.NumberInput::effective_step(-2.0), 1.0)
  assert_eq(
    s.key(field.id, "ArrowUp", repeat=true),
    (true, [@element.EmittedEvent::change_number(1.0)]),
  )
  assert_eq(
    s.key(field.id, "PageUp", repeat=true),
    (true, [@element.EmittedEvent::change_number(11.0)]),
  )
  assert_eq(
    s.key(field.id, "PageDown"),
    (true, [@element.EmittedEvent::change_number(1.0)]),
  )
  assert_eq(
    s.key(field.id, "ArrowDown"),
    (true, [@element.EmittedEvent::change_number(0.0)]),
  )
  // Home / End stay the field's.
  assert_eq(s.key(field.id, "Home").0, false)
}

///|
test "number input steps keep the decimals without float noise" {
  let (s, inst) = number_input_surface(92)
  ignore(s.set_prop(92, "step", Some(@element.Number(0.1))))
  ignore(s.set_prop(92, "max", Some(@element.Number(100.0))))
  let (_, field, inc) = number_input_parts(inst)
  assert_eq(s.change_text(field.id, "0.2").0, true)
  assert_eq(s.press(inc.id), [@element.EmittedEvent::change_number(0.3)])
  assert_eq(field.text, "0.3")
  // The text's decimals stay; a bound's are taken.
  assert_eq(
    s.change_text(field.id, "99.95"),
    (true, [@element.EmittedEvent::change_number(99.95)]),
  )
  assert_eq(s.press(inc.id), [@element.EmittedEvent::change_number(100.0)])
  assert_eq(field.text, "100.00")
  // Page Up: ten steps of 0.1 is 1.
  ignore(s.set_prop(92, "max", None))
  assert_eq(s.change_text(field.id, "0.5").0, true)
  assert_eq(
    s.key(field.id, "PageUp"),
    (true, [@element.EmittedEvent::change_number(1.5)]),
  )
}

///|
test "number input controlled: a step emits only; the app's value shows" {
  let (s, inst) = number_input_surface(93)
  ignore(s.set_prop(93, "value", Some(@element.Number(5.0))))
  ignore(s.set_prop(93, "max", Some(@element.Number(10.0))))
  let (_, field, inc) = number_input_parts(inst)
  assert_eq(field.text, "5")
  assert_eq(inst.element.value, Some(@element.Number(5.0)))
  assert_eq(s.press(inc.id), [@element.EmittedEvent::change_number(6.0)])
  assert_eq(field.text, "5")
  ignore(s.set_prop(93, "value", Some(@element.Number(6.0))))
  assert_eq(field.text, "6")
  assert_eq(inst.element.value, Some(@element.Number(6.0)))
  // What the user types stays while the app follows it.
  assert_eq(
    s.change_text(field.id, "7."),
    (true, [@element.EmittedEvent::change_number(7.0)]),
  )
  ignore(s.set_prop(93, "value", Some(@element.Number(7.0))))
  assert_eq(field.text, "7.")
  // The app's null is an empty field.
  ignore(s.set_prop(93, "value", None))
  assert_eq(field.text, "")
  assert_eq(inst.element.value, None)
}

///|
test "number input disabled takes no steps" {
  let (s, inst) = number_input_surface(94)
  ignore(s.set_prop(94, "disabled", Some(@element.Bool(true))))
  assert_eq(inst.element.disabled, true)
  let (dec, field, inc) = number_input_parts(inst)
  assert_eq(s.press(inc.id), [])
  assert_eq(s.press(dec.id), [])
  assert_eq(s.key(field.id, "ArrowUp").1, [])
  assert_eq(s.accessibility_action(inst.element.id, "increment").1, [])
  assert_eq(field.text, "")
}

///|
test "number input readonly refuses edits and steps" {
  let (s, inst) = number_input_surface(95)
  ignore(s.set_prop(95, "default_value", Some(@element.Number(3.0))))
  ignore(s.set_prop(95, "readonly", Some(@element.Bool(true))))
  let (dec, field, inc) = number_input_parts(inst)
  assert_eq(field.text, "3")
  assert_true(inc.disabled)
  assert_true(dec.disabled)
  ignore(s.take_ops())
  assert_eq(s.change_text(field.id, "4"), (true, []))
  assert_eq(field.text, "3")
  assert_true(s.take_ops().contains(SetText(id=field.id, text="3")))
  assert_eq(s.key(field.id, "ArrowUp").1, [])
}

///|
test "number input typing reports numbers; Return and blur hold them to the range" {
  let (s, inst) = number_input_surface(96)
  let (_, field, _) = number_input_parts(inst)
  assert_eq(
    s.change_text(field.id, "12"),
    (true, [@element.EmittedEvent::change_number(12.0)]),
  )
  assert_eq(inst.element.value, Some(@element.Number(12.0)))
  assert_eq(s.submit(field.id, "12"), (true, [number_input_submit(12.0)]))
  // Return is the field's submit alone: an Enter key does not submit again.
  assert_eq(s.key(field.id, "Enter").1, [])
  // Return in the field, held to `max`.
  ignore(s.set_prop(96, "max", Some(@element.Number(20.0))))
  assert_eq(
    s.change_text(field.id, "35"),
    (true, [@element.EmittedEvent::change_number(35.0)]),
  )
  assert_eq(
    s.submit(field.id, "35"),
    (
      true,
      [@element.EmittedEvent::change_number(20.0), number_input_submit(20.0)],
    ),
  )
  assert_eq(field.text, "20")
  // On the way to a number: none, and it stays.
  assert_eq(s.change_text(field.id, "-"), (true, [number_input_null("change")]))
  assert_eq(inst.element.value, None)
  assert_eq(s.focus(field.id, false), [@element.EmittedEvent::blur()])
  assert_eq(field.text, "-")
  // Leaving the field holds a typed number to the range.
  assert_eq(
    s.change_text(field.id, "50"),
    (true, [@element.EmittedEvent::change_number(50.0)]),
  )
  assert_eq(s.focus(field.id, true), [@element.EmittedEvent::focus()])
  assert_eq(s.focus(field.id, false), [
    @element.EmittedEvent::change_number(20.0),
    @element.EmittedEvent::blur(),
  ])
  assert_eq(field.text, "20")
}

///|
test "number input puts back an edit that is no number; other keyboards' digits read" {
  let (s, inst) = number_input_surface(97)
  let (_, field, _) = number_input_parts(inst)
  assert_eq(
    s.change_text(field.id, "12"),
    (true, [@element.EmittedEvent::change_number(12.0)]),
  )
  ignore(s.take_ops())
  assert_eq(s.change_text(field.id, "12a"), (true, []))
  assert_eq(field.text, "12")
  assert_true(s.take_ops().contains(SetText(id=field.id, text="12")))
  // Full-width digits and a decimal comma are made ASCII.
  assert_eq(
    s.change_text(field.id, "１,５"),
    (true, [@element.EmittedEvent::change_number(1.5)]),
  )
  assert_eq(field.text, "1.5")
}

///|
test "number input follows default_value until the user edits" {
  let (s, inst) = number_input_surface(98)
  let (_, field, inc) = number_input_parts(inst)
  ignore(s.set_prop(98, "default_value", Some(@element.Number(4.0))))
  assert_eq(field.text, "4")
  assert_eq(s.press(inc.id), [@element.EmittedEvent::change_number(5.0)])
  ignore(s.set_prop(98, "default_value", Some(@element.Number(9.0))))
  assert_eq(field.text, "5")
}

///|
test "number input screen readers: value text and increment / decrement" {
  let (s, inst) = number_input_surface(99)
  ignore(s.set_prop(99, "min", Some(@element.Number(0.0))))
  let (_, field, _) = number_input_parts(inst)
  let root = inst.element.id
  assert_eq(inst.element.role, @core.AX_ROLE_SPINBUTTON)
  assert_eq(
    s.accessibility_action(root, "increment"),
    (true, [@element.EmittedEvent::change_number(1.0)]),
  )
  assert_eq(field.text, "1")
  assert_eq(
    s.accessibility_action(root, "decrement"),
    (true, [@element.EmittedEvent::change_number(0.0)]),
  )
  // At min a decrement does nothing.
  assert_eq(s.accessibility_action(root, "decrement").1, [])
}

///|
test "number input controls_right puts both buttons in a column after the field" {
  let reg = @element.Registry::new()
  let cx = @element.Scope::new(graph=reg.graph)
  let el = @element.NumberInput::view(
    {
      ..@element.NumberInputProps::default(),
      controls_right: @element.Prop::value(true),
    },
    cx,
  )
  let parts = el.parts()
  assert_eq(parts.length(), 2)
  assert_eq(parts[0].kind, @element.ElKind::Input)
  assert_eq(parts[1].parts().length(), 2)
}
