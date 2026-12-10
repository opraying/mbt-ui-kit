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
fn[Msg, R] render_span_node(
  span : RichSpanRun,
  heading_level : Int32,
  pal : @recipes.SemanticPalette,
) -> @Ui.ViewNode[Msg, R] {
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
  @UiKitReactive.comp_text(
    span.text,
    class=cls,
    color=Some(fg),
    bg=if span.code { Some(pal.surface) } else { None },
  )
}

///|
/// Rich editor viewport widget backed by `@editor.RichEditorController` (`UiKitEditor`).
pub fn[Msg, R] rich_editor_viewport(
  controller : @editor.RichEditorController,
  scroll_top~ : @Reactive.Signal[Double]? = None,
  viewport_width~ : Double = 640.0,
  viewport_height~ : Double = 280.0,
  on_change~ : ((String) -> Unit)? = None,
  palette~ : @recipes.SemanticPalette? = None,
  id~ : String = "kit-rich-editor-viewport",
) -> @Ui.ViewNode[Msg, R] {
  let pal = @recipes.resolve_kit_palette(palette)
  controller.set_viewport_width(viewport_width)
  @UiKitReactive.reactive_scoped(key="rich_editor_viewport:" + id, fn() {
    let rev_sig = @UiKitReactive.owned_signal(controller.revision)
    let scroll_sig = match scroll_top {
      Some(s) => s
      None => @UiKitReactive.owned_signal(0.0)
    }
    let notify = fn() {
      ignore(rev_sig.set(controller.revision))
      match on_change {
        Some(cb) => cb(@rt_kernel.doc_to_markdown(controller.state.doc))
        None => ()
      }
    }
    let toolbar = @UiKitReactive.comp_row(
      id="\{id}-toolbar",
      class="w-full items-center justify-between gap-2",
      children=[
        @UiKitReactive.comp_row(class="gap-1 items-center", children=[
          @UiKitReactive.kit_button(
            "B",
            size=Sm,
            variant=Ghost,
            on_click=Some(fn() {
              ignore(controller.toggle_mark("strong"))
              notify()
            }),
            id="\{id}-bold",
          ),
          @UiKitReactive.kit_button(
            "I",
            size=Sm,
            variant=Ghost,
            on_click=Some(fn() {
              ignore(controller.toggle_mark("em"))
              notify()
            }),
            id="\{id}-italic",
          ),
          @UiKitReactive.kit_button(
            "` `",
            size=Sm,
            variant=Ghost,
            on_click=Some(fn() {
              ignore(controller.toggle_mark("code"))
              notify()
            }),
            id="\{id}-code",
          ),
          @UiKitReactive.kit_button(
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
        @UiKitReactive.comp_row(class="gap-1 items-center", children=[
          @UiKitReactive.kit_button(
            "Undo",
            size=Sm,
            variant=Ghost,
            on_click=Some(fn() {
              ignore(controller.undo())
              notify()
            }),
            id="\{id}-undo",
          ),
          @UiKitReactive.kit_button(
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
    )
    let scroller = @UiKitReactive.reactive_dyn(key="rich-ed-" + id, fn() {
      ignore(rev_sig.get())
      let metrics = compute_rich_viewport_metrics(
        controller,
        scroll_sig.get(),
        viewport_height,
      )
      let block_nodes : Array[@Ui.ViewNode[Msg, R]] = []
      for blk in metrics.blocks {
        let span_nodes = if blk.spans.is_empty() {
          [
            @UiKitReactive.comp_text(
              " ",
              class="text-sm",
              color=Some(pal.muted),
            ),
          ]
        } else {
          blk.spans.map(fn(sp) { render_span_node(sp, blk.heading_level, pal) })
        }
        let blk_row = @UiKitReactive.comp_pressable(
          id="\{id}-blk-\{blk.index}",
          class="w-full px-2 py-1 rounded flex-row flex-wrap items-baseline gap-0",
          on_click=Some(fn() {
            controller.set_selection(
              @rt_kernel.Selection::cursor(blk.start_pos + 1),
            )
            ignore(rev_sig.set(controller.revision))
          }),
          children=span_nodes,
        )
        block_nodes.push(blk_row)
      }
      if metrics.composing {
        block_nodes.push(
          @UiKitReactive.comp_row(
            id="\{id}-ime-preedit",
            class="px-2 py-0.5 rounded",
            bg=Some(pal.raised),
            children=[
              @UiKitReactive.comp_text(
                metrics.preedit_text,
                class="text-[12] font-mono underline",
                color=Some(pal.accent),
              ),
            ],
          ),
        )
      }
      let mut sc_b = @UiKitReactive.comp_with_identity(
          @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Scroll.tag()),
          "\{id}-scroll",
          None,
          None,
        )
        .prop_bool("vertical", true)
        .prop_str(
          "class",
          "w-full rounded-lg p-2 gap-1 " +
          @UiKitReactive.kit_bg_class(Some(pal.canvas)),
        )
        .prop_num("height", viewport_height)
        .prop_str("richTotalHeight", metrics.total_height.to_string())
        .prop_str(
          "richVisibleBlocks",
          "\{metrics.visible_start}..\{metrics.visible_end}",
        )
        .prop_str(
          "richSelectionRects",
          metrics.selection_rects.length().to_string(),
        )
      match metrics.caret_rect {
        Some(cr) =>
          sc_b = sc_b.prop_str(
            "richCaretRect",
            "\{cr.x},\{cr.y},\{cr.width},\{cr.height}",
          )
        None => ()
      }
      sc_b.children(block_nodes)
    })
    @UiKitReactive.comp_col(
      id~,
      class="w-full rounded-xl p-3 gap-2",
      bg=Some(pal.panel),
      children=[toolbar, scroller],
    )
  })
}
