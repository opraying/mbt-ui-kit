///|
/// `Checkbox`: a checked / unchecked / indeterminate control with no look
/// of its own. It owns its behavior
/// (presses, the disabled state, the checkbox role and its value for
/// screen readers) and leaves its look to the app. Its parts are an
/// indicator (the box, with the app's mark inside: slot `indicator`), then
/// its children; the app's `class` styles the checkbox, `indicator_class`
/// the indicator, and `checked:` / `disabled:` variants on each follow the
/// checkbox's state. Controlled: a press only emits `Change(next)`; the app
/// writes `checked` back.

///|
pub(all) struct CheckboxProps {
  /// The app owns the value: a press reports the next one with Change.
  checked : Prop[Bool]
  /// Over `checked` while it holds: screen readers say mixed, and a press
  /// asks for checked.
  indeterminate : Prop[Bool]
  /// No presses; `disabled:` styles apply to the checkbox and indicator.
  disabled : Prop[Bool]
  /// Style id of the indicator (`indicatorClass`).
  indicator_class : Prop[Int32]
  /// VoiceOver label.
  accessibility_label : Prop[String?]
}

///|
pub fn CheckboxProps::default() -> CheckboxProps {
  {
    checked: Prop::value(false),
    indeterminate: Prop::value(false),
    disabled: Prop::value(false),
    indicator_class: Prop::value(NO_STYLE),
    accessibility_label: Prop::value(None),
  }
}

///|
/// Events of [`Checkbox`].
#derive(Eq, Debug)
pub(all) enum CheckboxEvent {
  /// The value asked for: `true` from unchecked and from indeterminate,
  /// `false` from checked.
  Change(Bool)
}

///|
pub fn CheckboxEvent::name(self : CheckboxEvent) -> String {
  match self {
    Change(_) => "change"
  }
}

///|
pub fn CheckboxEvent::checked(self : CheckboxEvent) -> Bool {
  match self {
    Change(v) => v
  }
}

///|
/// Marker type for `Component` / `Registry::register`.
pub(all) struct Checkbox {
  mark : Unit
}

///|
pub fn Checkbox::new() -> Checkbox {
  { mark: (), }
}

///|
pub fn Checkbox::component_spec() -> ComponentSpec {
  {
    name: "element::Checkbox",
    js_name: "Checkbox",
    props: [
      PropSpec::value("checked", optional=true, ty=Bool),
      PropSpec::value("indeterminate", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("indicator_class", optional=true, ty=StyleClass),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("indicator"),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Bool)],
  }
}

///|
/// Runs once. The checkbox and its indicator follow `checked`,
/// `indeterminate` and `disabled` through bindings; the press emits only.
pub fn Checkbox::view(props : CheckboxProps, cx : Scope) -> Element {
  let focused = cx.graph.signal(false)
  let shows_checked = () => props.checked.get() && !props.indeterminate.get()
  let disabled = () => props.disabled.get()
  let indeterminate = () => props.indeterminate.get()
  let is_focused = () => focused.get()
  Element::new(cx)
  .role(@core.AX_ROLE_CHECKBOX)
  .optional_accessibility_label(props.accessibility_label)
  .disabled(disabled)
  .checked(shows_checked)
  .indeterminate(indeterminate)
  .focused(is_focused)
  .on_focus(() => ignore(focused.set(true)))
  .on_blur(() => ignore(focused.set(false)))
  .value(() => Some(Bool(shows_checked())))
  .on_press(() => {
    match Checkbox::press(props) {
      Some(Change(next)) => cx.emit_event(EmittedEvent::change(next))
      None => ()
    }
  })
  .child(
    Element::new(cx)
    .checked(shows_checked)
    .indeterminate(indeterminate)
    .disabled(disabled)
    .focused(is_focused)
    .style(() => props.indicator_class.get())
    .slot("indicator"),
  )
  .slot("children")
}

///|
/// Typed change: `None` when disabled.
pub fn Checkbox::press(props : CheckboxProps) -> CheckboxEvent? {
  if props.disabled.peek() {
    None
  } else {
    Some(Change(props.indeterminate.peek() || !props.checked.peek()))
  }
}

///|
pub fn Checkbox::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Checkbox::new())
}

///|
pub impl Component for Checkbox with fn spec() -> ComponentSpec {
  Checkbox::component_spec()
}

///|
pub impl Component for Checkbox with fn view(props : Props, cx : Scope) -> Element {
  Checkbox::view(
    {
      checked: props.bool("checked"),
      indeterminate: props.bool("indeterminate"),
      disabled: props.bool("disabled"),
      indicator_class: props.style_id("indicator_class"),
      accessibility_label: props.string_prop("accessibilityLabel"),
    },
    cx,
  )
}
