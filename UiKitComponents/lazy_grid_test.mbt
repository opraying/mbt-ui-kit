///|
async test "lazy_grid: another column count lays the tiles out again" {
  let cols = @Reactive.Signal::new(3)
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "LazyGrid",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.reactive_dyn(key="wrap", fn() {
        @UiKitComponents.lazy_grid(
          fn() { Array::makei(24, fn(i) { i }) },
          render=fn(i, _) {
            @Ui.ViewBuilder::make("ui:label").text_child("tile \{i}")
          },
          config=@UiKitComponents.LazyGridConfig::new(
            columns=cols.get(),
            cell_height=40.0,
          ),
          testid="g",
        )
      })
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  assert_true(root.html().contains("g-row-3\""))
  ignore(cols.set(4))
  root.settle()
  assert_false(root.html().contains("g-row-3\""))
  assert_true(root.html().contains("g-row-4\""))
  root.dispose()
}
