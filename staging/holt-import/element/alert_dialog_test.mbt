///|
/// `AlertDialog`: the platform's alert, asked of the host and answered by
/// it (`Scope::show_alert`, `ComponentSurface::answer_alert`).

///|
fn alert_actions() -> Json raise {
  @json.parse(
    "[{\"id\":\"cancel\",\"label\":\"Cancel\",\"role\":\"cancel\"},{\"id\":\"delete\",\"label\":\"Delete\",\"role\":\"destructive\"}]",
  )
}

///|
fn routed_names(s : @element.ComponentSurface) -> Array[String] {
  s.take_routed_events().map(r => r.1.name)
}

///|
test "alert dialog: opening asks the host for the platform alert" {
  let s = kit()
  make(s, 80, "AlertDialog")
  set(s, 80, "title", Some(String("Delete the photo?")))
  set(s, 80, "description", Some(String("This cannot be undone.")))
  set(s, 80, "actions", Some(Json(alert_actions())))
  assert_eq(s.take_alerts(), [])
  ignore(s.take_ops())
  set(s, 80, "open", Some(Bool(true)))
  let shown = s.take_alerts()
  assert_eq(shown.length(), 1)
  let r = shown[0]
  assert_eq(r.title, "Delete the photo?")
  assert_eq(r.message, "This cannot be undone.")
  assert_eq(r.buttons, [
    @element.AlertButton::{ label: "Cancel", role: CancelAction, },
    @element.AlertButton::{ label: "Delete", role: DestructiveAction, },
  ])
  assert_false(r.sheet)
  // An alert asks for an answer: Escape / outside do not close it.
  assert_false(r.cancelable)
  assert_true(s.tick_timers(1.0e9))
  assert_eq(routed_names(s), ["open"])
  // The user chose "Delete" (button 1).
  assert_true(s.answer_alert(r.id, 1))
  let events = s.take_routed_events()
  assert_eq(events.map(e => e.1), [
    @element.EmittedEvent::named_json("action", Json::string("delete")),
    @element.EmittedEvent::open_change(false, @element.Select),
  ])
  assert_true(s.tick_timers(2.0e9))
  assert_eq(routed_names(s), ["close"])
  // Answered once.
  assert_false(s.answer_alert(r.id, 0))
}

///|
test "alert dialog: closed without an action, an action sheet is cancelable" {
  let s = kit()
  make(s, 81, "AlertDialog")
  set(s, 81, "actions", Some(Json(alert_actions())))
  set(s, 81, "presentation", Some(String("actionSheet")))
  set(s, 81, "open", Some(Bool(true)))
  let r = s.take_alerts()[0]
  assert_true(r.sheet)
  assert_true(r.cancelable)
  ignore(s.take_routed_events())
  assert_true(s.answer_alert(r.id, -1))
  assert_eq(s.take_routed_events().map(e => e.1), [
    @element.EmittedEvent::named_json("action", Json::null()),
    @element.EmittedEvent::open_change(false, @element.Cancel),
    @element.EmittedEvent::named_string("dismiss", "cancel"),
  ])
}

///|
test "alert dialog: the app closing it takes the alert down unanswered" {
  let s = kit()
  make(s, 82, "AlertDialog")
  set(s, 82, "actions", Some(Json(alert_actions())))
  set(s, 82, "open", Some(Bool(true)))
  let r = s.take_alerts()[0]
  set(s, 82, "open", Some(Bool(false)))
  assert_eq(s.take_alert_dismissals(), [r.id])
  assert_false(s.answer_alert(r.id, 1))
  // Without actions nothing shows.
  make(s, 83, "AlertDialog")
  set(s, 83, "open", Some(Bool(true)))
  assert_eq(s.take_alerts(), [])
  // Destroyed while shown: taken down.
  set(s, 82, "open", Some(Bool(true)))
  let again = s.take_alerts()[0]
  ignore(s.destroy(82))
  assert_eq(s.take_alert_dismissals(), [again.id])
}
