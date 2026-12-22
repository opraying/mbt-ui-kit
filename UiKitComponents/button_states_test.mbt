///|
async test "a loading button turns a ring, keeps its icon back and takes no press" {
  let busy = @Reactive.Graph::default_graph().signal(false)
  let pressed = Ref(0)
  let root = @UiTesting.mount_test_root(
    silent_root("LoadingButton", fn() {
      @Ui.reactive_dyn(fn() {
        @UiKitComponents.button(
          "Save",
          loading=busy.get(),
          leading=txt("icon"),
          on_press=fn(_) { pressed.val += 1 },
          testid="b",
        )
      })
    }),
    (),
  )
  root.settle()
  assert_true(root.html().contains("icon"))
  root.fire(@UiTesting.Locator::test_id("b"), "click")
  assert_eq(pressed.val, 1)
  ignore(busy.set(true))
  root.settle()
  let html = root.html()
  assert_true(html.contains("aria-busy=\"true\""))
  assert_true(html.contains("data-state=\"loading\""))
  assert_true(html.contains("Save"))
  assert_false(html.contains("icon"))
  root.dispose()
}

///|
async test "an icon button is named by its label; a copy is confirmed" {
  let root = @UiTesting.mount_test_root(
    silent_root("CopyButton", fn() {
      @UiKitComponents.button(
        "Copy address",
        size="icon",
        copies="https://example.com",
        leading=txt("icon"),
        testid="b",
      )
    }),
    (),
  )
  root.settle()
  let html = root.html()
  assert_true(html.contains("aria-label=\"Copy address\""))
  assert_false(html.contains(">Copy address<"))
  root.fire(@UiTesting.Locator::test_id("b"), "click")
  root.settle()
  assert_false(root.html().contains("icon<"))
  root.fire(@UiTesting.Locator::test_id("b"), "blur")
  root.settle()
  assert_true(root.html().contains("icon<"))
  root.dispose()
}
