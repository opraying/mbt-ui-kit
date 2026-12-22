///|
async test "lazy_list: mounts what is visible, keys move the selection and stop at the ends" {
  let picked : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "LazyList",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.lazy_list(
        fn() { Array::makei(1000, fn(i) { i }) },
        key=fn(i) { "\{i}" },
        render=fn(i, _) {
          @Ui.ViewBuilder::make("ui:label").text_child("row \{i}")
        },
        row_height=20.0,
        height=200.0,
        on_select=fn(k) { picked.push(k) },
        testid="l",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let list = @UiTesting.Locator::test_id("l")
  let rows = fn() { root.html().split("role=\"option\"").count() - 1 }
  assert_true(rows() < 30)
  for key in ["ArrowDown", "ArrowDown", "End", "ArrowDown", "ArrowUp", "Home"] {
    root.press_key(list, key)
    root.settle()
    assert_true(root.html().contains("l-row-\{picked.last().unwrap()}\""))
    assert_true(rows() < 30)
  }
  assert_eq(picked, ["0", "1", "999", "998", "0"])
  root.dispose()
}

///|
async test "lazy_list: a selection made from outside is mounted" {
  let sel = @Reactive.Signal::new("3")
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "LazyListOutside",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.lazy_list(
        fn() { Array::makei(1000, fn(i) { i }) },
        key=fn(i) { "\{i}" },
        render=fn(i, _) {
          @Ui.ViewBuilder::make("ui:label").text_child("row \{i}")
        },
        row_height=20.0,
        height=200.0,
        selected=@Ui.Bind::signal(sel),
        testid="l",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  assert_false(root.html().contains("l-row-700\""))
  ignore(sel.set("700"))
  root.settle()
  assert_true(root.html().contains("l-row-700\""))
  root.dispose()
}
