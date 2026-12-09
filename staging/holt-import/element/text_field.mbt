///|
/// `TextField` / `SearchField` / `SecureField`: unstyled text controls. Shared props `value`
/// `disabled`, `placeholder`, children slot; `change` carries Text.
/// Controlled: press only emits `Change(shown)` (keyboard path deferred)
/// the app writes `value` back and the binding updates SetText / `.value`.

///|
pub(all) struct TextFieldProps {
  /// App-owned string when set (`Some`). `None` ⇒ empty shown text.
  value : Prop[String?]
  /// No presses; `disabled:` styles apply.
  disabled : Prop[Bool]
  /// Hint string (spec / guest only in S1; not projected onto the element).
  placeholder : Prop[String?]
  /// VoiceOver label.
  accessibility_label : Prop[String?]
}

///|
pub fn TextFieldProps::default() -> TextFieldProps {
  {
    value: Prop::value(None),
    disabled: Prop::value(false),
    placeholder: Prop::value(None),
    accessibility_label: Prop::value(None),
  }
}

///|
/// Events of the text-like fields.
#derive(Eq, Debug)
pub(all) enum TextFieldEvent {
  Change(String)
}

///|
pub fn TextFieldEvent::name(self : TextFieldEvent) -> String {
  match self {
    Change(_) => "change"
  }
}

///|
pub fn TextFieldEvent::text(self : TextFieldEvent) -> String {
  match self {
    Change(s) => s
  }
}

///|
fn text_field_props(props : Props) -> TextFieldProps {
  {
    value: props.string_prop("value"),
    disabled: props.bool("disabled"),
    placeholder: props.string_prop("placeholder"),
    accessibility_label: props.string_prop("accessibilityLabel"),
  }
}

///|
fn text_field_component_spec(name : String, js_name : String) -> ComponentSpec {
  {
    name,
    js_name,
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("placeholder", optional=true, ty=Text),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      // Editor settings the host applies to the native input
      // (`host` `input_option_of_prop`); the element ignores them.
      PropSpec::value("maxLength", optional=true, ty=Number),
      PropSpec::value("textAlign", optional=true, ty=Text),
      PropSpec::value("placeholderTextColor", optional=true, ty=Text),
      PropSpec::value("caretColor", optional=true, ty=Text),
      PropSpec::value("selectionColor", optional=true, ty=Text),
      PropSpec::value("caretHidden", optional=true, ty=Bool),
      PropSpec::value("autoCorrect", optional=true, ty=Bool),
      PropSpec::value("spellCheck", optional=true, ty=Bool),
      PropSpec::value("submitBehavior", optional=true, ty=Text),
      PropSpec::value("blurOnSubmit", optional=true, ty=Bool),
      PropSpec::value("selectTextOnFocus", optional=true, ty=Bool),
      PropSpec::slot("children"),
    ],
    events: [
      EventSpec::new("change", payload=Text),
      EventSpec::new("submit", payload=Text),
      EventSpec::new("selectionChange"),
    ],
  }
}

///|
/// Shown string: controlled `value`, else empty.
pub fn TextFieldProps::shown(self : TextFieldProps) -> String {
  match self.value.get() {
    Some(s) => s
    None => ""
  }
}

///|
/// Typed change: `None` when disabled. Emits the shown text (press
/// stand-in until key input lands).
pub fn TextFieldProps::press(self : TextFieldProps) -> TextFieldEvent? {
  if self.disabled.peek() {
    None
  } else {
    let shown = match self.value.peek() {
      Some(s) => s
      None => ""
    }
    Some(Change(shown))
  }
}

///|
fn text_field_view(props : TextFieldProps, cx : Scope, role : Int32) -> Element {
  let shown = () => props.shown()
  Element::input(cx)
  .role(role)
  .optional_accessibility_label(props.accessibility_label)
  .disabled(() => props.disabled.get())
  .value(() => Some(String(shown())))
  .text(shown)
  .placeholder(() => props.placeholder.get().unwrap_or(""))
  .on_change_text(next => {
    if !props.disabled.peek() {
      cx.emit_event(EmittedEvent::change_string(next))
    }
  })
  .on_submit(next => {
    if !props.disabled.peek() {
      cx.emit_event(EmittedEvent::submit_string(next))
    }
  })
  .on_selection_change((s, e) => {
    let j = Json::array([
      Json::number(s.to_double()),
      Json::number(e.to_double()),
    ])
    cx.emit_event(EmittedEvent::named_json("selectionChange", j))
  })
  .on_press(() => {
    match props.press() {
      Some(Change(next)) => cx.emit_event(EmittedEvent::change_string(next))
      None => ()
    }
  })
  .slot("children")
}

///|
/// Marker type for `Component` / `Registry::register`.
pub(all) struct TextField {
  mark : Unit
}

///|
pub fn TextField::new() -> TextField {
  { mark: (), }
}

///|
pub fn TextField::component_spec() -> ComponentSpec {
  text_field_component_spec("element::TextField", "TextField")
}

///|
pub fn TextField::view(props : TextFieldProps, cx : Scope) -> Element {
  text_field_view(props, cx, @core.AX_ROLE_TEXT)
}

///|
pub fn TextField::press(props : TextFieldProps) -> TextFieldEvent? {
  props.press()
}

///|
pub fn TextField::register(reg : Registry) -> Result[Unit, String] {
  reg.register(TextField::new())
}

///|
pub impl Component for TextField with fn spec() -> ComponentSpec {
  TextField::component_spec()
}

///|
pub impl Component for TextField with fn view(props : Props, cx : Scope) -> Element {
  TextField::view(text_field_props(props), cx)
}

///|
/// Search variant: same props / change event, `AX_ROLE_SEARCH`.
pub(all) struct SearchField {
  mark : Unit
}

///|
pub fn SearchField::new() -> SearchField {
  { mark: (), }
}

///|
pub fn SearchField::component_spec() -> ComponentSpec {
  text_field_component_spec("element::SearchField", "SearchField")
}

///|
pub fn SearchField::view(props : TextFieldProps, cx : Scope) -> Element {
  text_field_view(props, cx, @core.AX_ROLE_SEARCH)
}

///|
pub fn SearchField::press(props : TextFieldProps) -> TextFieldEvent? {
  props.press()
}

///|
pub fn SearchField::register(reg : Registry) -> Result[Unit, String] {
  reg.register(SearchField::new())
}

///|
pub impl Component for SearchField with fn spec() -> ComponentSpec {
  SearchField::component_spec()
}

///|
pub impl Component for SearchField with fn view(props : Props, cx : Scope) -> Element {
  SearchField::view(text_field_props(props), cx)
}

///|
/// Secure variant: same props / change event, `AX_ROLE_TEXT`.
pub(all) struct SecureField {
  mark : Unit
}

///|
pub fn SecureField::new() -> SecureField {
  { mark: (), }
}

///|
pub fn SecureField::component_spec() -> ComponentSpec {
  text_field_component_spec("element::SecureField", "SecureField")
}

///|
pub fn SecureField::view(props : TextFieldProps, cx : Scope) -> Element {
  text_field_view(props, cx, @core.AX_ROLE_TEXT).input_option(Secure(true))
}

///|
pub fn SecureField::press(props : TextFieldProps) -> TextFieldEvent? {
  props.press()
}

///|
pub fn SecureField::register(reg : Registry) -> Result[Unit, String] {
  reg.register(SecureField::new())
}

///|
pub impl Component for SecureField with fn spec() -> ComponentSpec {
  SecureField::component_spec()
}

///|
pub impl Component for SecureField with fn view(props : Props, cx : Scope) -> Element {
  SecureField::view(text_field_props(props), cx)
}
