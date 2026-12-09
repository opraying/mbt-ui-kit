///|
test "component surface create Button press and destroy" {
  let surface = match @element.ComponentSurface::with_button() {
    Err(e) => fail(e)
    Ok(s) => s
  }
  assert_eq(surface.is_registered("Button"), true)
  assert_eq(surface.is_registered("element::Button"), true)
  assert_eq(surface.is_registered("Switch"), false)
  assert_eq(surface.len(), 0)
  match surface.create(1, "Button") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.len(), 1)
  assert_eq(surface.contains(1), true)
  match surface.spec_of(1) {
    None => fail("missing spec")
    Some(spec) => {
      assert_eq(spec.js_name, "Button")
      assert_eq(spec.name, "element::Button")
    }
  }
  assert_eq(surface.press(1), [
    @element.EmittedEvent::{
      name: "press",
      checked: None,
      number: None,
      string: None,
      json: None,
    },
  ])
  assert_eq(surface.destroy(1), true)
  assert_eq(surface.contains(1), false)
  assert_eq(surface.press(1).length(), 0)
  assert_eq(surface.destroy(1), false)
}

///|
test "component surface disabled swallows press then fires when enabled" {
  let surface = match @element.ComponentSurface::with_button() {
    Err(e) => fail(e)
    Ok(s) => s
  }
  match surface.create(7, "element::Button") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.set_prop(7, "disabled", Some(@element.Bool(true))) {
    Err(e) => fail(e)
    Ok(changed) => assert_eq(changed, true)
  }
  assert_eq(surface.disabled(7), true)
  assert_eq(surface.press(7).length(), 0)
  match surface.set_prop(7, "disabled", Some(@element.Bool(false))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.press(7), [
    @element.EmittedEvent::{
      name: "press",
      checked: None,
      number: None,
      string: None,
      json: None,
    },
  ])
  match surface.set_prop(7, "href", Some(@element.Bool(false))) {
    Ok(_) => fail("expected unknown prop")
    Err(e) => assert_eq(e, "unknown prop `href`")
  }
  match surface.create(7, "Button") {
    Ok(_) => fail("expected duplicate id")
    Err(e) => assert_eq(e, "component node `7` exists already")
  }
  match surface.create(8, "Switch") {
    Ok(_) => fail("expected unknown")
    Err(e) => assert_eq(e, "unknown component `Switch`")
  }
  match surface.set_prop(9, "disabled", Some(@element.Bool(true))) {
    Ok(_) => fail("expected unknown node")
    Err(e) => assert_eq(e, "unknown component node `9`")
  }
}

///|
test "component surface Checkbox and Switch change then disabled" {
  let surface = match @element.ComponentSurface::with_controls() {
    Err(e) => fail(e)
    Ok(s) => s
  }
  assert_eq(surface.is_registered("Button"), true)
  assert_eq(surface.is_registered("Checkbox"), true)
  assert_eq(surface.is_registered("Switch"), true)
  assert_eq(surface.is_registered("element::Switch"), true)
  assert_eq(surface.is_registered("Slider"), true)
  assert_eq(surface.is_registered("Scroll"), true)
  assert_eq(surface.is_registered("List"), true)
  assert_eq(surface.is_registered("TextField"), true)
  assert_eq(surface.is_registered("SearchField"), true)
  assert_eq(surface.is_registered("SecureField"), true)
  assert_eq(surface.is_registered("TextArea"), true)
  assert_eq(surface.is_registered("Radio"), true)
  assert_eq(surface.is_registered("Stepper"), true)
  assert_eq(surface.is_registered("ColorWell"), true)
  assert_eq(surface.is_registered("DatePicker"), true)
  match surface.create(1, "Checkbox") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.spec_of(1) {
    None => fail("missing Checkbox spec")
    Some(spec) => {
      assert_eq(spec.js_name, "Checkbox")
      assert_eq(spec.has_event("change"), true)
    }
  }
  assert_eq(surface.checked(1), false)
  assert_eq(surface.press(1), [
    @element.EmittedEvent::{
      name: "change",
      checked: Some(true),
      number: None,
      string: None,
      json: None,
    },
  ])
  assert_eq(surface.checked(1), false)
  match surface.set_prop(1, "checked", Some(@element.Bool(true))) {
    Err(e) => fail(e)
    Ok(changed) => assert_eq(changed, true)
  }
  assert_eq(surface.checked(1), true)
  assert_eq(surface.press(1), [
    @element.EmittedEvent::{
      name: "change",
      checked: Some(false),
      number: None,
      string: None,
      json: None,
    },
  ])
  assert_eq(surface.checked(1), true)
  match surface.create(2, "Switch") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.set_prop(2, "disabled", Some(@element.Bool(true))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.press(2).length(), 0)
  match surface.set_prop(2, "disabled", Some(@element.Bool(false))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.press(2), [
    @element.EmittedEvent::{
      name: "change",
      checked: Some(true),
      number: None,
      string: None,
      json: None,
    },
  ])
  match surface.create(3, "Slider") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.own_is_controlled(3), false)
  assert_eq(surface.key_down(3, "ArrowRight")[0], @element.EmittedEvent::{
    name: "change",
    checked: None,
    number: Some(1.0),
    string: None,
    json: None,
  })
  assert_eq(surface.number_value(3), 1.0)
  assert_eq(surface.destroy(1), true)
  assert_eq(surface.contains(1), false)
}
