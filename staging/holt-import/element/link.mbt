///|
/// `Link`: content that goes somewhere when pressed, with no look of its
/// own (`holt_base::Link`, `link.rs`). It owns presses (Return / Space too,
/// as a focus stop that takes presses), the disabled state, the link role
/// and the current-page state (`current`, shown as `selected:`) for screen
/// readers. A press with an `href` reports `Open(href)` and then `Press`.
/// `href` is data, never shown: the children are what shows. Opening a URL
/// outside the app (`openWith="system"`) is the host's: this element
/// reports `open` either way and never opens anything itself.

///|
pub(all) struct LinkProps {
  href : Prop[String?]
  /// `"system"` (default): the host opens an external URL; `"app"`: only
  /// `onOpen` reports it.
  open_with : Prop[String?]
  disabled : Prop[Bool]
  /// The link to the page the user is on (`aria-current="page"`).
  current : Prop[Bool]
  accessibility_label : Prop[String?]
}

///|
pub fn LinkProps::default() -> LinkProps {
  {
    href: Prop::value(None),
    open_with: Prop::value(None),
    disabled: Prop::value(false),
    current: Prop::value(false),
    accessibility_label: Prop::value(None),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum LinkEvent {
  /// The link opens its `href` (before `LinkPress`).
  LinkOpen(String)
  /// Named apart from `ButtonEvent::Press` so `Press` stays unambiguous.
  LinkPress
}

///|
pub fn LinkEvent::to_emitted(self : LinkEvent) -> EmittedEvent {
  match self {
    LinkOpen(href) => EmittedEvent::named_string("open", href)
    LinkPress => EmittedEvent::press()
  }
}

///|
pub(all) struct Link {
  mark : Unit
}

///|
pub fn Link::new() -> Link {
  { mark: (), }
}

///|
pub fn Link::component_spec() -> ComponentSpec {
  {
    name: "element::Link",
    js_name: "Link",
    props: [
      PropSpec::value("href", optional=true, ty=Text),
      PropSpec::value("open_with", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("current", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [
      EventSpec::new("open", payload=Text),
      EventSpec::new("press", payload=Void),
    ],
  }
}

///|
/// Typed press: `[]` when disabled; `[Open(href), Press]` with an `href`
/// (an empty one is none), `[Press]` without.
pub fn Link::press(props : LinkProps) -> Array[LinkEvent] {
  if props.disabled.peek() {
    return []
  }
  match props.href.peek() {
    Some(href) if href.length() > 0 => [LinkOpen(href), LinkPress]
    _ => [LinkPress]
  }
}

///|
pub fn Link::view(props : LinkProps, cx : Scope) -> Element {
  // In a toolbar, disabled with it too.
  let in_bar = cx.bar_disabled()
  let el = Element::new(cx)
    .role(@core.AX_ROLE_LINK)
    .optional_accessibility_label(props.accessibility_label)
    .disabled(() => props.disabled.get() || in_bar())
    .selected(() => props.current.get())
    .on_press(() => {
      if in_bar() {
        return
      }
      for ev in Link::press(props) {
        cx.emit_event(ev.to_emitted())
      }
    })
    .slot("children")
  // In a toolbar, one of its stops of the focus (roving).
  cx.bar_item(el, disabled=() => props.disabled.get() || in_bar())
  el
}

///|
pub fn Link::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Link::new())
}

///|
pub impl Component for Link with fn spec() -> ComponentSpec {
  Link::component_spec()
}

///|
pub impl Component for Link with fn view(props : Props, cx : Scope) -> Element {
  Link::view(
    {
      href: props.text_prop("href"),
      open_with: props.text_prop("open_with"),
      disabled: props.bool("disabled"),
      current: props.bool("current"),
      accessibility_label: props.string_prop("accessibilityLabel"),
    },
    cx,
  )
}
