///|
test "Item: defaults, separator, JSON round trip" {
  let a = @UiKitSpec.Item::new("a")
  assert_eq(a.label, "a")
  let b = @UiKitSpec.Item::new(
    "save",
    label="Save",
    shortcut="Cmd+S",
    disabled=true,
    children=[@UiKitSpec.Item::new("x", label="X")],
  )
  let items = [a, @UiKitSpec.Item::separator(), b]
  assert_eq(@UiKitSpec.items_from_json(@UiKitSpec.items_to_json(items)), items)
  assert_true(@UiKitSpec.Item::separator().to_json() == { "separator": true })
}

///|
test "Item: legacy wire shapes still parse" {
  let parsed = @UiKitSpec.items_from_json([
    ["home", "Home"],
    "plain",
    "-",
    { "value": "v", "title": "Vee", "subtitle": "sub", "keys": "Cmd+K" },
    { "label": "only label" },
    { "bogus": 1 },
    42,
  ])
  assert_eq(parsed.length(), 5)
  assert_eq(parsed[0], @UiKitSpec.Item::new("home", label="Home"))
  assert_eq(parsed[1].label, "plain")
  assert_true(parsed[2].separator)
  assert_eq(
    parsed[3],
    @UiKitSpec.Item::new("v", label="Vee", detail="sub", shortcut="Cmd+K"),
  )
  assert_eq(parsed[4].id, "only label")
}

///|
test "@UiKitSpec.PropBag::items reads Json and JSON-encoded strings" {
  let bag = @UiKitSpec.PropBag::of([
    ("a", @UiKitSpec.items_value([@UiKitSpec.Item::new("x")])),
    ("b", Str("[{\"id\":\"y\"}]")),
    ("c", Str("not json")),
  ])
  assert_eq(bag.items("a"), [@UiKitSpec.Item::new("x")])
  assert_eq(bag.items("b"), [@UiKitSpec.Item::new("y")])
  assert_eq(bag.items("c"), [])
  assert_eq(bag.items("missing"), [])
}
