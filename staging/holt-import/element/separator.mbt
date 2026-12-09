///|
/// `Separator`: a rule between groups of content (`holt_base`'s
/// `ToolbarSeparator` / `MenuSeparator`: `view().focusable(false)`), with no
/// look of its own: the app's `class` draws it (`h-px bg-slate-700`, or
/// `w-px self-stretch` when `vertical`). It takes no presses and is never a
/// focus stop. Screen readers read it as a `separator` (AppKit AXSplitter);
/// `vertical` is recorded as its shown value.

///|
pub(all) struct SeparatorProps {
  vertical : Prop[Bool]
}

///|
pub(all) struct Separator {
  mark : Unit
}

///|
pub fn Separator::new() -> Separator {
  { mark: (), }
}

///|
pub fn Separator::component_spec() -> ComponentSpec {
  {
    name: "element::Separator",
    js_name: "Separator",
    props: [PropSpec::value("vertical", optional=true, ty=Bool)],
    events: [],
  }
}

///|
pub fn Separator::view(props : SeparatorProps, cx : Scope) -> Element {
  Element::new(cx)
  .role(@core.AX_ROLE_SEPARATOR)
  .focusable(() => false)
  .value(() => Some(Bool(props.vertical.get())))
}

///|
pub fn Separator::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Separator::new())
}

///|
pub impl Component for Separator with fn spec() -> ComponentSpec {
  Separator::component_spec()
}

///|
pub impl Component for Separator with fn view(props : Props, cx : Scope) -> Element {
  Separator::view({ vertical: props.bool("vertical"), }, cx)
}

///|
/// `Badge`: a short status or count (`3`, `New`) with no look of its own.
/// Its parts are a text node showing `label` (when set), then its children
/// (an icon, a dot). `labelClass` styles the text; the app's `class` the
/// badge. It takes no presses and is no focus stop; `accessibilityLabel`
/// is what screen readers say when the label is not enough (`3 unread`).

///|
pub(all) struct BadgeProps {
  label : Prop[String?]
  label_class : Prop[Int32]
  accessibility_label : Prop[String?]
}

///|
pub(all) struct Badge {
  mark : Unit
}

///|
pub fn Badge::new() -> Badge {
  { mark: (), }
}

///|
pub fn Badge::component_spec() -> ComponentSpec {
  {
    name: "element::Badge",
    js_name: "Badge",
    props: [
      PropSpec::value("label", optional=true, ty=Text),
      PropSpec::value("label_class", optional=true, ty=StyleClass),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [],
  }
}

///|
pub fn Badge::view(props : BadgeProps, cx : Scope) -> Element {
  Element::new(cx)
  .optional_accessibility_label(props.accessibility_label)
  .child(
    Element::text_node(cx)
    .style(() => props.label_class.get())
    .text(() => {
      match props.label.get() {
        Some(s) => s
        None => ""
      }
    }),
  )
  .slot("children")
}

///|
pub fn Badge::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Badge::new())
}

///|
pub impl Component for Badge with fn spec() -> ComponentSpec {
  Badge::component_spec()
}

///|
pub impl Component for Badge with fn view(props : Props, cx : Scope) -> Element {
  Badge::view(
    {
      label: props.text_prop("label"),
      label_class: props.style_id("label_class"),
      accessibility_label: props.string_prop("accessibilityLabel"),
    },
    cx,
  )
}
