///|
enum KeyProbe {
  KeyProbe
}

///|
pub impl @element.Component for KeyProbe with fn spec() -> @element.ComponentSpec {
  { name: "test::KeyProbe", js_name: "KeyProbe", props: [], events: [], }
}

///|
pub impl @element.Component for KeyProbe with fn view(
  _props : @element.Props,
  cx : @element.Scope,
) -> @element.Element {
  let field = @element.Element::input(cx)
    .on_key("escape", () => cx.emit("field_escape"), when_=Always)
    // `Auto`: a caret key does not fire while the field edits.
    .on_key("down", () => cx.emit("field_down"))
  @element.Element::new(cx)
  .focusable(() => true)
  .on_key("enter", () => cx.emit("enter"), repeat=false)
  .on_key("mod+a", () => cx.emit("select_all"))
  .on_key("right", () => cx.emit("forward"), directed=true)
  .on_key("left", () => cx.emit("back"), directed=true)
  .on_key("down", () => cx.emit("down"))
  .on_key_down(key => {
    cx.emit("raw", string=key)
    true
  })
  .child(field)
}

///|
fn key_probe() -> @element.ComponentSurface raise {
  let surface = @element.ComponentSurface::empty()
  match surface.registry.register(KeyProbe) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.create(7, "KeyProbe") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  surface
}

///|
fn key_names(r : (Bool, Array[@element.EmittedEvent])) -> (Bool, Array[String]) {
  (r.0, r.1.map(e => e.name))
}

///|
test "on_key matches the canonical key name and falls back to on_key_down" {
  let s = key_probe()
  assert_eq(key_names(s.key(7, "Enter")), (true, ["enter"]))
  assert_eq(key_names(s.key(7, "Cmd+A")), (true, ["select_all"]))
  assert_eq(key_names(s.key(7, "ArrowDown")), (true, ["down"]))
  let (taken, raw) = s.key(7, "x")
  assert_true(taken)
  assert_eq(raw.map(e => e.string), [Some("x")])
  // `mod` is Control off Apple platforms.
  s.set_apple_keys(false)
  assert_eq(key_names(s.key(7, "Ctrl+A")), (true, ["select_all"]))
  assert_eq(key_names(s.key(7, "Cmd+A")), (true, ["raw"]))
}

///|
test "a once-only binding takes auto-repeats without running" {
  let s = key_probe()
  assert_eq(key_names(s.key(7, "Enter", repeat=true)), (true, []))
  // Repeating bindings run on every repeat.
  assert_eq(key_names(s.key(7, "ArrowDown", repeat=true)), (true, ["down"]))
}

///|
test "When: caret keys from an input part skip Auto bindings" {
  let s = key_probe()
  let field = @element.FIRST_PART_ID
  assert_eq(key_names(s.key(field, "Escape")), (true, ["field_escape"]))
  // Neither the field's nor the root's `down` fires while it edits.
  assert_eq(key_names(s.key(field, "ArrowDown")), (true, ["raw"]))
}

///|
test "directed bindings swap Left and Right in a right-to-left layout" {
  let s = key_probe()
  let scope = s.nodes.get(7).unwrap().scope
  assert_false(scope.rtl())
  assert_eq(key_names(s.key(7, "ArrowRight")), (true, ["forward"]))
  s.set_layout_rtl(true)
  assert_true(scope.rtl())
  assert_eq(key_names(s.key(7, "ArrowRight")), (true, ["back"]))
  assert_eq(key_names(s.key(7, "ArrowLeft")), (true, ["forward"]))
  assert_eq(scope.directed("Shift+ArrowLeft"), "Shift+ArrowRight")
  assert_eq(scope.directed("ArrowUp"), "ArrowUp")
}

///|
test "bindings_only asks the bindings and never on_key_down" {
  let s = key_probe()
  assert_eq(key_names(s.key(7, "Enter", bindings_only=true)), (true, ["enter"]))
  // `on_key_down` would take any key; asked for bindings only it is skipped.
  assert_eq(key_names(s.key(7, "Tab", bindings_only=true)), (false, []))
  assert_eq(key_names(s.key(7, "Tab")), (true, ["raw"]))
}

///|
enum ActiveProbe {
  ActiveProbe
}

///|
/// Whether `ActiveProbe`'s newer Tab binding holds.
let active_probe_on : Ref[Bool] = { val: false, }

///|
pub impl @element.Component for ActiveProbe with fn spec() -> @element.ComponentSpec {
  { name: "test::ActiveProbe", js_name: "ActiveProbe", props: [], events: [], }
}

///|
pub impl @element.Component for ActiveProbe with fn view(
  _props : @element.Props,
  cx : @element.Scope,
) -> @element.Element {
  @element.Element::new(cx)
  .focusable(() => true)
  .on_key("tab", () => cx.emit("older"), active=() => false)
  .on_key("shift+tab", () => cx.emit("back"))
  .on_key("tab", () => cx.emit("newer"), active=() => active_probe_on.val)
}

///|
test "an inactive binding lets the key go on" {
  let s = @element.ComponentSurface::empty()
  match s.registry.register(ActiveProbe) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.create(7, "ActiveProbe") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  active_probe_on.val = false
  assert_eq(key_names(s.key(7, "Tab", bindings_only=true)), (false, []))
  assert_eq(
    key_names(s.key(7, "Shift+Tab", bindings_only=true)),
    (true, ["back"]),
  )
  active_probe_on.val = true
  assert_eq(key_names(s.key(7, "Tab", bindings_only=true)), (true, ["newer"]))
}
