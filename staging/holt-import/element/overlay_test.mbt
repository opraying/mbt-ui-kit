///|
/// The overlay registered by the instance at `root`.
fn overlay_at(
  s : @element.ComponentSurface,
  root : Int32,
) -> @element.OverlayPart raise {
  for o in s.host_book().overlays() {
    if o.root == root && o.live {
      return o
    }
  }
  fail("no overlay for \{root}")
}

///|
fn open_change(
  open : Bool,
  reason : @element.OpenChangeReason,
) -> @element.EmittedEvent {
  @element.EmittedEvent::open_change(open, reason)
}

///|
fn dismiss(reason : String) -> @element.EmittedEvent {
  @element.EmittedEvent::named_string("dismiss", reason)
}

///|
fn has_state(
  ops : Array[@element.TreeOp],
  id : Int32,
  bit : Int32,
  on : Bool,
) -> Bool {
  let mut last : Int32? = None
  for op in ops {
    match op {
      SetStates(id=i, states~) if i == id => last = Some(states)
      _ => ()
    }
  }
  match last {
    Some(st) => ((st & bit) != 0) == on
    None => false
  }
}

///|
test "menu: arrows highlight items, Enter reports the item's select and closes" {
  let s = kit()
  make(s, 20, "Menu")
  make(s, 21, "MenuItem")
  make(s, 22, "MenuItem")
  set(s, 21, "label", Some(String("Copy")))
  set(s, 22, "label", Some(String("Paste")))
  let first = s.take_ops()
  assert_true(first.contains(SetRole(id=20, role=@core.AX_ROLE_BUTTON)))
  assert_true(first.contains(SetRole(id=21, role=@core.AX_ROLE_MENUITEM)))
  let part = overlay_at(s, 20)
  ignore(s.key_down(20, "ArrowUp"))
  assert_eq(s.take_routed_events(), [
    (20, open_change(true, @element.TriggerPress)),
  ])
  let ops = s.take_ops()
  assert_true(has_state(ops, 20, @element.STATE_EXPANDED, true))
  assert_true(has_state(ops, 22, @element.STATE_HIGHLIGHTED, true))
  ignore(s.key_down(20, "Home"))
  assert_true(has_state(s.take_ops(), 21, @element.STATE_HIGHLIGHTED, true))
  ignore(s.key_down(20, "End"))
  assert_true(has_state(s.take_ops(), 22, @element.STATE_HIGHLIGHTED, true))
  ignore(s.key_down(20, "p"))
  ignore(s.press(20))
  assert_eq(s.take_routed_events(), [
    (22, @element.EmittedEvent::named("select")),
    (20, open_change(false, @element.Select)),
  ])
  assert_eq((part.open)(), false)
  // A press on an item: its own select, and the menu closes.
  ignore(s.press(20))
  ignore(s.take_routed_events())
  assert_eq(names(s.press(21)), ["select"])
  assert_eq(s.take_routed_events(), [(20, open_change(false, @element.Select))])
  // Escape closes; close_on_select=false keeps it open.
  set(s, 21, "close_on_select", Some(Bool(false)))
  ignore(s.press(20))
  ignore(s.take_routed_events())
  assert_eq(names(s.press(21)), ["select"])
  assert_eq(s.take_routed_events(), [])
  ignore(s.key_down(20, "Escape"))
  assert_eq(s.take_routed_events(), [
    (20, open_change(false, @element.Cancel)),
    (20, dismiss("cancel")),
  ])
  // Checkable item.
  set(s, 22, "checked", Some(Bool(true)))
  let ck = s.take_ops()
  assert_true(ck.contains(SetRole(id=22, role=@core.AX_ROLE_MENUITEM_CHECKBOX)))
  assert_true(has_state(ck, 22, @element.STATE_CHECKED, true))
}

///|
test "submenu: hover and ArrowRight open it; a sibling hover closes it" {
  let s = kit()
  make(s, 20, "Menu")
  make(s, 21, "MenuItem")
  make(s, 30, "Submenu")
  make(s, 31, "MenuItem")
  set(s, 21, "label", Some(String("Copy")))
  set(s, 30, "label", Some(String("More")))
  set(s, 31, "label", Some(String("Nested")))
  ignore(s.take_ops())
  ignore(s.key_down(20, "ArrowDown"))
  ignore(s.take_routed_events())
  ignore(s.take_ops())
  ignore(s.key_down(20, "ArrowDown"))
  ignore(s.take_ops())
  ignore(s.key_down(20, "ArrowRight"))
  let sub = overlay_at(s, 30)
  assert_true(has_state(s.take_ops(), 30, @element.STATE_EXPANDED, true))
  assert_eq((sub.open)(), true)
  ignore(s.hover(21, true))
  assert_true(has_state(s.take_ops(), 30, @element.STATE_EXPANDED, false))
  assert_eq((sub.open)(), false)
  ignore(s.hover(30, true))
  assert_true(has_state(s.take_ops(), 30, @element.STATE_EXPANDED, true))
  assert_eq((sub.open)(), true)
  ignore(s.key_down(20, "ArrowLeft"))
  assert_true(has_state(s.take_ops(), 30, @element.STATE_EXPANDED, false))
  assert_eq((sub.open)(), false)
  set(s, 30, "disabled", Some(Bool(true)))
  ignore(s.take_ops())
  ignore(s.hover(30, true))
  assert_eq((sub.open)(), false)
}

///|
test "dialog: modal overlay, every attempt reports cancel, the props decide" {
  let s = kit()
  make(s, 30, "Dialog")
  set(s, 30, "open", Some(Bool(true)))
  let part = overlay_at(s, 30)
  assert_eq(part.kind, Modal)
  assert_true(part.anchor is None)
  assert_true((part.open)())
  let ops = s.take_ops()
  assert_true(
    ops.contains(SetRole(id=part.popup.id, role=@core.AX_ROLE_DIALOG)),
  )
  let cancel = @element.EmittedEvent::named("cancel")
  assert_eq(
    s.overlay_dismiss(part, Cancel),
    (30, [cancel, open_change(false, @element.Cancel), dismiss("cancel")]),
  )
  assert_eq(
    s.overlay_dismiss(part, BackdropPress),
    (
      30,
      [
        cancel,
        open_change(false, @element.BackdropPress),
        dismiss("backdropPress"),
      ],
    ),
  )
  // Controlled: still open until the app says so.
  assert_true((part.open)())
  // Escape still reaches it (`cancel`), and it stays.
  set(s, 30, "close_on_escape", Some(Bool(false)))
  assert_true((part.close_on_escape)())
  assert_eq(s.overlay_dismiss(part, Cancel), (30, [cancel]))
  set(s, 30, "close_on_backdrop_press", Some(Bool(false)))
  assert_eq(s.overlay_dismiss(part, BackdropPress), (30, [cancel]))
  set(s, 30, "open", Some(Bool(false)))
  assert_eq((part.open)(), false)
  // Destroyed: the overlay is no longer live.
  ignore(s.destroy(30))
  assert_eq(part.live, false)
}

///|
test "tooltip: hover opens after the host's delay, never takes presses; disabled" {
  let s = kit()
  make(s, 40, "Tooltip")
  let part = overlay_at(s, 40)
  assert_eq(part.kind, Hint)
  assert_true(part.backdrop is None)
  assert_eq((part.hint_delay)(), 500.0)
  assert_eq((part.placement)(), "top")
  set(s, 40, "delay", Some(Number(200.0)))
  assert_eq((part.hint_delay)(), 200.0)
  assert_eq(
    s.overlay_hint(part, true),
    (40, [open_change(true, @element.Hover)]),
  )
  assert_true((part.open)())
  assert_true(
    s.take_ops().contains(SetRole(id=part.popup.id, role=@core.AX_ROLE_TOOLTIP)),
  )
  assert_eq(
    s.overlay_hint(part, false),
    (40, [open_change(false, @element.Hover)]),
  )
  assert_eq(s.press(40), [])
  set(s, 40, "disabled", Some(Bool(true)))
  assert_eq(s.overlay_hint(part, true), (40, []))
}

///|
test "overlay_place: below the anchor, flips above when it does not fit, clamps" {
  // Anchor 100,100 100x20 in a 400x300 window; popup 120x80 below.
  let (x, y, side) = @element.overlay_place(
    100.0,
    100.0,
    100.0,
    20.0,
    120.0,
    80.0,
    400.0,
    300.0,
    placement="bottom",
    align="start",
    offset=4.0,
    margin=4.0,
  )
  assert_eq((x, y, side), (100.0, 124.0, "bottom"))
  // Near the bottom: flips to the top.
  let (_, y2, side2) = @element.overlay_place(
    100.0,
    250.0,
    100.0,
    20.0,
    120.0,
    80.0,
    400.0,
    300.0,
    placement="bottom",
    align="start",
    offset=4.0,
    margin=4.0,
  )
  assert_eq((y2, side2), (166.0, "top"))
  // Near the right edge: kept `margin` inside.
  let (x3, _, _) = @element.overlay_place(
    350.0,
    100.0,
    40.0,
    20.0,
    120.0,
    80.0,
    400.0,
    300.0,
    placement="bottom",
    align="start",
    offset=4.0,
    margin=4.0,
  )
  assert_eq(x3, 276.0)
}

///|
/// The data attributes the last `SetData` of `id` in `ops` showed.
fn last_data(ops : Array[@element.TreeOp], id : Int32) -> Array[String]? {
  let mut last : Array[String]? = None
  for op in ops {
    match op {
      SetData(id=i, names=n) if i == id => last = Some(n)
      _ => ()
    }
  }
  last
}

///|
test "presence: starting look on the first frame, exit waits for the transition" {
  let s = kit()
  // Every part's style eases for 150 ms.
  s.host_book().set_transition_query(_ => 150.0)
  make(s, 20, "Popover")
  let part = overlay_at(s, 20)
  let popup = part.popup.id
  assert_eq(part.presence.status(), Closed)
  assert_eq(last_data(s.take_ops(), popup), Some(["ending"]))
  set(s, 20, "open", Some(Bool(true)))
  assert_eq(part.presence.status(), Starting)
  assert_true(part.presence.shown())
  assert_eq(last_data(s.take_ops(), popup), Some(["starting"]))
  // The next display frame drops the starting look; `open` waits for the
  // enter.
  assert_false(s.tick_timers(16.0))
  assert_eq(part.presence.status(), Starting)
  assert_true(s.step_frame())
  assert_eq(part.presence.status(), Open)
  assert_eq(last_data(s.take_ops(), popup), Some([]))
  assert_eq(s.take_routed_events(), [])
  assert_true(s.tick_timers(166.0))
  assert_eq(s.take_routed_events(), [(20, @element.EmittedEvent::named("open"))])
  // Closing keeps it mounted with the ending look for the transition.
  set(s, 20, "open", Some(Bool(false)))
  assert_eq(part.presence.status(), Ending)
  assert_true(part.presence.shown())
  assert_eq((part.open)(), false)
  assert_eq(last_data(s.take_ops(), popup), Some(["ending"]))
  assert_false(s.tick_timers(200.0))
  // Reopening during the exit goes straight back to open.
  set(s, 20, "open", Some(Bool(true)))
  assert_eq(part.presence.status(), Open)
  assert_eq(last_data(s.take_ops(), popup), Some([]))
  assert_false(s.tick_timers(400.0))
  set(s, 20, "open", Some(Bool(false)))
  assert_eq(part.presence.status(), Ending)
  assert_true(s.tick_timers(550.0))
  assert_eq(part.presence.status(), Closed)
  assert_false(part.presence.shown())
  assert_eq(s.take_routed_events(), [
    (20, @element.EmittedEvent::named("close")),
  ])
}

///|
test "presence: without a transition it unmounts at once, close on the next tick" {
  let s = kit()
  make(s, 21, "Popover")
  let part = overlay_at(s, 21)
  set(s, 21, "open", Some(Bool(true)))
  assert_true(s.step_frame())
  assert_eq(s.take_routed_events(), [(21, @element.EmittedEvent::named("open"))])
  set(s, 21, "open", Some(Bool(false)))
  assert_eq(part.presence.status(), Closed)
  assert_eq(s.take_routed_events(), [])
  assert_true(s.tick_timers(10.0))
  assert_eq(s.take_routed_events(), [
    (21, @element.EmittedEvent::named("close")),
  ])
  let spec = @element.Popover::component_spec()
  assert_true(spec.events.iter().any(e => e.name == "open"))
  assert_true(spec.events.iter().any(e => e.name == "close"))
}

///|
test "overlay_room caps a long list at the room below the anchor" {
  let (_, _, side) = @element.overlay_place(
    10.0,
    20.0,
    100.0,
    24.0,
    120.0,
    900.0,
    400.0,
    300.0,
    placement="bottom",
    align="start",
    offset=4.0,
    margin=4.0,
  )
  // Neither side fits 900: the larger room (below) wins.
  assert_eq(side, "bottom")
  let (_, room) = @element.overlay_room(
    10.0,
    20.0,
    100.0,
    24.0,
    400.0,
    300.0,
    side~,
    offset=4.0,
    margin=4.0,
  )
  assert_eq(room, 300.0 - 4.0 - 44.0 - 4.0)
}

///|
fn reveals(ops : Array[@element.TreeOp], id : Int32) -> Bool {
  ops.contains(Reveal(id~))
}

///|
test "menu: items scroll in the popup; submenu arrows follow the reading direction" {
  let s = kit()
  make(s, 20, "Menu")
  make(s, 21, "MenuItem")
  make(s, 30, "Submenu")
  make(s, 31, "MenuItem")
  set(s, 21, "label", Some(String("Copy")))
  set(s, 30, "label", Some(String("More")))
  set(s, 31, "label", Some(String("Nested")))
  assert_true(
    cal_find(overlay_at(s, 20).popup, p => p.kind == Scroll) is Some(_),
  )
  ignore(s.key(20, "ArrowDown"))
  ignore(s.take_routed_events())
  ignore(s.key(20, "ArrowDown"))
  assert_true(reveals(s.take_ops(), 30))
  let sub = overlay_at(s, 30)
  // Right to left: ArrowLeft opens the submenu, ArrowRight closes it.
  s.set_layout_rtl(true)
  assert_true(s.key(20, "ArrowLeft").0)
  assert_eq((sub.open)(), true)
  assert_true(s.key(20, "ArrowRight").0)
  assert_eq((sub.open)(), false)
  // With no submenu to close the backward arrow is not the menu's.
  assert_eq(s.key(20, "ArrowRight").0, false)
  s.set_layout_rtl(false)
  assert_true(s.key(20, "ArrowRight").0)
  assert_eq((sub.open)(), true)
}
