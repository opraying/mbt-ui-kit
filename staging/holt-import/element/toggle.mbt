///|
/// `Toggle` and `ToggleGroup`: a button that is on or off (bold in a text
/// toolbar, a favorite star) and a toolbar of them, with no look of their
/// own (`holt_base::Toggle` / `ToggleGroup`, `toggle.rs`).
///
/// `ToggleGroup` holds the pressed toggles' `value`s (comma-separated,
/// `value` when the app controls it, else its own from `defaultValue`,
/// Accordion-style when `multiple`) and is one stop of the keyboard focus
/// (`Roving`, `roving.mbt`): the first pressed toggle, else the first
/// enabled one; the arrows (Left / Up, Right / Down, Home / End, round the
/// ends, past disabled toggles, Left and Right traded right to left) move
/// the focus between the toggles without pressing them, and Space / Return
/// press the focused one. Inside a `Toolbar` it is a group of the
/// toolbar's, whose stop it shares (role group, disabled with it). A lone
/// `Toggle` keeps the controlled `pressed` API.

///|
pub(all) struct ToggleGroup {
  mark : Unit
}

///|
pub fn ToggleGroup::new() -> ToggleGroup {
  { mark: (), }
}

///|
pub fn ToggleGroup::component_spec() -> ComponentSpec {
  {
    name: "element::ToggleGroup",
    js_name: "ToggleGroup",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("default_value", optional=true, ty=Text),
      PropSpec::value("multiple", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Text)],
  }
}

///|
/// The values a toggle group asks for when item `value` is pressed. Exclusive
/// (`multiple=false`): selecting the current id leaves it pressed.
fn toggle_group_next(
  current : Array[String],
  value : String,
  multiple~ : Bool,
) -> Array[String] {
  if current.contains(value) {
    if multiple {
      current.filter(v => v != value)
    } else {
      current
    }
  } else if multiple {
    [..current, value]
  } else {
    [value]
  }
}

///|
pub fn ToggleGroup::view(props : Props, cx : Scope) -> Element {
  let root = ElementRef::new()
  let value = props.text_prop("value")
  // Kit default is multi-select; `multiple=false` is exclusive (one id).
  let multiple = props.bool("multiple", default=true)
  let disabled = props.bool("disabled")
  let seed = match props.text_prop("default_value").peek() {
    Some(s) => split_values(s)
    None => []
  }
  let group = cx.groups.open_group(
    cx.graph,
    Togglegroup,
    root~,
    value=() => {
      match value.get() {
        Some(s) => Some(split_values(s))
        None => None
      }
    },
    default_value=seed,
    multiple=() => multiple.get(),
    disabled=() => disabled.get(),
  )
  ignore(group)
  // Inside a toolbar, a group of its items sharing its stop; on its own,
  // a group of the focus of its own.
  let outer = cx.use_context(bar_context)
  let outer_disabled = cx.bar_disabled()
  let own = Roving::new(cx)
  let in_bar = () => {
    match outer() {
      Some(b) => (b.roving)()
      None => None
    }
  }
  cx.provide_bar({
    disabled: () => disabled.get() || outer_disabled(),
    horizontal: None,
    roving: () => {
      match in_bar() {
        Some(r) => Some(r)
        None => Some(own)
      }
    },
  })
  let el = Element::new(cx)
    .bind_ref(root)
    .role_follows(() => {
      if in_bar() is Some(_) {
        @core.AX_ROLE_GROUP
      } else {
        @core.AX_ROLE_TOOLBAR
      }
    })
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .disabled(() => disabled.get() || outer_disabled())
  // The toggles are the stops; the group is not one.
  el.owns_focus = true
  el.focusable(() => false).slot("children")
}

///|
pub fn ToggleGroup::register(reg : Registry) -> Result[Unit, String] {
  reg.register(ToggleGroup::new())
}

///|
pub impl Component for ToggleGroup with fn spec() -> ComponentSpec {
  ToggleGroup::component_spec()
}

///|
pub impl Component for ToggleGroup with fn view(props : Props, cx : Scope) -> Element {
  ToggleGroup::view(props, cx)
}

///|
pub(all) struct ToggleProps {
  /// On or off; the app owns it.
  pressed : Prop[Bool]
  disabled : Prop[Bool]
  accessibility_label : Prop[String?]
}

///|
pub fn ToggleProps::default() -> ToggleProps {
  {
    pressed: Prop::value(false),
    disabled: Prop::value(false),
    accessibility_label: Prop::value(None),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum ToggleEvent {
  /// The value asked for: the opposite of `pressed`.
  Change(Bool)
}

///|
pub(all) struct Toggle {
  mark : Unit
}

///|
pub fn Toggle::new() -> Toggle {
  { mark: (), }
}

///|
pub fn Toggle::component_spec() -> ComponentSpec {
  {
    name: "element::Toggle",
    js_name: "Toggle",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("pressed", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Bool)],
  }
}

///|
/// Typed change: `None` when disabled.
pub fn Toggle::press(props : ToggleProps) -> ToggleEvent? {
  if props.disabled.peek() {
    None
  } else {
    Some(Change(!props.pressed.peek()))
  }
}

///|
pub fn Toggle::view(props : Props, cx : Scope) -> Element {
  let value_prop = props.text_prop("value")
  let value = () => {
    match value_prop.get() {
      Some(v) => v
      None => ""
    }
  }
  let pressed_prop = props.bool_opt("pressed")
  let own_disabled = props.bool("disabled")
  // Join only when `value` identifies this toggle in a group (standalone
  // Chip / pressed API stays outside the book).
  let nearest = cx.use_group(Togglegroup)
  let group = () => {
    match (nearest(), value_prop.get()) {
      (Some(g), Some(v)) if v.length() > 0 => Some(g)
      _ => None
    }
  }
  // In a toolbar, disabled with it too.
  let in_bar = cx.bar_disabled()
  let disabled = () => {
    own_disabled.get() ||
    in_bar() ||
    (match group() {
      Some(g) => (g.disabled)()
      None => false
    })
  }
  cx.join_group(group, value~, disabled~, label=() => {
    match props.string_prop("accessibilityLabel").get() {
      Some(s) => s
      None => value()
    }
  })
  let pressed = () => {
    match pressed_prop.get() {
      Some(b) => b
      None =>
        match group() {
          Some(g) => g.has(value())
          None => false
        }
    }
  }
  let el = Element::new(cx)
  ignore(
    el
    .role(@core.AX_ROLE_BUTTON)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .disabled(disabled)
    .checked(pressed)
    .value(() => Some(Bool(pressed())))
    .on_press(() => {
      if disabled() {
        return
      }
      match group() {
        Some(g) => {
          let v = value()
          let values = toggle_group_next(g.peek(), v, multiple=(g.multiple)())
          // Exclusive: pressing the current id does not clear it.
          if join_values(values) == join_values(g.peek()) {
            return
          }
          let next_pressed = values.contains(v)
          g.request(values, cx=None)
          cx.emit_event(EmittedEvent::change(next_pressed))
        }
        None =>
          match pressed_prop.get() {
            Some(b) =>
              if !own_disabled.peek() {
                cx.emit_event(EmittedEvent::change(!b))
              }
            None =>
              if !own_disabled.peek() {
                cx.emit_event(EmittedEvent::change(true))
              }
          }
      }
    })
    .slot("children"),
  )
  // In a toggle group or a toolbar, one of its stops of the focus (roving):
  // the arrows only move the focus.
  cx.bar_item(el, current=pressed, disabled~)
  el
}

///|
pub fn Toggle::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Toggle::new())
}

///|
pub impl Component for Toggle with fn spec() -> ComponentSpec {
  Toggle::component_spec()
}

///|
pub impl Component for Toggle with fn view(props : Props, cx : Scope) -> Element {
  Toggle::view(props, cx)
}
