///|
fn methods_surface() -> @element.ComponentSurface raise {
  match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
}

///|
fn methods_make(
  s : @element.ComponentSurface,
  id : Int32,
  name : String,
) -> Unit raise {
  match s.create(id, name) {
    Ok(_) => ()
    Err(e) => fail(e)
  }
}

///|
fn methods_set(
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
test "declared methods: focus on focusable roots, then the component's own" {
  assert_eq(@element.component_methods("Carousel").map(m => m.name), [
    "focus", "next", "previous", "scroll_to",
  ])
  assert_eq(@element.component_methods("Separator"), [])
  let s = methods_surface()
  let specs = @json.parse(s.specs_json()) catch { _ => fail("bad json") }
  guard specs is Object(all) && all.get("Command") is Some(Object(command)) else {
    fail("no Command spec")
  }
  assert_eq(
    command.get("methods"),
    Some(
      @json.parse(
        "[{\"name\":\"focus\",\"args\":[],\"returns\":\"void\"},{\"name\":\"highlight\",\"args\":[{\"name\":\"id\",\"type\":\"string\",\"optional\":false}],\"returns\":\"boolean\"},{\"name\":\"matched_count\",\"args\":[],\"returns\":\"number\"}]",
      ),
    ),
  )
}

///|
test "carousel methods step and jump, reporting change as routed events" {
  let s = methods_surface()
  methods_make(s, 80, "Carousel")
  for i in 0..<3 {
    ignore(s.insert_child(80, 2000 + i, 0))
  }
  assert_eq(s.call_method(80, "next", []), Ok(None))
  assert_eq(s.call_method(80, "scroll_to", [Some(Number(2.0))]), Ok(None))
  assert_eq(s.call_method(80, "previous", []), Ok(None))
  assert_eq(s.take_routed_events(), [
    (80, @element.EmittedEvent::change_number(1.0)),
    (80, @element.EmittedEvent::change_number(2.0)),
    (80, @element.EmittedEvent::change_number(1.0)),
  ])
  assert_true(s.call_method(80, "spin", []) is Err(_))
  assert_true(s.call_method(999, "next", []) is Err(_))
}

///|
test "focus asks the host to focus the root; unfocusable roots have none" {
  let s = methods_surface()
  methods_make(s, 81, "Tree")
  ignore(s.take_ops())
  assert_eq(s.call_method(81, "focus", []), Ok(None))
  assert_eq(s.take_ops(), [@element.TreeOp::Focus(id=81)])
  methods_make(s, 82, "Separator")
  assert_true(s.call_method(82, "focus", []) is Err(_))
}

///|
test "tree reveal_item, command highlight, combobox focus" {
  let s = methods_surface()
  methods_make(s, 83, "Tree")
  methods_set(
    s,
    83,
    "items",
    Some(
      Json([
        { "id": "a", "label": "A", "children": [{ "id": "b", "label": "B" }] },
      ]),
    ),
  )
  assert_eq(s.call_method(83, "reveal_item", [Some(String("b"))]), Ok(None))
  assert_eq(s.take_routed_events(), [
    (83, @element.EmittedEvent::named_json("expanded_change", ["a"])),
    (83, @element.EmittedEvent::named_string("expand", "a")),
  ])
  methods_make(s, 84, "Command")
  methods_set(
    s,
    84,
    "items",
    Some(Json([{ "id": "x", "label": "Ex" }, { "id": "y", "label": "Why" }])),
  )
  ignore(s.take_routed_events())
  assert_eq(
    s.call_method(84, "highlight", [Some(String("y"))]),
    Ok(Some(Bool(true))),
  )
  assert_eq(s.take_routed_events(), [
    (
      84,
      @element.EmittedEvent::named_json("highlight_change", Json::string("y")),
    ),
  ])
  methods_make(s, 85, "Combobox")
  // The input part takes the keyboard (no events).
  assert_eq(s.call_method(85, "focus", []), Ok(None))
  assert_eq(s.take_routed_events(), [])
  assert_true(s.call_method(85, "open", []) is Err(_))
}
