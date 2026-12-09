///|
fn collect_str_prop(node : @view.ViewNode, key : String) -> String? {
  for kv in node.str_props {
    if kv.0 == key {
      return Some(kv.1)
    }
  }
  for child in node.children {
    match collect_str_prop(child, key) {
      Some(v) => return Some(v)
      None => ()
    }
  }
  None
}

///|
test "kit icon_view, code_view, charts, markdown_document, and rich_text engines" {
  let search_icon = @components.icon_by_name(
    "search",
    size=20.0,
    prefer_native_symbol=true,
  )
  assert_eq(collect_str_prop(search_icon, "iconName"), Some("search"))
  assert_true(collect_str_prop(search_icon, "canvas2dOps") is Some(_))

  let hl = @components.highlight_code_lines(
    ["let x = 42 // comment", "fn main() {}"],
    language="mbt",
  )
  assert_eq(hl.length(), 2)
  assert_true(hl[0].length() >= 3)

  let line_c = @components.line_chart(
    [0.0, 1.0, 2.0, 3.0, 4.0],
    [10.0, 25.0, 15.0, 40.0, 32.0],
    max_points=4,
  )
  assert_true(collect_str_prop(line_c, "canvas2dOps") is Some(_))

  let area_c = @components.area_chart([0.0, 1.0, 2.0], [5.0, 15.0, 8.0])
  assert_true(collect_str_prop(area_c, "canvas2dOps") is Some(_))

  let band_c = @components.band_bar_chart([
    ("Q1", 12.0, SeriesAccent),
    ("Q2", 24.0, SeriesSuccess),
  ])
  assert_true(collect_str_prop(band_c, "canvas2dOps") is Some(_))

  let pie_c = @components.pie_chart([
    ("A", 60.0, SeriesAccent),
    ("B", 40.0, SeriesWarning),
  ])
  assert_eq(pie_c.children.length(), 2)

  let md = @components.markdown_document(
    "# Hello\n\n中文English混合 with $x^2 + 1$\n\n```mbt\nlet a = 1\n",
    streaming=true,
    cjk_spacing=true,
  )
  assert_true(md.children.length() >= 3)

  let math_v = @components.math_formula_view("\\frac{a}{b}")
  assert_eq(collect_str_prop(math_v, "mathTex"), Some("\\frac{a}{b}"))
  assert_true(collect_str_prop(math_v, "canvas2dOps") is Some(_))

  let ed = @components.RichEditorController::from_markdown("Hello")
  assert_true(ed.insert_text(" World"))
  assert_true(ed.to_markdown().contains("World"))
  assert_true(ed.undo())
  assert_true(ed.redo())

  let code_ed = @components.CodeEditorController::from_string(
    "fn a() {}\nfn b() {}\n",
  )
  code_ed.insert("// ")
  assert_true(code_ed.text().has_prefix("// "))
  assert_true(code_ed.undo())
  assert_true(code_ed.toggle_fold(0, 1))

  let diff_v = @components.diff_view("line1\nline2\n", "line1\nline2b\n")
  assert_true(diff_v.children.length() >= 1)
}

///|
test "Wave 3 kit object_inspector and rich_editor_viewport integration" {
  let val = @state.ObjectValue::from_json_string(
    "{\"config\":{\"theme\":\"dark\",\"fps\":60},\"items\":[1,2,3]}",
  ).unwrap()
  let exp = @view.create_signal(["$", "$.config"])
  let obj_v = @components.object_inspector(
    val,
    exp,
    query="theme",
    id="obj-insp",
  )
  assert_eq(collect_str_prop(obj_v, "testID"), Some("obj-insp"))

  let ctrl = @editor.RichEditorController::from_markdown(
    "# Title\n\nHello **world**",
    viewport_width=480.0,
    line_height=20.0,
  )
  let m1 = @components.compute_rich_viewport_metrics(ctrl, 0.0, 200.0)
  assert_true(m1.blocks.length() == 2)
  assert_eq(m1.blocks[0].heading_level, 1)
  assert_true(m1.blocks[1].spans.any(fn(s) { s.bold && s.text == "world" }))
  assert_true(m1.caret_rect is Some(_))

  // IME preedit + formatting toggle updates viewport metrics
  ctrl.compose_start()
  ctrl.compose_update("nihao", cursor_offset=5)
  let m2 = @components.compute_rich_viewport_metrics(ctrl, 0.0, 200.0)
  assert_true(m2.composing)
  assert_eq(m2.preedit_text, "nihao")
  assert_true(ctrl.compose_commit("你好"))
  let m3 = @components.compute_rich_viewport_metrics(ctrl, 0.0, 200.0)
  assert_false(m3.composing)

  let changes : Array[String] = []
  let vp = @components.rich_editor_viewport(
    ctrl,
    viewport_width=480.0,
    viewport_height=220.0,
    on_change=Some(fn(md) { changes.push(md) }),
    id="rich-vp",
  )
  assert_eq(collect_str_prop(vp, "testID"), Some("rich-vp"))
  ignore(ctrl.toggle_mark("strong"))
  assert_true(ctrl.undo())
  assert_eq(changes.length(), 0)
}
