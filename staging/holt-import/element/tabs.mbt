///|
/// `Tabs` and `Tab`: a tab list and its tabs, with no look of their own.
/// `Tabs` holds the selected tab's `value` (`value` when the app controls
/// it, else its own from `defaultValue`). A `Tab` inside it joins the
/// nearest one above it in the host tree (`Scope::use_group`), in document
/// order: it is selected while its `value` is the list's (or `selected`
/// when the app sets it). A press reports the tab's `press` and, when it
/// selects another tab, the list's `change(value)` (routed to the list's
/// root); an uncontrolled list selects it natively.
/// The keyboard (roving focus): the tabs are the stops of the focus, but
/// the list is one stop of Tab, at the tab the focus is on, else the
/// selected one, else the first that is not disabled. Its arrows move the
/// focus to the previous / next tab around the ends, Home / End to the
/// first / last, past disabled tabs: Left / Right when `orientation` is
/// `"horizontal"`, Up / Down when `"vertical"`, both pairs when unset; in a
/// right-to-left layout Left and Right trade places. With
/// `activationMode="automatic"` (the default) the tab the focus moves to is
/// selected and reports `press`; with `"manual"` the focus only moves
/// Space / Return press the focused tab.
/// The indicator (`indicatorClass`): a part behind the tabs, absolutely
/// positioned in the list, that the host lays over the selected tab after
/// each layout along the list's axis (`Element::follow`; the column's when
/// `orientation` is `"vertical"`) and moves to the next one with a
/// transition, at once under reduced motion. The app's classes place it
/// across the list (`bottom-0 h-[2px]`). Hidden while no tab is selected
/// without a class; screen readers do not see it and it takes no focus.

///|
/// What a `Tab` finds of its `Tabs` (besides the group).
priv struct TabsCtx {
  group : Group
  /// The group of the focus the tabs join (`roving.mbt`).
  roving : Roving
  /// Activation is manual: the arrows only move the focus.
  manual : () -> Bool
}

///|
let tabs_ctx : TreeContext[TabsCtx] = TreeContext::new()

///|
pub(all) struct Tabs {
  mark : Unit
}

///|
pub fn Tabs::new() -> Tabs {
  { mark: (), }
}

///|
pub fn Tabs::component_spec() -> ComponentSpec {
  {
    name: "element::Tabs",
    js_name: "Tabs",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("default_value", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("activation_mode", optional=true, ty=Text),
      PropSpec::value("orientation", optional=true, ty=Text),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("indicator_class", optional=true, ty=StyleClass),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Text)],
  }
}

///|
fn first_value(values : Array[String]) -> String? {
  if values.length() > 0 {
    Some(values[0])
  } else {
    None
  }
}

///|
/// The arrows that move between the tabs along `orientation` (both pairs
/// when unset).
fn tabs_keys(orientation : String?) -> RovingKeys {
  match orientation {
    Some("horizontal") => Horizontal
    Some("vertical") => Vertical
    _ => Both
  }
}

///|
pub fn Tabs::view(props : Props, cx : Scope) -> Element {
  let root = ElementRef::new()
  let value = props.text_prop("value")
  let disabled = props.bool("disabled")
  let orientation = props.text_prop("orientation")
  let mode = props.text_prop("activation_mode")
  let manual = () => mode.get() == Some("manual")
  let seed = match props.text_prop("default_value").peek() {
    Some(s) => [s]
    None => []
  }
  let group = cx.groups.open_group(
    cx.graph,
    Tabs,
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
  let roving = Roving::new(cx, keys=() => tabs_keys(orientation.get()))
  cx.provide(tabs_ctx, { group, roving, manual, })
  let indicator_class = props.style_id("indicator_class")
  // Host id of the selected tab's root (`0`: none).
  let selected_root = () => {
    match first_value((group.shown)()) {
      Some(v) =>
        match group.find_member(v) {
          Some(m) => (m.root)()
          None => 0
        }
      None => 0
    }
  }
  let indicator = Element::new(cx)
    .layout(@core.PROP_POS_TYPE, @spec.ENUMS_POS_TYPE_ABSOLUTE.to_double())
    .focusable(() => false)
    .accessibility_hidden(() => true)
    .style(() => indicator_class.get())
    .hidden(() => indicator_class.get() == NO_STYLE || selected_root() <= 0)
    .follow(
      () => if indicator_class.get() == NO_STYLE { 0 } else { selected_root() },
      vertical=orientation.peek() == Some("vertical"),
      transition=!cx.reduce_motion(),
    )
  Element::new(cx)
  .bind_ref(root)
  .role(@core.AX_ROLE_TABLIST)
  .optional_accessibility_label(props.string_prop("accessibilityLabel"))
  .disabled(() => disabled.get())
  // The tabs are the stops; the list is not one.
  .focusable(() => false)
  .child(indicator)
  .slot("children")
}

///|
pub fn Tabs::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Tabs::new())
}

///|
pub impl Component for Tabs with fn spec() -> ComponentSpec {
  Tabs::component_spec()
}

///|
pub impl Component for Tabs with fn view(props : Props, cx : Scope) -> Element {
  Tabs::view(props, cx)
}

///|
pub(all) struct Tab {
  mark : Unit
}

///|
pub fn Tab::new() -> Tab {
  { mark: (), }
}

///|
pub fn Tab::component_spec() -> ComponentSpec {
  {
    name: "element::Tab",
    js_name: "Tab",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("selected", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("press", payload=Void)],
  }
}

///|
pub fn Tab::view(props : Props, cx : Scope) -> Element {
  let value_prop = props.text_prop("value")
  let value = () => {
    match value_prop.get() {
      Some(v) => v
      None => ""
    }
  }
  let selected_prop = props.bool_opt("selected")
  let own_disabled = props.bool("disabled")
  let list = cx.use_context(tabs_ctx)
  let group = () => {
    match list() {
      Some(c) => Some(c.group)
      None => None
    }
  }
  let disabled = () => {
    own_disabled.get() ||
    (match group() {
      Some(g) => (g.disabled)()
      None => false
    })
  }
  let el = Element::new(cx)
  cx.join_group(group, value~, disabled~)
  let selected = () => {
    match selected_prop.get() {
      Some(b) => b
      None =>
        match group() {
          Some(g) => g.has(value())
          None => false
        }
    }
  }
  // Selects this tab for the app (a press, or the arrows reaching it).
  let select = () => {
    match group() {
      Some(g) => {
        let v = value()
        if !g.peek().contains(v) {
          g.request([v], cx=None)
        }
      }
      None => ()
    }
  }
  ignore(
    el
    .role(@core.AX_ROLE_TAB)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .disabled(disabled)
    .selected(selected)
    .value(() => Some(Bool(selected())))
    .on_press(() => {
      if disabled() {
        return
      }
      cx.emit_event(EmittedEvent::press())
      select()
    })
    .slot("children"),
  )
  // In a list, one of its stops of the focus (roving): the arrows select
  // the tab they reach unless activation is manual; it reports `press`.
  cx.rove(
    el,
    () => {
      match list() {
        Some(c) => Some(c.roving)
        None => None
      }
    },
    current=selected,
    disabled~,
    activate=() => {
      match list() {
        Some(c) if !(c.manual)() && !selected() => {
          c.group.route_to(cx.root, EmittedEvent::press())
          select()
        }
        _ => ()
      }
    },
  )
  el
}

///|
pub fn Tab::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Tab::new())
}

///|
pub impl Component for Tab with fn spec() -> ComponentSpec {
  Tab::component_spec()
}

///|
pub impl Component for Tab with fn view(props : Props, cx : Scope) -> Element {
  Tab::view(props, cx)
}
