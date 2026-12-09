///|
/// `Button`: a press target with no look of its own (`holt_base::Button`,
/// `button.rs`): presses, the disabled and selected states, the button
/// role and optional accessibility label. Its look is the app's `class`
/// (with `disabled:` / `selected:` variants) and its children.

///|
pub(all) struct ButtonProps {
  /// No presses; `disabled:` styles apply.
  disabled : Prop[Bool]
  /// Selected (a toolbar toggle, a tab): `selected:` styles apply.
  selected : Prop[Bool]
  /// VoiceOver label.
  accessibility_label : Prop[String?]
}

///|
pub fn ButtonProps::default() -> ButtonProps {
  {
    disabled: Prop::value(false),
    selected: Prop::value(false),
    accessibility_label: Prop::value(None),
  }
}

///|
/// Events of [`Button`] (`holt_base::ButtonEvent`).
#derive(Eq, Debug)
pub(all) enum ButtonEvent {
  Press
  /// A press went down on it (for the app's own press feedback).
  PressDown
  /// The press ended: released, moved away or cancelled.
  PressUp
}

///|
pub fn ButtonEvent::name(self : ButtonEvent) -> String {
  match self {
    Press => "press"
    PressDown => "press_down"
    PressUp => "press_up"
  }
}

///|
/// Marker type for `Component` / `Registry::register`.
pub(all) struct Button {
  mark : Unit
}

///|
pub fn Button::new() -> Button {
  { mark: (), }
}

///|
pub fn Button::component_spec() -> ComponentSpec {
  {
    name: "element::Button",
    js_name: "Button",
    props: [
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("selected", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [
      EventSpec::new("press", payload=Void),
      EventSpec::new("press_down", payload=Void),
      EventSpec::new("press_up", payload=Void),
    ],
  }
}

///|
/// Runs once. always wires `.on_press`; `.disabled` (bound) gates
/// delivery at the host.
pub fn Button::view(props : ButtonProps, cx : Scope) -> Element {
  // In a toolbar, disabled with it too.
  let in_bar = cx.bar_disabled()
  let el = Element::new(cx)
    .role(@core.AX_ROLE_BUTTON)
    .optional_accessibility_label(props.accessibility_label)
    .disabled(() => props.disabled.get() || in_bar())
    .selected(() => props.selected.get())
    .on_press(() => {
      if in_bar() {
        return
      }
      match Button::press(props) {
        Some(_) => cx.emit_event(EmittedEvent::press())
        None => ()
      }
    })
    .on_press_down(() => cx.emit_event(EmittedEvent::named("press_down")))
    .on_press_up(() => cx.emit_event(EmittedEvent::named("press_up")))
    .slot("children")
  // In a toolbar, one of its stops of the focus (roving).
  cx.bar_item(el, disabled=() => props.disabled.get() || in_bar())
  el
}

///|
/// Typed press: `None` when disabled (press-down / up are gated by the
/// element's `disabled` at delivery).
pub fn Button::press(props : ButtonProps) -> ButtonEvent? {
  if props.disabled.peek() {
    None
  } else {
    Some(Press)
  }
}

///|
pub fn Button::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Button::new())
}

///|
pub impl Component for Button with fn spec() -> ComponentSpec {
  Button::component_spec()
}

///|
pub impl Component for Button with fn view(props : Props, cx : Scope) -> Element {
  Button::view(
    {
      disabled: props.bool("disabled"),
      selected: props.bool("selected"),
      accessibility_label: props.string_prop("accessibilityLabel"),
    },
    cx,
  )
}
