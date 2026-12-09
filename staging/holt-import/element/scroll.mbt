///|
/// Platform `Scroll`: NSScrollView root with a `children` slot (document).
/// Offset / inertia are AppKit's; guest sets content size via HostOps
/// `setScrollContent` and may `scrollTo` / read `getScrollOffset`.

///|
pub(all) struct ScrollProps {
  /// Horizontal main axis (default vertical).
  horizontal : Prop[Bool]
}

///|
pub fn ScrollProps::default() -> ScrollProps {
  { horizontal: Prop::value(false), }
}

///|
#derive(Eq, Debug)
pub(all) enum ScrollEvent {
  Scroll
}

///|
pub fn ScrollEvent::name(self : ScrollEvent) -> String {
  match self {
    Scroll => "scroll"
  }
}

///|
pub(all) struct Scroll {
  mark : Unit
}

///|
pub fn Scroll::new() -> Scroll {
  { mark: (), }
}

///|
pub fn Scroll::component_spec() -> ComponentSpec {
  {
    name: "element::Scroll",
    js_name: "Scroll",
    props: [
      PropSpec::value("horizontal", optional=true, ty=Bool),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("scroll", payload=Void)],
  }
}

///|
/// Root is the host Scroll node (NSScrollView). Children fill the document.
pub fn Scroll::view(props : ScrollProps, cx : Scope) -> Element {
  let _ = props
  let _ = cx
  Element::new(cx).slot("children")
}

///|
pub fn Scroll::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Scroll::new())
}

///|
pub impl Component for Scroll with fn spec() -> ComponentSpec {
  Scroll::component_spec()
}

///|
pub impl Component for Scroll with fn view(props : Props, cx : Scope) -> Element {
  Scroll::view({ horizontal: props.bool("horizontal"), }, cx)
}
