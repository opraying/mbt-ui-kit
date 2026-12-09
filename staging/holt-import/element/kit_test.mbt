///|
fn kit() -> @element.ComponentSurface raise {
  match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
}

///|
fn names(events : Array[@element.EmittedEvent]) -> Array[String] {
  events.map(e => e.name)
}

///|
fn make(s : @element.ComponentSurface, id : Int32, name : String) -> Unit raise {
  match s.create(id, name) {
    Ok(_) => ()
    Err(e) => fail(e)
  }
}

///|
fn set(
  s : @element.ComponentSurface,
  id : Int32,
  name : String,
  v : @element.PropValue?,
) -> Unit raise {
  match s.set_prop(id, name, v) {
    Ok(_) => ()
    Err(e) => fail(e)
  }
}

///|
test "button reports press_down / press_up, none while disabled" {
  let s = kit()
  make(s, 3, "Button")
  assert_eq(names(s.press_edge(3, true)), ["press_down"])
  assert_eq(names(s.press_edge(3, false)), ["press_up"])
  set(s, 3, "disabled", Some(Bool(true)))
  assert_eq(s.press_edge(3, true), [])
  assert_eq(s.press(3), [])
  // Components without a press-edge listener leave it to the guest path.
  make(s, 4, "Checkbox")
  assert_eq(s.press_edge(4, true), [])
}

///|
test "toggle: button role, pressed is checked:, change asks the opposite" {
  let s = kit()
  make(s, 5, "Toggle")
  assert_eq(s.take_ops(), [SetRole(id=5, role=@core.AX_ROLE_BUTTON)])
  assert_eq(s.press(5), [@element.EmittedEvent::change(true)])
  set(s, 5, "pressed", Some(Bool(true)))
  assert_eq(s.take_ops(), [SetStates(id=5, states=@element.STATE_CHECKED)])
  assert_eq(s.press(5), [@element.EmittedEvent::change(false)])
  // Controlled: the press did not flip `pressed`.
  assert_eq(s.checked(5), false)
  set(s, 5, "disabled", Some(Bool(true)))
  assert_eq(s.press(5), [])
}

///|
test "link: open(href) then press; current is selected:; disabled swallows" {
  let s = kit()
  make(s, 6, "Link")
  assert_eq(s.take_ops(), [SetRole(id=6, role=@core.AX_ROLE_LINK)])
  assert_eq(names(s.press(6)), ["press"])
  set(s, 6, "href", Some(String("https://example.com")))
  assert_eq(s.press(6), [
    @element.EmittedEvent::named_string("open", "https://example.com"),
    @element.EmittedEvent::press(),
  ])
  set(s, 6, "current", Some(Bool(true)))
  assert_eq(s.take_ops(), [SetStates(id=6, states=@element.STATE_SELECTED)])
  set(s, 6, "disabled", Some(Bool(true)))
  assert_eq(s.press(6), [])
}

///|
test "separator takes no presses and no focus; badge shows its label" {
  let s = kit()
  make(s, 7, "Separator")
  assert_eq(s.press(7), [])
  // Screen readers read it as a separator (AXSplitter).
  assert_eq(s.take_ops(), [SetRole(id=7, role=@core.AX_ROLE_SEPARATOR)])
  make(s, 8, "Badge")
  let label = @element.FIRST_PART_ID
  assert_eq(s.take_ops(), [
    Create(id=label, kind=Text),
    Insert(parent=8, child=label, before=-1),
  ])
  set(s, 8, "label", Some(Number(3.0)))
  assert_eq(s.take_ops(), [SetText(id=label, text="3")])
  assert_eq(s.slot(8, "children"), Some({ parent: 8, before: -1, }))
}

///|
test "avatar initials take the first letters of the name" {
  assert_eq(@element.avatar_initials("Jason Lee"), "JL")
  assert_eq(@element.avatar_initials("Foo Bar Dar"), "FB")
  assert_eq(@element.avatar_initials("huacnlee"), "HU")
  assert_eq(@element.avatar_initials("  ada   lovelace "), "AL")
  assert_eq(@element.avatar_initials(""), "")
  assert_eq(@element.avatar_initials("王小明"), "王")
}

///|
test "collapsible: trigger part toggles its own state, content follows" {
  let s = kit()
  make(s, 10, "Collapsible")
  let trigger = @element.FIRST_PART_ID
  let content = trigger + 1
  ignore(s.take_ops())
  assert_eq(s.slot(10, "trigger"), Some({ parent: trigger, before: -1, }))
  assert_eq(s.slot(10, "children"), Some({ parent: content, before: -1, }))
  // `expanded:` only: no `checked:` stand-in (screen readers would say
  // "checked" on a disclosure trigger).
  let open = @element.STATE_EXPANDED
  assert_eq(s.press(trigger), [@element.EmittedEvent::change(true)])
  assert_eq(s.take_ops(), [
    SetStates(id=10, states=open),
    SetStates(id=trigger, states=open),
    SetStates(id=content, states=open),
    // Without `reveal` the closed region is out of the layout.
    SetHidden(id=content, hidden=false),
  ])
  assert_eq(s.press(trigger), [@element.EmittedEvent::change(false)])
  ignore(s.take_ops())
  // Controlled: a press only asks.
  set(s, 10, "open", Some(Bool(true)))
  ignore(s.take_ops())
  assert_eq(s.press(trigger), [@element.EmittedEvent::change(false)])
  assert_eq(s.take_ops(), [])
  set(s, 10, "disabled", Some(Bool(true)))
  assert_eq(s.press(trigger), [])
}

///|
/// An item at `item` valued `value`, with a header, its trigger at
/// `item + 2` and its panel at `item + 3`.
fn accordion_item(
  s : @element.ComponentSurface,
  item : Int32,
  value : String,
) -> Unit raise {
  make(s, item, "AccordionItem")
  set(s, item, "value", Some(String(value)))
  make(s, item + 1, "AccordionHeader")
  make(s, item + 2, "AccordionTrigger")
  make(s, item + 3, "AccordionPanel")
}

///|
test "accordion single: opening one item closes the other, change routes to the root" {
  let s = kit()
  make(s, 20, "Accordion")
  accordion_item(s, 21, "a")
  let t1 = 23
  let p1 = 24
  accordion_item(s, 31, "b")
  let t2 = 33
  let ops = s.take_ops()
  assert_true(ops.contains(SetRole(id=22, role=@core.AX_ROLE_HEADER)))
  assert_true(ops.contains(SetRole(id=t1, role=@core.AX_ROLE_BUTTON)))
  assert_true(ops.contains(SetRole(id=p1, role=@core.AX_ROLE_REGION)))
  // The trigger's press: the item's change, then the accordion's.
  assert_eq(names(s.press(t1)), [])
  assert_eq(s.take_routed_events(), [
    (21, @element.EmittedEvent::change(true)),
    (20, @element.EmittedEvent::named_string("change", "a")),
  ])
  let open = @element.STATE_EXPANDED
  let ops = s.take_ops()
  for id in [21, 22, t1, p1] {
    assert_true(ops.contains(SetStates(id~, states=open)))
  }
  // Without `reveal` the closed panel is out of the layout.
  assert_true(ops.contains(SetHidden(id=p1, hidden=false)))
  ignore(s.press(t2))
  assert_eq(s.take_routed_events(), [
    (31, @element.EmittedEvent::change(true)),
    (20, @element.EmittedEvent::named_string("change", "b")),
  ])
  let ops = s.take_ops()
  assert_true(ops.contains(SetStates(id=21, states=0)))
  assert_true(ops.contains(SetStates(id=31, states=open)))
  // Pressing the open one closes it.
  ignore(s.press(t2))
  assert_eq(s.take_routed_events().map(r => r.1.string), [None, Some("")])
  // Not `collapsible`: the lone open item stays open.
  set(s, 20, "collapsible", Some(Bool(false)))
  ignore(s.press(t2))
  ignore(s.take_routed_events())
  ignore(s.press(t2))
  assert_eq(s.take_routed_events(), [])
}

///|
test "accordion multiple, controlled value, disabled, and an item alone" {
  let s = kit()
  make(s, 30, "Accordion")
  set(s, 30, "multiple", Some(Bool(true)))
  accordion_item(s, 41, "a")
  accordion_item(s, 51, "b")
  let t1 = 43
  let t2 = 53
  ignore(s.press(t1))
  ignore(s.press(t2))
  assert_eq(
    s.take_routed_events().filter(r => r.0 == 30).map(r => r.1.string),
    [Some("a"), Some("a,b")],
  )
  // Controlled: the app's value wins; a press only asks.
  set(s, 30, "value", Some(String("b")))
  ignore(s.take_ops())
  ignore(s.press(t1))
  assert_eq(
    s.take_routed_events().filter(r => r.0 == 30).map(r => r.1.string),
    [Some("b,a")],
  )
  assert_eq(s.take_ops(), [])
  set(s, 30, "disabled", Some(Bool(true)))
  assert_eq(s.press(t1), [])
  assert_eq(s.take_routed_events(), [])
  // Destroyed accordion: a new item is a collapsible of its own.
  assert_true(s.destroy(30))
  accordion_item(s, 61, "c")
  ignore(s.press(63))
  assert_eq(s.take_routed_events(), [(61, @element.EmittedEvent::change(true))])
}

///|
test "accordion panel: a reveal clips and springs its height, invisible once shut" {
  let s = kit()
  make(s, 20, "Accordion")
  accordion_item(s, 21, "a")
  set(s, 24, "reveal", Some(Bool(true)))
  let ops = s.take_ops()
  assert_true(ops.contains(SetClip(id=24, clip=true)))
  assert_true(ops.contains(SetInvisible(id=24, invisible=true)))
  ignore(s.press(23))
  let ops = s.take_ops()
  assert_true(ops.iter().any(op => op is AnimateLayout(id=24, ..)))
  assert_true(ops.contains(SetInvisible(id=24, invisible=false)))
}

///|
test "tabs: roving arrows, Home/End, past disabled tabs; tab press routes change" {
  let s = kit()
  make(s, 40, "Tabs")
  set(s, 40, "default_value", Some(String("one")))
  make(s, 41, "Tab")
  make(s, 42, "Tab")
  make(s, 43, "Tab")
  set(s, 41, "value", Some(String("one")))
  set(s, 42, "value", Some(String("two")))
  set(s, 43, "value", Some(String("three")))
  assert_eq(
    s.take_ops().contains(SetRole(id=40, role=@core.AX_ROLE_TABLIST)),
    true,
  )
  // default_value is read once, at view: unset there ⇒ nothing selected.
  // The keys are the tabs' (roving): the first enters at the first tab.
  assert_eq(s.key(41, "ArrowRight").0, true)
  assert_eq(change_of(s), Some("one"))
  // The key moves the focus to the tab it selects.
  let ops = s.take_ops()
  assert_true(ops.contains(Focus(id=41)))
  assert_true(ops.contains(SetStates(id=41, states=@element.STATE_SELECTED)))
  ignore(s.key(41, "ArrowRight"))
  assert_eq(change_of(s), Some("two"))
  set(s, 43, "disabled", Some(Bool(true)))
  // Around the end, past the disabled tab.
  ignore(s.key(42, "ArrowRight"))
  assert_eq(change_of(s), Some("one"))
  ignore(s.key(41, "End"))
  assert_eq(change_of(s), Some("two"))
  ignore(s.key(42, "Home"))
  assert_eq(change_of(s), Some("one"))
  ignore(s.key(41, "ArrowLeft"))
  assert_eq(change_of(s), Some("two"))
  assert_eq(s.key(42, "Escape").0, false)
  ignore(s.take_ops())
  // A tab press: its own press, and the list's change through the outbox.
  assert_eq(names(s.press(41)), ["press"])
  assert_eq(s.take_routed_events(), [
    (40, @element.EmittedEvent::named_string("change", "one")),
  ])
  let ops = s.take_ops()
  assert_eq(ops.length(), 2)
  assert_true(ops.contains(SetStates(id=41, states=@element.STATE_SELECTED)))
  assert_true(ops.contains(SetStates(id=42, states=0)))
  // Pressing the selected tab reports its press only.
  assert_eq(names(s.press(41)), ["press"])
  assert_eq(s.take_routed_events(), [])
  assert_eq(s.press(43), [])
}

///|
test "tabs controlled value: selection follows the app, keys only ask" {
  let s = kit()
  make(s, 50, "Tabs")
  make(s, 51, "Tab")
  make(s, 52, "Tab")
  set(s, 51, "value", Some(Number(1.0)))
  set(s, 52, "value", Some(Number(2.0)))
  set(s, 50, "value", Some(Number(2.0)))
  ignore(s.take_ops())
  // Tab enters at the selected tab; the arrows move from there.
  ignore(s.key(52, "ArrowRight"))
  assert_eq(change_of(s), Some("1"))
  // The focus moves; the selection waits for the app.
  assert_false(s.take_ops().iter().any(op => op is SetStates(..)))
  set(s, 50, "value", Some(String("1")))
  let ops = s.take_ops()
  assert_eq(ops.length(), 2)
  assert_true(ops.contains(SetStates(id=51, states=@element.STATE_SELECTED)))
  assert_true(ops.contains(SetStates(id=52, states=0)))
  set(s, 50, "disabled", Some(Bool(true)))
  ignore(s.key(51, "ArrowRight"))
  assert_eq(change_of(s), None)
}

///|
test "the list's stop is its first enabled tab; the list is no stop; a tab alone is" {
  let reg = @element.Registry::new()
  ignore(@element.Tabs::register(reg))
  ignore(@element.Tab::register(reg))
  let alone = match reg.create("Tab") {
    Ok(i) => i
    Err(e) => fail(e)
  }
  assert_eq(alone.element.focusable, true)
  let list = match reg.create("Tabs") {
    Ok(i) => i
    Err(e) => fail(e)
  }
  let tab_member = match reg.create("Tab") {
    Ok(i) => i
    Err(e) => fail(e)
  }
  let second = match reg.create("Tab") {
    Ok(i) => i
    Err(e) => fail(e)
  }
  ignore(tab_member.set_prop("value", Some(@element.String("a"))))
  ignore(second.set_prop("value", Some(@element.String("b"))))
  assert_eq(list.element.focusable, false)
  assert_eq(tab_member.element.focusable, true)
  assert_eq(second.element.focusable, false)
  list.destroy()
  let after = match reg.create("Tab") {
    Ok(i) => i
    Err(e) => fail(e)
  }
  assert_eq(after.element.focusable, true)
}

///|
test "meta matches mounted roots (role, focus stop) for every registered control" {
  let s = kit()
  // A Tab's meta describes it inside a Tabs (its only tab: the list's
  // stop), a MenuItem inside its Menu.
  let list = match s.registry.create("Tabs") {
    Ok(i) => i
    Err(e) => fail(e)
  }
  let menu = match s.registry.create("Menu") {
    Ok(i) => i
    Err(e) => fail(e)
  }
  for spec in s.registry.specs() {
    let m = @element.component_meta(spec.js_name)
    let inst = match s.registry.create(spec.js_name) {
      Ok(i) => i
      Err(e) => fail(e)
    }
    if inst.element.role != m.role {
      fail("\{spec.js_name}: role \{inst.element.role} != meta \{m.role}")
    }
    if inst.element.focusable != m.focusable {
      fail(
        "\{spec.js_name}: focusable \{inst.element.focusable} != meta \{m.focusable}",
      )
    }
    inst.destroy()
  }
  menu.destroy()
  list.destroy()
}

///|
test "specs json carries role, states, focusable and host events" {
  let s = kit()
  let json = @json.parse(s.specs_json()) catch { _ => fail("json") }
  guard json is Object(all) && all.get("Tabs") is Some(Object(tabs)) else {
    fail("no Tabs")
  }
  assert_eq(tabs.get("role"), Some(Json::string("tablist")))
  // The tabs are the stops of the focus, not the list.
  assert_eq(tabs.get("focusable"), Some(Json::boolean(false)))
  guard all.get("Tab") is Some(Object(tab)) else { fail("no Tab") }
  assert_eq(
    tab.get("hostEvents"),
    Some(
      Json::array(
        ["hover_in", "hover_out", "focus", "blur", "key_down"].map(Json::string),
      ),
    ),
  )
  guard all.get("Badge") is Some(Object(badge)) else { fail("no Badge") }
  assert_eq(badge.get("focusable"), Some(Json::boolean(false)))
  assert_eq(
    badge.get("hostEvents"),
    Some(Json::array(["hover_in", "hover_out"].map(Json::string))),
  )
  guard all.get("Button") is Some(Object(button)) else { fail("no Button") }
  assert_eq(
    button.get("events"),
    Some(Json::array(["press", "press_down", "press_up"].map(Json::string))),
  )
}

///|
test "split / join values" {
  assert_eq(@element.split_values("a, b,,c "), ["a", "b", "c"])
  assert_eq(@element.join_values(["a", "b"]), "a,b")
  assert_eq(@element.number_text(2.0), "2")
  assert_eq(@element.number_text(1.5), "1.5")
}
