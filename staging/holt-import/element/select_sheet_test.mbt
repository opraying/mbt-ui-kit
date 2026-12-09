///|
/// A Select's presentation: a popup at its trigger on a desktop, a sheet at
/// the bottom of the window on a touch screen.

///|
fn sheet_select(s : @element.ComponentSurface, id : Int32) -> Unit raise {
  make(s, id, "Select")
  set(
    s,
    id,
    "items",
    Some(
      Json(
        @json.parse(
          "[{\"value\":\"a\",\"title\":\"Apple\"},{\"value\":\"b\",\"title\":\"Banana\"}]",
        ),
      ),
    ),
  )
}

///|
test "select: a popup at its trigger on a desktop" {
  let s = kit()
  sheet_select(s, 70)
  set(s, 70, "placement", Some(String("top")))
  let part = overlay_at(s, 70)
  assert_eq(part.kind, Popup)
  assert_eq((part.placement)(), "top")
  assert_true(part.watches_press_outside(true))
  assert_eq(part.backdrop_reason(), @element.PressOutside)
}

///|
test "select: a bottom sheet over a backdrop on a touch screen" {
  let s = kit()
  ignore(s.set_desktop(false))
  ignore(s.set_window_size(390.0, 800.0))
  sheet_select(s, 71)
  set(s, 71, "placement", Some(String("top")))
  let part = overlay_at(s, 71)
  assert_true(part.is_sheet())
  // Its own placement props are the desktop popup's.
  assert_eq((part.placement)(), "bottom")
  assert_eq((part.margin)(), 0.0)
  assert_false(part.watches_press_outside(false))
  assert_eq(part.backdrop_reason(), @element.BackdropPress)
  set(s, 71, "open", Some(Bool(true)))
  assert_true((part.open)())
  // It slides in: a window away until the list is laid out.
  assert_eq(part.popup.translation(), (0.0, 800.0))
  ignore(
    s.deliver_layouts([
      (
        part.popup.id,
        @element.LayoutFrame::new(x=0.0, y=0.0, width=390.0, height=300.0),
      ),
    ]),
  )
  assert_eq(part.popup.translation(), (0.0, 300.0))
  assert_true(part.popup.motion_springing())
  // A press on the backdrop closes it without choosing.
  let (_, events) = s.overlay_dismiss(part, BackdropPress)
  assert_eq(names(events), ["cancel", "open_change", "dismiss"])
  // Controlled: it goes once the app follows `open_change`, sliding out.
  set(s, 71, "open", Some(Bool(false)))
  assert_false((part.open)())
  assert_true(part.popup.motion_springing())
}

///|
test "select: the form follows the device while closed" {
  let s = kit()
  sheet_select(s, 72)
  let part = overlay_at(s, 72)
  assert_eq(part.kind, Popup)
  ignore(s.set_desktop(false))
  assert_true(part.is_sheet())
  ignore(s.set_desktop(true))
  assert_eq(part.kind, Popup)
  assert_eq((part.margin)(), 4.0)
}
