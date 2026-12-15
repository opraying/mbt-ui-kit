///|
fn[Msg] dump_vnode(
  vn : @Ui.ViewNode[Msg, @Ui.NoEnv],
  sb : StringBuilder,
) -> Unit {
  fn walk(n : @Ui.VNode[Msg]) -> Unit {
    match n {
      Empty => ()
      Text(t) => sb.write_string("text:" + t + "\n")
      DynText(f) => sb.write_string("text:" + f() + "\n")
      Element(tag~, dyn_attrs~, props~, children~, ..) => {
        sb.write_string("tag:" + tag + "\n")
        for p in props {
          match p.1 {
            Str(s) => sb.write_string("prop:" + p.0 + "=" + s + "\n")
            Bool(b) =>
              sb.write_string("prop:" + p.0 + "=" + b.to_string() + "\n")
            Num(v) =>
              sb.write_string("prop:" + p.0 + "=" + v.to_string() + "\n")
            Bytes(bs) =>
              sb.write_string(
                "prop:" + p.0 + "=bytes(" + bs.length().to_string() + ")\n",
              )
          }
        }
        for da in dyn_attrs {
          sb.write_string("dyn:" + da.0 + "\n")
        }
        for c in children {
          walk(c)
        }
      }
      Fragment(children) =>
        for c in children {
          walk(c)
        }
      Child(cm) => sb.write_string("child:" + cm.comp_name + "\n")
      BoundPlace(fallback~, ..) =>
        match fallback {
          Some(f) => walk(f)
          None => ()
        }
      ClientOnly(fallback~, ..) => walk(fallback)
    }
  }
  walk(vn.to_vnode())
}

///|
fn render_tree_snap(view : @Ui.ViewNode[Unit, @Ui.NoEnv]) -> String {
  let sb = StringBuilder()
  dump_vnode(view, sb)
  sb.to_string()
}

///|
test "UiKitWidgets icon_view, charts, code_view, markdown_document, and rich_editor render HDB1" {
  let snap_icon = render_tree_snap(
    @widgets.icon_by_name("search", size=20.0, prefer_native_symbol=true),
  )
  assert_true(snap_icon.contains("ui:custom:canvas"))
  assert_true(snap_icon.contains("prop:batch=bytes("))
  assert_true(snap_icon.contains("iconName=search"))

  let hl = @widgets.highlight_code_lines(
    ["let x = 42 // comment", "fn main() {}"],
    language="mbt",
  )
  assert_eq(hl.length(), 2)
  assert_true(hl[0].length() >= 3)

  let snap_line = render_tree_snap(
    @widgets.line_chart(
      [0.0, 1.0, 2.0, 3.0, 4.0],
      [10.0, 25.0, 15.0, 40.0, 32.0],
      max_points=4,
    ),
  )
  assert_true(snap_line.contains("prop:batch=bytes("))

  let snap_area = render_tree_snap(
    @widgets.area_chart([0.0, 1.0, 2.0], [5.0, 15.0, 8.0]),
  )
  assert_true(snap_area.contains("prop:batch=bytes("))

  let snap_band = render_tree_snap(
    @widgets.band_bar_chart([
      ("Q1", 12.0, SeriesAccent),
      ("Q2", 24.0, SeriesSuccess),
    ]),
  )
  assert_true(snap_band.contains("prop:batch=bytes("))

  let snap_pie = render_tree_snap(
    @widgets.pie_chart([("A", 60.0, SeriesAccent), ("B", 40.0, SeriesWarning)]),
  )
  assert_true(snap_pie.contains("prop:batch=bytes("))
  assert_true(snap_pie.contains("A"))
  assert_true(snap_pie.contains("B"))

  let snap_md = render_tree_snap(
    @widgets.markdown_document(
      "# Hello\n\n中文English混合 with $x^2 + 1$\n\n```mbt\nlet a = 1\n",
      streaming=true,
      cjk_spacing=true,
    ),
  )
  assert_true(snap_md.contains("Hello"))
  assert_true(snap_md.contains("let a = 1"))

  let snap_math = render_tree_snap(@widgets.math_formula_view("\\frac{a}{b}"))
  assert_true(snap_math.contains("mathTex="))
  assert_true(snap_math.contains("prop:batch=bytes("))

  let ed = @widgets.RichEditorController::from_markdown("Hello")
  assert_true(ed.insert_text(" World"))
  assert_true(ed.to_markdown().contains("World"))
  assert_true(ed.undo())
  assert_true(ed.redo())

  let code_ed = @widgets.CodeEditorController::from_string(
    "fn a() {}\nfn b() {}\n",
  )
  code_ed.insert("// ")
  assert_true(code_ed.text().has_prefix("// "))
  assert_true(code_ed.undo())
  assert_true(code_ed.toggle_fold(0, 1))

  let snap_diff = render_tree_snap(
    @widgets.diff_view("line1\nline2\n", "line1\nline2b\n"),
  )
  assert_true(snap_diff.contains("line1"))

  let ctrl = @editor.RichEditorController::from_markdown(
    "# Title\n\nHello **world**",
    viewport_width=480.0,
    line_height=20.0,
  )
  let m1 = @widgets.compute_rich_viewport_metrics(ctrl, 0.0, 200.0)
  assert_eq(m1.blocks.length(), 2)
  let snap_rv = render_tree_snap(@widgets.rich_text_view("# Hi\n\n**ok**"))
  assert_true(snap_rv.contains("Hi"))
  let _ : @Ui.ViewNode[Unit, @Ui.NoEnv] = @widgets.icon_view(
    @icons.IconId::Check,
    size=16.0,
  )
  let snap_cv = render_tree_snap(@widgets.code_view("let x = 1\n"))
  assert_true(snap_cv.contains("tag:ui:scroll") || snap_cv.contains("child:"))
  let snap_ed_v = render_tree_snap(
    @widgets.rich_editor_viewport(
      @editor.RichEditorController::from_markdown("Hello"),
    ),
  )
  assert_true(
    snap_ed_v.contains("child:") || snap_ed_v.contains("tag:ui:vstack"),
  )
  let snap_mc = render_tree_snap(@widgets.metric_card("FPS", fn() { "60" }))
  assert_true(snap_mc.contains("FPS"))
  let snap_bc = render_tree_snap(
    @widgets.bar_chart([Some(10.0), Some(20.0), None]),
  )
  assert_true(snap_bc.contains("tag:ui:hstack"))
  let snap_sb = render_tree_snap(
    @widgets.stacked_bar([
      @widgets.StackedSegment::new("Code", 40.0, SeriesAccent),
      @widgets.StackedSegment::new("Idle", 60.0, SeriesMuted),
    ]),
  )
  assert_true(snap_sb.contains("Code"))
  let snap_ft = render_tree_snap(
    @widgets.frame_timeline(
      [{ stages: [4.0, 2.0], }],
      [SeriesAccent, SeriesSuccess],
      { start: 0, count: 1, },
    ),
  )
  assert_true(snap_ft.contains("tag:ui:vstack"))
}
