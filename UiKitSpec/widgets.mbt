///|
/// Layer 3 Composite Widget `ComponentSpec` definitions (`layer: Widget`).
/// Covers the 13 composite visualization, icon, code, math, and rich-document
/// widgets implemented in `UiKitWidgets` and hosted via `UiKitHostRegistry`.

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
pub fn metric_card_spec() -> ComponentSpec {
  {
    name: "ui-kit::MetricCard",
    js_name: "MetricCard",
    layer: Widget,
    meta: ComponentMeta::new(role="region", states=["selected"]),
    slots: [
      SlotSpec::new("metric-root", part_key="card.root", role="region"),
      SlotSpec::new("metric-title", part_key="card.title"),
      SlotSpec::new("metric-detail", part_key="card.description"),
    ],
    props: [
      PropSpec::value("title", ty=Text),
      PropSpec::value("value", ty=Text),
      PropSpec::value("detail", ty=Text),
      PropSpec::value("tone", ty=Text),
      PropSpec::value("selected", ty=Bool),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("press")],
    actions: [ActionSpec::new("press")],
  }
}

///|
pub fn bar_chart_spec() -> ComponentSpec {
  {
    name: "ui-kit::BarChart",
    js_name: "BarChart",
    layer: Widget,
    meta: ComponentMeta::new(role="img"),
    slots: [SlotSpec::new("chart-root", part_key="chart.root", role="img")],
    props: [
      PropSpec::value("values", ty=Structured("Array<number | null>")),
      PropSpec::value("max_val", ty=Float),
      PropSpec::value("height", ty=Float),
      PropSpec::value("slots", ty=Int),
      PropSpec::value("tone", ty=Text),
      PropSpec::value("log_scale", ty=Bool),
    ],
    events: [],
    actions: [],
  }
}

///|
pub fn stacked_bar_spec() -> ComponentSpec {
  {
    name: "ui-kit::StackedBar",
    js_name: "StackedBar",
    layer: Widget,
    meta: ComponentMeta::new(role="img"),
    slots: [SlotSpec::new("chart-root", part_key="chart.root", role="img")],
    props: [
      PropSpec::value("segments", ty=Structured("StackedSegmentItem[]")),
      PropSpec::value("max_val", ty=Float),
      PropSpec::value("legend", ty=Bool),
    ],
    events: [],
    actions: [],
  }
}

///|
pub fn line_chart_spec() -> ComponentSpec {
  {
    name: "ui-kit::LineChart",
    js_name: "LineChart",
    layer: Widget,
    meta: ComponentMeta::new(role="img"),
    slots: [SlotSpec::new("chart-canvas", part_key="chart.root", role="img")],
    props: [
      PropSpec::value("xs", ty=Structured("number[]")),
      PropSpec::value("ys", ty=Structured("number[]")),
      PropSpec::value("width", ty=Float),
      PropSpec::value("height", ty=Float),
      PropSpec::value("curve", ty=Text),
      PropSpec::value("max_points", ty=Int),
      PropSpec::value("tone", ty=Text),
      PropSpec::value("stroke_width", ty=Float),
    ],
    events: [],
    actions: [],
  }
}

///|
pub fn area_chart_spec() -> ComponentSpec {
  {
    name: "ui-kit::AreaChart",
    js_name: "AreaChart",
    layer: Widget,
    meta: ComponentMeta::new(role="img"),
    slots: [SlotSpec::new("chart-canvas", part_key="chart.root", role="img")],
    props: [
      PropSpec::value("xs", ty=Structured("number[]")),
      PropSpec::value("ys", ty=Structured("number[]")),
      PropSpec::value("width", ty=Float),
      PropSpec::value("height", ty=Float),
      PropSpec::value("curve", ty=Text),
      PropSpec::value("max_points", ty=Int),
      PropSpec::value("tone", ty=Text),
    ],
    events: [],
    actions: [],
  }
}

///|
pub fn pie_chart_spec() -> ComponentSpec {
  {
    name: "ui-kit::PieChart",
    js_name: "PieChart",
    layer: Widget,
    meta: ComponentMeta::new(role="img"),
    slots: [SlotSpec::new("chart-canvas", part_key="chart.root", role="img")],
    props: [
      PropSpec::value("slices", ty=Structured("ChartSliceItem[]")),
      PropSpec::value("size", ty=Float),
      PropSpec::value("inner_ratio", ty=Float),
    ],
    events: [],
    actions: [],
  }
}

///|
pub fn band_bar_chart_spec() -> ComponentSpec {
  {
    name: "ui-kit::BandBarChart",
    js_name: "BandBarChart",
    layer: Widget,
    meta: ComponentMeta::new(role="img"),
    slots: [SlotSpec::new("chart-canvas", part_key="chart.root", role="img")],
    props: [
      PropSpec::value("items", ty=Structured("ChartSliceItem[]")),
      PropSpec::value("width", ty=Float),
      PropSpec::value("height", ty=Float),
    ],
    events: [],
    actions: [],
  }
}

///|
pub fn code_view_spec() -> ComponentSpec {
  {
    name: "ui-kit::CodeView",
    js_name: "CodeView",
    layer: Widget,
    meta: ComponentMeta::new(role="code"),
    slots: [SlotSpec::new("code-root", part_key="code.root", role="code")],
    props: [
      PropSpec::value("code", ty=Text),
      PropSpec::value("language", ty=Text),
      PropSpec::value("line_height", ty=Float),
      PropSpec::value("viewport_height", ty=Float),
      PropSpec::value("highlight_line", ty=Int),
    ],
    events: [],
    actions: [],
  }
}

///|
pub fn diff_view_spec() -> ComponentSpec {
  {
    name: "ui-kit::DiffView",
    js_name: "DiffView",
    layer: Widget,
    meta: ComponentMeta::new(role="region"),
    slots: [SlotSpec::new("diff-root", part_key="code.root", role="region")],
    props: [
      PropSpec::value("before", ty=Text),
      PropSpec::value("after", ty=Text),
      PropSpec::value("context_lines", ty=Int),
    ],
    events: [],
    actions: [],
  }
}

///|
pub fn math_formula_spec() -> ComponentSpec {
  {
    name: "ui-kit::MathFormula",
    js_name: "MathFormula",
    layer: Widget,
    meta: ComponentMeta::new(role="math"),
    slots: [SlotSpec::new("math-canvas", part_key="math.root", role="math")],
    props: [
      PropSpec::value("formula", ty=Text),
      PropSpec::value("font_size", ty=Float),
      PropSpec::value("display", ty=Bool),
      PropSpec::value("color", ty=Text),
    ],
    events: [],
    actions: [],
  }
}

///|
pub fn rich_text_spec() -> ComponentSpec {
  {
    name: "ui-kit::RichText",
    js_name: "RichText",
    layer: Widget,
    meta: ComponentMeta::new(role="document"),
    slots: [
      SlotSpec::new("richtext-root", part_key="richtext.root", role="document"),
    ],
    props: [PropSpec::value("markdown", ty=Text)],
    events: [],
    actions: [],
  }
}

///|
pub fn markdown_document_spec() -> ComponentSpec {
  {
    name: "ui-kit::MarkdownDocument",
    js_name: "MarkdownDocument",
    layer: Widget,
    meta: ComponentMeta::new(role="document"),
    slots: [
      SlotSpec::new("markdown-root", part_key="markdown.root", role="document"),
    ],
    props: [
      PropSpec::value("source", ty=Text),
      PropSpec::value("streaming", ty=Bool),
      PropSpec::value("cjk_spacing", ty=Bool),
    ],
    events: [],
    actions: [],
  }
}

///|
/// Return all 13 Layer 3 composite widget specs (`layer: Widget`).
pub fn widget_component_specs() -> Array[ComponentSpec] {
  [
    icon_spec(),
    metric_card_spec(),
    bar_chart_spec(),
    stacked_bar_spec(),
    line_chart_spec(),
    area_chart_spec(),
    pie_chart_spec(),
    band_bar_chart_spec(),
    code_view_spec(),
    diff_view_spec(),
    math_formula_spec(),
    rich_text_spec(),
    markdown_document_spec(),
  ]
}
