///|
test "richtext cross-block selection formats Plain, Markdown, and Html" {
  let src = "# Heading\n\nFirst **bold** paragraph.\n\n- Alpha\n- Beta\n\n$$\na+b\n$$"
  let doc = @richtext.RichDoc::from_markdown(src)
  let plain = doc.plain_text()
  assert_true(plain.contains("Heading"))
  assert_true(plain.contains("First bold paragraph."))
  assert_true(plain.contains("Alpha"))

  let all_md = @richtext.selected_text(
    doc,
    @richtext.DocumentSource::Markdown(src),
    { text: plain, start: Some(0), },
    @richtext.TextSelectionFormat::Markdown,
  )
  assert_eq(all_md, src)

  let sub_md = @richtext.selected_text(
    doc,
    @richtext.DocumentSource::Markdown(src),
    { text: "bold paragraph.\n\n•\tAlpha", start: None, },
    @richtext.TextSelectionFormat::Markdown,
  )
  assert_true(sub_md.contains("**bold** paragraph."))
  assert_true(sub_md.contains("- Alpha"))

  let sub_html = @richtext.selected_text(
    doc,
    @richtext.DocumentSource::Markdown(src),
    { text: "bold paragraph.", start: None, },
    @richtext.TextSelectionFormat::Html,
  )
  assert_eq(sub_html, "<p><strong>bold</strong> paragraph.</p>")
}

///|
test "TeX math AST parser and box layout produce valid metrics and HDB1 batch" {
  let ast = @richtext.parse_tex_math(
    "\\sum_{i=0}^{n} \\frac{x^{2} + \\sqrt{y}}{2} = \\begin{pmatrix} a & b \\\\ c & d \\end{pmatrix}",
  )
  let box_ = @richtext.layout_math(ast, font_size=16.0, display=true)
  assert_true(box_.width > 40.0)
  assert_true(box_.ascent > 10.0)
  assert_true(box_.descent > 4.0)
  assert_true(box_.height() > 20.0)

  let batch = @richtext.render_math_batch(box_)
  assert_true(@UiCanvas.draw_batch_is_hdb1(batch))
  let cmds = @UiCanvas.draw_batch_decode(batch).unwrap()
  assert_true(cmds.length() > 10)
  let mut has_text = false
  let mut has_rule = false
  for op in cmds {
    match op {
      @UiCanvas.DrawBatchCmd::DrawText(_) => has_text = true
      @UiCanvas.DrawBatchCmd::FillRect(_) => has_rule = true
      _ => ()
    }
  }
  assert_true(has_text)
  assert_true(has_rule)
}
