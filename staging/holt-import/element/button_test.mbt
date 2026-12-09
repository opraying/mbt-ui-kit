///|
test "button press emits when enabled" {
  let props = @element.ButtonProps::default()
  assert_eq(props.disabled.peek(), false)
  let cx = @element.Scope::new()
  let el = @element.Button::view(props, cx)
  assert_eq(el.kind, @element.View)
  assert_eq(el.disabled, false)
  assert_eq(el.listens_press, true)
  assert_eq(@element.Button::press(props), Some(@element.Press))
  assert_eq(@element.Press.name(), "press")
  assert_true(el.deliver_press(cx.graph))
  assert_eq(cx.take(), [@element.EmittedEvent::press()])
}

///|
test "button disabled swallows press" {
  let props : @element.ButtonProps = {
    ..@element.ButtonProps::default(),
    disabled: @element.Prop::value(true),
  }
  let cx = @element.Scope::new()
  let el = @element.Button::view(props, cx)
  assert_eq(el.disabled, true)
  assert_eq(el.listens_press, true)
  assert_eq(@element.Button::press(props), None)
  assert_false(el.deliver_press(cx.graph))
  assert_eq(cx.take().length(), 0)
}

///|
test "button disabled bound to an app signal follows it without a re-view" {
  let g = @reactive.Graph::new()
  let off = g.signal(false)
  let cx = @element.Scope::new(graph=g)
  let el = @element.Button::view(
    {
      ..@element.ButtonProps::default(),
      disabled: @element.Prop::bound(g, () => off.get()),
    },
    cx,
  )
  assert_eq(el.disabled, false)
  // The bindings that read `disabled` (the state, the stop of the focus)
  // write again; the view does not run again.
  let mounted = el.writes
  ignore(off.set(true))
  assert_eq(el.disabled, true)
  assert_eq(el.writes, mounted + 2)
  assert_false(el.deliver_press(g))
}
