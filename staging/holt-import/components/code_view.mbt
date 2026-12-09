///|
/// Syntax-highlighted virtualized gutter/line `code_view` backed by real
/// `holt/highlight` (`HighlightCache` + `LanguageId`), keeping backwards-compatible
/// `CodeTone`, `CodeToken`, and `tokenize_code_line` APIs.

///|
#derive(Eq, Debug)
pub(all) enum CodeTone {
  Plain
  Keyword
  Literal
  Str
  Num
  Comment
  TypeName
  Punctuation
}

///|
#derive(Eq, Debug)
pub(all) struct CodeToken {
  text : String
  tone : CodeTone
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
fn tone_of_highlight_kind(kind : @highlight.TokenKind) -> CodeTone {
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
/// using `holt/highlight`.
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
fn tone_color(tone : CodeTone, pal : @theme.SemanticPalette) -> UInt32 {
  match tone {
    Plain => pal.label
    Keyword => 0xc084fcU
    Literal => 0xf59e0bU
    Str => pal.success
    Num => 0x38bdf8U
    Comment => pal.muted
    TypeName => 0xfbbf24U
    Punctuation => pal.muted
  }
}

///|
/// Virtualized syntax-highlighted code viewer with line-number gutter backed by `holt/highlight`.
pub fn code_view(
  source : String,
  language~ : String = "mbt",
  line_height~ : Double = 20.0,
  viewport_height~ : Double = 320.0,
  highlight_line~ : Int32? = None,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-code-view",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let raw_lines : Array[String] = []
  for part in source.split("\n") {
    raw_lines.push(part.to_owned())
  }
  let tokenized = highlight_code_lines(raw_lines, language~)
  let rows : Array[(Int32, Array[CodeToken])] = []
  for i in 0..<raw_lines.length() {
    rows.push((i + 1, tokenized[i]))
  }
  @view.virtual_list(
    fn() { rows },
    key=fn(pair) { pair.0 },
    estimated_row_height=line_height,
    viewport_height=fn() { viewport_height },
    render=fn(pair, _idx) {
      let (ln, tokens) = pair
      let tok_views : Array[@view.ViewNode] = []
      for tok in tokens {
        tok_views.push(
          @view.text(tok.text, class="text-[12] font-mono").text_color(
            tone_color(tok.tone, pal),
          ),
        )
      }
      let is_hi = highlight_line == Some(ln)
      @view.row(
        id=if id != "" { "\{id}-line-\{ln}" } else { "" },
        class="w-full px-2 items-center gap-3",
        children=[
          @view.text("\{ln}", class="text-[12] font-mono w-8 text-right").text_color(
            pal.muted,
          ),
          @view.row(class="flex-1 items-center", children=tok_views),
        ],
      )
      .h(line_height)
      .bg(if is_hi { pal.raised } else { pal.canvas })
    },
    id~,
  )
  .h(viewport_height)
  .bg(pal.canvas)
}
