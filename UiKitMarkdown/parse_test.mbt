///|
fn kinds(blocks : Array[@markdown.Block]) -> Array[String] {
  blocks.map(@markdown.block_kind_name)
}

///|
fn li_mark(b : @markdown.Block) -> String {
  match b {
    @markdown.Block::Li(marker~, depth~, ..) => "\{marker}/\{depth}"
    _ => "?"
  }
}

///|
test "parse_inline keeps bold and links" {
  let spans = @markdown.parse_inline(
    "hello **world** and [a](https://example.com)",
  )
  let mut bold = false
  let mut link = false
  for s in spans {
    if s.style == @markdown.SpanStyle::Bold && s.text == "world" {
      bold = true
    }
    if s.style == @markdown.SpanStyle::Link &&
      s.href == Some("https://example.com") {
      link = true
    }
  }
  assert_true(bold)
  assert_true(link)
}

///|
test "parse_inline styles split into spans" {
  let pad = @markdown.CODE_PAD
  assert_eq(@markdown.parse_inline("a **b** `c` *d* [e](f)"), [
    { text: "a ", style: @markdown.SpanStyle::Plain, href: None, },
    { text: "b", style: @markdown.SpanStyle::Bold, href: None, },
    { text: " ", style: @markdown.SpanStyle::Plain, href: None, },
    { text: pad + "c" + pad, style: @markdown.SpanStyle::Code, href: None, },
    { text: " ", style: @markdown.SpanStyle::Plain, href: None, },
    { text: "d", style: @markdown.SpanStyle::Em, href: None, },
    { text: " ", style: @markdown.SpanStyle::Plain, href: None, },
    { text: "e", style: @markdown.SpanStyle::Link, href: None, },
  ])
  assert_eq(
    @markdown.parse_inline("[docs](https://pocketjs.dev) [x](javascript:alert)"),
    [
      {
        text: "docs",
        style: @markdown.SpanStyle::Link,
        href: Some("https://pocketjs.dev"),
      },
      { text: " ", style: @markdown.SpanStyle::Plain, href: None, },
      { text: "x", style: @markdown.SpanStyle::Link, href: None, },
    ],
  )
}

///|
test "unterminated markers stay literal" {
  assert_eq(@markdown.parse_inline("a **b"), [
    { text: "a **b", style: @markdown.SpanStyle::Plain, href: None, },
  ])
  assert_eq(@markdown.parse_inline("3 * 4 * 5"), [
    { text: "3 * 4 * 5", style: @markdown.SpanStyle::Plain, href: None, },
  ])
}

///|
test "escapes suppress markup" {
  assert_eq(@markdown.parse_inline("\\*not em\\*"), [
    { text: "*not em*", style: @markdown.SpanStyle::Plain, href: None, },
  ])
}

///|
test "parse_markdown yields headings and paragraphs" {
  let blocks = @markdown.parse_markdown("# Title\n\nBody **x**.\n")
  assert_eq(@markdown.block_kind_name(blocks[0]), "h1")
  let mut has_p = false
  for b in blocks {
    if @markdown.block_kind_name(b) == "p" {
      has_p = true
    }
  }
  assert_true(has_p)
}

///|
test "headings, paragraphs, rules" {
  let blocks = @markdown.parse_markdown(
    "# Title\n\nBody one\nBody two\n\n---\n\n## Sub",
  )
  assert_eq(kinds(blocks), ["h1", "p", "hr", "h2"])
  match blocks[1] {
    @markdown.Block::P(spans~, line~, ..) => {
      assert_eq(spans[0].text, "Body one Body two")
      assert_eq(line, 2)
    }
    _ => fail("expected p")
  }
}

///|
test "lists carry markers and depth" {
  let blocks = @markdown.parse_markdown("- a\n  - b\n1. c\n12. d")
  assert_eq(blocks.map(li_mark), ["•/0", "•/1", "1./0", "12./0"])
}

///|
test "fenced code is verbatim, unterminated fence swallows the tail" {
  let blocks = @markdown.parse_markdown("```\na **b**\n```\n\n```\ntail")
  assert_eq(kinds(blocks), ["code", "code"])
  match (blocks[0], blocks[1]) {
    (@markdown.Block::Code(text=a, ..), @markdown.Block::Code(text=b, ..)) => {
      assert_eq(a, "a **b**")
      assert_eq(b, "tail")
    }
    _ => fail("expected code")
  }
}

///|
test "quotes merge adjacent lines" {
  let blocks = @markdown.parse_markdown("> a\n> b")
  assert_eq(blocks.length(), 1)
  match blocks[0] {
    @markdown.Block::Quote(spans~, ..) => assert_eq(spans[0].text, "a\nb")
    _ => fail("expected quote")
  }
}

///|
test "task lists and callouts" {
  let tasks = @markdown.parse_markdown("- [ ] open\n- [x] done")
  match (tasks[0], tasks[1]) {
    (
      @markdown.Block::Li(marker=a, checked=ca, ..),
      @markdown.Block::Li(marker=b, checked=cb, ..),
    ) => {
      assert_eq(a, "☐")
      assert_eq(b, "☑")
      assert_eq(ca, Some(false))
      assert_eq(cb, Some(true))
    }
    _ => fail("expected tasks")
  }
  let call = @markdown.parse_markdown("> [!NOTE]\n> hello")
  match call[0] {
    @markdown.Block::Callout(callout~, spans~, ..) => {
      assert_eq(callout, @markdown.CalloutKind::Note)
      assert_eq(spans[0].text, "hello")
    }
    _ => fail("expected callout")
  }
}

///|
test "tables and details" {
  let table = @markdown.parse_markdown("| A | B |\n| --- | --- |\n| 1 | 2 |")
  match table[0] {
    @markdown.Block::Table(rows~, ..) => {
      assert_eq(rows.length(), 2)
      assert_eq(rows[0][0].header, true)
      assert_eq(rows[0][0].spans[0].text, "A")
      assert_eq(rows[1][1].header, false)
      assert_eq(rows[1][1].spans[0].text, "2")
    }
    _ => fail("expected table")
  }
  let det = @markdown.parse_markdown(
    "<details>\n<summary>More</summary>\nbody **x**\n</details>",
  )
  match det[0] {
    @markdown.Block::Details(summary~, body~, ..) => {
      assert_eq(summary[0].text, "More")
      assert_eq(body, "body **x**")
    }
    _ => fail("expected details")
  }
}

///|
test "display math and latex delimiter rewrite" {
  assert_eq(
    @markdown.normalize_latex_delimiters("see \\(a^2\\) and `\\(keep\\)`"),
    "see $$a^2$$ and `\\(keep\\)`",
  )
  let blocks = @markdown.parse_markdown("$$\nE=mc^2\n$$")
  match blocks[0] {
    @markdown.Block::Math(source~, display~, ..) => {
      assert_eq(source, "E=mc^2")
      assert_eq(display, @markdown.MathDisplay::Block)
    }
    _ => fail("expected math")
  }
}

///|
test "split_math_segments inline vs block" {
  match @markdown.split_math_segments("see $$a+b$$ here") {
    [
      @markdown.MathSegment::Text(a),
      @markdown.MathSegment::Math(source~, display~),
      @markdown.MathSegment::Text(b),
    ] => {
      assert_eq(a, "see ")
      assert_eq(source, "a+b")
      assert_eq(display, @markdown.MathDisplay::Inline)
      assert_eq(b, " here")
    }
    _ => fail("expected text/math/text")
  }
  match @markdown.split_math_segments("$$E=mc^2$$") {
    [@markdown.MathSegment::Math(source~, display~)] => {
      assert_eq(source, "E=mc^2")
      assert_eq(display, @markdown.MathDisplay::Block)
    }
    _ => fail("expected sole block math")
  }
}

///|
test "split_completed_blocks seals finished paragraphs" {
  let split = @markdown.split_completed_blocks("one\n\ntwo **")
  assert_true(split.completed_prefix.contains("one"))
  assert_true(split.active_tail.contains("two"))
}

///|
test "repair_streaming closes open bold and fences" {
  let bold = @markdown.repair_streaming("hello **wor")
  assert_true(bold.contains("**"))
  assert_eq(bold, "hello **wor**")
  assert_eq(@markdown.repair_streaming("hello **"), "hello")
  let fenced = @markdown.repair_streaming("```\ncode")
  assert_true(fenced.has_suffix("```"))
}

///|
test "shaped_math_text substitutes glyphs" {
  assert_eq(@markdown.shaped_math_text(""), "\u{2205}")
  assert_eq(@markdown.shaped_math_text("   "), "\u{2205}")
  assert_eq(@markdown.shaped_math_text("\\alpha + \\beta"), "α + β")
  assert_eq(@markdown.shaped_math_text("a \\times b"), "a × b")
  assert_eq(@markdown.shaped_math_text("\\sqrt{x}"), "√(x)")
  assert_eq(@markdown.shaped_math_text("a^{2}"), "a^(2)")
}

///|
test "column_floor latin vs cjk" {
  assert_eq(@markdown.column_floor(""), 2.0)
  assert_eq(@markdown.column_floor("a"), 2.6)
  let cjk = @markdown.column_floor("中")
  assert_eq(cjk, 3.0)
  assert_eq(@markdown.column_floor("abcdefghijklmnopqrstuvwxyz"), 10.0)
}
