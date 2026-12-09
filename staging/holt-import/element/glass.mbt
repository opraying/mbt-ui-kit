///|
/// `Glass`: unstyled surface host for Liquid Glass / nested paint. Children slot only; look is the app's `class`.
/// Platform maps the component root to `NSGlassEffectView` when available.

///|
pub(all) struct Glass {
  mark : Unit
}

///|
pub fn Glass::new() -> Glass {
  { mark: (), }
}

///|
pub fn Glass::component_spec() -> ComponentSpec {
  {
    name: "element::Glass",
    js_name: "Glass",
    props: [PropSpec::slot("children")],
    events: [],
  }
}

///|
pub fn Glass::view(_props : Unit, cx : Scope) -> Element {
  Element::new(cx)
  .native_kind(@spec.NATIVE_WIDGET_GLASS.to_int())
  .slot("children")
}

///|
pub fn Glass::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Glass::new())
}

///|
pub impl Component for Glass with fn spec() -> ComponentSpec {
  Glass::component_spec()
}

///|
pub impl Component for Glass with fn view(_props : Props, cx : Scope) -> Element {
  Glass::view((), cx)
}
