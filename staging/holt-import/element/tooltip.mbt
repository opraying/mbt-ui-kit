///|
/// `Tooltip`: a hint about the element it wraps (`holt_base::Tooltip`), with
/// no look of its own.
///
/// Its children are the trigger, laid out where the tooltip is; its
/// `content` is the bubble, shown on top of everything next to the trigger
/// (a `Hint` overlay, `overlay.mbt`) while the pointer rests on the trigger
/// (after `delay` ms) until it leaves; it never takes presses, so the
/// trigger works as without it. `open` controls it (the app follows
/// `open_change(open)`), else it keeps its own state from `defaultOpen`.
/// The bubble's look is `contentClass`; screen readers read it as a
/// `tooltip`.

///|
pub(all) struct Tooltip {
  mark : Unit
}

///|
pub fn Tooltip::new() -> Tooltip {
  { mark: (), }
}

///|
/// Placement props shared by the anchored overlays, and the popup's
/// presence looks (`overlay_presence_props`, applied by `Scope::overlay`).
fn overlay_place_props(default_placement : String) -> Array[PropSpec] {
  let _ = default_placement
  [
    PropSpec::value("placement", optional=true, ty=Text),
    PropSpec::value("align", optional=true, ty=Text),
    PropSpec::value("offset", optional=true, ty=Number),
    PropSpec::value("margin", optional=true, ty=Number),
    ..overlay_presence_props(),
  ]
}

///|
pub fn Tooltip::component_spec() -> ComponentSpec {
  {
    name: "element::Tooltip",
    js_name: "Tooltip",
    props: [
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("delay", optional=true, ty=Number),
      ..overlay_place_props("top"),
      PropSpec::value("content_class", optional=true, ty=StyleClass),
      PropSpec::slot("content"),
      PropSpec::slot("children"),
    ],
    events: overlay_events(),
  }
}

///|
/// `placement` prop or `default` (`"top"`, …).
fn text_or(p : Prop[String?], default : String) -> () -> String {
  () => {
    match p.get() {
      Some(s) if s.length() > 0 => s
      _ => default
    }
  }
}

///|
fn number_or(p : Prop[Double?], default : Double) -> () -> Double {
  () => {
    match p.get() {
      Some(n) => n
      None => default
    }
  }
}

///|
pub fn Tooltip::view(props : Props, cx : Scope) -> Element {
  let open = OpenState::new(
    cx,
    props.bool_opt("open"),
    props.bool("default_open"),
  )
  let disabled = props.bool("disabled")
  let shown = () => open.get() && !disabled.get()
  let bubble = Element::new(cx)
    .role(@core.AX_ROLE_TOOLTIP)
    .style(() => props.style_id("content_class").get())
    .focusable(() => false)
    .slot("content")
  let layer = Element::new(cx).focusable(() => false).child(bubble)
  let root = Element::new(cx).slot("children").child(layer)
  ignore(
    cx.overlay(
      Hint,
      layer~,
      popup=bubble,
      anchor=root,
      open=shown,
      placement=text_or(props.text_prop("placement"), "top"),
      align=text_or(props.text_prop("align"), "center"),
      offset=number_or(props.number_prop("offset"), 4.0),
      margin=number_or(props.number_prop("margin"), 4.0),
      close_on_escape=() => true,
      close_on_outside=() => false,
      on_dismiss=reason => open.request(cx, false, reason),
      on_hint=on => {
        if on && disabled.peek() {
          return
        }
        open.request(cx, on, Hover)
      },
      hint_delay=number_or(props.number_prop("delay"), 500.0),
    ),
  )
  root
}

///|
pub fn Tooltip::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Tooltip::new())
}

///|
pub impl Component for Tooltip with fn spec() -> ComponentSpec {
  Tooltip::component_spec()
}

///|
pub impl Component for Tooltip with fn view(props : Props, cx : Scope) -> Element {
  Tooltip::view(props, cx)
}
