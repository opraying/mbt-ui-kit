///|
test "switch change emits opposite checked when enabled" {
  let props = @element.SwitchProps::default()
  let el = @element.Switch::view(props, @element.Scope::new())
  assert_eq(el.kind, @element.View)
  assert_eq(el.disabled, false)
  assert_eq(el.listens_press, true)
  match @element.Switch::press(props) {
    None => fail("expected Change")
    Some(ev) => {
      assert_eq(ev.name(), "change")
      assert_eq(ev.checked(), true)
      assert_eq(ev, @element.Change(true))
    }
  }
  let on_props : @element.SwitchProps = {
    ..@element.SwitchProps::default(),
    checked: @element.Prop::value(true),
    disabled: @element.Prop::value(false),
  }
  match @element.Switch::press(on_props) {
    None => fail("expected Change from on")
    Some(ev) => assert_eq(ev.checked(), false)
  }
}

///|
test "switch disabled swallows change" {
  let props : @element.SwitchProps = {
    ..@element.SwitchProps::default(),
    checked: @element.Prop::value(true),
    disabled: @element.Prop::value(true),
  }
  let el = @element.Switch::view(props, @element.Scope::new())
  assert_eq(el.disabled, true)
  assert_eq(el.listens_press, true)
  assert_eq(@element.Switch::press(props), None)
}
