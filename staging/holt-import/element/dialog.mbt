///|
/// `Dialog`: a panel over the app, with no look of its own.
/// The children are the panel's content, shown centered in the window
/// over a backdrop (`Modal` overlay, `overlay.mbt`) while open. The host
/// keeps the keyboard focus in the panel while it is open (Tab cycles
/// inside it), focuses its first stop on open and gives the focus back to
/// what had it as soon as it closes. Escape and a press on the backdrop are
/// attempts to close it: each reports `cancel`, and closes it when
/// `closeOnEscape` / `closeOnBackdropPress` allow (default true), reporting
/// `open_change(false, reason)`. `open` controls it, else it keeps its own
/// state from `defaultOpen`; `open` / `close` follow its presence (after
/// the enter and exit transitions). Style the panel with `panelClass`, the
/// dim with `backdropClass`. The platform's alert is `AlertDialog`
/// (`alert_dialog.mbt`).

///|
pub(all) struct Dialog {
  mark : Unit
}

///|
pub fn Dialog::new() -> Dialog {
  { mark: (), }
}

///|
fn dialog_props() -> Array[PropSpec] {
  [
    PropSpec::value("open", optional=true, ty=Bool),
    PropSpec::value("default_open", optional=true, ty=Bool),
    PropSpec::value("close_on_escape", optional=true, ty=Bool),
    PropSpec::value("close_on_backdrop_press", optional=true, ty=Bool),
    PropSpec::value("accessibilityLabel", optional=true, ty=Text),
    PropSpec::value("panel_class", optional=true, ty=StyleClass),
    PropSpec::value("backdrop_class", optional=true, ty=StyleClass),
    PropSpec::slot("children"),
  ]
}

///|
pub fn Dialog::component_spec() -> ComponentSpec {
  {
    name: "element::Dialog",
    js_name: "Dialog",
    props: dialog_props(),
    events: [..overlay_events(), EventSpec::new("cancel", payload=Void)],
  }
}

///|
fn dialog_view(props : Props, cx : Scope) -> Element {
  let open = OpenState::new(
    cx,
    props.bool_opt("open"),
    props.bool("default_open"),
  )
  let close_on_escape = props.bool("close_on_escape", default=true)
  let close_on_backdrop = props.bool("close_on_backdrop_press", default=true)
  let panel = Element::new(cx)
    .role(@core.AX_ROLE_DIALOG)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .style(() => props.style_id("panel_class").get())
    .focusable(() => false)
    .press_boundary()
    .slot("children")
  let layer = Element::new(cx).focusable(() => false).child(panel)
  let backdrop = Element::new(cx)
    .style(() => props.style_id("backdrop_class").get())
    .focusable(() => false)
  let root = Element::new(cx)
    .focusable(() => false)
    .child(backdrop)
    .child(layer)
  ignore(
    cx.overlay(
      Modal,
      layer~,
      popup=panel,
      backdrop~,
      open=() => open.get(),
      // Escape always reaches it (`cancel`); `close_on_escape` decides.
      close_on_escape=() => true,
      close_on_outside=() => close_on_backdrop.get(),
      on_dismiss=reason => {
        cx.emit_event(EmittedEvent::named("cancel"))
        let allowed = match reason {
          Cancel => close_on_escape.peek()
          _ => close_on_backdrop.peek()
        }
        if allowed {
          open.request(cx, false, reason)
        }
      },
    ),
  )
  root
}

///|
pub fn Dialog::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Dialog::new())
}

///|
pub impl Component for Dialog with fn spec() -> ComponentSpec {
  Dialog::component_spec()
}

///|
pub impl Component for Dialog with fn view(props : Props, cx : Scope) -> Element {
  dialog_view(props, cx)
}
