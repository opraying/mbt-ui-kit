///|
fn hover_card_surface() -> @element.ComponentSurface raise {
  let s = @element.ComponentSurface::empty()
  match @element.HoverCard::register(s.registry) {
    Err(e) => fail(e)
    Ok(_) => s
  }
}

///|
fn hover_card_open_change(
  open : Bool,
  reason : @element.OpenChangeReason,
) -> @element.EmittedEvent {
  @element.EmittedEvent::open_change(open, reason)
}

///|
fn hover_card_overlay_at(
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
fn hover_card_set(
  s : @element.ComponentSurface,
  id : Int32,
  name : String,
  v : @element.PropValue?,
) -> Unit raise {
  match s.set_prop(id, name, v) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
}

///|
test "hover card: the host's rest opens it; leaving both parts closes it after close_delay" {
  let s = hover_card_surface()
  match s.create(40, "HoverCard") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let part = hover_card_overlay_at(s, 40)
  let card = part.popup.id
  assert_eq(part.kind, Hint)
  assert_true(part.backdrop is None)
  assert_eq((part.hint_delay)(), @element.HOVER_CARD_OPEN_DELAY)
  assert_eq(@element.HOVER_CARD_OPEN_DELAY, 600.0)
  assert_eq(@element.HOVER_CARD_CLOSE_DELAY, 300.0)
  assert_eq((part.placement)(), "bottom")
  assert_eq(
    s.overlay_hint(part, true),
    (40, [hover_card_open_change(true, @element.Hover)]),
  )
  assert_true((part.open)())
  // The presence's next display frame: entered, `open`.
  assert_true(s.step_frame())
  ignore(s.tick_timers(100.0))
  assert_eq(s.take_routed_events(), [(40, @element.EmittedEvent::named("open"))])
  // The pointer leaves the trigger for the card in time: it stays open.
  assert_eq(s.overlay_hint(part, false), (40, []))
  ignore(s.hover(card, true))
  assert_eq(s.timer_wait_ms(100.0), None)
  assert_true((part.open)())
  // It leaves the card: closes `close_delay` later.
  ignore(s.hover(card, false))
  assert_eq(s.timer_wait_ms(100.0), Some(300.0))
  assert_true(s.tick_timers(400.0))
  assert_eq(s.take_routed_events(), [
    (40, hover_card_open_change(false, @element.Hover)),
  ])
  assert_eq((part.open)(), false)
  // Disabled: nothing opens it.
  hover_card_set(s, 40, "disabled", Some(Bool(true)))
  assert_eq(s.overlay_hint(part, true), (40, []))
  assert_eq((part.open)(), false)
}

///|
test "hover card: the keyboard focus in the trigger opens it after open_delay" {
  let s = hover_card_surface()
  match s.create(41, "HoverCard") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let part = hover_card_overlay_at(s, 41)
  let card = part.popup.id
  hover_card_set(s, 41, "open_delay", Some(Number(200.0)))
  assert_eq(s.focus_within(41, true), [])
  assert_eq(s.timer_wait_ms(0.0), Some(200.0))
  assert_true(s.tick_timers(200.0))
  assert_eq(s.take_routed_events(), [
    (41, hover_card_open_change(true, @element.Focus)),
  ])
  assert_true((part.open)())
  ignore(s.tick_timers(210.0))
  ignore(s.take_routed_events())
  // The focus moves from the trigger into the card: still open.
  ignore(s.focus_within(41, false))
  ignore(s.focus_within(card, true))
  assert_false(s.tick_timers(2000.0))
  assert_true((part.open)())
  // It leaves the card too: closes after `close_delay`.
  ignore(s.focus_within(card, false))
  assert_true(s.tick_timers(2300.0))
  assert_eq(s.take_routed_events(), [
    (41, hover_card_open_change(false, @element.Focus)),
  ])
  assert_false((part.open)())
}

///|
test "hover card: controlled reports open_change and shows what the app says" {
  let s = hover_card_surface()
  match s.create(42, "HoverCard") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  hover_card_set(s, 42, "open", Some(Bool(false)))
  let part = hover_card_overlay_at(s, 42)
  assert_eq(
    s.overlay_hint(part, true),
    (42, [hover_card_open_change(true, @element.Hover)]),
  )
  assert_eq((part.open)(), false)
  hover_card_set(s, 42, "open", Some(Bool(true)))
  assert_eq((part.open)(), true)
  assert_eq(s.overlay_hint(part, false), (42, []))
  assert_true(s.step_frame())
  assert_true(s.tick_timers(300.0))
  assert_eq(s.take_routed_events(), [
    (42, @element.EmittedEvent::named("open")),
    (42, hover_card_open_change(false, @element.Hover)),
  ])
  assert_eq((part.open)(), true)
  // Escape closes it at once.
  assert_eq(
    s.overlay_dismiss(part, Cancel),
    (42, [hover_card_open_change(false, @element.Cancel), dismiss("cancel")]),
  )
}

///|
test "hover card: an endless delay never opens by itself; touch opens on press" {
  let s = hover_card_surface()
  match s.create(43, "HoverCard") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let part = hover_card_overlay_at(s, 43)
  hover_card_set(s, 43, "open_delay", Some(Number(3.0e9)))
  assert_eq(s.overlay_hint(part, true), (43, []))
  ignore(s.focus_within(43, true))
  assert_eq(s.timer_wait_ms(0.0), None)
  assert_false((part.open)())
  // A touch device: the trigger's press opens and closes it.
  ignore(s.set_desktop(false))
  match s.create(44, "HoverCard") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let touch = hover_card_overlay_at(s, 44)
  assert_eq(s.press(44), [hover_card_open_change(true, @element.TriggerPress)])
  assert_true((touch.open)())
  assert_eq(s.press(44), [hover_card_open_change(false, @element.TriggerPress)])
  let spec = @element.HoverCard::component_spec()
  assert_true(spec.has_prop("open_delay"))
  assert_true(spec.has_prop("popup_class"))
  assert_true(spec.events.iter().any(e => e.name == "position"))
}
