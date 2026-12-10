///|
test "schema ContentMatch validates sequences and groups" {
  let schema = @kernel.default_rich_schema()
  let doc_t = schema.node_type("doc").unwrap()
  assert_true(doc_t.check_content_names(["paragraph", "heading", "table"]))
  assert_false(doc_t.check_content_names([]))
  assert_false(doc_t.check_content_names(["text"]))

  let li_t = schema.node_type("list_item").unwrap()
  assert_true(li_t.check_content_names(["paragraph"]))
  assert_true(li_t.check_content_names(["paragraph", "bullet_list"]))
  assert_false(li_t.check_content_names(["heading"]))
}

///|
test "immutable Node, ResolvedPos, ReplaceStep, AddMarkStep, and History undo/redo" {
  let schema = @kernel.default_rich_schema()
  let p = @kernel.Node::create(
    schema,
    "paragraph",
    content=@kernel.Fragment::from_array([@kernel.Node::text("hello world")]),
  )
  let doc = @kernel.Node::create(
    schema,
    "doc",
    content=@kernel.Fragment::from_array([p]),
  )
  assert_true(doc.check_valid(schema))

  let mut state = @kernel.EditorState::create(
    schema,
    doc=Some(doc),
    selection=Some(@kernel.Selection::cursor(6)),
  )
  // Insert "!" at pos 6 ("hello! world")
  let tr1 = state.tr(time=100L)
  assert_true(tr1.insert_text("!") is Ok(_))
  state = state.apply(tr1)
  assert_eq(state.doc.text_content(), "hello! world")

  // Add bold mark to "hello" [1, 6)
  let tr2 = state.tr(time=1000L)
  assert_true(tr2.transform.add_mark(1, 6, @kernel.Mark::new("bold")) is Ok(_))
  state = state.apply(tr2)
  assert_true(state.doc.child(0).child(0).marks == [@kernel.Mark::new("bold")])

  // Undo mark, then undo insert
  let (st_u1, _) = @kernel.undo(state).unwrap()
  assert_true(st_u1.doc.child(0).child(0).marks == [])
  let (st_u2, _) = @kernel.undo(st_u1).unwrap()
  assert_eq(st_u2.doc.text_content(), "hello world")

  // Redo insert
  let (st_r1, _) = @kernel.redo(st_u2).unwrap()
  assert_eq(st_r1.doc.text_content(), "hello! world")
}

///|
test "Mapping mirrors and Step::map preserve positions" {
  let m = @kernel.Mapping::new()
  m.append_map(@kernel.StepMap::new([2, 0, 4])) // insert 4 at pos 2
  assert_eq(m.map(1), 1)
  assert_eq(m.map(5), 9)

  let step = @kernel.Step::AddMarkStep(
    from=3,
    to=7,
    mark=@kernel.Mark::new("italic"),
  )
  assert_true(
    step.map(m) ==
    Some(
      @kernel.Step::AddMarkStep(from=7, to=11, mark=@kernel.Mark::new("italic")),
    ),
  )
}

///|
test "TableMap merge_cells and split_cell" {
  let schema = @kernel.default_rich_schema()
  let cell = (t : String) => {
    @kernel.Node::create(
      schema,
      "table_cell",
      content=@kernel.Fragment::from_array([
        @kernel.Node::create(
          schema,
          "paragraph",
          content=@kernel.Fragment::from_array([@kernel.Node::text(t)]),
        ),
      ]),
    )
  }
  let row1 = @kernel.Node::create(
    schema,
    "table_row",
    content=@kernel.Fragment::from_array([cell("A"), cell("B")]),
  )
  let row2 = @kernel.Node::create(
    schema,
    "table_row",
    content=@kernel.Fragment::from_array([cell("C"), cell("D")]),
  )
  let tbl = @kernel.Node::create(
    schema,
    "table",
    content=@kernel.Fragment::from_array([row1, row2]),
  )
  let tm = @kernel.TableMap::compute(tbl)
  assert_eq(tm.width, 2)
  assert_eq(tm.height, 2)
  assert_eq(tm.problems, [])

  let doc = @kernel.Node::create(
    schema,
    "doc",
    content=@kernel.Fragment::from_array([tbl]),
  )
  let mut state = @kernel.EditorState::create(schema, doc=Some(doc))
  let tr = state.tr()
  assert_true(
    @kernel.merge_cells(tr, 0, { left: 0, top: 0, right: 2, bottom: 1, })
    is Ok(_),
  )
  state = state.apply(tr)
  let merged_tbl = state.doc.child(0)
  let tm2 = @kernel.TableMap::compute(merged_tbl)
  assert_eq(tm2.problems, [])
  assert_eq(merged_tbl.child(0).child_count(), 1)
  assert_eq(merged_tbl.child(0).child(0).attrs.get_int("colspan", 1), 2)

  let tr_split = state.tr()
  assert_true(@kernel.split_cell(tr_split, 0, 1) is Ok(_))
  state = state.apply(tr_split)
  let split_tbl = state.doc.child(0)
  assert_eq(split_tbl.child(0).child_count(), 2)
}

///|
test "Markdown codec round-trips headings, lists, code, and tables" {
  let schema = @kernel.default_rich_schema()
  let md = "# Title\n\nHello **bold** and *em*.\n\n- one\n- two\n\n| A | B |\n| --- | --- |\n| 1 | 2 |"
  let doc = @kernel.doc_from_markdown(schema, md)
  assert_true(doc.check_valid(schema))
  let out = @kernel.doc_to_markdown(doc)
  assert_true(out.contains("# Title"))
  assert_true(out.contains("Hello **bold** and *em*."))
  assert_true(out.contains("- one\n- two"))
  assert_true(out.contains("| A | B |"))
}
