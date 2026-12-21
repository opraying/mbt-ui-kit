///|
/// Unit tests for pure behavior helpers moved from `UiKitReactive`.

///|
test "ReorderController: drag start, threshold, live cross-item swap, cancel/revert, and commit" {
  let ctrl = @state.ReorderController::new(
    item_count=5,
    item_extent=44.0,
    spacing=6.0,
    drag_threshold=4.0,
  )
  assert_true(ctrl.begin_drag(1, start_x=10.0, start_y=100.0))
  assert_false(ctrl.is_dragging())
  assert_false(ctrl.update_drag(11.0, 102.0))
  assert_false(ctrl.is_dragging())
  assert_false(ctrl.update_drag(10.0, 106.0))
  assert_true(ctrl.is_dragging())
  assert_eq(ctrl.dragged_from(), Some(1))
  assert_eq(ctrl.dragged_current(), Some(1))
  assert_eq(ctrl.display_order(), [0, 1, 2, 3, 4])
  assert_true(ctrl.update_drag(10.0, 205.0))
  assert_eq(ctrl.dragged_current(), Some(3))
  assert_eq(ctrl.display_order(), [0, 2, 3, 1, 4])
  assert_eq(ctrl.visual_offset_for(0), 0.0)
  assert_eq(ctrl.visual_offset_for(1), 105.0)
  assert_eq(ctrl.visual_offset_for(2), -50.0)
  assert_eq(ctrl.visual_offset_for(3), -50.0)
  assert_eq(ctrl.visual_offset_for(4), 0.0)
  assert_true(ctrl.cancel())
  assert_false(ctrl.is_dragging())
  assert_eq(ctrl.display_order(), [0, 1, 2, 3, 4])
  assert_true(ctrl.begin_drag(1, start_x=0.0, start_y=0.0))
  assert_true(ctrl.update_drag(0.0, 100.0))
  let commit = ctrl.commit().unwrap()
  assert_eq(commit.from_index, 1)
  assert_eq(commit.to_index, 3)
  assert_eq(
    @state.reorder_array(
      ["A", "B", "C", "D", "E"],
      commit.from_index,
      commit.to_index,
    ),
    ["A", "C", "D", "B", "E"],
  )
}

///|
test "ReorderController: clamps legal interval at disabled_indices and computes edge scroll" {
  let ctrl = @state.ReorderController::new(
    item_count=5,
    item_extent=40.0,
    spacing=10.0,
    drag_threshold=0.0,
    disabled_indices=[0, 4],
  )
  assert_false(ctrl.begin_drag(0))
  assert_false(ctrl.begin_drag(4))
  assert_true(ctrl.begin_drag(2, start_x=0.0, start_y=120.0))
  assert_eq(ctrl.legal_bounds(), (1, 3))
  assert_true(ctrl.update_drag(0.0, 10.0, viewport_y=0.0, viewport_h=240.0))
  assert_eq(ctrl.dragged_current(), Some(1))
  assert_true(ctrl.edge_scroll_velocity() < 0.0)
  assert_true(ctrl.update_drag(0.0, 230.0, viewport_y=0.0, viewport_h=240.0))
  assert_eq(ctrl.dragged_current(), Some(3))
  assert_true(ctrl.edge_scroll_velocity() > 0.0)
}

///|
test "LazyGridState: shares row y, resolves responsive columns, and windows large grids" {
  let cfg = @state.LazyGridConfig::new(
    columns=2,
    min_cell_width=140.0,
    col_spacing=10.0,
    row_spacing=12.0,
    cell_height=80.0,
    overscan=80.0,
  )
  let st = @state.LazyGridState::new(
    count=1000,
    config=cfg,
    container_width=450.0,
  )
  assert_eq(st.effective_columns(), 3)
  assert_eq(st.item_offset(0), 0.0)
  assert_eq(st.item_offset(3), 92.0)
  let win0 = st.visible_window(0.0, 260.0).unwrap()
  assert_eq(win0.first, 0)
  assert_eq(win0.last, 11)
  assert_eq(win0.columns, 3)
  assert_eq(st.set_container_width(610.0), 4)
  assert_eq(st.hit_index_at(100.0, 170.0), Some(5))
}

///|
test "pagination_tokens, number_format, and OverlayStackController" {
  assert_eq(@state.pagination_tokens(1, 0), [])
  assert_eq(@state.pagination_tokens(1, 3), [Page(1), Page(2), Page(3)])
  assert_eq(@state.pagination_tokens(5, 12), [
    Page(1),
    Ellipsis,
    Page(4),
    Page(5),
    Page(6),
    Ellipsis,
    Page(12),
  ])
  assert_eq(@state.clamp_number(5.0, min=Some(0.0), max=Some(10.0)), 5.0)
  assert_eq(@state.clamp_number(-4.0, min=Some(0.0), max=Some(10.0)), 0.0)
  assert_eq(@state.clamp_number(15.0, min=Some(0.0), max=Some(10.0)), 10.0)
  assert_eq(@state.parse_number_text("42"), Some(42.0))
  assert_eq(@state.parse_number_text(" -3.5 "), Some(-3.5))
  assert_eq(@state.parse_number_text("1.2.3"), None)
  assert_eq(@state.format_number_text(12.0), "12")
  assert_eq(@state.format_number_text(3.25), "3.25")
  let stack = @state.OverlayStackController::new()
  let closed : Array[String] = []
  stack.push("modal-a", close_on_escape=true, on_close=fn() {
    closed.push("modal-a")
  })
  stack.push("submenu-b", close_on_escape=true, on_close=fn() {
    closed.push("submenu-b")
  })
  assert_eq(stack.depth(), 2)
  stack.on_pointer_down_outside(false, window_x=10.0, window_y=20.0)
  assert_true(stack.handle_escape())
  assert_eq(closed, ["submenu-b"])
  assert_false(stack.on_pointer_up_outside(false, window_x=10.0, window_y=20.0))
  stack.on_pointer_down_outside(false, window_x=10.0, window_y=20.0)
  assert_true(stack.on_pointer_up_outside(false, window_x=10.0, window_y=20.0))
  assert_eq(closed, ["submenu-b", "modal-a"])
}
