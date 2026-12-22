///|
async test "input: a cross while there is text, Escape clears a search, Return submits" {
  let text = @Reactive.Graph::default_graph().signal("")
  let log : Array[String] = []
  let root = @UiTesting.mount_test_root(
    silent_root("SearchInput", fn() {
      @UiKitComponents.input(
        value=@Ui.Bind::signal(text),
        kind="search",
        label="Filter",
        on_submit=fn(v) { log.push("submit " + v) },
        on_clear=fn() { log.push("clear") },
        testid="q",
      )
    }),
    (),
  )
  let field = @UiTesting.Locator::test_id("q")
  let cross = @UiTesting.Locator::test_id("q-clear")
  root.settle()
  assert_true(root.html().contains("aria-label=\"Filter\""))
  assert_false(root.exists(cross))
  root.fire_value(field, "input", "ada")
  root.settle()
  assert_eq(text.peek(), "ada")
  assert_true(root.exists(cross))
  root.press_key(field, "Enter")
  assert_eq(log, ["submit ada"])
  // The end of an input method's word is not a submit.
  root.fire_payload(
    field,
    "keydown",
    @Ui.DomEventPayload::make(key="Enter", is_composing=true),
  )
  assert_eq(log.length(), 1)
  root.fire(cross, "click")
  root.settle()
  assert_eq(text.peek(), "")
  assert_false(root.exists(cross))
  root.fire_value(field, "input", "b")
  root.settle()
  root.press_key(field, "Escape")
  root.settle()
  assert_eq(text.peek(), "")
  assert_eq(log, ["submit ada", "clear", "clear"])
  root.dispose()
}

///|
async test "input: what stands beside the text is in its box; a plain one has none" {
  let root = @UiTesting.mount_test_root(
    silent_root("InputBox", fn() {
      @Ui.ViewBuilder::make("ui:vstack").children([
        @UiKitComponents.input(
          initial="12",
          leading=txt("$"),
          trailing=txt("USD"),
          testid="price",
        ),
        @UiKitComponents.input(initial="x", testid="plain"),
      ])
    }),
    (),
  )
  root.settle()
  assert_true(root.exists(@UiTesting.Locator::test_id("price-box")))
  assert_true(root.html().contains("USD"))
  assert_false(root.exists(@UiTesting.Locator::test_id("price-clear")))
  assert_false(root.exists(@UiTesting.Locator::test_id("plain-box")))
  root.dispose()
}

///|
async test "input: whoever hears its keys gets the arrows, the field keeps the rest" {
  let log : Array[String] = []
  let root = @UiTesting.mount_test_root(
    silent_root("InputKeys", fn() {
      @Ui.ViewBuilder::make("ui:vstack").children([
        @UiKitComponents.input(on_key_down=fn(k) { log.push(k) }, testid="q"),
        @UiKitComponents.input(testid="plain"),
      ])
    }),
    (),
  )
  root.settle()
  let press = fn(id : String, key : String) {
    let ev = @Ui.DomEventPayload::make(key~)
    root.fire_payload(@UiTesting.Locator::test_id(id), "keydown", ev)
    ev.is_default_prevented()
  }
  assert_true(press("q", "ArrowDown"))
  assert_false(press("q", "ArrowLeft"))
  assert_false(press("plain", "ArrowDown"))
  assert_eq(log, ["ArrowDown", "ArrowLeft"])
  root.dispose()
}
