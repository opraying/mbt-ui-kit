///|
test "RichEditorController virtualizes >300 blocks with O(log N) viewport slicing" {
  let sb = StringBuilder()
  let mut i = 0
  while i < 360 {
    if i > 0 {
      sb.write_string("\n\n")
    }
    sb.write_string("Block \{i}: virtualized content row")
    i = i + 1
  }
  let ctrl = @editor.RichEditorController::from_markdown(sb.to_string())
  assert_eq(ctrl.state.doc.child_count(), 360)

  let top_vis = ctrl.compute_visible_blocks(0.0, 300.0, overscan=60.0)
  assert_eq(top_vis.total_blocks, 360)
  assert_eq(top_vis.first_index, 0)
  assert_true(top_vis.entries.length() < 30)

  let mid_y = top_vis.total_height * 0.5
  let mid_vis = ctrl.compute_visible_blocks(mid_y, 300.0, overscan=60.0)
  assert_true(mid_vis.first_index > 120)
  assert_true(mid_vis.last_index < 240)
  assert_true(mid_vis.entries.length() < 30)
}

///|
test "RichEditorController NodeViewRegistry, IME composition, caret/selection rects, and block move" {
  let ctrl = @editor.RichEditorController::from_markdown(
    "# Title\n\nAlpha paragraph\n\nBeta paragraph",
  )
  ctrl.node_views.register("heading", {
    create: fn(cx) {
      let lvl = cx.node.attrs.get_int("level", 1)
      {
        part_name: "custom-heading",
        label: cx.node.text_content(),
        editable_content: true,
        selected: cx.selected,
        attrs_summary: "lvl=\{lvl}",
      }
    },
    update: fn(_, _) { true },
    editable_content_slot: true,
  })
  let rendered = ctrl.node_views.render_node({
    get_pos: () => Some(0),
    node: ctrl.state.doc.child(0),
    selected: false,
    decorations: [],
  })
  assert_true(rendered is Some(_))
  assert_eq(rendered.unwrap().part_name, "custom-heading")
  assert_eq(rendered.unwrap().attrs_summary, "lvl=1")

  // Caret & pos_at_coords round-trip
  let rect = ctrl.coords_at_pos(12).unwrap()
  assert_true(rect.y > 10.0)
  let hit = ctrl.pos_at_coords(rect.x, rect.y)
  assert_true((hit - 12).abs() <= 1)

  // Selection rects across range
  ctrl.set_selection(@kernel.Selection::TextSelection(anchor=10, head=22))
  assert_true(ctrl.selection_rects().length() >= 1)

  // IME composition & surrounding range
  ctrl.set_selection(@kernel.Selection::cursor(15))
  let (_, _, surround) = ctrl.surrounding_replacement_range(before=10, after=10)
  assert_true(surround.contains("Alpha"))
  ctrl.compose_start()
  ctrl.compose_update("pin", cursor_offset=3)
  assert_true(ctrl.composition.active)
  assert_true(ctrl.compose_commit("拼音"))
  assert_false(ctrl.composition.active)
  assert_true(ctrl.state.doc.child(1).text_content().contains("拼音"))

  // Drag-handle block reorder: move block 2 ("Beta paragraph") to index 1
  assert_true(ctrl.move_block(2, 1))
  assert_eq(ctrl.state.doc.child(1).text_content(), "Beta paragraph")
  assert_true(ctrl.undo())
  assert_eq(ctrl.state.doc.child(2).text_content(), "Beta paragraph")
}

///|
test "RichEditorController toolbar commands, tables, and Markdown copy/paste" {
  let ctrl = @editor.RichEditorController::from_markdown("Hello world")
  ctrl.set_selection(@kernel.Selection::TextSelection(anchor=1, head=6))
  assert_true(ctrl.toggle_mark("bold"))
  assert_eq(ctrl.copy_markdown(), "**Hello**")

  assert_true(
    ctrl.set_block(
      "heading",
      attrs=@kernel.Attrs::from_pairs([("level", @kernel.AttrValue::Int(2))]),
    ),
  )
  assert_eq(ctrl.state.doc.child(0).type_name, "heading")

  assert_true(ctrl.insert_table(rows=2, cols=3))
  let tbl = ctrl.state.doc.child(1)
  assert_eq(tbl.type_name, "table")
  assert_eq(tbl.child_count(), 2)
  assert_true(
    ctrl.merge_cells(ctrl.state.doc.child(0).node_size(), {
      left: 0,
      top: 0,
      right: 2,
      bottom: 1,
    }),
  )
  assert_eq(ctrl.state.doc.child(1).child(0).child_count(), 2)

  ctrl.set_selection(@kernel.Selection::cursor(1))
  assert_true(ctrl.paste_markdown("*pasted* "))
  assert_true(ctrl.state.doc.child(0).text_content().contains("pasted"))
}
