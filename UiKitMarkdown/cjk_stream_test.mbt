///|
test "cjk mark_cjk_flanks inserts U+FDD0 beside CJK punctuation" {
  let (marked, offsets) = @markdown.mark_cjk_flanks("**涨幅：**5%")
  assert_eq(marked, "**涨幅：\u{FDD0}**5%")
  assert_eq(offsets, [5])

  let (quoted, _) = @markdown.mark_cjk_flanks("这是**「重点」**吗")
  assert_eq(quoted, "这是**\u{FDD0}「重点」\u{FDD0}**吗")

  let (plain_lat, off_lat) = @markdown.mark_cjk_flanks("**bold** and *it*")
  assert_eq(plain_lat, "**bold** and *it*")
  assert_eq(off_lat, [])

  let (escaped, off_esc) = @markdown.mark_cjk_flanks("\\**涨幅：\\**5%")
  assert_eq(escaped, "\\**涨幅：\\**5%")
  assert_eq(off_esc, [])
}

///|
test "parse_inline handles CJK punctuation bold without leaking U+FDD0" {
  let spans = @markdown.parse_inline(
    "**涨幅：**5% 与 **「重点」**测试",
  )
  assert_eq(spans.length(), 4)
  assert_eq(spans[0].text, "涨幅：")
  assert_eq(spans[0].style, @markdown.SpanStyle::Bold)
  assert_eq(spans[1].text, "5% 与 ")
  assert_eq(spans[2].text, "「重点」")
  assert_eq(spans[2].style, @markdown.SpanStyle::Bold)
  assert_eq(spans[3].text, "测试")
}

///|
test "streaming markdown repairs unclosed fences, tables, and LaTeX" {
  // Variable-length backtick / tilde fences + held incomplete fence opener
  let tilde = @markdown.repair_streaming("~~~rust\nfn main()")
  assert_true(tilde.has_suffix("\n~~~"))
  let four_bt = @markdown.repair_streaming("````md\n```inner\n")
  assert_true(four_bt.has_suffix("````"))
  assert_eq(@markdown.repair_streaming("pre\n```py"), "pre")

  // Unclosed display math fence
  let math_blk = @markdown.repair_streaming("$$\n\\frac{1}{2}")
  assert_eq(math_blk, "$$\n\\frac{1}{2}\n$$")

  // Unclosed inline LaTeX
  assert_eq(@markdown.repair_streaming("value \\(x^2"), "value \\(x^2\\)")
  assert_eq(@markdown.repair_streaming("value \\["), "value")

  // Partial streaming table delimiter row completed to header width
  let tbl = @markdown.repair_streaming("| Name | Score | Rank |\n| :--- | --")
  assert_eq(tbl, "| Name | Score | Rank |\n| :--- | --- | --- |")

  // Multiline math split does not split inside $$...$$
  let sp = @markdown.split_completed_blocks("intro\n\n$$\na\n\nb\n$$")
  assert_true(sp.completed_prefix.contains("$$\na\n\nb\n$$"))

  let blocks = @markdown.parse_markdown("# Title\n\n```ts\nconst x = 1\n```\n")
  assert_eq(@markdown.block_signature(blocks[0], 0), "0:h1:0:plain:5:")
  assert_true(@markdown.block_signature(blocks[1], 1).has_prefix("1:code:ts:"))
}
