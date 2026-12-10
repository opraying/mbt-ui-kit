///|
/// Rich-text document AST (`RichDoc`, `RichBlock`, `RichInline`) plus
/// Markdown import (`RichDoc::from_markdown`) and Markdown/HTML/plain serializers.
#derive(Eq, Debug)
pub(all) enum RichInline {
  Text(String)
  Strong(Array[RichInline])
  Em(Array[RichInline])
  Code(String)
  Link(text~ : Array[RichInline], href~ : String)
  Math(tex~ : String)
  Image(alt~ : String, src~ : String)
  HardBreak
}

///|
#derive(Eq, Debug)
pub(all) struct RichTableCell {
  header : Bool
  content : Array[RichInline]
}

///|
#derive(Eq, Debug)
pub(all) struct RichListItem {
  checked : Bool?
  ordered : Bool
  number : Int32
  blocks : Array[RichBlock]
}

///|
#derive(Eq, Debug)
pub(all) enum RichBlock {
  Paragraph(Array[RichInline])
  Heading(level~ : Int32, content~ : Array[RichInline])
  CodeBlock(lang~ : String, code~ : String)
  Blockquote(Array[RichBlock])
  Callout(kind~ : String, blocks~ : Array[RichBlock])
  List(ordered~ : Bool, start~ : Int32, items~ : Array[RichListItem])
  Table(rows~ : Array[Array[RichTableCell]])
  MathBlock(tex~ : String)
  ThematicBreak
}

///|
#derive(Eq, Debug)
pub(all) struct RichDoc {
  blocks : Array[RichBlock]
}

///|
fn spans_to_inlines(spans : Array[@markdown.Span]) -> Array[RichInline] {
  let out : Array[RichInline] = []
  for sp in spans {
    let segs = @markdown.split_math_segments(sp.text)
    if segs.length() > 1 ||
      (segs.length() == 1 && segs[0] is @markdown.MathSegment::Math(_)) {
      for seg in segs {
        match seg {
          @markdown.MathSegment::Text(t) =>
            if t != "" {
              out.push(wrap_style_inline(t, sp.style, sp.href))
            }
          @markdown.MathSegment::Math(source~, ..) =>
            out.push(RichInline::Math(tex=source))
        }
      }
    } else {
      out.push(wrap_style_inline(sp.text, sp.style, sp.href))
    }
  }
  out
}

///|
fn wrap_style_inline(
  text : String,
  style : @markdown.SpanStyle,
  href : String?,
) -> RichInline {
  match style {
    @markdown.SpanStyle::Plain => RichInline::Text(text)
    @markdown.SpanStyle::Bold => RichInline::Strong([RichInline::Text(text)])
    @markdown.SpanStyle::Em => RichInline::Em([RichInline::Text(text)])
    @markdown.SpanStyle::Code => {
      let clean = text.replace_all(old=@markdown.CODE_PAD, new="")
      RichInline::Code(clean)
    }
    @markdown.SpanStyle::Link =>
      RichInline::Link(text=[RichInline::Text(text)], href=href.unwrap_or(""))
  }
}

///|
/// Build a `RichDoc` from Markdown source using `holt/markdown`.
pub fn RichDoc::from_markdown(source : String) -> RichDoc {
  let md_blocks = @markdown.parse_markdown(source)
  let blocks : Array[RichBlock] = []
  let mut i = 0
  while i < md_blocks.length() {
    match md_blocks[i] {
      @markdown.Block::H1(spans~, ..) =>
        blocks.push(
          RichBlock::Heading(level=1, content=spans_to_inlines(spans)),
        )
      @markdown.Block::H2(spans~, ..) =>
        blocks.push(
          RichBlock::Heading(level=2, content=spans_to_inlines(spans)),
        )
      @markdown.Block::H3(spans~, ..) =>
        blocks.push(
          RichBlock::Heading(level=3, content=spans_to_inlines(spans)),
        )
      @markdown.Block::P(spans~, ..) =>
        blocks.push(RichBlock::Paragraph(spans_to_inlines(spans)))
      @markdown.Block::Code(text~, language~, ..) =>
        blocks.push(RichBlock::CodeBlock(lang=language, code=text))
      @markdown.Block::Hr(..) => blocks.push(RichBlock::ThematicBreak)
      @markdown.Block::Math(source=tex, ..) =>
        blocks.push(RichBlock::MathBlock(tex~))
      @markdown.Block::Quote(spans~, ..) =>
        blocks.push(
          RichBlock::Blockquote([RichBlock::Paragraph(spans_to_inlines(spans))]),
        )
      @markdown.Block::Callout(callout~, spans~, ..) =>
        blocks.push(
          RichBlock::Callout(kind=@markdown.callout_kind_name(callout), blocks=[
            RichBlock::Paragraph(spans_to_inlines(spans)),
          ]),
        )
      @markdown.Block::Table(rows~, ..) => {
        let out_rows : Array[Array[RichTableCell]] = []
        for row in rows {
          let out_row : Array[RichTableCell] = []
          for cell in row {
            out_row.push({
              header: cell.header,
              content: spans_to_inlines(cell.spans),
            })
          }
          out_rows.push(out_row)
        }
        blocks.push(RichBlock::Table(rows=out_rows))
      }
      @markdown.Block::Li(marker~, checked~, ..) => {
        let ordered = marker.has_suffix(".")
        let items : Array[RichListItem] = []
        let mut num = 1
        if ordered {
          let digits = marker.clamped_view(start=0, end=marker.length() - 1)
          let mut parsed = 0
          for c in digits {
            if c >= '0' && c <= '9' {
              parsed = parsed * 10 + (c.to_int() - '0'.to_int())
            }
          }
          if parsed > 0 {
            num = parsed
          }
        }
        let start_num = num
        while i < md_blocks.length() {
          match md_blocks[i] {
            @markdown.Block::Li(spans=s2, marker=m2, checked=c2, ..) if m2.has_suffix(
                ".",
              ) ==
              ordered => {
              items.push({
                checked: c2,
                ordered,
                number: num,
                blocks: [RichBlock::Paragraph(spans_to_inlines(s2))],
              })
              num = num + 1
              i = i + 1
            }
            _ => break
          }
        }
        ignore(checked)
        blocks.push(RichBlock::List(ordered~, start=start_num, items~))
        continue
      }
      @markdown.Block::Details(summary~, body~, ..) => {
        blocks.push(RichBlock::Paragraph(spans_to_inlines(summary)))
        if body != "" {
          blocks.push(RichBlock::Paragraph([RichInline::Text(body)]))
        }
      }
    }
    i = i + 1
  }
  { blocks, }
}

///|
fn write_inlines_plain(inlines : Array[RichInline], sb : StringBuilder) -> Unit {
  for inl in inlines {
    match inl {
      Text(t) | Code(t) | Math(tex=t) => sb.write_string(t)
      Image(alt~, ..) => sb.write_string(alt)
      Strong(kids) | Em(kids) | Link(text=kids, ..) =>
        write_inlines_plain(kids, sb)
      HardBreak => sb.write_char('\n')
    }
  }
}

///|
fn write_blocks_plain(blocks : Array[RichBlock], sb : StringBuilder) -> Unit {
  let mut idx = 0
  while idx < blocks.length() {
    if idx > 0 {
      sb.write_string("\n\n")
    }
    match blocks[idx] {
      Paragraph(inls) | Heading(content=inls, ..) =>
        write_inlines_plain(inls, sb)
      CodeBlock(code~, ..) | MathBlock(tex=code) => sb.write_string(code)
      Blockquote(kids) | Callout(blocks=kids, ..) =>
        write_blocks_plain(kids, sb)
      List(items~, ..) => {
        let mut k = 0
        while k < items.length() {
          if k > 0 {
            sb.write_string("\n")
          }
          write_blocks_plain(items[k].blocks, sb)
          k = k + 1
        }
      }
      Table(rows~) => {
        let mut r = 0
        while r < rows.length() {
          if r > 0 {
            sb.write_string("\n")
          }
          let mut c = 0
          while c < rows[r].length() {
            if c > 0 {
              sb.write_char('\t')
            }
            write_inlines_plain(rows[r][c].content, sb)
            c = c + 1
          }
          r = r + 1
        }
      }
      ThematicBreak => ()
    }
    idx = idx + 1
  }
}

///|
/// Plain-text representation of the document (used for selection coordinate mapping).
pub fn RichDoc::plain_text(self : RichDoc) -> String {
  let sb = StringBuilder()
  write_blocks_plain(self.blocks, sb)
  sb.to_string()
}

///|
fn write_inlines_md(inlines : Array[RichInline], sb : StringBuilder) -> Unit {
  for inl in inlines {
    match inl {
      Text(t) => sb.write_string(t)
      Strong(kids) => {
        sb.write_string("**")
        write_inlines_md(kids, sb)
        sb.write_string("**")
      }
      Em(kids) => {
        sb.write_char('*')
        write_inlines_md(kids, sb)
        sb.write_char('*')
      }
      Code(t) => {
        sb.write_char('`')
        sb.write_string(t)
        sb.write_char('`')
      }
      Link(text~, href~) => {
        sb.write_char('[')
        write_inlines_md(text, sb)
        sb.write_string("](")
        sb.write_string(href)
        sb.write_char(')')
      }
      Math(tex~) => {
        sb.write_string("$")
        sb.write_string(tex)
        sb.write_string("$")
      }
      Image(alt~, src~) => {
        sb.write_string("![")
        sb.write_string(alt)
        sb.write_string("](")
        sb.write_string(src)
        sb.write_char(')')
      }
      HardBreak => sb.write_string("  \n")
    }
  }
}

///|
/// Serialize a `RichDoc` to Markdown.
pub fn RichDoc::to_markdown(self : RichDoc) -> String {
  let sb = StringBuilder()
  let mut idx = 0
  while idx < self.blocks.length() {
    if idx > 0 {
      sb.write_string("\n\n")
    }
    match self.blocks[idx] {
      Paragraph(inls) => write_inlines_md(inls, sb)
      Heading(level~, content~) => {
        let mut h = 0
        while h < level {
          sb.write_char('#')
          h = h + 1
        }
        sb.write_char(' ')
        write_inlines_md(content, sb)
      }
      CodeBlock(lang~, code~) => {
        sb.write_string("```")
        sb.write_string(lang)
        sb.write_char('\n')
        sb.write_string(code)
        sb.write_string("\n```")
      }
      MathBlock(tex~) => {
        sb.write_string("$$\n")
        sb.write_string(tex)
        sb.write_string("\n$$")
      }
      Blockquote(kids) => {
        let inner = { blocks: kids, }.to_markdown()
        let lines = inner.split("\n").map(v => v.to_owned()).to_array()
        let mut k = 0
        while k < lines.length() {
          if k > 0 {
            sb.write_char('\n')
          }
          sb.write_string("> ")
          sb.write_string(lines[k])
          k = k + 1
        }
      }
      Callout(kind~, blocks~) => {
        sb.write_string("> [!")
        sb.write_string(kind)
        sb.write_string("]\n")
        let inner = { blocks, }.to_markdown()
        let lines = inner.split("\n").map(v => v.to_owned()).to_array()
        let mut k = 0
        while k < lines.length() {
          if k > 0 {
            sb.write_char('\n')
          }
          sb.write_string("> ")
          sb.write_string(lines[k])
          k = k + 1
        }
      }
      List(items~, ..) => {
        let mut k = 0
        while k < items.length() {
          if k > 0 {
            sb.write_char('\n')
          }
          let it = items[k]
          if it.ordered {
            sb.write_string("\{it.number}. ")
          } else {
            match it.checked {
              Some(true) => sb.write_string("- [x] ")
              Some(false) => sb.write_string("- [ ] ")
              None => sb.write_string("- ")
            }
          }
          sb.write_string({ blocks: it.blocks, }.to_markdown())
          k = k + 1
        }
      }
      Table(rows~) => {
        let mut r = 0
        while r < rows.length() {
          if r > 0 {
            sb.write_char('\n')
          }
          sb.write_char('|')
          for cell in rows[r] {
            sb.write_char(' ')
            write_inlines_md(cell.content, sb)
            sb.write_string(" |")
          }
          if r == 0 && rows[0].length() > 0 && rows[0][0].header {
            sb.write_string("\n|")
            for _ in rows[0] {
              sb.write_string(" --- |")
            }
          }
          r = r + 1
        }
      }
      ThematicBreak => sb.write_string("---")
    }
    idx = idx + 1
  }
  sb.to_string()
}

///|
fn write_html_escaped(s : String, sb : StringBuilder) -> Unit {
  for c in s {
    match c {
      '&' => sb.write_string("&amp;")
      '<' => sb.write_string("&lt;")
      '>' => sb.write_string("&gt;")
      '"' => sb.write_string("&quot;")
      _ => sb.write_char(c)
    }
  }
}

///|
fn write_inlines_html(inlines : Array[RichInline], sb : StringBuilder) -> Unit {
  for inl in inlines {
    match inl {
      Text(t) => write_html_escaped(t, sb)
      Strong(kids) => {
        sb.write_string("<strong>")
        write_inlines_html(kids, sb)
        sb.write_string("</strong>")
      }
      Em(kids) => {
        sb.write_string("<em>")
        write_inlines_html(kids, sb)
        sb.write_string("</em>")
      }
      Code(t) => {
        sb.write_string("<code>")
        write_html_escaped(t, sb)
        sb.write_string("</code>")
      }
      Link(text~, href~) => {
        sb.write_string("<a href=\"")
        write_html_escaped(href, sb)
        sb.write_string("\">")
        write_inlines_html(text, sb)
        sb.write_string("</a>")
      }
      Math(tex~) => {
        sb.write_string("<span class=\"math-inline\">")
        write_html_escaped(tex, sb)
        sb.write_string("</span>")
      }
      Image(alt~, src~) => {
        sb.write_string("<img src=\"")
        write_html_escaped(src, sb)
        sb.write_string("\" alt=\"")
        write_html_escaped(alt, sb)
        sb.write_string("\">")
      }
      HardBreak => sb.write_string("<br>")
    }
  }
}

///|
/// Serialize a `RichDoc` to HTML.
pub fn RichDoc::to_html(self : RichDoc) -> String {
  let sb = StringBuilder()
  for blk in self.blocks {
    match blk {
      Paragraph(inls) => {
        sb.write_string("<p>")
        write_inlines_html(inls, sb)
        sb.write_string("</p>")
      }
      Heading(level~, content~) => {
        let lvl = if level < 1 { 1 } else if level > 6 { 6 } else { level }
        sb.write_string("<h\{lvl}>")
        write_inlines_html(content, sb)
        sb.write_string("</h\{lvl}>")
      }
      CodeBlock(lang~, code~) => {
        if lang != "" {
          sb.write_string("<pre><code class=\"language-")
          write_html_escaped(lang, sb)
          sb.write_string("\">")
        } else {
          sb.write_string("<pre><code>")
        }
        write_html_escaped(code, sb)
        sb.write_string("</code></pre>")
      }
      MathBlock(tex~) => {
        sb.write_string("<div class=\"math-block\">")
        write_html_escaped(tex, sb)
        sb.write_string("</div>")
      }
      Blockquote(kids) => {
        sb.write_string("<blockquote>")
        sb.write_string({ blocks: kids, }.to_html())
        sb.write_string("</blockquote>")
      }
      Callout(kind~, blocks~) => {
        sb.write_string("<div class=\"callout\" data-kind=\"")
        write_html_escaped(kind, sb)
        sb.write_string("\">")
        sb.write_string({ blocks, }.to_html())
        sb.write_string("</div>")
      }
      List(ordered~, items~, ..) => {
        sb.write_string(if ordered { "<ol>" } else { "<ul>" })
        for it in items {
          sb.write_string("<li>")
          sb.write_string({ blocks: it.blocks, }.to_html())
          sb.write_string("</li>")
        }
        sb.write_string(if ordered { "</ol>" } else { "</ul>" })
      }
      Table(rows~) => {
        sb.write_string("<table>")
        for row in rows {
          sb.write_string("<tr>")
          for cell in row {
            sb.write_string(if cell.header { "<th>" } else { "<td>" })
            write_inlines_html(cell.content, sb)
            sb.write_string(if cell.header { "</th>" } else { "</td>" })
          }
          sb.write_string("</tr>")
        }
        sb.write_string("</table>")
      }
      ThematicBreak => sb.write_string("<hr>")
    }
  }
  sb.to_string()
}
