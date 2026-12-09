///|
fn cmd_items() -> Json {
  [
    {
      "id": "new",
      "label": "New file",
      "group": "File",
      "keywords": ["create"],
    },
    { "id": "open", "label": "Open…", "group": "File" },
    { "id": "close", "label": "Close", "group": "File", "disabled": true },
    { "id": "light", "label": "Light", "group": "Theme", "checked": true },
    { "id": "dark", "label": "Dark", "group": "Theme" },
  ]
}

///|
fn cmd_list() -> Array[@element.ListboxItem] {
  @element.ListboxItem::list_of_json(cmd_items(), id="id", label="label").unwrap()
}

///|
/// A surface with a Command at node 92 and `props` set after it is made.
fn cmd_surface(
  props : Array[(String, @element.PropValue)],
) -> @element.ComponentSurface raise {
  let s = @element.ComponentSurface::empty()
  match @element.Command::register(s.registry) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.create(92, "Command") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.set_prop(92, "items", Some(@element.Json(cmd_items()))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  for p in props {
    match s.set_prop(92, p.0, Some(p.1)) {
      Err(e) => fail(e)
      Ok(_) => ()
    }
  }
  s
}

///|
fn cmd_root(s : @element.ComponentSurface) -> @element.Element {
  s.nodes.get(92).unwrap().element
}

///|
fn cmd_search(s : @element.ComponentSurface) -> @element.Element raise {
  match cal_find(cmd_root(s), p => p.kind == Input) {
    Some(p) => p
    None => fail("no search field")
  }
}

///|
fn cmd_list_part(s : @element.ComponentSurface) -> @element.Element raise {
  match cal_find(cmd_root(s), p => p.kind == Scroll) {
    Some(p) => p
    None => fail("no list")
  }
}

///|
/// What the rows show: `[group]`, `--`, an item's label (`*` highlighted).
fn cmd_rows(s : @element.ComponentSurface) -> Array[String] raise {
  cmd_list_part(s)
  .parts()
  .filter(p => p.role != 0)
  .map(p => {
    if p.role == @core.AX_ROLE_SEPARATOR {
      "--"
    } else if p.role == @core.AX_ROLE_HEADER {
      "[\{p.text}]"
    } else if (p.states & @element.STATE_HIGHLIGHTED) != 0 {
      "*" + p.text
    } else {
      p.text
    }
  })
}

///|
fn cmd_highlight(id : String) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json("highlight_change", Json::string(id))
}

///|
test "command rows: sections, separators and what a query matches" {
  let items = cmd_list()
  assert_eq(items[0].keywords, ["create"])
  assert_true(items[2].disabled)
  let all = @element.ListboxShown::of(items, "", separators=true)
  assert_eq(all.rows, [
    Header(heading="File", first=0),
    Item(0),
    Item(1),
    Item(2),
    Separator(first=3),
    Header(heading="Theme", first=3),
    Item(3),
    Item(4),
  ])
  assert_eq(all.enabled, [0, 1, 3, 4])
  // A keyword matches; a section with no match goes, and its separator.
  let q = @element.ListboxShown::of(items, "CREATE", separators=true)
  assert_eq(q.rows, [Header(heading="File", first=0), Item(0)])
  let q = @element.ListboxShown::of(items, "o", separators=false)
  assert_eq(q.items, [1, 2])
  assert_true(
    @element.ListboxItem::list_of_json(
      [{ "label": "x" }],
      id="id",
      label="label",
    )
    is Err(_),
  )
}

///|
test "command steps pass disabled items and go around the ends" {
  let all = @element.ListboxShown::of(cmd_list(), "", separators=true)
  assert_eq(all.step(None, Next), Some(0))
  assert_eq(all.step(Some(1), Next), Some(3))
  assert_eq(all.step(Some(4), Next), Some(0))
  assert_eq(all.step(Some(0), Previous), Some(4))
  // From the disabled one, a step goes to its neighbours.
  assert_eq(all.step(Some(2), Next), Some(3))
  assert_eq(all.step(Some(2), Previous), Some(1))
  assert_eq(all.step(Some(0), PageDown(10)), Some(4))
  assert_eq(all.step(Some(4), PageUp(10)), Some(0))
  assert_eq(all.step(Some(3), First), Some(0))
}

///|
test "command: typing filters, the first match is highlighted, Return selects" {
  let s = cmd_surface([])
  assert_eq(cmd_rows(s), [
    "[File]", "*New file", "Open…", "Close", "--", "[Theme]", "Light", "Dark",
  ])
  let search = cmd_search(s)
  let (taken, events) = s.change_text(search.id, "da")
  assert_true(taken)
  assert_eq(events, [
    @element.EmittedEvent::named_string("query_change", "da"),
    cmd_highlight("dark"),
  ])
  assert_eq(cmd_rows(s), ["[Theme]", "*Dark"])
  assert_eq(search.text, "da")
  assert_eq(
    s.submit(search.id, "da"),
    (true, [@element.EmittedEvent::named_string("select", "dark")]),
  )
}

///|
test "command: keys move the highlight and reveal it; Escape clears, then cancels" {
  let s = cmd_surface([])
  let search = cmd_search(s)
  ignore(s.take_ops())
  assert_eq(s.key(search.id, "ArrowDown"), (true, [cmd_highlight("open")]))
  // Over the disabled Close.
  assert_eq(s.key(search.id, "ArrowDown"), (true, [cmd_highlight("light")]))
  let ops = s.take_ops()
  assert_true(ops.iter().any(op => op is Reveal(..)))
  assert_eq(cmd_rows(s)[6], "*Light")
  assert_eq(s.key(search.id, "PageDown"), (true, [cmd_highlight("dark")]))
  ignore(s.change_text(search.id, "o"))
  assert_eq(
    s.key(search.id, "Escape"),
    (
      true,
      [
        @element.EmittedEvent::named_string("query_change", ""),
        cmd_highlight("new"),
      ],
    ),
  )
  assert_eq(
    s.key(search.id, "Escape"),
    (true, [@element.EmittedEvent::named("cancel")]),
  )
}

///|
test "command: new items keep the highlighted one; presses select" {
  let s = cmd_surface([])
  let search = cmd_search(s)
  ignore(s.key(search.id, "ArrowDown"))
  ignore(
    s.set_prop(
      92,
      "items",
      Some(
        @element.Json([
          { "id": "a", "label": "Alpha" },
          { "id": "open", "label": "Open…" },
        ]),
      ),
    ),
  )
  assert_eq(cmd_rows(s), ["Alpha", "*Open…"])
  let alpha = cmd_list_part(s).parts().filter(p => p.role != 0)[0]
  assert_eq(s.press(alpha.id), [
    @element.EmittedEvent::named_string("select", "a"),
  ])
}

///|
test "command: without a search field the list takes the keys and typeahead" {
  let s = cmd_surface([("searchable", @element.Bool(false))])
  let list = cmd_list_part(s)
  assert_true(list.focusable)
  assert_eq(s.key(list.id, "d"), (true, [cmd_highlight("dark")]))
  assert_eq(s.key(list.id, "ArrowDown"), (true, [cmd_highlight("new")]))
  assert_eq(
    s.key(list.id, "Enter"),
    (true, [@element.EmittedEvent::named_string("select", "new")]),
  )
}

///|
test "command: the empty slot shows while nothing matches and no search runs" {
  let s = cmd_surface([])
  let empty = cmd_root(s).parts()[3]
  assert_true(empty.hidden)
  ignore(s.change_text(cmd_search(s).id, "zzz"))
  assert_false(empty.hidden)
  ignore(s.set_prop(92, "loading", Some(@element.Bool(true))))
  assert_true(empty.hidden)
}

///|
test "command methods: highlight and matched_count" {
  let s = cmd_surface([("filterable", @element.Bool(false))])
  let inst = s.nodes.get(92).unwrap()
  ignore(s.change_text(cmd_search(s).id, "zzz"))
  // Not filterable: every item still shows.
  assert_eq(
    inst.call_method("matched_count", []),
    Ok((Some(@element.Number(5.0)), [])),
  )
  match inst.call_method("highlight", [Some(@element.String("close"))]) {
    Ok((r, _)) => assert_eq(r, Some(@element.Bool(false)))
    Err(e) => fail(e)
  }
  match inst.call_method("highlight", [Some(@element.String("dark"))]) {
    Ok((r, events)) => {
      assert_eq(r, Some(@element.Bool(true)))
      assert_eq(events, [cmd_highlight("dark")])
    }
    Err(e) => fail(e)
  }
}

///|
test "command: a query is trimmed of any white space; Space chooses without a search field" {
  let s = cmd_surface([])
  ignore(s.change_text(cmd_search(s).id, "\tdark\u{a0}"))
  assert_eq(cmd_rows(s), ["[Theme]", "*Dark"])
  let s = cmd_surface([("searchable", @element.Bool(false))])
  let list = cmd_list_part(s)
  assert_eq(
    s.key(list.id, "Space"),
    (true, [@element.EmittedEvent::named_string("select", "new")]),
  )
  // A held Space chooses once.
  assert_eq(s.key(list.id, "Space", repeat=true), (true, []))
  // The hidden search field is out of the focus order.
  assert_false(cmd_search(s).focusable)
}

///|
test "command: the list is busy while loading; rows are no focus stops, separators hidden" {
  let s = cmd_surface([("loading", @element.Bool(true))])
  let list = cmd_list_part(s)
  assert_true(list.ax_busy())
  ignore(s.set_prop(92, "loading", Some(@element.Bool(false))))
  assert_false(list.ax_busy())
  let rows = list.parts().filter(p => p.role != 0)
  assert_true(rows.iter().all(r => !r.focusable))
  let sep = rows.filter(r => r.role == @core.AX_ROLE_SEPARATOR)
  assert_eq(sep.length(), 1)
  assert_true(sep[0].ax_hidden())
}

///|
test "command: a row the keys moved under a still pointer does not take the highlight" {
  let s = cmd_surface([])
  let search = cmd_search(s)
  let rows = cmd_list_part(s)
    .parts()
    .filter(p => p.role == @core.AX_ROLE_OPTION)
  // The pointer enters the second row: highlighted.
  ignore(s.hover(rows[1].id, true))
  assert_eq(cmd_rows(s)[2], "*Open…")
  ignore(s.pointer_move(rows[1].id, 10.0, 40.0))
  // A key moves the highlight on; the row under the pointer (entered again
  // as the list moves) keeps out of it.
  ignore(s.key(search.id, "ArrowDown"))
  assert_eq(cmd_rows(s)[6], "*Light")
  ignore(s.hover(rows[1].id, true))
  ignore(s.pointer_move(rows[1].id, 10.0, 40.0))
  assert_eq(cmd_rows(s)[6], "*Light")
  // The pointer moves: the row under it takes it.
  ignore(s.pointer_move(rows[1].id, 12.0, 40.0))
  assert_eq(cmd_rows(s)[2], "*Open…")
}

///|
test "command: render_item gets the shortcut as menus show it" {
  let s = cmd_surface([("render_item", @element.Bool(true))])
  ignore(s.take_ops())
  ignore(s.take_routed_events())
  ignore(
    s.set_prop(
      92,
      "items",
      Some(
        @element.Json([
          { "id": "palette", "label": "Palette", "shortcut": "mod+shift+p" },
        ]),
      ),
    ),
  )
  ignore(s.take_ops())
  let events = s.take_routed_events()
  let entry = render_value(events, "item:0")
  assert_eq(render_field(entry, "shortcut"), Some(Json::string("mod+shift+p")))
  assert_eq(
    render_field(entry, "shortcut_label"),
    Some(Json::string("⇧⌘P")),
  )
}
