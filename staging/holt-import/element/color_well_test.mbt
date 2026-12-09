///|
test "color well spec uses Text value types and change event" {
  let spec = @element.ColorWell::component_spec()
  assert_eq(spec.name, "element::ColorWell")
  assert_eq(spec.js_name, "ColorWell")
  assert_eq(spec.has_prop("value"), true)
  assert_eq(spec.has_prop("disabled"), true)
  assert_eq(spec.has_prop("children"), true)
  assert_eq(spec.has_event("change"), true)
  let value_props = spec.props.filter(p => p.name == "value")
  assert_eq(value_props.length(), 1)
  assert_eq(value_props[0].optional, true)
  assert_eq(value_props[0].ty, @element.Text)
  let change_events = spec.events.filter(e => e.name == "change")
  assert_eq(change_events.length(), 1)
  assert_eq(change_events[0].payload, @element.Text)
  let surface = match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
  let dts = surface.ts_declarations()
  assert_true(dts.contains("export interface ColorWellProps"))
  assert_true(dts.contains("value?: string | undefined;"))
  assert_true(dts.contains("onChange?: ((value: string) => void) | undefined;"))
  assert_true(dts.contains("export const ColorWell"))
}

///|
test "color well set_prop updates value and press emits change_string" {
  let surface = match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
  assert_eq(surface.is_registered("ColorWell"), true)
  match surface.create(13, "ColorWell") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.string_value(13), "")
  match surface.set_prop(13, "value", Some(@element.String("#ff0000"))) {
    Err(e) => fail(e)
    Ok(changed) => assert_eq(changed, true)
  }
  assert_eq(surface.string_value(13), "#ff0000")
  assert_eq(surface.press(13), [@element.EmittedEvent::change_string("#ff0000")])
  // Controlled: press does not write value.
  assert_eq(surface.string_value(13), "#ff0000")
  match surface.set_prop(13, "value", Some(@element.String("#00ff00"))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.string_value(13), "#00ff00")
}

///|
test "color well disabled swallows change; role is button" {
  let props : @element.ColorWellProps = {
    ..@element.ColorWellProps::default(),
    value: @element.Prop::value(Some("#abc")),
    disabled: @element.Prop::value(true),
  }
  assert_eq(@element.ColorWell::press(props), None)
  let cx = @element.Scope::new()
  let el = @element.ColorWell::view(
    {
      ..@element.ColorWellProps::default(),
      value: @element.Prop::value(Some("#abc")),
    },
    cx,
  )
  assert_eq(el.role, @core.AX_ROLE_BUTTON)
  assert_eq(el.value, Some(@element.String("#abc")))
  assert_true(el.deliver_press(cx.graph))
  assert_eq(cx.take(), [@element.EmittedEvent::change_string("#abc")])
}
