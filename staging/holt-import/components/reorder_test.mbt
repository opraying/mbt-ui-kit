///|
/// Unit tests for `ReorderController` and `reorderable_list` (`ui/components/reorder.mbt`).

///|
test "ReorderController: drag start, threshold, live cross-item swap, cancel/revert, and commit" {
  let ctrl = @components.ReorderController::new(
    item_count=5,
    item_extent=44.0,
    spacing=6.0,
    drag_threshold=4.0,
  )
  // Stride = 50.0. Begin drag on item 1 at y=100.
  assert_true(ctrl.begin_drag(1, start_x=10.0, start_y=100.0))
  assert_false(ctrl.is_dragging()) // still Armed before threshold

  // Small jitter < 4px stays Armed.
  assert_false(ctrl.update_drag(11.0, 102.0))
  assert_false(ctrl.is_dragging())

  // Cross threshold (+6px) -> Dragging at slot 1 (no swap yet).
  assert_false(ctrl.update_drag(10.0, 106.0))
  assert_true(ctrl.is_dragging())
  assert_eq(ctrl.dragged_from(), Some(1))
  assert_eq(ctrl.dragged_current(), Some(1))
  assert_eq(ctrl.display_order(), [0, 1, 2, 3, 4])

  // Drag down +105px (~2 slots) -> live swap from 1 to 3!
  assert_true(ctrl.update_drag(10.0, 205.0))
  assert_eq(ctrl.dragged_current(), Some(3))
  assert_eq(ctrl.display_order(), [0, 2, 3, 1, 4])
  // Real-layer offsets: item 1 has +105.0; items 2 and 3 shift up by -50.0; 0 and 4 stay 0.0.
  assert_eq(ctrl.visual_offset_for(0), 0.0)
  assert_eq(ctrl.visual_offset_for(1), 105.0)
  assert_eq(ctrl.visual_offset_for(2), -50.0)
  assert_eq(ctrl.visual_offset_for(3), -50.0)
  assert_eq(ctrl.visual_offset_for(4), 0.0)

  // Cancel reverts display_order and offsets cleanly.
  assert_true(ctrl.cancel())
  assert_false(ctrl.is_dragging())
  assert_eq(ctrl.display_order(), [0, 1, 2, 3, 4])
  assert_eq(ctrl.visual_offset_for(1), 0.0)
  assert_eq(ctrl.visual_offset_for(2), 0.0)

  // Drag again and commit -> returns ReorderCommit(from=1, to=3) and reorder_array applies it.
  assert_true(ctrl.begin_drag(1, start_x=0.0, start_y=0.0))
  assert_true(ctrl.update_drag(0.0, 100.0))
  let commit = ctrl.commit().unwrap()
  assert_eq(commit.from_index, 1)
  assert_eq(commit.to_index, 3)
  assert_false(ctrl.is_dragging())
  assert_eq(
    @components.reorder_array(
      ["A", "B", "C", "D", "E"],
      commit.from_index,
      commit.to_index,
    ),
    ["A", "C", "D", "B", "E"],
  )
}

///|
test "ReorderController: clamps legal interval at disabled_indices and computes edge scroll" {
  // Item 0 and item 4 are pinned/disabled -> movable items [1, 2, 3] cannot cross them.
  let ctrl = @components.ReorderController::new(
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

  // Drag far up -> clamped to slot 1 and triggers negative edge scroll velocity.
  assert_true(ctrl.update_drag(0.0, 10.0, viewport_y=0.0, viewport_h=240.0))
  assert_eq(ctrl.dragged_current(), Some(1))
  assert_true(ctrl.edge_scroll_velocity() < 0.0)

  // Drag far down -> clamped to slot 3 and triggers positive edge scroll velocity.
  assert_true(ctrl.update_drag(0.0, 230.0, viewport_y=0.0, viewport_h=240.0))
  assert_eq(ctrl.dragged_current(), Some(3))
  assert_true(ctrl.edge_scroll_velocity() > 0.0)
}
