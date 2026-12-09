///|
test "text field spec uses Text value types and change event" {
  let spec = @element.TextField::component_spec()
  assert_eq(spec.name, "element::TextField")
  assert_eq(spec.js_name, "TextField")
  assert_eq(spec.has_prop("value"), true)
  assert_eq(spec.has_prop("disabled"), true)
  assert_eq(spec.has_prop("placeholder"), true)
  assert_eq(spec.has_prop("children"), true)
  assert_eq(spec.has_event("change"), true)
  let value_props = spec.props.filter(p => p.name == "value")
  assert_eq(value_props.length(), 1)
  assert_eq(value_props[0].optional, true)
  assert_eq(value_props[0].ty, @element.Text)
  let change_events = spec.events.filter(e => e.name == "change")
  assert_eq(change_events.length(), 1)
  assert_eq(change_events[0].payload, @element.Text)
  let search = @element.SearchField::component_spec()
  assert_eq(search.js_name, "SearchField")
  assert_eq(search.has_event("change"), true)
  let secure = @element.SecureField::component_spec()
  assert_eq(secure.js_name, "SecureField")
  let surface = match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
  let dts = surface.ts_declarations()
  assert_true(dts.contains("export interface TextFieldProps"))
  assert_true(dts.contains("value?: string | undefined;"))
  assert_true(dts.contains("placeholder?: string | undefined;"))
  assert_true(dts.contains("onChange?: ((value: string) => void) | undefined;"))
  assert_true(dts.contains("export const SearchField"))
  assert_true(dts.contains("export const SecureField"))
}

///|
test "text field set_prop updates text and press emits change_string" {
  let surface = match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
  assert_eq(surface.is_registered("TextField"), true)
  assert_eq(surface.is_registered("SearchField"), true)
  assert_eq(surface.is_registered("SecureField"), true)
  match surface.create(5, "TextField") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  ignore(surface.take_ops())
  assert_eq(surface.string_value(5), "")
  match surface.set_prop(5, "value", Some(@element.String("hello"))) {
    Err(e) => fail(e)
    Ok(changed) => assert_eq(changed, true)
  }
  assert_eq(surface.string_value(5), "hello")
  assert_eq(surface.take_ops(), [SetText(id=5, text="hello")])
  assert_eq(surface.press(5), [@element.EmittedEvent::change_string("hello")])
  // Controlled: press does not write value.
  assert_eq(surface.string_value(5), "hello")
  match surface.set_prop(5, "value", Some(@element.String("world"))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.string_value(5), "world")
  assert_eq(surface.take_ops(), [SetText(id=5, text="world")])
}

///|
test "text field disabled swallows change; search uses search role" {
  let props : @element.TextFieldProps = {
    ..@element.TextFieldProps::default(),
    value: @element.Prop::value(Some("x")),
    disabled: @element.Prop::value(true),
  }
  assert_eq(@element.TextField::press(props), None)
  let cx = @element.Scope::new()
  let text = @element.TextField::view(
    {
      ..@element.TextFieldProps::default(),
      value: @element.Prop::value(Some("hi")),
    },
    cx,
  )
  assert_eq(text.role, @core.AX_ROLE_TEXT)
  assert_eq(text.value, Some(@element.String("hi")))
  assert_eq(text.text, "hi")
  let search = @element.SearchField::view(
    @element.TextFieldProps::default(),
    @element.Scope::new(),
  )
  assert_eq(search.role, @core.AX_ROLE_SEARCH)
  let secure = @element.SecureField::view(
    @element.TextFieldProps::default(),
    @element.Scope::new(),
  )
  assert_eq(secure.role, @core.AX_ROLE_TEXT)
}
