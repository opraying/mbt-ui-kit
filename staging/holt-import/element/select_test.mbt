///|
fn sel_items() -> Json {
  [
    { "value": "a", "title": "Apple", "group": "Fruits" },
    { "value": "b", "title": "Banana", "group": "Fruits" },
    { "value": "x", "title": "Blackberry", "group": "Fruits", "disabled": true },
    { "value": "c", "title": "Cherry" },
  ]
}

///|
/// A kit surface with a Select at node 10 over `sel_items`.
fn sel_surface() -> @element.ComponentSurface raise {
  let s = kit()
  make(s, 10, "Select")
  set(s, 10, "items", Some(Json(sel_items())))
  s
}

///|
fn sel_part(s : @element.ComponentSurface) -> @element.OverlayPart raise {
  overlay_at(s, 10)
}

///|
fn sel_list(s : @element.ComponentSurface) -> @element.Element raise {
  match cal_find(sel_part(s).popup, p => p.kind == Scroll) {
    Some(p) => p
    None => fail("no list in the select popup")
  }
}

///|
fn sel_search(s : @element.ComponentSurface) -> @element.Element raise {
  match cal_find(sel_part(s).popup, p => p.kind == Input) {
    Some(p) => p
    None => fail("no search field in the select popup")
  }
}

///|
/// What the rows show: `[group]`, an item's title (`*` highlighted, `+`
/// selected, `-` disabled).
fn sel_rows(s : @element.ComponentSurface) -> Array[String] raise {
  sel_list(s)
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
      let off = if p.disabled { "-" } else { "" }
      lit + sel + off + p.text
    }
  })
}

///|
fn sel_change(value : String?) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json(
    "change",
    match value {
      Some(v) => Json::string(v)
      None => Json::null()
    },
  )
}

///|
test "select: combobox opens on ArrowDown, keys move the highlight, a press chooses" {
  let s = sel_surface()
  let first = s.take_ops()
  assert_true(first.contains(SetRole(id=10, role=@core.AX_ROLE_COMBOBOX)))
  let part = sel_part(s)
  assert_eq(part.kind, Popup)
  assert_true(part.match_width)
  assert_true(part.backdrop is Some(_))
  assert_eq((part.open)(), false)
  assert_eq(sel_list(s).role, @core.AX_ROLE_LISTBOX)
  // ArrowDown opens on the first enabled item; the trigger keeps the focus.
  assert_eq(s.key_down(10, "ArrowDown"), [
    open_change(true, @element.TriggerPress),
  ])
  assert_eq((part.open)(), true)
  assert_true(has_state(s.take_ops(), 10, @element.STATE_EXPANDED, true))
  assert_eq(sel_rows(s), [
    "[Fruits]", "*Apple", "Banana", "-Blackberry", "Cherry",
  ])
  ignore(s.key_down(10, "ArrowDown"))
  assert_eq(sel_rows(s)[2], "*Banana")
  // Over the disabled Blackberry.
  ignore(s.key_down(10, "ArrowDown"))
  assert_eq(sel_rows(s)[4], "*Cherry")
  ignore(s.key_down(10, "Home"))
  assert_eq(sel_rows(s)[1], "*Apple")
  // Around the end: Up from the first goes to the last.
  ignore(s.key_down(10, "ArrowUp"))
  assert_eq(sel_rows(s)[4], "*Cherry")
  // Return / Space arrive as a press on the trigger: choose the highlight.
  assert_eq(s.press(10), [
    sel_change(Some("c")),
    open_change(false, @element.Select),
  ])
  assert_true(has_state(s.take_ops(), 10, @element.STATE_EXPANDED, false))
  assert_eq(sel_rows(s)[4], "*+Cherry")
  match s.nodes.get(10) {
    Some(inst) => assert_eq(inst.element.value, Some(String("Cherry")))
    None => fail("no select")
  }
  // Reopening starts on the chosen item; choosing it again only closes.
  ignore(s.key_down(10, "ArrowUp"))
  assert_eq(sel_rows(s)[4], "*+Cherry")
  assert_eq(s.press(10), [open_change(false, @element.Select)])
}

///|
test "select: Escape and outside dismiss cancel with their reason; typeahead; disabled" {
  let s = sel_surface()
  let part = sel_part(s)
  assert_eq(s.press(10), [open_change(true, @element.TriggerPress)])
  // A press opens on nothing until a key or the pointer moves.
  assert_eq(sel_rows(s)[1], "Apple")
  assert_eq(s.key_down(10, "Escape"), [
    @element.EmittedEvent::named("cancel"),
    open_change(false, @element.Cancel),
    dismiss("cancel"),
  ])
  ignore(s.press(10))
  let (root, own) = s.overlay_dismiss(part, PressOutside)
  assert_eq(root, 10)
  assert_eq(own, [
    @element.EmittedEvent::named("cancel"),
    open_change(false, @element.PressOutside),
    dismiss("pressOutside"),
  ])
  assert_eq((part.open)(), false)
  // Closed: a letter chooses the next item whose title starts with it.
  assert_eq(s.key_down(10, "b"), [sel_change(Some("b"))])
  // The pointer highlights an enabled row; a press on one chooses it.
  ignore(s.press(10))
  let rows = sel_list(s).parts().filter(p => p.role != 0)
  ignore(s.hover(rows[3].id, true))
  assert_eq(sel_rows(s)[2], "*+Banana")
  ignore(s.hover(rows[1].id, true))
  assert_eq(sel_rows(s)[1], "*Apple")
  assert_eq(s.press(rows[3].id), [])
  assert_eq(s.press(rows[1].id), [
    sel_change(Some("a")),
    open_change(false, @element.Select),
  ])
  set(s, 10, "disabled", Some(Bool(true)))
  assert_eq(s.press(10), [])
  assert_eq(s.key_down(10, "ArrowDown"), [])
}

///|
test "select: the app's value and open win; requests only report" {
  let s = sel_surface()
  set(s, 10, "value", Some(Json(Json::string("b"))))
  set(s, 10, "open", Some(Bool(false)))
  let part = sel_part(s)
  assert_eq(s.press(10), [open_change(true, @element.TriggerPress)])
  assert_eq((part.open)(), false)
  set(s, 10, "open", Some(Bool(true)))
  assert_eq((part.open)(), true)
  assert_eq(sel_rows(s)[2], "*+Banana")
  ignore(s.key_down(10, "ArrowDown"))
  assert_eq(s.press(10), [
    sel_change(Some("c")),
    open_change(false, @element.Select),
  ])
  // Still the app's.
  assert_eq(sel_rows(s)[2], "+Banana")
  set(s, 10, "value", Some(Json(Json::null())))
  assert_eq(sel_rows(s)[2], "Banana")
}

///|
test "select: default value, the clear button" {
  let s = sel_surface()
  set(s, 10, "default_value", Some(String("a")))
  set(s, 10, "cleanable", Some(Bool(true)))
  let clear = match
    cal_find(s.nodes.get(10).unwrap().element, p => {
      p.role == @core.AX_ROLE_BUTTON
    }) {
    Some(p) => p
    None => fail("no clear button")
  }
  assert_false(clear.hidden)
  assert_false(clear.focusable)
  assert_eq(sel_rows(s)[1], "+Apple")
  assert_eq(s.press(clear.id), [sel_change(None)])
  assert_true(clear.hidden)
  assert_eq(sel_rows(s)[1], "Apple")
}

///|
test "select: searchable filters the rows; the search field takes the keys" {
  let s = sel_surface()
  set(s, 10, "searchable", Some(Bool(true)))
  set(s, 10, "search_placeholder", Some(String("Find")))
  let search = sel_search(s)
  assert_eq(search.placeholder, "Find")
  assert_false(search.hidden)
  ignore(s.take_ops())
  ignore(s.key_down(10, "ArrowDown"))
  // The search field takes the keyboard as the list opens.
  assert_true(
    s.take_ops().iter().any(op => op is Focus(id=at) && at == search.id),
  )
  let (taken, _) = s.change_text(search.id, "an")
  assert_true(taken)
  assert_eq(sel_rows(s), ["[Fruits]", "*Banana"])
  assert_eq(
    s.key(search.id, "Escape"),
    (
      true,
      [
        @element.EmittedEvent::named("cancel"),
        open_change(false, @element.Cancel),
        dismiss("cancel"),
      ],
    ),
  )
  // Each opening starts from an empty query; Return in the field chooses.
  ignore(s.key_down(10, "ArrowDown"))
  assert_eq(search.text, "")
  ignore(s.change_text(search.id, "ch"))
  assert_eq(
    s.submit(search.id, "ch"),
    (true, [sel_change(Some("c")), open_change(false, @element.Select)]),
  )
}

///|
test "select: rows scroll in the popup; keyboard moves reveal the highlight" {
  let s = sel_surface()
  let part = sel_part(s)
  ignore(s.take_ops())
  // Down on the closed trigger opens it once per press: a held key's
  // repeats are taken without reopening or moving.
  let (taken, events) = s.key(10, "ArrowDown")
  assert_true(taken)
  assert_eq(events, [open_change(true, @element.TriggerPress)])
  let rows = sel_list(s).parts().filter(p => p.role != 0)
  assert_true(reveals(s.take_ops(), rows[1].id))
  ignore(s.key(10, "ArrowDown"))
  assert_true(reveals(s.take_ops(), rows[2].id))
  // Moves repeat while held.
  ignore(s.key(10, "ArrowDown", repeat=true))
  let ops = s.take_ops()
  assert_true(has_state(ops, rows[4].id, @element.STATE_HIGHLIGHTED, true))
  assert_true(reveals(ops, rows[4].id))
  // A held Escape closes once; a key the list does not use is declined.
  assert_eq(s.key(10, "Tab").0, false)
  assert_true(s.key(10, "Escape").0)
  assert_eq((part.open)(), false)
  assert_eq(s.key(10, "Escape").0, false)
}
