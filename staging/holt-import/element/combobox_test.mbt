///|
fn cb_items() -> Json {
  [
    { "value": "apple", "title": "Apple", "group": "Fruits" },
    {
      "value": "banana",
      "title": "Banana",
      "group": "Fruits",
      "disabled": true,
    },
    { "value": "blueberry", "title": "Blueberry", "group": "Fruits" },
    { "value": "carrot", "title": "Carrot", "group": "Vegetables" },
    { "value": "rice", "title": "Rice" },
  ]
}

///|
fn cb_list() -> Array[@element.ListboxItem] {
  @element.ListboxItem::list_of_json(cb_items()).unwrap()
}

///|
/// A surface with a Combobox at node 93 and `props` set after it is made.
fn cb_surface(
  props : Array[(String, @element.PropValue)],
) -> @element.ComponentSurface raise {
  let s = @element.ComponentSurface::empty()
  match @element.Combobox::register(s.registry) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.create(93, "Combobox") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.set_prop(93, "items", Some(@element.Json(cb_items()))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  for p in props {
    match s.set_prop(93, p.0, Some(p.1)) {
      Err(e) => fail(e)
      Ok(_) => ()
    }
  }
  s
}

///|
fn cb_root(s : @element.ComponentSurface) -> @element.Element {
  s.nodes.get(93).unwrap().element
}

///|
fn cb_input(s : @element.ComponentSurface) -> @element.Element raise {
  match cal_find(cb_root(s), p => p.kind == Input) {
    Some(p) => p
    None => fail("no input")
  }
}

///|
fn cb_list_part(s : @element.ComponentSurface) -> @element.Element raise {
  match cal_find(cb_root(s), p => p.kind == Scroll) {
    Some(p) => p
    None => fail("no list")
  }
}

///|
/// The root's parts: input, clear button, trigger button, backdrop, layer.
fn cb_part(s : @element.ComponentSurface, i : Int32) -> @element.Element {
  cb_root(s).parts()[i]
}

///|
/// What the rows show: `[group]`, an item's title (`*` highlighted, `+`
/// selected).
fn cb_rows(s : @element.ComponentSurface) -> Array[String] raise {
  cb_list_part(s)
  .parts()
  .filter(p => p.role != 0)
  .map(p => {
    if p.role == @core.AX_ROLE_HEADER {
      "[\{p.text}]"
    } else {
      let lit = if (p.states & @element.STATE_HIGHLIGHTED) != 0 {
        "*"
      } else {
        ""
      }
      let sel = if (p.states & @element.STATE_SELECTED) != 0 { "+" } else { "" }
      lit + sel + p.text
    }
  })
}

///|
fn cb_values(name : String, values : Array[String]) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json(
    name,
    Json::array(values.map(v => Json::string(v))),
  )
}

///|
fn cb_focused(ops : Array[@element.TreeOp], id : Int32) -> Bool {
  ops.iter().any(op => op is Focus(id=at) && at == id)
}

///|
fn cb_open(s : @element.ComponentSurface) -> Bool raise {
  match s.overlay_of(cb_part(s, 4).id) {
    Some(part) => (part.open)()
    None => fail("no overlay")
  }
}

///|
test "combobox rows: sections, disabled items and what a query matches" {
  let items = cb_list()
  assert_true(items[1].disabled)
  assert_eq(items[4].group, None)
  let all = @element.ListboxShown::of(items, "")
  assert_eq(all.rows, [
    Header(heading="Fruits", first=0),
    Item(0),
    Item(1),
    Item(2),
    Header(heading="Vegetables", first=3),
    Item(3),
    Item(4),
  ])
  assert_eq(all.enabled, [0, 2, 3, 4])
  // Ignoring case; a section with no match goes.
  let q = @element.ListboxShown::of(items, "RR")
  assert_eq(q.rows, [
    Header(heading="Fruits", first=0),
    Item(2),
    Header(heading="Vegetables", first=3),
    Item(3),
  ])
  assert_eq(all.step(Some(0), Next), Some(2))
  assert_eq(all.step(Some(4), Next), Some(0))
  assert_eq(
    @element.ListboxItem::selected_titles(items, ["rice", "x", "apple"]),
    Some("Rice, Apple"),
  )
  assert_eq(@element.ListboxItem::selected_titles(items, []), None)
}

///|
test "combobox: typing opens and filters the list, Return chooses and closes" {
  let s = cb_surface([("placeholder", @element.String("Fruit"))])
  let input = cb_input(s)
  assert_eq(input.role, @core.AX_ROLE_COMBOBOX)
  assert_eq(input.placeholder, "Fruit")
  assert_false(cb_open(s))
  let (taken, events) = s.change_text(input.id, "b")
  assert_true(taken)
  assert_eq(events, [
    @element.EmittedEvent::open_change(true, @element.InputChange),
    @element.EmittedEvent::named_string("query_change", "b"),
    @element.EmittedEvent::named("open"),
  ])
  assert_true(cb_open(s))
  assert_true((input.states & @element.STATE_EXPANDED) != 0)
  // The first enabled match is highlighted, over the disabled Banana.
  assert_eq(cb_rows(s), ["[Fruits]", "Banana", "*Blueberry"])
  ignore(s.take_ops())
  assert_eq(
    s.submit(input.id, "b"),
    (
      true,
      [
        cb_values("change", ["blueberry"]),
        @element.EmittedEvent::open_change(false, @element.Select),
        cb_values("confirm", ["blueberry"]),
        @element.EmittedEvent::named("close"),
      ],
    ),
  )
  assert_true(cb_focused(s.take_ops(), input.id))
  assert_false(cb_open(s))
  // One value: the input shows its title, screen readers hear it.
  assert_eq(input.text, "Blueberry")
  assert_eq(input.value, Some(@element.String("Blueberry")))
  // Typing after the chosen title replaces it.
  let (_, events) = s.change_text(input.id, "Blueberryca")
  assert_true(
    events.contains(@element.EmittedEvent::named_string("query_change", "ca")),
  )
  assert_eq(input.text, "ca")
  // The selected item is highlighted as the list reopens; it is not shown
  // for this query, so the first match is.
  assert_eq(cb_rows(s), ["[Vegetables]", "*Carrot"])
}

///|
test "combobox keys: Down and Up open it, move around the ends, Escape cancels" {
  let s = cb_surface([])
  let input = cb_input(s)
  assert_eq(
    s.key(input.id, "ArrowUp"),
    (
      true,
      [
        @element.EmittedEvent::open_change(true, @element.TriggerPress),
        @element.EmittedEvent::named("open"),
      ],
    ),
  )
  assert_eq(cb_rows(s)[6], "*Rice")
  ignore(s.take_ops())
  assert_eq(s.key(input.id, "ArrowDown"), (true, []))
  assert_eq(cb_rows(s)[1], "*Apple")
  assert_true(s.take_ops().iter().any(op => op is Reveal(..)))
  // Over the disabled Banana.
  ignore(s.key(input.id, "ArrowDown"))
  assert_eq(cb_rows(s)[3], "*Blueberry")
  ignore(s.key(input.id, "PageDown"))
  assert_eq(cb_rows(s)[6], "*Rice")
  ignore(s.key(input.id, "PageUp"))
  assert_eq(cb_rows(s)[1], "*Apple")
  ignore(s.take_ops())
  assert_eq(
    s.key(input.id, "Escape"),
    (
      true,
      [
        @element.EmittedEvent::named("cancel"),
        @element.EmittedEvent::open_change(false, @element.Cancel),
        @element.EmittedEvent::named_string("dismiss", "cancel"),
        cb_values("confirm", []),
        @element.EmittedEvent::named("close"),
      ],
    ),
  )
  assert_true(cb_focused(s.take_ops(), input.id))
  // Closed, Escape and Return are not the combobox's.
  assert_eq(s.key(input.id, "Escape"), (false, []))
  // Down opens on the first; a chosen value opens on it.
  ignore(s.key(input.id, "ArrowDown"))
  assert_eq(cb_rows(s)[1], "*Apple")
  ignore(s.key(input.id, "ArrowDown"))
  ignore(s.key(input.id, "ArrowDown"))
  ignore(s.key(input.id, "Enter"))
  assert_eq(input.text, "Carrot")
  ignore(s.key(input.id, "ArrowUp"))
  assert_eq(cb_rows(s)[5], "*+Carrot")
}

///|
test "combobox multiple: a choice toggles and stays open, closing confirms" {
  let s = cb_surface([("multiple", @element.Bool(true))])
  let input = cb_input(s)
  ignore(s.key(input.id, "ArrowUp"))
  assert_eq(s.key(input.id, "Enter"), (true, [cb_values("change", ["rice"])]))
  // Several values: the input shows the query.
  assert_eq(input.text, "")
  assert_eq(input.value, Some(@element.String("Rice")))
  ignore(s.key(input.id, "Escape"))
  ignore(s.key(input.id, "ArrowDown"))
  // The selected item is highlighted as it opens.
  assert_eq(cb_rows(s)[6], "*+Rice")
  let apple = cb_list_part(s).parts().filter(p => p.role != 0)[1]
  assert_eq(s.press(apple.id), [cb_values("change", ["rice", "apple"])])
  assert_true(cb_open(s))
  assert_eq(s.key(input.id, "Enter"), (true, [cb_values("change", ["apple"])]))
  // A disabled item does nothing.
  assert_eq(s.press(cb_list_part(s).parts().filter(p => p.role != 0)[2].id), [])
  let part = s.overlay_of(cb_part(s, 4).id).unwrap()
  ignore(s.take_ops())
  let (_, events) = s.overlay_dismiss(part, PressOutside)
  assert_eq(events, [
    @element.EmittedEvent::named("cancel"),
    @element.EmittedEvent::open_change(false, @element.PressOutside),
    @element.EmittedEvent::named_string("dismiss", "pressOutside"),
    cb_values("confirm", ["apple"]),
    @element.EmittedEvent::named("close"),
  ])
  // A press outside leaves the focus where it went.
  assert_false(cb_focused(s.take_ops(), input.id))
  assert_eq(input.value, Some(@element.String("Apple")))
}

///|
test "combobox: the clear button and the trigger button" {
  let s = cb_surface([("cleanable", @element.Bool(true))])
  let input = cb_input(s)
  let clear = cb_part(s, 1)
  let trigger = cb_part(s, 2)
  assert_false(clear.focusable)
  assert_false(trigger.focusable)
  assert_true(clear.hidden)
  ignore(s.key(input.id, "ArrowDown"))
  ignore(s.key(input.id, "Enter"))
  assert_false(clear.hidden)
  ignore(s.take_ops())
  assert_eq(s.press(clear.id), [cb_values("change", [])])
  assert_true(cb_focused(s.take_ops(), input.id))
  assert_true(clear.hidden)
  assert_eq(input.text, "")
  assert_eq(s.press(trigger.id), [
    @element.EmittedEvent::open_change(true, @element.TriggerPress),
    @element.EmittedEvent::named("open"),
  ])
  // A press opens without a highlight.
  assert_eq(cb_rows(s)[1], "Apple")
  assert_eq(s.press(trigger.id), [
    @element.EmittedEvent::open_change(false, @element.TriggerPress),
    cb_values("confirm", []),
    @element.EmittedEvent::named("close"),
  ])
}

///|
test "combobox: the app's value and query" {
  let s = cb_surface([
    ("value", @element.Json(["apple"])),
    ("query", @element.String("")),
  ])
  let input = cb_input(s)
  assert_eq(input.text, "Apple")
  // The query is the app's: the rows follow it, not the input.
  let (_, events) = s.change_text(input.id, "car")
  assert_true(
    events.contains(@element.EmittedEvent::named_string("query_change", "car")),
  )
  assert_eq(cb_rows(s)[1], "*+Apple")
  ignore(s.set_prop(93, "query", Some(@element.String("car"))))
  assert_eq(cb_rows(s), ["[Vegetables]", "*Carrot"])
  // The value is the app's: a choice reports it, the rows keep the app's.
  assert_eq(
    s.submit(input.id, "car"),
    (
      true,
      [
        cb_values("change", ["carrot"]),
        @element.EmittedEvent::open_change(false, @element.Select),
        cb_values("confirm", ["carrot"]),
        @element.EmittedEvent::named("close"),
      ],
    ),
  )
  assert_eq(input.value, Some(@element.String("Apple")))
  ignore(s.set_prop(93, "value", Some(@element.Json(["carrot"]))))
  assert_eq(input.value, Some(@element.String("Carrot")))
}

///|
test "combobox: disabled does not open; empty shows while nothing matches" {
  let s = cb_surface([("disabled", @element.Bool(true))])
  let input = cb_input(s)
  assert_true(input.disabled)
  assert_false(input.focusable)
  assert_eq(s.key(input.id, "ArrowDown"), (false, []))
  assert_eq(s.press(cb_part(s, 2).id), [])
  assert_false(cb_open(s))
  ignore(s.set_prop(93, "disabled", Some(@element.Bool(false))))
  let empty = cb_part(s, 4).parts()[0].parts()[1]
  assert_true(empty.hidden)
  ignore(s.change_text(input.id, "zzz"))
  assert_eq(cb_list_part(s).parts().filter(p => p.role != 0).length(), 0)
  assert_false(empty.hidden)
  // The hover highlights a row.
  ignore(s.change_text(input.id, "r"))
  let rows = cb_list_part(s).parts().filter(p => p.role != 0)
  ignore(s.hover(rows[3].id, true))
  assert_eq(cb_rows(s), [
    "[Fruits]", "Blueberry", "[Vegetables]", "*Carrot", "Rice",
  ])
}

///|
test "combobox keys from its input: open once per press, moves repeat, Escape once" {
  let s = cb_surface([])
  let input = cb_input(s)
  // A held Down opens the list once; its repeats then move.
  assert_true(s.key(input.id, "ArrowDown").0)
  assert_true(cb_open(s))
  assert_eq(cb_rows(s), [
    "[Fruits]", "*Apple", "Banana", "Blueberry", "[Vegetables]", "Carrot", "Rice",
  ])
  assert_true(s.key(input.id, "ArrowDown", repeat=true).0)
  assert_eq(cb_rows(s)[3], "*Blueberry")
  // A held Escape: its repeat closes nothing; the press does.
  assert_eq(s.key(input.id, "Escape", repeat=true), (true, []))
  assert_true(cb_open(s))
  assert_true(s.key(input.id, "Escape").0)
  assert_false(cb_open(s))
  // Closed, Escape is not the combobox's: it goes on.
  assert_eq(s.key(input.id, "Escape").0, false)
}
