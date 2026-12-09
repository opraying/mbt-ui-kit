///|
/// Virtualized `rich_editor_viewport` widget integrating `@editor.RichEditorController`
/// with styled inline spans, IME preedit & surrounding text, cursor/selection geometry,
/// and block-level scroll virtualization (`native+js`).

///|
#derive(Eq, Debug)
pub(all) struct RichSpanRun {
  text : String
  bold : Bool
  italic : Bool
  code : Bool
  link : String?
}

///|
#derive(Eq, Debug)
pub(all) struct RichBlockViewModel {
  index : Int32
  kind : String
  heading_level : Int32
  start_pos : Int32
  end_pos : Int32
  y : Double
  height : Double
  spans : Array[RichSpanRun]
}

///|
#derive(Eq, Debug)
pub(all) struct RichEditorViewportMetrics {
  total_height : Double
  visible_start : Int32
  visible_end : Int32
  caret_rect : @editor.CaretRect?
  selection_rects : Array[@editor.CaretRect]
  composing : Bool
  preedit_text : String
  surrounding_range : (Int32, Int32, String)
  blocks : Array[RichBlockViewModel]
}

///|
fn extract_inline_spans(frag : @rt_kernel.Fragment) -> Array[RichSpanRun] {
  let out : Array[RichSpanRun] = []
  for ch in frag.children {
    if ch.is_text() {
      let txt = ch.text.unwrap_or("")
      if txt != "" {
        let mut bold = false
        let mut italic = false
        let mut code = false
        let mut link : String? = None
        for m in ch.marks {
          match m.type_name {
            "bold" | "strong" => bold = true
            "italic" | "em" => italic = true
            "code" => code = true
            "link" => link = Some(m.attrs.get_string("href", ""))
            _ => ()
          }
        }
        out.push({ text: txt, bold, italic, code, link, })
      }
    } else {
      for sub in extract_inline_spans(ch.content) {
        out.push(sub)
      }
    }
  }
  out
}

///|
/// Compute virtualized visible block spans, caret/selection geometry, and IME preedit state
/// for `controller` at `(scroll_top, viewport_height)`.
pub fn compute_rich_viewport_metrics(
  controller : @editor.RichEditorController,
  scroll_top : Double,
  viewport_height : Double,
  overscan~ : Double = 120.0,
) -> RichEditorViewportMetrics {
  let vis = controller.compute_visible_blocks(
    scroll_top,
    viewport_height,
    overscan~,
  )
  let blocks : Array[RichBlockViewModel] = []
  for e in vis.entries {
    let node = controller.state.doc.child(e.block_index)
    let spans = extract_inline_spans(node.content)
    let h_level = if node.type_name == "heading" {
      node.attrs.get_int("level", 1)
    } else {
      0
    }
    blocks.push({
      index: e.block_index,
      kind: node.type_name,
      heading_level: h_level,
      start_pos: e.start_pos,
      end_pos: e.end_pos,
      y: e.y,
      height: e.height,
      spans,
    })
  }
  let head = controller.state.selection.head()
  {
    total_height: controller.heights.total_height,
    visible_start: vis.first_index,
    visible_end: vis.last_index,
    caret_rect: controller.coords_at_pos(head),
    selection_rects: controller.selection_rects(),
    composing: controller.composition.active,
    preedit_text: controller.composition.text,
    surrounding_range: controller.surrounding_replacement_range(),
    blocks,
  }
}

///|
fn render_span_node(
  span : RichSpanRun,
  heading_level : Int32,
  pal : @theme.SemanticPalette,
) -> @view.ViewNode {
  let base_cls = match heading_level {
    1 => "text-xl"
    2 => "text-lg"
    _ => "text-sm"
  }
  let mut cls = base_cls
  if span.bold || heading_level > 0 {
    cls = cls + " font-bold"
  }
  if span.italic {
    cls = cls + " italic"
  }
  if span.code {
    cls = cls + " font-mono px-1 rounded"
  }
  let fg = if span.link is Some(_) {
    pal.accent
  } else if span.code {
    pal.success
  } else {
    pal.label
  }
  let node = @view.text(span.text, class=cls).text_color(fg)
  if span.italic {
    ignore(node.str_prop("fontStyle", "italic"))
  }
  if span.code {
    ignore(node.bg(pal.surface))
  }
  node
}

///|
/// Rich editor viewport widget backed by `@editor.RichEditorController` (`holt/editor`),
/// providing styled span rendering, formatting toolbar, IME preedit badge, and caret/selection
/// geometry props for native and Web hosts.
pub fn rich_editor_viewport(
  controller : @editor.RichEditorController,
  scroll_top~ : @view.Signal[Double]? = None,
  viewport_width~ : Double = 640.0,
  viewport_height~ : Double = 280.0,
  on_change~ : ((String) -> Unit)? = None,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-rich-editor-viewport",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  controller.set_viewport_width(viewport_width)
  @view.scoped(tag="rich_editor_viewport:" + id, id~, fn() {
    let rev_sig = @view.create_signal(controller.revision)
    let scroll_sig = match scroll_top {
      Some(s) => s
      None => @view.create_signal(0.0)
    }
    let notify = fn() {
      rev_sig.set(controller.revision)
      match on_change {
        Some(cb) => cb(@rt_kernel.doc_to_markdown(controller.state.doc))
        None => ()
      }
    }
    @view.column(id~, class="w-full rounded-xl p-3 gap-2", children=[
      @view.row(
        id="\{id}-toolbar",
        class="w-full items-center justify-between gap-2",
        children=[
          @view.row(class="gap-1 items-center", children=[
            kit_button(
              "B",
              size=Sm,
              variant=Ghost,
              on_click=Some(fn() {
                ignore(controller.toggle_mark("strong"))
                notify()
              }),
              id="\{id}-bold",
            ),
            kit_button(
              "I",
              size=Sm,
              variant=Ghost,
              on_click=Some(fn() {
                ignore(controller.toggle_mark("em"))
                notify()
              }),
              id="\{id}-italic",
            ),
            kit_button(
              "` `",
              size=Sm,
              variant=Ghost,
              on_click=Some(fn() {
                ignore(controller.toggle_mark("code"))
                notify()
              }),
              id="\{id}-code",
            ),
            kit_button(
              "H1",
              size=Sm,
              variant=Ghost,
              on_click=Some(fn() {
                ignore(
                  controller.set_block(
                    "heading",
                    attrs=@rt_kernel.Attrs::from_pairs([
                      ("level", @rt_kernel.AttrValue::Int(1)),
                    ]),
                  ),
                )
                notify()
              }),
              id="\{id}-h1",
            ),
          ]),
          @view.row(class="gap-1 items-center", children=[
            kit_button(
              "Undo",
              size=Sm,
              variant=Ghost,
              on_click=Some(fn() {
                ignore(controller.undo())
                notify()
              }),
              id="\{id}-undo",
            ),
            kit_button(
              "Redo",
              size=Sm,
              variant=Ghost,
              on_click=Some(fn() {
                ignore(controller.redo())
                notify()
              }),
              id="\{id}-redo",
            ),
          ]),
        ],
      ),
      @view.dyn_view(fn() {
        ignore(rev_sig.get())
        let metrics = compute_rich_viewport_metrics(
          controller,
          scroll_sig.get(),
          viewport_height,
        )
        let block_nodes : Array[@view.ViewNode] = []
        for blk in metrics.blocks {
          let span_nodes = if blk.spans.length() == 0 {
            [@view.text(" ", class="text-sm").text_color(pal.muted)]
          } else {
            let runs = blk.spans.map(fn(sp) {
              render_span_node(sp, blk.heading_level, pal)
            })
            // One attributed Text leaf: italic side bearings and
            // punctuation sit naturally, not as flex siblings.
            let line = @view.text("", class="text-sm")
            for n in runs {
              line.children.push(n)
            }
            [line]
          }
          let blk_row = @view.pressable(
            id="\{id}-blk-\{blk.index}",
            class="w-full px-2 py-1 rounded",
            on_click=Some(fn() {
              controller.set_selection(
                @rt_kernel.Selection::cursor(blk.start_pos + 1),
              )
              rev_sig.set(controller.revision)
            }),
            children=span_nodes,
          )
          block_nodes.push(blk_row)
        }
        if metrics.composing {
          block_nodes.push(
            @view.row(id="\{id}-ime-preedit", class="px-2 py-0.5 rounded", children=[
              @view.text(
                metrics.preedit_text,
                class="text-[12] font-mono underline",
              ).text_color(pal.accent),
            ]).bg(pal.raised),
          )
        }
        let sc = @view.scroll(
            id="\{id}-scroll",
            class="w-full rounded-lg p-2 gap-1",
            children=block_nodes,
          )
          .h(viewport_height)
          .bg(pal.canvas)
          .str_prop("richTotalHeight", metrics.total_height.to_string())
          .str_prop(
            "richVisibleBlocks",
            "\{metrics.visible_start}..\{metrics.visible_end}",
          )
          .str_prop(
            "richSelectionRects",
            metrics.selection_rects.length().to_string(),
          )
        match metrics.caret_rect {
          Some(cr) =>
            ignore(
              sc.str_prop(
                "richCaretRect",
                "\{cr.x},\{cr.y},\{cr.width},\{cr.height}",
              ),
            )
          None => ()
        }
        sc
      }),
    ]).bg(pal.panel)
  })
}
