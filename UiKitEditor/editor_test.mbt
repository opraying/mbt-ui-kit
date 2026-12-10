///|
test "TextBuffer chunked edits, line/col mapping, and undo/redo" {
  let sb = StringBuilder()
  let mut i = 0
  while i < 100 {
    sb.write_string("line_\{i}: hello world\n")
    i = i + 1
  }
  let buf = @editor.TextBuffer::from_string(
    sb.to_string(),
    lang=@highlight.LanguageId::MoonBit,
  )
  assert_eq(buf.line_count(), 101)
  assert_eq(buf.line_text(0), "line_0: hello world")
  assert_eq(buf.line_text(50), "line_50: hello world")

  let off = buf.line_col_to_offset(50, 9)
  assert_eq(buf.offset_to_line_col(off), (50, 9))
  ignore(buf.insert(off, "NEW "))
  assert_eq(buf.line_text(50), "line_50: NEW hello world")
  assert_true(buf.undo())
  assert_eq(buf.line_text(50), "line_50: hello world")
  assert_true(buf.redo())
  assert_eq(buf.line_text(50), "line_50: NEW hello world")
}

///|
test "DisplayMap soft-wrap Fenwick tree and FoldSet" {
  let buf = @editor.TextBuffer::from_string(
    "0123456789\nshort\nfolded_1\nfolded_2\nafter",
  )
  let dm = @editor.DisplayMap::new(
    buf,
    wrap_mode=@editor.WrapMode::SoftWrap(cols=4),
  )
  // line 0 len=10 -> 3 rows, line 1 len=5 -> 2 rows, lines 2..4 -> 2,2,2 = 11 rows
  assert_eq(dm.total_rows(), 11)
  assert_eq(dm.display_row_of_line(1), 3)
  assert_eq(dm.line_of_display_row(4), (1, 1))

  // Fold lines 2..3 under header line 1 ("short")
  dm.folds.fold(1, 3)
  dm.rebuild(buf)
  assert_true(dm.folds.is_line_hidden(2))
  assert_true(dm.folds.is_line_hidden(3))
  assert_false(dm.folds.is_line_hidden(1))
  assert_eq(dm.display_row_of_line(4), 5)
  let vis = dm.visible_rows(buf, 0, 10)
  assert_eq(vis.length(), 7)
  assert_eq(vis[4].folded_count, 2)
}

///|
test "SelectionSet multi-cursor editing and occurrence selection" {
  let buf = @editor.TextBuffer::from_string("foo bar\nfoo baz\nfoo qux")
  let sels = @editor.SelectionSet::single(1)
  assert_true(sels.select_next_occurrence(buf)) // selects first "foo"
  assert_true(sels.select_next_occurrence(buf)) // selects second "foo"
  assert_eq(sels.count(), 2)
  assert_true(sels.select_all_occurrences(buf))
  assert_eq(sels.count(), 3)

  sels.insert_all(buf, "XYZ")
  assert_eq(buf.to_string(), "XYZ bar\nXYZ baz\nXYZ qux")
  sels.backspace_all(buf)
  assert_eq(buf.to_string(), "XY bar\nXY baz\nXY qux")
}

///|
test "DiffModel hunk splitting, unified rows, and split alignment" {
  let old_s = "a\nb\nc\nd\ne\nf\ng\nh\ni\nj"
  let new_s = "a\nB\nc\nd\ne\nf\ng\nh\nI1\nI2\nj"
  let dm = @editor.DiffModel::compute(old_s, new_s, context_lines=1)
  assert_eq(dm.hunks.length(), 2)

  let unified = dm.unified_rows()
  assert_eq(unified[0].kind, @editor.DiffLineKind::HunkHeader)
  assert_true(
    unified.any(r => r.kind == @editor.DiffLineKind::Deleted && r.text == "b"),
  )
  assert_true(
    unified.any(r => r.kind == @editor.DiffLineKind::Added && r.text == "B"),
  )

  let split = dm.split_rows()
  assert_true(
    split.any(r => {
      r.left_kind == @editor.DiffLineKind::Spacer &&
      r.right_kind == @editor.DiffLineKind::Added &&
      r.right_text == "I2"
    }),
  )
}
