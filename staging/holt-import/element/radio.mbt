///|
/// `Radio` and `RadioGroup`: exclusive choice
/// with no look of their own. The group is one stop of the keyboard focus
/// (`Roving`, `roving.mbt`): the checked radio, else the first enabled one
/// the arrows (Left / Up, Right / Down, round the ends, past disabled
/// radios, Left and Right traded right to left) move the focus between the
/// radios and check the one they reach. A lone `Radio` keeps the
/// controlled `checked` API.

///|
/// The focus group a `Radio` finds of its `RadioGroup`.
let radio_roving : TreeContext[Roving] = TreeContext::new()

///|
pub(all) struct RadioGroup {
  mark : Unit
}

///|
pub fn RadioGroup::new() -> RadioGroup {
  { mark: (), }
}

///|
pub fn RadioGroup::component_spec() -> ComponentSpec {
  {
    name: "element::RadioGroup",
    js_name: "RadioGroup",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("default_value", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Text)],
  }
}

///|
pub fn RadioGroup::view(props : Props, cx : Scope) -> Element {
  let root = ElementRef::new()
  let value = props.text_prop("value")
  let disabled = props.bool("disabled")
  let seed = match props.text_prop("default_value").peek() {
    Some(s) => [s]
    None => []
  }
  let group = cx.groups.open_group(
    cx.graph,
    Radiogroup,
    root~,
    value=() => {
      match value.get() {
        Some(s) => Some([s])
        None => None
      }
    },
    default_value=seed,
    multiple=() => false,
    disabled=() => disabled.get(),
  )
  ignore(group)
  cx.provide(radio_roving, Roving::new(cx, home_end=false))
  let el = Element::new(cx)
    .bind_ref(root)
    .role(@core.AX_ROLE_RADIOGROUP)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .disabled(() => disabled.get())
  // The radios are the stops; the group is not one.
  el.owns_focus = true
  el.focusable(() => false).slot("children")
}

///|
pub fn RadioGroup::register(reg : Registry) -> Result[Unit, String] {
  reg.register(RadioGroup::new())
}

///|
pub impl Component for RadioGroup with fn spec() -> ComponentSpec {
  RadioGroup::component_spec()
}

///|
pub impl Component for RadioGroup with fn view(props : Props, cx : Scope) -> Element {
  RadioGroup::view(props, cx)
}

///|
pub(all) struct Radio {
  mark : Unit
}

///|
pub fn Radio::new() -> Radio {
  { mark: (), }
}

///|
pub fn Radio::component_spec() -> ComponentSpec {
  {
    name: "element::Radio",
    js_name: "Radio",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("checked", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Bool)],
  }
}

///|
pub fn Radio::view(props : Props, cx : Scope) -> Element {
  let value_prop = props.text_prop("value")
  let value = () => {
    match value_prop.get() {
      Some(v) => v
      None => ""
    }
  }
  let checked_prop = props.bool_opt("checked")
  let own_disabled = props.bool("disabled")
  let group = cx.use_group(Radiogroup)
  let disabled = () => {
    own_disabled.get() ||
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
  let checked = () => {
    match checked_prop.get() {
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
    .role(@core.AX_ROLE_RADIO)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .disabled(disabled)
    .checked(checked)
    .selected(checked)
    .value(() => Some(Bool(checked())))
    .on_press(() => {
      if disabled() {
        return
      }
      match group() {
        Some(g) => {
          let v = value()
          if v.length() > 0 && !g.peek().contains(v) {
            g.request([v], cx=None)
          }
          // Also report the leaf change for guests that listen on Radio.
          if !checked() {
            cx.emit_event(EmittedEvent::change(true))
          }
        }
        None =>
          match checked_prop.get() {
            Some(true) => ()
            _ =>
              if !own_disabled.peek() {
                cx.emit_event(EmittedEvent::change(true))
              }
          }
      }
    })
    .slot("children"),
  )
  // In a group, one of its stops of the focus (roving): the arrows check
  // the radio they reach.
  cx.rove(el, cx.use_context(radio_roving), current=checked, disabled~, activate=() => {
    match group() {
      Some(g) => {
        let v = value()
        if !checked() {
          g.route_to(cx.root, EmittedEvent::change(true))
        }
        if v.length() > 0 && !g.peek().contains(v) {
          g.request([v], cx=None)
        }
      }
      None => ()
    }
  })
  el
}

///|
pub fn Radio::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Radio::new())
}

///|
pub impl Component for Radio with fn spec() -> ComponentSpec {
  Radio::component_spec()
}

///|
pub impl Component for Radio with fn view(props : Props, cx : Scope) -> Element {
  Radio::view(props, cx)
}
