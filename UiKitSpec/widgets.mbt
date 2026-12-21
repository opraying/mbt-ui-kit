///|
/// Layer 3 Composite Widget `ComponentSpec` definitions (`layer: Widget`).
/// `MetricCard` merged into `StatCard`; `BarChart`/`StackedBar` moved to `mbt-charts/ChartsUi`.

///|
pub fn icon_spec() -> ComponentSpec {
  {
    name: "ui-kit::Icon",
    js_name: "Icon",
    layer: Widget,
    meta: ComponentMeta::new(role="img", states=["disabled"]),
    slots: [SlotSpec::new("icon-canvas", part_key="icon.root", role="img")],
    props: [
      PropSpec::value("name", ty=Text),
      PropSpec::value("size", ty=Float),
      PropSpec::value("color", ty=Text),
      PropSpec::value("stroke_width", ty=Float),
      PropSpec::value("prefer_native_symbol", ty=Bool),
    ],
    events: [EventSpec::new("press")],
    actions: [ActionSpec::new("press")],
  }
}

///|
/// Return all Layer 3 composite widget specs (`layer: Widget`).
pub fn widget_component_specs() -> Array[ComponentSpec] {
  [icon_spec()]
}
