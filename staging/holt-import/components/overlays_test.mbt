///|
/// Unit tests for `OverlayStackController` and `compute_submenu_flip` (`ui/components/overlays.mbt`).

///|
test "OverlayStackController: top-of-stack Escape and ModalOutsidePressGuard cooperation" {
  let stack = @components.OverlayStackController::new()
  let closed : Array[String] = []
  stack.push("modal-a", close_on_escape=true, on_close=fn() {
    closed.push("modal-a")
  })
  stack.push("submenu-b", close_on_escape=true, on_close=fn() {
    closed.push("submenu-b")
  })
  assert_eq(stack.depth(), 2)
  assert_true(stack.is_top("submenu-b"))
  assert_false(stack.is_top("modal-a"))

  // Arm outside-press guard, then Escape closes ONLY submenu-b and disarms guard.
  stack.on_pointer_down_outside(false, window_x=10.0, window_y=20.0)
  assert_true(stack.is_outside_press_armed())
  assert_true(stack.handle_escape())
  assert_false(stack.is_outside_press_armed())
  assert_eq(closed, ["submenu-b"])
  assert_true(stack.is_top("modal-a"))

  // Subsequent pointer-up cannot dismiss modal-a because Escape disarmed the guard!
  assert_false(stack.on_pointer_up_outside(false, window_x=10.0, window_y=20.0))
  assert_eq(stack.depth(), 1)

  // Window drag between down and up does NOT dismiss modal-a.
  stack.on_pointer_down_outside(false, window_x=10.0, window_y=20.0)
  assert_false(stack.on_pointer_up_outside(false, window_x=35.0, window_y=20.0))
  assert_eq(stack.depth(), 1)

  // Clean outside down + outside up with stationary window dismisses modal-a.
  stack.on_pointer_down_outside(false, window_x=10.0, window_y=20.0)
  assert_true(stack.on_pointer_up_outside(false, window_x=10.0, window_y=20.0))
  assert_eq(closed, ["submenu-b", "modal-a"])
  assert_eq(stack.depth(), 0)
}

///|
test "compute_submenu_flip: multi-level submenu edge flipping and growth_origin_x reversal" {
  let right_room = @components.compute_submenu_flip(
    { x: 120.0, y: 40.0, w: 160.0, h: 30.0, },
    submenu_w=180.0,
    submenu_h=120.0,
    viewport_w=800.0,
    viewport_h=600.0,
  )
  assert_eq(right_room.placement, @view.OverlayPlacement::Right)
  assert_false(right_room.flipped)
  assert_eq(right_room.growth_origin_x, 0.0)

  let near_right = @components.compute_submenu_flip(
    { x: 610.0, y: 40.0, w: 160.0, h: 30.0, },
    submenu_w=180.0,
    submenu_h=120.0,
    viewport_w=800.0,
    viewport_h=600.0,
  )
  assert_eq(near_right.placement, @view.OverlayPlacement::Left)
  assert_true(near_right.flipped)
  assert_eq(near_right.growth_origin_x, 1.0)
}
