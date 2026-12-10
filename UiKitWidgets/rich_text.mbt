///|
/// RichText, TeX Math Formula (`UiKitRichtext`), Markdown document (`UiKitMarkdown`),
/// Rich Editor (`UiKitRichtextKernel`), and Code Editor / Diff Viewer (`UiKitEditor`) Widgets.

///|
/// Render a TeX math expression using `@richtext.{parse_tex_math,layout_math,render_math_batch}`.
pub fn[Msg, R] math_formula_view(
  tex : String,
  font_size~ : Double = 16.0,
  display~ : Bool = true,
  color~ : UInt32? = None,
  palette~ : @recipes.SemanticPalette? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let pal = @recipes.resolve_kit_palette(palette)
  let ast = @richtext.parse_tex_math(tex)
  let mbox = @richtext.layout_math(ast, font_size~, display~)
  let c_hex = color.unwrap_or(pal.label)
  let padding = 6.0
  let batch = @richtext.render_math_batch(
    mbox,
    color=kit_color_from_argb(c_hex),
    padding~,
  )
  let w = (mbox.width + padding * 2.0).max(24.0)
  let h = (mbox.height() + padding * 2.0).max(20.0)
  let canvas = drawing_batch_canvas(
    batch,
    w,
    h,
    extra_props=[("mathTex", tex)],
    id=id + "-canvas",
  )
  @UiKitReactive.comp_col(
    id~,
    class="overflow-hidden rounded-md self-start shrink-0 bg-surface border border-line p-2",
    width=Some(w + 16.0),
    height=Some(h + 16.0),
    children=[canvas],
  )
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
fn[Msg, R] rich_inline_walk(
  items : Array[@richtext.RichInline],
  pal : @recipes.SemanticPalette,
  out : Array[@Ui.ViewNode[Msg, R]],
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
        out.push(@UiKitReactive.comp_text(t, class=cls, color=Some(pal.label)))
      }
      Code(t) =>
        out.push(
          @UiKitReactive.comp_text(
            t,
            class=base_cls + " font-mono px-1 rounded",
            color=Some(pal.success),
            bg=Some(pal.surface),
          ),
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
        out.push(@UiKitReactive.comp_text(alt, class=base_cls + " text-muted"))
      }
      HardBreak => out.push(@UiKitReactive.comp_text(" ", class=base_cls))
    }
  }
}

///|
fn[Msg, R] rich_inline_nodes(
  inlines : Array[@richtext.RichInline],
  pal : @recipes.SemanticPalette,
  base_cls~ : String = "text-sm",
) -> Array[@Ui.ViewNode[Msg, R]] {
  let out : Array[@Ui.ViewNode[Msg, R]] = []
  rich_inline_walk(inlines, pal, out, base_cls, false, false)
  out
}

///|
fn[Msg, R] rich_inline_line(
  inlines : Array[@richtext.RichInline],
  pal : @recipes.SemanticPalette,
  base_cls~ : String = "text-sm",
) -> @Ui.ViewNode[Msg, R] {
  let spans = rich_inline_nodes(inlines, pal, base_cls~)
  @UiKitReactive.comp_row(
    class="flex-wrap items-baseline gap-0",
    children=spans,
  )
}

///|
/// Structured rich-text reader built over `@richtext.RichDoc::from_markdown`.
pub fn[Msg, R] rich_text_view(
  source : String,
  palette~ : @recipes.SemanticPalette? = None,
  id~ : String = "kit-rich-text",
) -> @Ui.ViewNode[Msg, R] {
  let pal = @recipes.resolve_kit_palette(palette)
  let doc = @richtext.RichDoc::from_markdown(source)
  let children : Array[@Ui.ViewNode[Msg, R]] = []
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
      ThematicBreak => children.push(@UiKitReactive.divider())
      _ =>
        children.push(
          rich_inline_line(
            {
              let sub : @richtext.RichDoc = { blocks: [blk], }
              [@richtext.RichInline::Text(sub.plain_text())]
            },
            pal,
          ),
        )
    }
  }
  @UiKitReactive.comp_col(id~, class="w-full gap-2 self-start", children~)
}

///|
/// Stateful rich-document controller backed by `UiKitRichtextKernel`.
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
/// Rich text edit surface backed by `rich_editor_viewport` / `RichEditorController`.
pub fn[Msg, R] rich_editor_view(
  value : String,
  on_change : (String) -> Unit,
  on_undo~ : (() -> Unit)? = None,
  on_redo~ : (() -> Unit)? = None,
  palette~ : @recipes.SemanticPalette? = None,
  id~ : String = "kit-rich-editor",
) -> @Ui.ViewNode[Msg, R] {
  let _ = on_undo
  let _ = on_redo
  let pal = @recipes.resolve_kit_palette(palette)
  let ctrl = @editor.RichEditorController::from_markdown(
    value,
    viewport_width=420.0,
    line_height=20.0,
  )
  @UiKitReactive.comp_col(
    id~,
    class="w-full max-w-[36rem] self-start rounded-(--radius-card) border border-line bg-elevated p-3 gap-2",
    children=[
      @UiKitReactive.comp_text(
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
}

///|
/// Stateful code editor controller backed by `UiKitEditor` (`TextBuffer`, `DisplayMap`, `SelectionSet`).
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
/// Unified or split code diff viewer powered by `UiKitEditor`'s `DiffModel`.
pub fn[Msg, R] diff_view(
  old_source : String,
  new_source : String,
  context_lines~ : Int32 = 3,
  palette~ : @recipes.SemanticPalette? = None,
  id~ : String = "kit-diff-view",
) -> @Ui.ViewNode[Msg, R] {
  let pal = @recipes.resolve_kit_palette(palette)
  let model = @editor.DiffModel::compute(old_source, new_source, context_lines~)
  let urows = model.unified_rows()
  let row_nodes : Array[@Ui.ViewNode[Msg, R]] = []
  for r in urows {
    let (prefix, bg_hex, fg_hex) = match r.kind {
      @editor.Added =>
        (
          "+",
          if @recipes.active_dark() {
            0x064e3bU
          } else {
            0xdcfce7U
          },
          pal.success,
        )
      @editor.Deleted =>
        (
          "-",
          if @recipes.active_dark() {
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
      @UiKitReactive.comp_row(
        class="w-full px-2 py-0.5 gap-2 items-center",
        bg=Some(bg_hex),
        children=[
          @UiKitReactive.comp_text(
            ln_str,
            class="text-[12] font-mono w-8 text-right",
            color=Some(pal.muted),
          ),
          @UiKitReactive.comp_text(
            prefix,
            class="text-[12] font-mono w-5 shrink-0",
            color=Some(fg_hex),
          ),
          @UiKitReactive.comp_text(
            r.text,
            class="text-[12] font-mono flex-1",
            color=Some(fg_hex),
          ),
        ],
      ),
    )
  }
  @UiKitReactive.comp_col(
    id~,
    class="w-full rounded-lg overflow-hidden",
    bg=Some(pal.canvas),
    children=row_nodes,
  )
}

///|
fn spans_plain_text(
  spans : Array[@markdown.Span],
  cjk_spacing : Bool,
) -> String {
  let sb = StringBuilder()
  for sp in spans {
    sb.write_string(sp.text)
  }
  let raw = sb.to_string()
  if cjk_spacing {
    let (marked, _) = @markdown.mark_cjk_flanks(raw)
    @markdown.strip_cjk_marks(marked)
  } else {
    raw
  }
}

///|
fn[Msg, R] render_markdown_block_view(
  block : @markdown.Block,
  cjk_spacing : Bool,
) -> @Ui.ViewNode[Msg, R] {
  match block {
    H1(spans~, ..) =>
      @UiKitReactive.comp_text(
        spans_plain_text(spans, cjk_spacing),
        class="text-2xl font-bold text-label",
      )
    H2(spans~, ..) =>
      @UiKitReactive.comp_text(
        spans_plain_text(spans, cjk_spacing),
        class="text-xl font-bold text-label",
      )
    H3(spans~, ..) =>
      @UiKitReactive.comp_text(
        spans_plain_text(spans, cjk_spacing),
        class="text-lg font-semibold text-label",
      )
    P(spans~, ..) =>
      @UiKitReactive.comp_text(
        spans_plain_text(spans, cjk_spacing),
        class="text-sm text-label",
      )
    Li(spans~, marker~, depth~, checked~, ..) => {
      let prefix = match checked {
        Some(true) => "[x] "
        Some(false) => "[ ] "
        None => marker + " "
      }
      let indent = (depth.to_double() * 14.0).max(0.0)
      @Ui.ViewBuilder::make(@UiHostCore.NativeKind::HStack.tag())
      .prop_str("class", "w-full gap-1")
      .prop_num("pad_left", indent)
      .children([
        @UiKitReactive.comp_text(
          prefix + spans_plain_text(spans, cjk_spacing),
          class="text-sm text-label",
        ),
      ])
    }
    Quote(spans~, ..) =>
      @UiKitReactive.comp_col(
        class="bg-surface border-l-2 border-line rounded-[6] px-3 py-2",
        children=[
          @UiKitReactive.comp_text(
            spans_plain_text(spans, cjk_spacing),
            class="text-sm text-muted",
          ),
        ],
      )
    Callout(callout=callout_kind, spans~, ..) => {
      let tone : @UiKitReactive.Tone = match callout_kind {
        Note => Info
        Tip => Success
        Important | Warning => Warning
        Caution => Danger
      }
      @UiKitReactive.callout(
        @markdown.callout_kind_name(callout_kind),
        spans_plain_text(spans, cjk_spacing),
        tone~,
      )
    }
    Code(text~, language~, ..) => {
      let lang = if language != "" { language } else { "plain" }
      @UiKitReactive.comp_col(
        class="bg-surface border border-line rounded-[8] p-2.5 gap-1",
        children=[
          @UiKitReactive.comp_text(
            lang,
            class="text-[12] text-muted font-semibold",
          ),
          @UiKitReactive.comp_text(text, class="text-[12] font-mono text-label"),
        ],
      )
    }
    Hr(..) => @UiKitReactive.divider()
    Table(rows~, ..) => {
      let row_nodes : Array[@Ui.ViewNode[Msg, R]] = []
      for row_cells in rows {
        let cell_nodes : Array[@Ui.ViewNode[Msg, R]] = []
        for cell in row_cells {
          let cls = if cell.header {
            "flex-1 text-[12] font-bold text-label"
          } else {
            "flex-1 text-[12] text-muted"
          }
          cell_nodes.push(
            @UiKitReactive.comp_text(
              spans_plain_text(cell.spans, cjk_spacing),
              class=cls,
            ),
          )
        }
        row_nodes.push(
          @UiKitReactive.comp_row(
            class="w-full gap-2 px-2 py-1 bg-surface border border-line rounded-[6]",
            children=cell_nodes,
          ),
        )
      }
      @UiKitReactive.comp_col(class="w-full gap-1", children=row_nodes)
    }
    Details(summary~, body~, ..) =>
      @UiKitReactive.comp_col(
        class="bg-surface border border-line rounded-[8] p-3 gap-1",
        children=[
          @UiKitReactive.comp_text(
            spans_plain_text(summary, cjk_spacing),
            class="text-sm font-semibold text-label",
          ),
          @UiKitReactive.comp_text(body, class="text-[12] text-muted"),
        ],
      )
    Math(source~, ..) =>
      @UiKitReactive.comp_text(
        source,
        class="text-sm font-mono text-label bg-surface px-2 py-1 rounded-[6]",
      )
  }
}

///|
/// Render a Markdown string (with streaming repair & CJK flanking spacing) into an `@Ui.ViewNode`.
pub fn[Msg, R] markdown_document(
  source : String,
  streaming~ : Bool = false,
  cjk_spacing~ : Bool = true,
  class~ : String = "",
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let effective = if streaming {
    @markdown.repair_streaming(source)
  } else {
    source
  }
  let blocks = @markdown.parse_markdown(effective)
  let children = blocks.map(fn(b) { render_markdown_block_view(b, cjk_spacing) })
  @UiKitReactive.comp_col(id~, class="w-full gap-2 \{class}", children~)
}
