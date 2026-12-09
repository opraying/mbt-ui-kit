///|
fn pagination_instance() -> (@element.Instance, @reactive.Graph) raise {
  let reg = @element.Registry::new()
  match @element.Pagination::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("Pagination") {
    Err(e) => fail(e)
    Ok(inst) => (inst, reg.graph)
  }
}

///|
/// The shown items between Previous and Next (hidden places left out).
fn pagination_shown(inst : @element.Instance) -> Array[@element.Element] {
  let parts = inst.element.parts()
  let out : Array[@element.Element] = []
  for i = 1; i < parts.length() - 1; i = i + 1 {
    if !parts[i].hidden {
      out.push(parts[i])
    }
  }
  out
}

///|
fn pagination_texts(inst : @element.Instance) -> Array[String] {
  pagination_shown(inst).map(p => p.text)
}

///|
fn pagination_set(
  inst : @element.Instance,
  name : String,
  v : @element.PropValue,
) -> Unit raise {
  match inst.set_prop(name, Some(v)) {
    Ok(_) => ()
    Err(e) => fail(e)
  }
}

///|
test "pagination total 1: no pages, Previous and Next disabled" {
  assert_eq(@element.Pagination::pagination_items(1, 1, 7), [])
  assert_eq(@element.Pagination::pagination_items(7, 0, 5), [])
  let (inst, graph) = pagination_instance()
  assert_eq(inst.spec.js_name, "Pagination")
  assert_eq(inst.element.role, @core.AX_ROLE_NAVIGATION)
  assert_eq(inst.element.value, Some(@element.Number(1.0)))
  let parts = inst.element.parts()
  let prev = parts[0]
  let next = parts[parts.length() - 1]
  assert_eq(prev.role, @core.AX_ROLE_BUTTON)
  assert_eq(prev.text, "‹")
  assert_eq(next.text, "›")
  assert_true(prev.disabled)
  assert_true(next.disabled)
  assert_eq(pagination_shown(inst).length(), 0)
  ignore(prev.deliver_press(graph))
  ignore(next.deliver_press(graph))
  assert_eq(inst.take_events(), [])
}

///|
test "pagination total 4: four pages, a press on page 3 reports and shows it" {
  let (inst, graph) = pagination_instance()
  pagination_set(inst, "total_pages", Number(4.0))
  assert_eq(pagination_texts(inst), ["1", "2", "3", "4"])
  let pages = pagination_shown(inst)
  assert_eq(pages[0].states & @element.STATE_SELECTED, @element.STATE_SELECTED)
  assert_true(pages[2].deliver_press(graph))
  assert_eq(inst.take_events(), [@element.EmittedEvent::change_number(3.0)])
  assert_eq(inst.element.value, Some(@element.Number(3.0)))
  assert_eq(pages[2].states & @element.STATE_SELECTED, @element.STATE_SELECTED)
  assert_eq(pages[0].states & @element.STATE_SELECTED, 0)
  // The current page is never reported.
  assert_true(pages[2].deliver_press(graph))
  assert_eq(inst.take_events(), [])
  // Next goes to 4, then is disabled.
  let parts = inst.element.parts()
  let next = parts[parts.length() - 1]
  assert_true(next.deliver_press(graph))
  assert_eq(inst.take_events(), [@element.EmittedEvent::change_number(4.0)])
  assert_true(next.disabled)
}

///|
test "pagination total 10 page 5 visible 7: ellipses on both sides" {
  let expected = [
    @element.Page(1),
    @element.Ellipsis(2, 3),
    @element.Page(3),
    @element.Page(4),
    @element.Page(5),
    @element.Page(6),
    @element.Page(7),
    @element.Ellipsis(8, 10),
    @element.Page(10),
  ]
  assert_eq(@element.Pagination::pagination_items(5, 10, 7), expected)
  let (inst, _) = pagination_instance()
  pagination_set(inst, "total_pages", Number(10.0))
  pagination_set(inst, "visible_pages", Number(7.0))
  pagination_set(inst, "page", Number(5.0))
  assert_eq(inst.element.value, Some(@element.Number(5.0)))
  assert_eq(pagination_texts(inst), [
    "1", "…", "3", "4", "5", "6", "7", "…", "10",
  ])
  let shown = pagination_shown(inst)
  assert_eq(shown[1].role, @core.AX_ROLE_NONE)
  assert_eq(shown[4].states & @element.STATE_SELECTED, @element.STATE_SELECTED)
  // The default shows five pages.
  pagination_set(inst, "visible_pages", Number(5.0))
  assert_eq(pagination_texts(inst), ["1", "…", "4", "5", "6", "…", "10"])
}

///|
test "pagination controlled: the page stays the app's; a press still reports" {
  let (inst, graph) = pagination_instance()
  pagination_set(inst, "total_pages", Number(10.0))
  pagination_set(inst, "page", Number(2.0))
  let pages = pagination_shown(inst)
  let page3 = pages[2]
  assert_eq(page3.text, "3")
  assert_true(page3.deliver_press(graph))
  assert_eq(inst.take_events(), [@element.EmittedEvent::change_number(3.0)])
  assert_eq(inst.element.value, Some(@element.Number(2.0)))
  assert_eq(page3.states & @element.STATE_SELECTED, 0)
  pagination_set(inst, "page", Number(3.0))
  assert_eq(inst.element.value, Some(@element.Number(3.0)))
  assert_eq(page3.states & @element.STATE_SELECTED, @element.STATE_SELECTED)
}

///|
test "pagination disabled: nothing reports" {
  let (inst, graph) = pagination_instance()
  pagination_set(inst, "total_pages", Number(5.0))
  pagination_set(inst, "disabled", Bool(true))
  assert_true(inst.element.disabled)
  let parts = inst.element.parts()
  assert_false(parts[parts.length() - 1].deliver_press(graph))
  assert_false(pagination_shown(inst)[1].deliver_press(graph))
  assert_eq(inst.take_events(), [])
}

///|
test "pagination compact shows Previous, the children and Next; labels name them" {
  let (inst, _) = pagination_instance()
  pagination_set(inst, "total_pages", Number(5.0))
  pagination_set(inst, "previous_accessibility_label", String("Previous page"))
  let parts = inst.element.parts()
  assert_eq(parts[0].text, "Previous page")
  assert_eq(parts[0].ax_label, "Previous page")
  pagination_set(inst, "compact", Bool(true))
  assert_eq(pagination_shown(inst).length(), 0)
}

///|
test "pagination: a page pressed from the keyboard keeps the focus where it lands" {
  let s = kit()
  make(s, 60, "Pagination")
  set(s, 60, "total_pages", Some(Number(10.0)))
  set(s, 60, "visible_pages", Some(Number(7.0)))
  set(s, 60, "page", Some(Number(4.0)))
  ignore(s.take_ops())
  let inst = s.nodes.get(60).unwrap()
  assert_eq(pagination_texts(inst), ["1", "2", "3", "4", "5", "6", "…", "10"])
  let page6 = pagination_shown(inst)[5]
  ignore(s.focus(page6.id, true))
  assert_eq(s.press(page6.id), [@element.EmittedEvent::change_number(6.0)])
  // The app shows page 6: at another place, which takes the focus.
  set(s, 60, "page", Some(Number(6.0)))
  let at = pagination_shown(inst).filter(p => p.text == "6")
  assert_eq(at.length(), 1)
  assert_true(at[0].id != page6.id)
  assert_true(s.take_ops().contains(Focus(id=at[0].id)))
  // A press without the focus on it: the focus stays.
  let parts = inst.element.parts()
  let next = parts[parts.length() - 1]
  assert_eq(s.press(next.id), [@element.EmittedEvent::change_number(7.0)])
  set(s, 60, "page", Some(Number(7.0)))
  assert_false(s.take_ops().iter().any(op => op is Focus(..)))
}
