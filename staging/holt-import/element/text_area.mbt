///|
/// `TextArea`: multiline unstyled text. Same
/// controlled Change(String) contract as TextField; role is static text
/// until a dedicated multiline AX role is wired.

///|
pub(all) struct TextArea {
  mark : Unit
}

///|
pub fn TextArea::new() -> TextArea {
  { mark: (), }
}

///|
pub fn TextArea::component_spec() -> ComponentSpec {
  text_field_component_spec("element::TextArea", "TextArea")
}

///|
pub fn TextArea::view(props : TextFieldProps, cx : Scope) -> Element {
  text_field_view(props, cx, @core.AX_ROLE_TEXT).input_option(Multiline(true))
}

///|
pub fn TextArea::press(props : TextFieldProps) -> TextFieldEvent? {
  props.press()
}

///|
pub fn TextArea::register(reg : Registry) -> Result[Unit, String] {
  reg.register(TextArea::new())
}

///|
pub impl Component for TextArea with fn spec() -> ComponentSpec {
  TextArea::component_spec()
}

///|
pub impl Component for TextArea with fn view(props : Props, cx : Scope) -> Element {
  TextArea::view(text_field_props(props), cx)
}
