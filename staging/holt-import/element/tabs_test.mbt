///|
fn tab_focusable(s : @element.ComponentSurface, id : Int32) -> Bool {
  match s.nodes.get(id) {
    Some(inst) => inst.element.focusable
    None => false
  }
}

///|
/// The value of the last `change` the list routed since the last call.
fn change_of(s : @element.ComponentSurface) -> String? {
  let mut out = None
  for r in s.take_routed_events() {
    if r.1.name == "change" {
      out = r.1.string
    }
  }
  out
}

///|
/// A list at 80 with tabs 81..83 valued `a`, `b`, `c`.
fn tabs_abc() -> @element.ComponentSurface raise {
  let s = kit()
  make(s, 80, "Tabs")
  make(s, 81, "Tab")
  make(s, 82, "Tab")
  make(s, 83, "Tab")
  set(s, 81, "value", Some(String("a")))
  set(s, 82, "value", Some(String("b")))
  set(s, 83, "value", Some(String("c")))
  s
}

///|
test "tabs: the arrows on a tab move the focus and, automatic, the selection" {
  let s = tabs_abc()
  // Nothing selected: Tab enters at the first.
  assert_true(tab_focusable(s, 81))
  assert_false(tab_focusable(s, 82))
  assert_false(tab_focusable(s, 80))
  ignore(s.focus(81, true))
  ignore(s.take_ops())
  assert_eq(s.key(81, "ArrowRight"), (true, []))
  // The stop moves before the focus does.
  let ops = s.take_ops()
  assert_true(ops.contains(SetFocusable(id=82, focusable=true)))
  assert_true(ops.contains(SetFocusable(id=81, focusable=false)))
  assert_true(ops.contains(Focus(id=82)))
  // The tab reports its press, the list its change (automatic activation).
  assert_eq(s.take_routed_events(), [
    (82, @element.EmittedEvent::press()),
    (80, @element.EmittedEvent::named_string("change", "b")),
  ])
  // Disabled tabs are skipped; Home / End; around the ends.
  set(s, 83, "disabled", Some(Bool(true)))
  ignore(s.key(82, "ArrowRight"))
  assert_eq(s.take_routed_events(), [
    (81, @element.EmittedEvent::press()),
    (80, @element.EmittedEvent::named_string("change", "a")),
  ])
  ignore(s.key(81, "End"))
  assert_eq(change_of(s), Some("b"))
  // Escape is not the list's.
  assert_eq(s.key(82, "Escape").0, false)
}

///|
test "tabs: manual activation moves the focus only; Space presses" {
  let s = tabs_abc()
  set(s, 80, "activation_mode", Some(String("manual")))
  set(s, 80, "value", Some(String("a")))
  ignore(s.focus(81, true))
  ignore(s.take_ops())
  assert_eq(s.key(81, "ArrowDown").0, true)
  assert_true(s.take_ops().contains(Focus(id=82)))
  assert_eq(s.take_routed_events(), [])
  // The focus leaves the list: Tab enters at the selected tab again.
  ignore(s.focus(82, false))
  assert_true(tab_focusable(s, 81))
  assert_false(tab_focusable(s, 82))
  // A press selects.
  assert_eq(names(s.press(82)), ["press"])
  assert_eq(s.take_routed_events(), [
    (80, @element.EmittedEvent::named_string("change", "b")),
  ])
}

///|
test "tabs: orientation picks the arrows; right to left swaps Left and Right" {
  let s = tabs_abc()
  set(s, 80, "orientation", Some(String("vertical")))
  ignore(s.focus(81, true))
  assert_eq(s.key(81, "ArrowRight").0, false)
  assert_eq(s.key(81, "ArrowDown").0, true)
  ignore(s.take_routed_events())
  set(s, 80, "orientation", Some(String("horizontal")))
  assert_eq(s.key(82, "ArrowDown").0, false)
  s.set_layout_rtl(true)
  // Right to left: ArrowLeft is the next tab.
  ignore(s.key(82, "ArrowLeft"))
  assert_eq(change_of(s), Some("c"))
}

///|
test "tabs: the indicator follows the selected tab while it has a class" {
  let s = tabs_abc()
  let ops = s.take_ops()
  // Hidden with no class and nothing selected.
  assert_false(ops.iter().any(op => op is Follow(target~, ..) && target > 0))
  set(s, 80, "indicator_class", Some(Number(12.0)))
  set(s, 80, "value", Some(String("b")))
  let ops = s.take_ops()
  assert_true(ops.iter().any(op => op is Follow(target=82, vertical=false, ..)))
  set(s, 80, "value", Some(String("c")))
  assert_true(s.take_ops().iter().any(op => op is Follow(target=83, ..)))
}
