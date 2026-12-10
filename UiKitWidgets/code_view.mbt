///|
/// Syntax-highlighted virtualized gutter/line `code_view` backed by `UiKitHighlight`.

///|
#derive(Eq, Debug)
pub(all) struct CodeToken {
  text : String
  tone : @UiKitReactive.CodeTone
}

///|
fn slice_utf16_range(s : String, start : Int32, end : Int32) -> String {
  let len = s.length()
  let a = start.max(0).min(len)
  let b = end.max(a).min(len)
  let sb = StringBuilder()
  for i in a..<b {
    sb.write_char(Int32::unsafe_to_char(s[i].to_int()))
  }
  sb.to_string()
}

///|
fn tone_of_highlight_kind(
  kind : @highlight.TokenKind,
) -> @UiKitReactive.CodeTone {
  match kind {
    Keyword | Storage | Meta => Keyword
    Title | Bold => Literal
    String | Regexp | Escape => Str
    Number => Num
    Comment => Comment
    Built | Attr => TypeName
    Operator | Punctuation => Punctuation
    Text | Deletion | Italic => Plain
  }
}

///|
fn spans_to_code_tokens(
  line : String,
  spans : Array[@highlight.TokenSpan],
) -> Array[CodeToken] {
  if line == "" {
    return []
  }
  if spans.length() == 0 {
    return [{ text: line, tone: Plain, }]
  }
  let out : Array[CodeToken] = []
  let len = line.length()
  let mut cursor = 0
  for sp in spans {
    let s = sp.start.to_int().max(cursor).min(len)
    let e = sp.end.to_int().max(s).min(len)
    if s > cursor {
      out.push({ text: slice_utf16_range(line, cursor, s), tone: Plain, })
    }
    if e > s {
      out.push({
        text: slice_utf16_range(line, s, e),
        tone: tone_of_highlight_kind(sp.kind),
      })
    }
    cursor = e
  }
  if cursor < len {
    out.push({ text: slice_utf16_range(line, cursor, len), tone: Plain, })
  }
  out
}

///|
/// Tokenize a single line of source code into styled `CodeToken` segments
/// using `UiKitHighlight`.
pub fn tokenize_code_line(line : String) -> Array[CodeToken] {
  let (toks, _) = @highlight.tokenize_line(
    @highlight.MoonBit,
    line,
    @highlight.LexState::initial(),
  )
  let spans = @highlight.expand_tokens(toks)
  spans_to_code_tokens(line, spans)
}

///|
/// Incrementally highlight all source lines with `@highlight.HighlightCache`
/// within a bounded frame budget.
pub fn highlight_code_lines(
  lines : Array[String],
  language~ : String = "mbt",
  budget_ms~ : Double = 8.0,
) -> Array[Array[CodeToken]] {
  let lang = @highlight.LanguageId::from_name(language)
  let cache = @highlight.HighlightCache::new(lang)
  let mut ticks = 0.0
  ignore(
    cache.solve_budget(
      lines,
      fn() {
        ticks += 0.01
        ticks
      },
      budget_ms~,
    ),
  )
  let out : Array[Array[CodeToken]] = []
  for i in 0..<lines.length() {
    let spans = @highlight.expand_tokens(cache.tokens_for_line(i))
    out.push(spans_to_code_tokens(lines[i], spans))
  }
  out
}

///|
/// Virtualized syntax-highlighted code viewer with line-number gutter backed by `UiKitHighlight`.
pub fn[Msg, R] code_view(
  source : String,
  language~ : String = "mbt",
  line_height~ : Double = 20.0,
  viewport_height~ : Double = 320.0,
  highlight_line~ : Int32? = None,
  palette~ : @recipes.SemanticPalette? = None,
  id~ : String = "kit-code-view",
) -> @Ui.ViewNode[Msg, R] {
  let pal = @recipes.resolve_kit_palette(palette)
  let raw_lines : Array[String] = []
  for part in source.split("\n") {
    raw_lines.push(part.to_owned())
  }
  let tokenized = highlight_code_lines(raw_lines, language~)
  let rows : Array[(Int32, Array[CodeToken])] = []
  for i in 0..<raw_lines.length() {
    rows.push((i + 1, tokenized[i]))
  }
  @UiKitReactive.reactive_scoped(key="code_view:" + id, fn() {
    let scroll_sig = @UiKitReactive.owned_signal(0.0)
    let sizes = Array::make(rows.length(), line_height)
    let content = @UiKitReactive.reactive_dyn(key="code-rows-" + id, fn() {
      let win = @fabric.compute_virtual_window(
        sizes[:],
        scroll_offset=scroll_sig.get(),
        viewport_extent=viewport_height,
      )
      let children : Array[@Ui.ViewNode[Msg, R]] = []
      if win.top_spacer > 0.0 {
        children.push(
          @UiKitReactive.comp_box(class="w-full", height=Some(win.top_spacer)),
        )
      }
      for i = win.start_index; i < win.end_index; i = i + 1 {
        let (ln, tokens) = rows[i]
        let tok_views : Array[@Ui.ViewNode[Msg, R]] = []
        for tok in tokens {
          tok_views.push(
            @UiKitReactive.comp_text(
              tok.text,
              class="text-[12] font-mono",
              color=Some(@UiKitReactive.code_tone_color(tok.tone, pal)),
            ),
          )
        }
        let is_hi = highlight_line == Some(ln)
        children.push(
          @UiKitReactive.comp_row(
            id=if id != "" { "\{id}-line-\{ln}" } else { "" },
            class="w-full px-2 items-center gap-3",
            height=Some(line_height),
            bg=Some(if is_hi { pal.raised } else { pal.canvas }),
            children=[
              @UiKitReactive.comp_text(
                "\{ln}",
                class="text-[12] font-mono w-8 text-right",
                color=Some(pal.muted),
              ),
              @UiKitReactive.comp_row(
                class="flex-1 items-center",
                children=tok_views,
              ),
            ],
          ),
        )
      }
      if win.bottom_spacer > 0.0 {
        children.push(
          @UiKitReactive.comp_box(
            class="w-full",
            height=Some(win.bottom_spacer),
          ),
        )
      }
      @UiKitReactive.comp_col(class="w-full", children~)
    })
    @UiKitReactive.comp_scroll(
      id~,
      class="w-full",
      height=Some(viewport_height),
      bg=Some(pal.canvas),
      on_scroll=Some(fn(_x, y) { ignore(scroll_sig.set(y)) }),
      children=[content],
    )
  })
}
