///|
test "color field default value #000000" {
  let reg = @element.Registry::new()
  match @element.ColorField::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("ColorField") {
    Err(e) => fail(e)
    Ok(inst) => {
      assert_eq(inst.spec.js_name, "ColorField")
      assert_eq(inst.spec.name, "element::ColorField")
      assert_eq(inst.element.value, Some(@element.String("#000000")))
      assert_eq(inst.element.text, "#000000")
      assert_eq(inst.element.role, @core.AX_ROLE_TEXT)
      assert_eq(inst.element.focusable, true)
    }
  }
}

///|
test "color field typing RRGGBB emits #RRGGBB and uncontrolled value updates" {
  let reg = @element.Registry::new()
  match @element.ColorField::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("ColorField") {
    Err(e) => fail(e)
    Ok(inst) => {
      let root = inst.element.id
      assert_eq(inst.key_at(root, "F"), [])
      assert_eq(inst.element.text, "F")
      assert_eq(inst.key_at(root, "F"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.key_at(root, "0"), [
        @element.EmittedEvent::change_string("#FF0000"),
      ])
      assert_eq(inst.element.value, Some(@element.String("#FF0000")))
      assert_eq(inst.element.text, "#FF0000")
    }
  }
}

///|
test "color field #RGB expands: typing F00 emits #FF0000" {
  let reg = @element.Registry::new()
  match @element.ColorField::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("ColorField") {
    Err(e) => fail(e)
    Ok(inst) => {
      let root = inst.element.id
      assert_eq(inst.key_at(root, "#"), [])
      assert_eq(inst.key_at(root, "F"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.element.text, "#F00")
      assert_eq(inst.key_at(root, "Enter"), [
        @element.EmittedEvent::change_string("#FF0000"),
      ])
      assert_eq(inst.element.value, Some(@element.String("#FF0000")))
      assert_eq(@element.ColorField::parse("#F00"), Some("#FF0000"))
      assert_eq(@element.ColorField::parse("F00"), Some("#FF0000"))
    }
  }
}

///|
test "color field controlled value stays on the prop while emitting change_string" {
  let reg = @element.Registry::new()
  match @element.ColorField::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("ColorField") {
    Err(e) => fail(e)
    Ok(inst) => {
      assert_eq(
        inst.set_prop("value", Some(@element.String("#00FF00"))),
        Ok(true),
      )
      assert_eq(inst.element.value, Some(@element.String("#00FF00")))
      let root = inst.element.id
      assert_eq(inst.key_at(root, "F"), [])
      assert_eq(inst.key_at(root, "F"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.key_at(root, "0"), [
        @element.EmittedEvent::change_string("#FF0000"),
      ])
      assert_eq(inst.element.value, Some(@element.String("#00FF00")))
      assert_eq(inst.element.text, "#00FF00")
    }
  }
}

///|
test "color field disabled key emits nothing" {
  let reg = @element.Registry::new()
  match @element.ColorField::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("ColorField") {
    Err(e) => fail(e)
    Ok(inst) => {
      assert_eq(inst.set_prop("disabled", Some(@element.Bool(true))), Ok(true))
      assert_eq(inst.element.disabled, true)
      assert_eq(inst.key_at(inst.element.id, "F"), [])
      assert_eq(inst.key_at(inst.element.id, "#"), [])
      assert_eq(inst.key_at(inst.element.id, "Enter"), [])
      assert_eq(inst.take_events(), [])
      assert_eq(inst.element.value, Some(@element.String("#000000")))
    }
  }
}

///|
test "color field Backspace then an incomplete draft does not emit" {
  let reg = @element.Registry::new()
  match @element.ColorField::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("ColorField") {
    Err(e) => fail(e)
    Ok(inst) => {
      let root = inst.element.id
      assert_eq(inst.key_at(root, "F"), [])
      assert_eq(inst.key_at(root, "F"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.key_at(root, "0"), [])
      assert_eq(inst.element.text, "FF000")
      assert_eq(inst.key_at(root, "Backspace"), [])
      assert_eq(inst.element.text, "FF00")
      assert_eq(inst.take_events(), [])
      assert_eq(inst.element.value, Some(@element.String("FF00")))
      assert_eq(inst.key_at(root, "Enter"), [])
      assert_eq(inst.take_events(), [])
      assert_eq(inst.element.value, Some(@element.String("#000000")))
      assert_eq(inst.element.text, "#000000")
    }
  }
}
