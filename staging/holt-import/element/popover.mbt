///|
/// `Popover`: content anchored to a trigger, in an overlay, with no look of its own.
/// The root is the anchor: its `trigger` slot is what opens it (a press
/// Return or Space toggles it); its children are the content, shown on top
/// everything next to the root (`Popup` overlay, `overlay.mbt`) while
/// open, on `placement`'s side (default `"bottom"`), the other side when
/// only that one has room. `open` controls it, else it keeps its own state
/// `defaultOpen`; every change asks with `open_change(open)` (reason
/// `"triggerPress"`, `"cancel"`, `"pressOutside"`). On a desktop a press
/// outside closes it and goes on to what is under the pointer; on a touch
/// screen a transparent backdrop takes it.
/// Escape and a press outside are attempts to close it: each reports
/// `cancel` while it is open, and closes it when `closeOnEscape`
/// `closeOnPressOutside` (default true) let it. The overlay's presence
/// reports `open` after the enter transition and `close` after the exit
/// (`data-starting:` / `data-ending:` classes on the popup are its entrance
/// exit looks), and every placement the host makes is reported as
/// `position` (the side it went on, its frame in the window, the room
/// that side). Inside a `Toolbar` the root is one of the bar's items
/// (`Scope::rove`: the arrows reach it, Tab keeps the last item) and is disabled
/// with the bar; the content is not part of the bar. Style the content box
/// with `popupClass` / `popupStyle`.

///|
pub(all) struct Popover {
  mark : Unit
}

///|
pub fn Popover::new() -> Popover {
  { mark: (), }
}

///|
/// TS type of the `position` event's payload (`overlay_position_event`).
pub const OVERLAY_POSITION_TS : String = "{ placement: \"top\" | \"bottom\" | \"left\" | \"right\" | \"center\"; x: number; y: number; width: number; height: number; availableWidth: number; availableHeight: number }"

///|
/// The `position` event of an anchored overlay: where the host put the popup.
pub fn overlay_position_event(p : OverlayPosition) -> EmittedEvent {
  EmittedEvent::named_json("position", {
    "placement": Json::string(p.side),
    "x": Json::number(p.x),
    "y": Json::number(p.y),
    "width": Json::number(p.width),
    "height": Json::number(p.height),
    "availableWidth": Json::number(p.available_width),
    "availableHeight": Json::number(p.available_height),
  })
}

///|
/// The `position` event spec.
fn overlay_position_spec() -> EventSpec {
  EventSpec::new("position", payload=Structured(ts=OVERLAY_POSITION_TS))
}

///|
pub fn Popover::component_spec() -> ComponentSpec {
  {
    name: "element::Popover",
    js_name: "Popover",
    props: [
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("close_on_escape", optional=true, ty=Bool),
      PropSpec::value("close_on_press_outside", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      ..overlay_place_props("bottom"),
      PropSpec::value("popup_class", optional=true, ty=StyleClass),
      PropSpec::slot("trigger"),
      PropSpec::slot("children"),
    ],
    events: [
      ..overlay_events(),
      EventSpec::new("cancel", payload=Void),
      overlay_position_spec(),
    ],
  }
}

///|
pub fn Popover::view(props : Props, cx : Scope) -> Element {
  let open = OpenState::new(
    cx,
    props.bool_opt("open"),
    props.bool("default_open"),
  )
  // In a toolbar the trigger is one of its items; the content is not.
  let in_bar = cx.bar_disabled()
  let bar = cx.bar_roving()
  cx.leave_bar()
  let own_disabled = props.bool("disabled")
  let disabled = () => own_disabled.get() || in_bar()
  let close_on_escape = props.bool("close_on_escape", default=true)
  let close_on_outside = props.bool("close_on_press_outside", default=true)
  let set_open = (next : Bool, reason : OpenChangeReason) => {
    if next && disabled() {
      return
    }
    open.request(cx, next, reason)
  }
  // Escape or a press outside: an attempt, reported while open, which
  // closes it when allowed.
  let cancel = (reason : OpenChangeReason) => {
    if !open.peek() {
      return
    }
    cx.emit_event(EmittedEvent::named("cancel"))
    let allowed = match reason {
      Cancel => close_on_escape.peek()
      _ => close_on_outside.peek()
    }
    if allowed {
      set_open(false, reason)
    }
  }
  let (backdrop, layer, popup) = popup_parts(
    cx,
    role=@core.AX_ROLE_GROUP,
    popup_class=props.style_id("popup_class"),
    backdrop_class=Prop::value(NO_STYLE),
    slot="children",
  )
  let root = Element::new(cx)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .disabled(disabled)
    .expanded(() => open.get())
    .value(() => Some(Bool(open.get())))
    .on_press(() => set_open(!open.peek(), TriggerPress))
    .on_key_down(key => {
      if key == "Escape" && open.peek() {
        cancel(Cancel)
        true
      } else {
        false
      }
    })
    .slot("trigger")
    .child(backdrop)
    .child(layer)
  ignore(
    cx.overlay(
      Popup,
      layer~,
      popup~,
      backdrop~,
      anchor=root,
      open=() => open.get(),
      placement=text_or(props.text_prop("placement"), "bottom"),
      align=text_or(props.text_prop("align"), "center"),
      offset=number_or(props.number_prop("offset"), 4.0),
      margin=number_or(props.number_prop("margin"), 4.0),
      // Every Escape and press outside is an attempt (`cancel`); the
      // component decides whether it closes.
      close_on_escape=() => true,
      close_on_outside=() => true,
      on_dismiss=cancel,
      on_position=p => cx.emit_event(overlay_position_event(p)),
    ),
  )
  cx.rove(root, bar, disabled~)
  root
}

///|
pub fn Popover::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Popover::new())
}

///|
pub impl Component for Popover with fn spec() -> ComponentSpec {
  Popover::component_spec()
}

///|
pub impl Component for Popover with fn view(props : Props, cx : Scope) -> Element {
  Popover::view(props, cx)
}
