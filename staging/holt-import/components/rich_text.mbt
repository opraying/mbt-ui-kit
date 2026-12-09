///|
/// RichText, TeX Math Formula, Rich Editor (`holt/richtext/kernel`), and Code
/// Editor / Diff Viewer (`holt/editor`) Kit Components (`native+js`).

///|
/// Render a TeX math expression using `@richtext.{parse_tex_math,layout_math,render_math_drawing}`.
pub fn math_formula_view(
  tex : String,
  font_size~ : Double = 16.0,
  display~ : Bool = true,
  color~ : UInt32? = None,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let ast = @richtext.parse_tex_math(tex)
  let mbox = @richtext.layout_math(ast, font_size~, display~)
  let c_hex = color.unwrap_or(pal.label)
  let padding = 6.0
  let drawing = @richtext.render_math_drawing(
    mbox,
    color=kit_color_from_argb(c_hex),
    padding~,
  )
  let w = (mbox.width + padding * 2.0).max(24.0)
  let h = (mbox.height() + padding * 2.0).max(20.0)
  let canvas = drawing_canvas(drawing, w, h, id=id + "-canvas")
  canvas.str_props.push(("mathTex", tex))
  // Clip glyph strokes to the formula viewport.
  @view.column(
    id~,
    class="overflow-hidden rounded-md self-start shrink-0 bg-surface border border-line p-2",
    children=[canvas],
  )
  .w(w + 16.0)
  .h(h + 16.0)
}

///|
/// Compute normalized clipboard export text for a reported selection over markdown.
pub fn rich_selected_markdown(
  markdown_src : String,
  reported : @richtext.ReportedSelection,
  format~ : @richtext.TextSelectionFormat = @richtext.Markdown,
) -> String {
  let doc = @richtext.RichDoc::from_markdown(markdown_src)
  @richtext.selected_text(
    doc,
    @richtext.DocumentSource::Markdown(markdown_src),
    reported,
    format,
  )
}

///|
/// Flatten `RichInline` into view nodes so Strong/Em/Code paint as real spans
/// (not markdown punctuation, not plain_text that drops weight).
fn rich_inline_walk(
  items : Array[@richtext.RichInline],
  pal : @theme.SemanticPalette,
  out : Array[@view.ViewNode],
  base_cls : String,
  bold : Bool,
  em : Bool,
) -> Unit {
  for inl in items {
    match inl {
      Text(t) => {
        let mut cls = base_cls
        if bold {
          cls = cls + " font-bold"
        }
        if em {
          cls = cls + " italic"
        }
        let node = @view.text(t, class=cls).text_color(pal.label)
        if em {
          ignore(node.str_prop("fontStyle", "italic"))
        }
        out.push(node)
      }
      Code(t) =>
        out.push(
          @view.text(t, class=base_cls + " font-mono px-1 rounded")
          .text_color(pal.success)
          .bg(pal.surface),
        )
      Strong(kids) => rich_inline_walk(kids, pal, out, base_cls, true, em)
      Em(kids) => rich_inline_walk(kids, pal, out, base_cls, bold, true)
      Link(text~, href~) => {
        let _ = href
        rich_inline_walk(text, pal, out, base_cls, bold, em)
      }
      Math(tex~) =>
        out.push(
          math_formula_view(
            tex,
            font_size=14.0,
            display=false,
            palette=Some(pal),
          ),
        )
      Image(alt~, src~) => {
        let _ = src
        out.push(@view.text(alt, class=base_cls + " text-muted"))
      }
      HardBreak => out.push(@view.text(" ", class=base_cls))
    }
  }
}

///|
fn rich_inline_nodes(
  inlines : Array[@richtext.RichInline],
  pal : @theme.SemanticPalette,
  base_cls~ : String = "text-sm",
) -> Array[@view.ViewNode] {
  let out : Array[@view.ViewNode] = []
  rich_inline_walk(inlines, pal, out, base_cls, false, false)
  out
}

///|
/// Join inline text runs as children of a single Text leaf so the host
/// measures one attributed string (Phase C nested Text). A flex row of
/// sibling Text views leaves italic side bearings and an extra gap
/// before punctuation even with `gap-0`. Widget inlines (math, etc.)
/// still fall back to a baseline row.
fn rich_inline_line(
  inlines : Array[@richtext.RichInline],
  pal : @theme.SemanticPalette,
  base_cls~ : String = "text-sm",
) -> @view.ViewNode {
  let spans = rich_inline_nodes(inlines, pal, base_cls~)
  let mut all_text = true
  for n in spans {
    match n.kind {
      @view.NodeKind::Text => ()
      _ => all_text = false
    }
  }
  if all_text && spans.length() > 0 {
    let parent = @view.text("", class=base_cls)
    for n in spans {
      parent.children.push(n)
    }
    parent
  } else {
    @view.row(class="flex-wrap items-baseline gap-0", children=spans)
  }
}

///|
/// Structured rich-text reader built over `@richtext.RichDoc::from_markdown`.
pub fn rich_text_view(
  source : String,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-rich-text",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let doc = @richtext.RichDoc::from_markdown(source)
  let children : Array[@view.ViewNode] = []
  for blk in doc.blocks {
    match blk {
      Heading(level~, content~) => {
        let cls = match level {
          1 => "text-2xl"
          2 => "text-xl"
          _ => "text-base"
        }
        children.push(
          rich_inline_line(content, pal, base_cls=cls + " font-bold"),
        )
      }
      Paragraph(inlines) => children.push(rich_inline_line(inlines, pal))
      CodeBlock(lang~, code~) =>
        children.push(
          code_view(
            code,
            language=lang,
            viewport_height=140.0,
            palette=Some(pal),
            id="",
          ),
        )
      MathBlock(tex~) =>
        children.push(
          math_formula_view(
            tex,
            font_size=16.0,
            display=true,
            palette=Some(pal),
          ),
        )
      ThematicBreak => children.push(divider())
      _ =>
        children.push(
          rich_inline_line(
            {
              let sub : @richtext.RichDoc = { blocks: [blk], }
              // Fallback: plain only when block shape is exotic.
              [@richtext.RichInline::Text(sub.plain_text())]
            },
            pal,
          ),
        )
    }
  }
  @view.column(id~, class="w-full gap-2 self-start", children~)
}

///|
/// Stateful rich-document controller backed by `holt/richtext/kernel`.
pub struct RichEditorController {
  mut state : @rt_kernel.EditorState
}

///|
pub fn RichEditorController::from_markdown(md : String) -> RichEditorController {
  let schema = @rt_kernel.default_rich_schema()
  let doc = @rt_kernel.doc_from_markdown(schema, md)
  { state: @rt_kernel.EditorState::create(schema, doc=Some(doc)), }
}

///|
pub fn RichEditorController::to_markdown(self : RichEditorController) -> String {
  @rt_kernel.doc_to_markdown(self.state.doc)
}

///|
pub fn RichEditorController::insert_text(
  self : RichEditorController,
  text : String,
) -> Bool {
  let tr = self.state.tr()
  match tr.insert_text(text) {
    Ok(_) => {
      self.state = self.state.apply(tr)
      true
    }
    Err(_) => false
  }
}

///|
pub fn RichEditorController::undo(self : RichEditorController) -> Bool {
  match @rt_kernel.undo(self.state) {
    Some((next_state, _)) => {
      self.state = next_state
      true
    }
    None => false
  }
}

///|
pub fn RichEditorController::redo(self : RichEditorController) -> Bool {
  match @rt_kernel.redo(self.state) {
    Some((next_state, _)) => {
      self.state = next_state
      true
    }
    None => false
  }
}

///|
/// Rich text edit surface: same attributed spans as the reader (not a markdown
/// source textarea). Backed by `rich_editor_viewport` / `RichEditorController`.
pub fn rich_editor_view(
  value : String,
  on_change : (String) -> Unit,
  on_undo~ : (() -> Unit)? = None,
  on_redo~ : (() -> Unit)? = None,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-rich-editor",
) -> @view.ViewNode {
  let _ = on_undo
  let _ = on_redo
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  @view.scoped(tag="rich_editor:" + id, fn() {
    let ctrl = @editor.RichEditorController::from_markdown(
      value,
      viewport_width=420.0,
      line_height=20.0,
    )
    @view.column(
      id~,
      class="w-full max-w-[36rem] self-start rounded-(--radius-card) border border-line bg-elevated p-3 gap-2",
      children=[
        @view.text(
          "Attributed edit — bold / italic as real spans",
          class="text-[12] font-semibold text-muted",
        ),
        rich_editor_viewport(
          ctrl,
          viewport_width=400.0,
          viewport_height=120.0,
          on_change=Some(on_change),
          palette=Some(pal),
          id=id + "-viewport",
        ),
      ],
    )
  })
}

///|
/// Stateful code editor controller backed by `holt/editor` (`TextBuffer`, `DisplayMap`, `SelectionSet`).
pub struct CodeEditorController {
  buffer : @editor.TextBuffer
  display : @editor.DisplayMap
  selections : @editor.SelectionSet
}

///|
pub fn CodeEditorController::from_string(
  src : String,
  language~ : String = "mbt",
  wrap_cols~ : Int32? = None,
) -> CodeEditorController {
  let lang = @highlight.LanguageId::from_name(language)
  let buffer = @editor.TextBuffer::from_string(src, lang~)
  let wrap_mode = match wrap_cols {
    Some(c) if c > 0 => @editor.SoftWrap(cols=c)
    _ => @editor.NoWrap
  }
  let display = @editor.DisplayMap::new(buffer, wrap_mode~)
  { buffer, display, selections: @editor.SelectionSet::single(0), }
}

///|
pub fn CodeEditorController::insert(
  self : CodeEditorController,
  text : String,
) -> Unit {
  self.selections.insert_all(self.buffer, text)
  self.display.rebuild(self.buffer)
}

///|
pub fn CodeEditorController::backspace(self : CodeEditorController) -> Unit {
  self.selections.backspace_all(self.buffer)
  self.display.rebuild(self.buffer)
}

///|
pub fn CodeEditorController::undo(self : CodeEditorController) -> Bool {
  let ok = self.buffer.undo()
  if ok {
    self.display.rebuild(self.buffer)
  }
  ok
}

///|
pub fn CodeEditorController::redo(self : CodeEditorController) -> Bool {
  let ok = self.buffer.redo()
  if ok {
    self.display.rebuild(self.buffer)
  }
  ok
}

///|
pub fn CodeEditorController::text(self : CodeEditorController) -> String {
  self.buffer.to_string()
}

///|
pub fn CodeEditorController::toggle_fold(
  self : CodeEditorController,
  start_line : Int32,
  end_line : Int32,
) -> Bool {
  let res = self.display.folds.toggle(start_line, end_line)
  self.display.rebuild(self.buffer)
  res
}

///|
/// Unified or split code diff viewer powered by `holt/editor`'s `DiffModel`.
pub fn diff_view(
  old_source : String,
  new_source : String,
  context_lines~ : Int32 = 3,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-diff-view",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let model = @editor.DiffModel::compute(old_source, new_source, context_lines~)
  let urows = model.unified_rows()
  let row_nodes : Array[@view.ViewNode] = []
  for r in urows {
    let (prefix, bg_hex, fg_hex) = match r.kind {
      @editor.Added =>
        (
          "+",
          if @view.app_appearance_dark() {
            0x064e3bU
          } else {
            0xdcfce7U
          },
          pal.success,
        )
      @editor.Deleted =>
        (
          "-",
          if @view.app_appearance_dark() {
            0x7f1d1dU
          } else {
            0xfee2e2U
          },
          pal.danger,
        )
      @editor.HunkHeader => (" ", pal.raised, pal.accent)
      @editor.Equal | @editor.Spacer => (" ", pal.canvas, pal.label)
    }
    let ln_str = match r.new_line {
      Some(n) => "\{n + 1}"
      None =>
        match r.old_line {
          Some(o) => "\{o + 1}"
          None => ""
        }
    }
    row_nodes.push(
      @view.row(class="w-full px-2 py-0.5 gap-2 items-center", children=[
        @view.text(ln_str, class="text-[12] font-mono w-8 text-right").text_color(
          pal.muted,
        ),
        @view.text(prefix, class="text-[12] font-mono w-5 shrink-0").text_color(
          fg_hex,
        ),
        @view.text(r.text, class="text-[12] font-mono flex-1").text_color(
          fg_hex,
        ),
      ]).bg(bg_hex),
    )
  }
  @view.column(
    id~,
    class="w-full rounded-lg overflow-hidden",
    children=row_nodes,
  ).bg(pal.canvas)
}
