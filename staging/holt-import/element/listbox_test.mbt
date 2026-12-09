///|
/// Listbox and command model tests.
fn lb_item(
  id : String,
  label : String,
  group? : String,
  disabled~ : Bool = false,
  keywords~ : Array[String] = [],
) -> @element.ListboxItem {
  { ..@element.ListboxItem::new(id, label), group, disabled, keywords, }
}

///|
/// Fruits in two sections and vegetables with none, one disabled.
fn lb_items() -> Array[@element.ListboxItem] {
  [
    lb_item("apple", "Apple", group="Fruits"),
    lb_item("banana", "Banana", group="Fruits", disabled=true),
    lb_item("blueberry", "Blueberry", group="Fruits"),
    lb_item("carrot", "Carrot", group="Vegetables"),
    lb_item("celery", "Celery", group="Vegetables"),
    lb_item("rice", "Rice"),
  ]
}

///|
fn lb_rows(
  items : Array[@element.ListboxItem],
  query : String,
) -> Array[@element.ListboxRow] {
  @element.ListboxShown::of(items, query).rows
}

///|
test "listbox: sections are adjacent items of a group" {
  let items = lb_items()
  assert_eq(lb_rows(items, ""), [
    Header(heading="Fruits", first=0),
    Item(0),
    Item(1),
    Item(2),
    Header(heading="Vegetables", first=3),
    Item(3),
    Item(4),
    Item(5),
  ])
  // The same group again after another is a section of its own.
  let split = [
    lb_item("a", "A", group="G"),
    lb_item("b", "B", group="H"),
    lb_item("c", "C", group="G"),
  ]
  assert_eq(lb_rows(split, ""), [
    Header(heading="G", first=0),
    Item(0),
    Header(heading="H", first=1),
    Item(1),
    Header(heading="G", first=2),
    Item(2),
  ])
}

///|
test "listbox: a query keeps matching items in order and drops empty sections" {
  let items = lb_items()
  // Case-insensitive, anywhere in the label.
  assert_eq(lb_rows(items, "ER"), [
    Header(heading="Fruits", first=0),
    Item(2),
    Header(heading="Vegetables", first=3),
    Item(4),
  ])
  assert_eq(lb_rows(items, "rice"), [Item(5)])
  assert_eq(lb_rows(items, "zucchini"), [])
}

///|
test "listbox: moves skip disabled items and wrap around" {
  let shown = @element.ListboxShown::of(lb_items(), "")
  assert_eq(shown.step(None, Next), Some(0))
  assert_eq(shown.step(None, Previous), Some(5))
  // Banana is disabled.
  assert_eq(shown.step(Some(0), Next), Some(2))
  assert_eq(shown.step(Some(2), Previous), Some(0))
  // Around the ends.
  assert_eq(shown.step(Some(5), Next), Some(0))
  assert_eq(shown.step(Some(0), Previous), Some(5))
  assert_eq(shown.step(Some(3), First), Some(0))
  assert_eq(shown.step(Some(0), Last), Some(5))
  // From a disabled item: on from its place.
  assert_eq(shown.step(Some(1), Next), Some(2))
  assert_eq(shown.step(Some(1), Previous), Some(0))
  // Nothing enabled: nowhere.
  let off = [lb_item("x", "X", disabled=true)]
  assert_eq(@element.ListboxShown::of(off, "").step(None, Next), None)
}

///|
test "listbox: pages move by enabled items and stop at the ends" {
  let shown = @element.ListboxShown::of(lb_items(), "")
  // Enabled: 0, 2, 3, 4, 5.
  assert_eq(shown.step(Some(0), PageDown(2)), Some(3))
  assert_eq(shown.step(Some(3), PageDown(10)), Some(5))
  assert_eq(shown.step(Some(5), PageUp(3)), Some(2))
  assert_eq(shown.step(Some(2), PageUp(10)), Some(0))
  assert_eq(shown.step(None, PageDown(3)), Some(0))
  assert_eq(shown.step(None, PageUp(3)), Some(5))
  // From the disabled banana: as from its place.
  assert_eq(shown.step(Some(1), PageDown(1)), Some(2))
  assert_eq(shown.step(Some(1), PageUp(1)), Some(0))
}

///|
test "listbox: typeahead finds the next label starting with what was typed" {
  let items = lb_items()
  let shown = @element.ListboxShown::of(items, "")
  let index = @element.ListboxIndex::new(items)
  let find = (from : Int32?, typed : String) => {
    shown.find_typed(index, from, typed)
  }
  // `c` from nothing: Carrot; again: Celery; again: around.
  assert_eq(find(None, "c"), Some(3))
  assert_eq(find(Some(3), "c"), Some(4))
  assert_eq(find(Some(4), "cc"), Some(3))
  // A longer prefix keeps the item while it matches.
  assert_eq(find(Some(3), "ce"), Some(4))
  assert_eq(find(Some(4), "cel"), Some(4))
  // Disabled items are skipped (Banana).
  assert_eq(find(Some(0), "b"), Some(2))
  assert_eq(find(None, "r"), Some(5))
  assert_eq(find(None, "z"), None)
}

///|
test "listbox: typeahead starts again after a pause" {
  let t = @element.ListboxTypeahead::new()
  assert_eq(t.push("C", 0.0), "c")
  assert_eq(t.push("e", 500.0), "ce")
  assert_eq(t.push("l", 2000.0), "l")
  t.clear()
  assert_eq(t.push("x", 2100.0), "x")
}

///|
test "listbox: the highlight follows its id, else goes to the first enabled item" {
  let items = lb_items()
  let shown = @element.ListboxShown::of(items, "")
  assert_eq(shown.follow(items, "celery"), Some(4))
  // Gone, or disabled: the first enabled item.
  assert_eq(shown.follow(items, "kiwi"), Some(0))
  assert_eq(shown.follow(items, "banana"), Some(0))
  // Items replaced: Celery moved.
  let moved = [lb_item("celery", "Celery"), lb_item("kiwi", "Kiwi")]
  assert_eq(
    @element.ListboxShown::of(moved, "").follow(moved, "celery"),
    Some(0),
  )
  // Filtered out: the first enabled match.
  let filtered = @element.ListboxShown::of(items, "b")
  assert_eq(filtered.follow(items, "apple"), Some(2))
}

///|
test "listbox: a longer query searches only the matches of the one it holds" {
  let items = Array::makei(300, i => lb_item("v\{i}", "Item \{i}"))
  let index = @element.ListboxIndex::new(items)
  let mut last = index.matching("1")
  for query in ["12", "item 12", "item 120"] {
    let narrowed = index.matching(query, among=Some(last))
    assert_eq(narrowed, index.matching(query))
    last = narrowed
  }
  assert_eq(last, [120])
}

///|
test "listbox: rows know their items" {
  let items = lb_items()
  let shown = @element.ListboxShown::of(items, "")
  assert_eq(shown.row_of(0), Some(1))
  assert_eq(shown.row_of(3), Some(5))
  assert_eq(@element.ListboxShown::of(items, "c").row_of(0), None)
  // A header keeps its key as the query hides its section's first item.
  let some = @element.ListboxShown::of(items, "blue").rows
  assert_eq(some.map(r => r.key()), ["h0", "i2"])
}

///|
test "listbox: a trigger's value is the selected labels in their order" {
  let items = lb_items()
  let text = (ids : Array[String]) => {
    @element.ListboxItem::selected_titles(items, ids)
  }
  assert_eq(text(["carrot"]), Some("Carrot"))
  assert_eq(text(["rice", "apple"]), Some("Rice, Apple"))
  // Ids no item has are left out; none at all is no value.
  assert_eq(text(["kiwi", "celery"]), Some("Celery"))
  assert_eq(text([]), None)
  assert_eq(text(["kiwi"]), None)
}

///|
/// Two ungrouped items, then "Suggestions" (Calendar, Search Emoji
/// disabled, Calculator) and "Settings" (Profile with keywords, Billing).
fn lb_commands() -> Array[@element.ListboxItem] {
  [
    lb_item("new", "New File"),
    lb_item("open", "Open File"),
    lb_item("calendar", "Calendar", group="Suggestions"),
    lb_item("emoji", "Search Emoji", group="Suggestions", disabled=true),
    lb_item("calculator", "Calculator", group="Suggestions"),
    lb_item("profile", "Profile", group="Settings", keywords=["account", "user"]),
    lb_item("billing", "Billing", group="Settings"),
  ]
}

///|
test "listbox: separators go between sections shown, never first, last or doubled" {
  let items = lb_commands()
  assert_eq(@element.ListboxShown::of(items, "", separators=true).rows, [
    Item(0),
    Item(1),
    Separator(first=2),
    Header(heading="Suggestions", first=2),
    Item(2),
    Item(3),
    Item(4),
    Separator(first=5),
    Header(heading="Settings", first=5),
    Item(5),
    Item(6),
  ])
  assert_false(
    @element.ListboxShown::of(items, "", separators=false).rows.contains(
      Separator(first=2),
    ),
  )
  // A section with no match goes with its separator.
  assert_eq(@element.ListboxShown::of(items, "CAL", separators=true).rows, [
    Header(heading="Suggestions", first=2),
    Item(2),
    Item(4),
  ])
  // A keyword matches; a query never spans a label and a keyword.
  assert_eq(@element.ListboxShown::of(items, "account", separators=true).rows, [
    Header(heading="Settings", first=5),
    Item(5),
  ])
  assert_eq(
    @element.ListboxShown::of(items, "profile account", separators=true).rows,
    [],
  )
  // Anywhere in a label: "Pro*file*" too, after a separator.
  assert_eq(@element.ListboxShown::of(items, "file", separators=true).rows, [
    Item(0),
    Item(1),
    Separator(first=5),
    Header(heading="Settings", first=5),
    Item(5),
  ])
}

///|
test "listbox: typeahead starts on the label; ids find their first item" {
  let items = lb_commands()
  let index = @element.ListboxIndex::new(items)
  let shown = @element.ListboxShown::of(items, "")
  assert_eq(shown.find_typed(index, None, "c"), Some(2))
  // The same letter again moves on, past the disabled item.
  assert_eq(shown.find_typed(index, Some(2), "c"), Some(4))
  // A keyword is no label.
  assert_eq(shown.find_typed(index, None, "acc"), None)
  items.push(lb_item("new", "Again"))
  let index = @element.ListboxIndex::new(items)
  assert_eq(index.find("new"), Some(0))
  assert_eq(index.find("billing"), Some(6))
  assert_eq(index.find("nope"), None)
}

///|
test "listbox items from json: a select's value / title, a command's id / label" {
  let select = @element.ListboxItem::list_of_json([
    { "value": "a", "title": "A", "group": "G", "disabled": true },
  ]).unwrap()
  assert_eq(select, [
    { ..@element.ListboxItem::new("a", "A"), group: Some("G"), disabled: true, },
  ])
  let command = @element.ListboxItem::list_of_json(
    [{ "id": "x", "label": "X", "keywords": ["k"], "checked": true }],
    id="id",
    label="label",
  ).unwrap()
  assert_eq(command[0].keywords, ["k"])
  assert_true(command[0].checked)
  assert_true(@element.ListboxItem::list_of_json([{ "value": "x" }]) is Err(_))
}
