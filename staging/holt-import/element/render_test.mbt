///|
/// The render requests `events` hold, as `(root, name, key)`.
fn render_reqs(
  events : Array[(Int32, @element.EmittedEvent)],
) -> Array[(Int32, String, String)] {
  events.filter_map(e => {
    let (root, ev) = e
    guard ev.name == "__render" || ev.name == "__unrender" else { None }
    guard ev.json is Some(Object(o)) && o.get("key") is Some(String(k)) else {
      None
    }
    Some((root, ev.name, k))
  })
}

///|
/// The value of the render request for `key` among `events`.
fn render_value(
  events : Array[(Int32, @element.EmittedEvent)],
  key : String,
) -> Json? {
  for e in events {
    guard e.1.name == "__render" && e.1.json is Some(Object(o)) else {
      continue
    }
    if o.get("key") == Some(Json::string(key)) {
      return o.get("value")
    }
  }
  None
}

///|
fn render_field(v : Json?, k : String) -> Json? {
  match v {
    Some(Object(o)) => o.get(k)
    _ => None
  }
}

///|
test "a render book asks for a render once per value, moves the holder, and unrenders" {
  let book = @element.RenderBook::new()
  let ops : Array[@element.TreeOp] = []
  let emit = (op : @element.TreeOp) => ops.push(op)
  book.place(root=5, prop="render_item", key="item:0", id=10, value=1)
  book.flush(emit)
  let first = book.take_events()
  assert_eq(render_reqs(first), [(5, "__render", "item:0")])
  assert_eq(render_value(first, "item:0"), Some(Json::number(1)))
  // The same value again: nothing to ask.
  book.place(root=5, prop="render_item", key="item:0", id=10, value=1)
  book.flush(emit)
  assert_eq(book.take_events().length(), 0)
  // The guest's holder goes into the placeholder.
  let name = @element.render_slot_name("render_item", "item:0")
  assert_true(@element.is_render_slot_name(name))
  assert_false(@element.is_render_slot_name("children"))
  assert_eq(book.insert_holder(5, name, 99), Some({ parent: 10, before: -1, }))
  // The row is made again in one batch: the holder moves, no request.
  book.unplace(10)
  book.place(root=5, prop="render_item", key="item:0", id=11, value=1)
  book.flush(emit)
  assert_eq(book.take_events().length(), 0)
  assert_eq(ops, [Insert(parent=11, child=99, before=-1)])
  // Another value: asked again, the holder stays.
  book.place(root=5, prop="render_item", key="item:0", id=11, value=2)
  book.flush(emit)
  assert_eq(render_value(book.take_events(), "item:0"), Some(Json::number(2)))
  assert_eq(ops.length(), 1)
  // The row goes.
  book.unplace(11)
  book.flush(emit)
  assert_eq(render_reqs(book.take_events()), [(5, "__unrender", "item:0")])
  assert_true(book.is_empty())
  assert_eq(book.insert_holder(5, name, 99), None)
}

///|
test "render_item is a renderer prop in the spec and the TypeScript" {
  let spec = @element.Command::component_spec()
  let p = spec.props.search_by(p => p.name == "render_item").unwrap()
  assert_eq(spec.props[p].ty, Render(ts="CommandEntry"))
  assert_eq(spec.props[p].ty.wire(), "render")
  let s = @element.ComponentSurface::with_controls().unwrap()
  let ts = s.ts_declarations()
  assert_true(
    ts.contains(
      "renderItem?: ((value: CommandEntry) => JSX.Element) | undefined;",
    ),
  )
  assert_true(ts.contains("export type CommandEntry = {"))
  assert_true(ts.contains("export type TreeEntry = {"))
  assert_true(ts.contains("export type CalendarDay = {"))
}

///|
test "a command's render_item replaces the rows' labels and follows their state" {
  let s = cmd_surface([("render_item", Bool(true))])
  ignore(s.take_ops())
  let events = s.take_routed_events()
  assert_eq(render_reqs(events), [
    (92, "__render", "item:0"),
    (92, "__render", "item:1"),
    (92, "__render", "item:2"),
    (92, "__render", "item:3"),
    (92, "__render", "item:4"),
  ])
  let first = render_value(events, "item:0")
  assert_eq(render_field(first, "id"), Some(Json::string("new")))
  assert_eq(render_field(first, "label"), Some(Json::string("New file")))
  assert_eq(render_field(first, "group"), Some(Json::string("File")))
  assert_eq(render_field(first, "highlighted"), Some(Json::boolean(true)))
  assert_eq(
    render_field(render_value(events, "item:3"), "checked"),
    Some(Json::boolean(true)),
  )
  // The items' rows show no label; the headers still do.
  assert_eq(cmd_rows(s).map(r => r.trim_start(chars="*").to_owned()), [
    "[File]", "", "", "", "--", "[Theme]", "", "",
  ])
  // A key moves the highlight: only the two rows' values are sent again.
  ignore(s.key(cmd_search(s).id, "ArrowDown"))
  ignore(s.take_ops())
  let moved = s.take_routed_events()
  let keys = render_reqs(moved).map(r => r.2)
  keys.sort()
  assert_eq(keys, ["item:0", "item:1"])
  assert_eq(
    render_field(render_value(moved, "item:1"), "highlighted"),
    Some(Json::boolean(true)),
  )
  // `render_group` renders the headers too.
  ignore(s.set_prop(92, "render_group", Some(Bool(true))))
  ignore(s.take_ops())
  let groups = s.take_routed_events()
  assert_eq(render_reqs(groups), [
    (92, "__render", "group:0"),
    (92, "__render", "group:1"),
  ])
  assert_eq(
    render_field(render_value(groups, "group:1"), "heading"),
    Some(Json::string("Theme")),
  )
  // Without the function the rows show their labels again.
  ignore(s.set_prop(92, "render_item", None))
  ignore(s.take_ops())
  let gone = render_reqs(s.take_routed_events())
  assert_eq(gone.length(), 5)
  assert_true(gone.iter().all(r => r.1 == "__unrender"))
  assert_eq(cmd_rows(s)[2], "*Open…")
}

///|
test "a tree's render_item renders each row shown with its depth and state" {
  let s = tree_surface([("render_item", Bool(true))])
  ignore(s.take_ops())
  let events = s.take_routed_events()
  // Keyed by row (a recycled row keeps its render): in order of building.
  assert_eq(render_reqs(events).map(r => r.2), [
    "item:0", "item:1", "item:2", "item:3",
  ])
  let src = render_value(events, "item:0")
  assert_eq(render_field(src, "id"), Some(Json::string("src")))
  assert_eq(render_field(src, "folder"), Some(Json::boolean(true)))
  assert_eq(render_field(src, "expanded"), Some(Json::boolean(false)))
  assert_eq(render_field(src, "depth"), Some(Json::number(0)))
  assert_eq(
    render_field(render_value(events, "item:2"), "disabled"),
    Some(Json::boolean(true)),
  )
}

///|
test "a calendar's render_item renders each day cell, and a turn of the month updates them" {
  let s = cal_surface("2026-02-10", [("render_item", Bool(true))])
  ignore(s.take_ops())
  let events = s.take_routed_events()
  // The days of February's four weeks (the hidden rows' are not drawn).
  let reqs = render_reqs(events).filter(r => r.2.has_prefix("day:"))
  assert_eq(reqs.length(), 28)
  assert_true(reqs.iter().all(r => r.0 == 90 && r.1 == "__render"))
  // February 2026 starts on a Sunday: the first cell is the 1st.
  let first = render_value(events, "day:0")
  assert_eq(render_field(first, "date"), Some(Json::string("2026-02-01")))
  assert_eq(render_field(first, "outside"), Some(Json::boolean(false)))
  let today = render_value(events, "day:9")
  assert_eq(render_field(today, "today"), Some(Json::boolean(true)))
}

///|
test "a pagination's render_item renders Previous, Next and each shown place" {
  let s = kit()
  make(s, 93, "Pagination")
  set(s, 93, "total_pages", Some(Number(10.0)))
  set(s, 93, "page", Some(Number(5.0)))
  ignore(s.take_ops())
  ignore(s.take_routed_events())
  set(s, 93, "render_item", Some(Bool(true)))
  ignore(s.take_ops())
  let events = s.take_routed_events()
  let keys = render_reqs(events).map(r => r.2)
  // Previous, Next, the five pages and the two ellipses shown; the places
  // a page change could need stay unrendered while hidden.
  let want = [
    "ellipsis-1", "ellipsis-5", "next", "page-0", "page-2", "page-3", "page-4", "page-6",
    "previous",
  ]
  assert_eq(keys.length(), want.length())
  assert_true(want.iter().all(k => keys.contains(k)))
  let prev = render_value(events, "previous")
  assert_eq(render_field(prev, "kind"), Some(Json::string("previous")))
  assert_eq(render_field(prev, "page"), Some(Json::number(4)))
  let current = render_value(events, "page-3")
  assert_eq(render_field(current, "page"), Some(Json::number(5)))
  assert_eq(render_field(current, "current"), Some(Json::boolean(true)))
  let gap = render_value(events, "ellipsis-1")
  assert_eq(render_field(gap, "kind"), Some(Json::string("ellipsis")))
  assert_eq(render_field(gap, "start"), Some(Json::number(2)))
  assert_eq(render_field(gap, "end"), Some(Json::number(4)))
  // Off again: every render goes.
  set(s, 93, "render_item", None)
  ignore(s.take_ops())
  let gone = render_reqs(s.take_routed_events())
  assert_eq(gone.length(), 9)
  assert_true(gone.iter().all(r => r.1 == "__unrender"))
  let ts = s.ts_declarations()
  assert_true(ts.contains("export type PaginationItemState = {"))
}

///|
test "a time field's render_segment renders each segment, again only when its value changes" {
  let s = kit()
  make(s, 94, "TimeField")
  set(s, 94, "default_value", Some(String("09:30")))
  set(s, 94, "render_segment", Some(Bool(true)))
  ignore(s.take_ops())
  let events = s.take_routed_events()
  assert_eq(render_reqs(events).map(r => r.2), [
    "segment-hour", "segment-minute",
  ])
  let hour = render_value(events, "segment-hour")
  assert_eq(render_field(hour, "segment"), Some(Json::string("hour")))
  assert_eq(render_field(hour, "label"), Some(Json::string("00")))
  // Up steps the hour: only the hour renders again.
  ignore(s.focus(94, true))
  ignore(s.key(94, "ArrowUp"))
  ignore(s.take_ops())
  let moved = s.take_routed_events()
  assert_eq(render_reqs(moved).map(r => r.2), ["segment-hour"])
  assert_eq(
    render_field(render_value(moved, "segment-hour"), "value"),
    Some(Json::number(1)),
  )
  let ts = s.ts_declarations()
  assert_true(ts.contains("export type TimeFieldSegmentEntry = {"))
  assert_true(
    ts.contains(
      "renderSegment?: ((value: TimeFieldSegmentEntry) => JSX.Element) | undefined;",
    ),
  )
}
