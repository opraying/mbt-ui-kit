///|
/// Minimal runnable `opraying/ui-kit` showcase:
/// builds a real multi-component `@ui.ViewNode` tree from the `UiKitComponents` facade,
/// collects every emitted Tailwind class into a `TailwindSheet`, and renders a self-contained
/// HTML preview document (verified on both `native` and `js` targets).

///|
fn map_ui_tag_to_html(tag : String) -> String {
  match tag {
    "ui:row_button" => "button"
    "ui:label" => "span"
    "ui:text_field" => "input"
    "ui:slider" => "input"
    "ui:progress" => "progress"
    "ui:divider" => "hr"
    "ui:scroll" | "ui:vstack" | "ui:hstack" => "div"
    _ => tag
  }
}

///|
fn render_html(
  node : @ui.RenderedNode,
  sheet : @tw.TailwindSheet,
  sb : StringBuilder,
) -> Unit {
  match node {
    REmpty => ()
    RText(s) => sb.write_string(s)
    RDynText(f) => sb.write_string(f())
    RFragment(items) =>
      for child in items {
        render_html(child, sheet, sb)
      }
    RElement(tag~, attrs~, props~, children~, ..) => {
      let html_tag = map_ui_tag_to_html(tag)
      sb.write_string("<\{html_tag}")
      if tag == "ui:slider" {
        sb.write_string(" type=\"range\"")
      }
      for pair in attrs {
        let (k, v) = pair
        if k == "class" && !v.is_empty() {
          sheet.add_classes(v)
        }
        sb.write_string(" \{k}=\"\{v}\"")
      }
      if html_tag == "input" || html_tag == "hr" {
        sb.write_string(" />")
      } else {
        sb.write_string(">")
        for p in props {
          match p {
            ("text", Str(s)) => sb.write_string(s)
            _ => ()
          }
        }
        for child in children {
          render_html(child, sheet, sb)
        }
        sb.write_string("</\{html_tag}>")
      }
    }
  }
}

///|
fn row(
  children : Array[@ui.ViewNode[String, @ui.NoEnv]],
) -> @ui.ViewNode[String, @ui.NoEnv] {
  @ui.ViewBuilder::make("ui:hstack")
  .class_name("flex flex-row flex-wrap items-center gap-2")
  .children(children)
}

///|
/// Showcase page built only from the ctx-free `UiKitComponents` facade.
fn build_demo_page() -> @ui.ViewNode[String, @ui.NoEnv] {
  @ui.ViewBuilder::make("ui:vstack")
  .class_name("flex flex-col gap-4 max-w-3xl")
  .children([
    @kit.breadcrumb(items=[
      @kit.Item::new("home", label="UiKit"),
      @kit.Item::new("gallery", label="Basic Example"),
    ]),
    @kit.tabs(
      items=[
        @kit.Item::new("controls", label="Controls"),
        @kit.Item::new("overlays", label="Overlays"),
        @kit.Item::new("data", label="Workbench"),
      ],
      initial="controls",
    ),
    @kit.card(title="UiKit Core Controls", detail="UiKitComponents facade", children=[
      row([
        @kit.button("Primary", variant="primary"),
        @kit.button("Secondary", variant="secondary"),
        @kit.button("Outline", variant="outline"),
        @kit.button("Danger", variant="danger"),
        @kit.badge(label="PASS", tone="success"),
        @kit.kbd(text="⌘K"),
      ]),
      @kit.separator(),
      @kit.field(label="Module", hint="Zero-FFI native + js component kit"),
      @kit.input(initial="opraying/ui-kit", placeholder="Package name"),
      row([
        @kit.switch(initial=true),
        @kit.checkbox(initial=true, label="Enable AgentBridge"),
        @kit.avatar(initials="UK", size="md", tone="accent"),
      ]),
      @kit.slider(initial=68.0, min=0.0, max=100.0, label="Opacity"),
      @kit.progress(value=0.72, label="Migration progress"),
      @kit.callout(
        title="Zero Hardcoded Colors",
        body="All styles resolved from DesignSystemSpec.",
        tone="info",
      ),
    ]),
    @kit.data_table(
      columns=[("pkg", "Package"), ("tier", "Layer"), ("status", "Status")],
      rows=[
        { id: "1", cells: ["UiKitBehaviors", "L0", "headless primitives"], },
        { id: "2", cells: ["UiKitSpec", "L1", "specs + AgentBridge"], },
        { id: "3", cells: ["UiKitSkinBuiltin", "L3", "skins"], },
        { id: "4", cells: ["UiKitComponents", "L4", "facade"], },
      ],
      initial_selected_id="4",
    ),
    @kit.pagination(initial=1, total_pages=3),
  ])
}

///|
fn main {
  let design = @skins.apple_hig().design()
  let comp : @ui.UiComp[Unit, Unit, String, @ui.NoEnv] = @ui.UiComp::make(
    "basic-demo",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) { build_demo_page() },
  )
  let tree = @ui.MountedTree::mount(comp, (), @ui.RuntimeContext::new())
  let sheet = @tw.TailwindSheet::new(design~)
  let body = StringBuilder()
  render_html(tree.render(), sheet, body)
  tree.dispose()
  let vars_css = design.to_css_variables_stylesheet()
  let tw_css = sheet.to_css()
  let html = "<!doctype html><html><head><meta charset=\"utf-8\"><style>\n" +
    vars_css +
    "\n" +
    tw_css +
    "\n</style></head><body class=\"bg-canvas text-label p-6\">\n" +
    body.to_string() +
    "\n</body></html>"
  let skill_md = @codegen.generate_agent_skill_md()
  println(
    "mbt-ui-kit basic example: ok (preset=\{design.name}, specs=\{@spec.all_component_specs().length()}, html=\{html.length()}B, css=\{tw_css.length()}B, skill_md=\{skill_md.length()}B)",
  )
}
