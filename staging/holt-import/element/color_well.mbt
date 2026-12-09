///|
/// `ColorWell`: unstyled color value control. Guest `value` is a color
/// string (hex / css / token — opaque to S1). Role is `AX_ROLE_BUTTON`
/// (closest existing; no dedicated color role). Press is a stand-in that
/// re-emits the shown string until a color panel / eyedropper lands.
/// Controlled: press only emits `Change(shown)`; the app writes `value`.

///|
pub(all) struct ColorWellProps {
  /// App-owned color string when set (`Some`). `None` ⇒ empty shown.
  value : Prop[String?]
  /// No presses; `disabled:` styles apply.
  disabled : Prop[Bool]
  /// VoiceOver label.
  accessibility_label : Prop[String?]
}

///|
pub fn ColorWellProps::default() -> ColorWellProps {
  {
    value: Prop::value(None),
    disabled: Prop::value(false),
    accessibility_label: Prop::value(None),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum ColorWellEvent {
  Change(String)
}

///|
pub fn ColorWellEvent::name(self : ColorWellEvent) -> String {
  match self {
    Change(_) => "change"
  }
}

///|
pub fn ColorWellEvent::text(self : ColorWellEvent) -> String {
  match self {
    Change(s) => s
  }
}

///|
pub(all) struct ColorWell {
  mark : Unit
}

///|
pub fn ColorWell::new() -> ColorWell {
  { mark: (), }
}

///|
pub fn ColorWell::component_spec() -> ComponentSpec {
  {
    name: "element::ColorWell",
    js_name: "ColorWell",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Text)],
  }
}

///|
/// Shown string: controlled `value`, else empty.
pub fn ColorWellProps::shown(self : ColorWellProps) -> String {
  match self.value.get() {
    Some(s) => s
    None => ""
  }
}

///|
/// Typed change: `None` when disabled. Emits the shown string (press
/// stand-in until a color panel exists).
pub fn ColorWell::press(props : ColorWellProps) -> ColorWellEvent? {
  if props.disabled.peek() {
    None
  } else {
    let shown = match props.value.peek() {
      Some(s) => s
      None => ""
    }
    Some(Change(shown))
  }
}

///|
pub fn ColorWell::view(props : ColorWellProps, cx : Scope) -> Element {
  let shown = () => props.shown()
  Element::new(cx)
  .role(@core.AX_ROLE_BUTTON)
  .optional_accessibility_label(props.accessibility_label)
  .disabled(() => props.disabled.get())
  .value(() => Some(String(shown())))
  .on_press(() => {
    match ColorWell::press(props) {
      Some(Change(next)) => cx.emit_event(EmittedEvent::change_string(next))
      None => ()
    }
  })
  .slot("children")
}

///|
pub fn ColorWell::register(reg : Registry) -> Result[Unit, String] {
  reg.register(ColorWell::new())
}

///|
pub impl Component for ColorWell with fn spec() -> ComponentSpec {
  ColorWell::component_spec()
}

///|
pub impl Component for ColorWell with fn view(props : Props, cx : Scope) -> Element {
  ColorWell::view(
    {
      value: props.string_prop("value"),
      disabled: props.bool("disabled"),
      accessibility_label: props.string_prop("accessibilityLabel"),
    },
    cx,
  )
}
