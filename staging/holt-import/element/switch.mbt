///|
/// `Switch`: an on / off control with no look of its own
/// . Its parts are a track with a thumb
/// inside, then its children; `track_class` / `thumb_class` style them and
/// their `checked:` / `disabled:` variants follow the switch. Controlled:
/// a press only emits `Change(next)`; the app writes `checked` back.

///|
pub(all) struct SwitchProps {
  /// The app owns the value: a press reports the next one with Change.
  checked : Prop[Bool]
  /// No presses; `disabled:` styles apply to the switch and its parts.
  disabled : Prop[Bool]
  /// Style id of the track (`trackClass`).
  track_class : Prop[Int32]
  /// Style id of the thumb (`thumbClass`).
  thumb_class : Prop[Int32]
  /// VoiceOver label.
  accessibility_label : Prop[String?]
}

///|
pub fn SwitchProps::default() -> SwitchProps {
  {
    checked: Prop::value(false),
    disabled: Prop::value(false),
    track_class: Prop::value(NO_STYLE),
    thumb_class: Prop::value(NO_STYLE),
    accessibility_label: Prop::value(None),
  }
}

///|
/// Events of [`Switch`].
#derive(Eq, Debug)
pub(all) enum SwitchEvent {
  /// Next value: the opposite of `checked`.
  Change(Bool)
}

///|
pub fn SwitchEvent::name(self : SwitchEvent) -> String {
  match self {
    Change(_) => "change"
  }
}

///|
pub fn SwitchEvent::checked(self : SwitchEvent) -> Bool {
  match self {
    Change(v) => v
  }
}

///|
/// Marker type for `Component` / `Registry::register`.
pub(all) struct Switch {
  mark : Unit
}

///|
pub fn Switch::new() -> Switch {
  { mark: (), }
}

///|
pub fn Switch::component_spec() -> ComponentSpec {
  {
    name: "element::Switch",
    js_name: "Switch",
    props: [
      PropSpec::value("checked", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("track_class", optional=true, ty=StyleClass),
      PropSpec::value("thumb_class", optional=true, ty=StyleClass),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Bool)],
  }
}

///|
/// Runs once. The switch, track and thumb follow `checked` and
/// `disabled`; the press emits only (never writes `checked`).
pub fn Switch::view(props : SwitchProps, cx : Scope) -> Element {
  let focused = cx.graph.signal(false)
  let checked = () => props.checked.get()
  let disabled = () => props.disabled.get()
  let is_focused = () => focused.get()
  let part = (style : Prop[Int32]) => {
    Element::new(cx)
    .checked(checked)
    .disabled(disabled)
    .focused(is_focused)
    .style(() => style.get())
  }
  Element::new(cx)
  .role(@core.AX_ROLE_SWITCH)
  .optional_accessibility_label(props.accessibility_label)
  .disabled(disabled)
  .checked(checked)
  .focused(is_focused)
  .on_focus(() => ignore(focused.set(true)))
  .on_blur(() => ignore(focused.set(false)))
  .value(() => Some(Bool(checked())))
  .on_press(() => {
    match Switch::press(props) {
      Some(Change(next)) => cx.emit_event(EmittedEvent::change(next))
      None => ()
    }
  })
  .child(part(props.track_class).child(part(props.thumb_class)))
  .slot("children")
}

///|
/// Typed change: `None` when disabled. Next value is `!checked`.
pub fn Switch::press(props : SwitchProps) -> SwitchEvent? {
  if props.disabled.peek() {
    None
  } else {
    Some(Change(!props.checked.peek()))
  }
}

///|
pub fn Switch::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Switch::new())
}

///|
pub impl Component for Switch with fn spec() -> ComponentSpec {
  Switch::component_spec()
}

///|
pub impl Component for Switch with fn view(props : Props, cx : Scope) -> Element {
  Switch::view(
    {
      checked: props.bool("checked"),
      disabled: props.bool("disabled"),
      track_class: props.style_id("track_class"),
      thumb_class: props.style_id("thumb_class"),
      accessibility_label: props.string_prop("accessibilityLabel"),
    },
    cx,
  )
}
