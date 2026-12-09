///|
test "checkbox change emits next checked when enabled" {
  let props = @element.CheckboxProps::default()
  let cx = @element.Scope::new()
  let el = @element.Checkbox::view(props, cx)
  assert_eq(el.kind, @element.View)
  assert_eq(el.disabled, false)
  assert_eq(el.value, Some(@element.Bool(false)))
  assert_eq(el.listens_press, true)
  match @element.Checkbox::press(props) {
    None => fail("expected Change")
    Some(ev) => {
      assert_eq(ev.name(), "change")
      assert_eq(ev.checked(), true)
      assert_eq(ev, @element.Change(true))
    }
  }
  let checked_props : @element.CheckboxProps = {
    ..@element.CheckboxProps::default(),
    checked: @element.Prop::value(true),
    disabled: @element.Prop::value(false),
  }
  match @element.Checkbox::press(checked_props) {
    None => fail("expected Change from checked")
    Some(ev) => assert_eq(ev.checked(), false)
  }
}

///|
test "checkbox disabled swallows change" {
  let props : @element.CheckboxProps = {
    ..@element.CheckboxProps::default(),
    checked: @element.Prop::value(false),
    disabled: @element.Prop::value(true),
  }
  let cx = @element.Scope::new()
  let el = @element.Checkbox::view(props, cx)
  assert_eq(el.disabled, true)
  assert_eq(el.listens_press, true)
  assert_eq(@element.Checkbox::press(props), None)
  assert_false(el.deliver_press(cx.graph))
}

///|
test "checkbox bound to an app signal closes the controlled change loop" {
  // A MoonBit app drives a MoonBit control with its own signal: the press emits only.
  let g = @reactive.Graph::new()
  let on = g.signal(false)
  let cx = @element.Scope::new(graph=g)
  let el = @element.Checkbox::view(
    {
      ..@element.CheckboxProps::default(),
      checked: @element.Prop::bound(g, () => on.get()),
      disabled: @element.Prop::value(false),
    },
    cx,
  )
  assert_true(el.deliver_press(g))
  assert_eq(cx.take(), [@element.EmittedEvent::change(true)])
  assert_eq(on.peek(), false)
  assert_eq(el.value, Some(@element.Bool(false)))
  ignore(on.set(true))
  assert_eq(el.value, Some(@element.Bool(true)))
  assert_true(el.deliver_press(g))
  assert_eq(cx.take(), [@element.EmittedEvent::change(false)])
}
