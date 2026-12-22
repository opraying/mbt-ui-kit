///|
async test "reorderable_list: a drag moves the row on release, keys move it at once" {
  let moves : Array[(Int32, Int32)] = []
  let items = @Reactive.Signal::new(["a", "b", "c", "d"])
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Reorder",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.reorderable_list(
        fn() { items.get() },
        render=fn(s, _, _) {
          @Ui.ViewBuilder::make("ui:label").text_child("row \{s}")
        },
        on_reorder=fn(from, to) {
          moves.push((from, to))
          ignore(
            items.set(@UiKitComponents.reorder_array(items.peek(), from, to)),
          )
        },
        item_height=40.0,
        spacing=10.0,
        disabled_indices=[0],
        testid="r",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let handle = fn(i : Int32) { @UiTesting.Locator::test_id("r-handle-\{i}") }
  let fire = fn(at : @UiTesting.Locator, event : String, dy : Int32) {
    root.fire_payload(
      at,
      event,
      @Ui.DomEventPayload::make(value="0,0,0,0,0,\{dy},0,0,1"),
    )
  }
  fire(handle(1), "pan_start", 0)
  root.settle()
  // Far past the end: the row stops at the last slot.
  fire(handle(1), "pan_move", 900)
  root.settle()
  assert_eq(moves, [])
  fire(handle(1), "pan_end", 900)
  root.settle()
  assert_eq(moves, [(1, 3)])
  // The pinned first row is not passed.
  fire(handle(2), "pan_start", 0)
  root.settle()
  fire(handle(2), "pan_move", -900)
  fire(handle(2), "pan_end", -900)
  root.settle()
  assert_eq(moves, [(1, 3), (2, 1)])
  assert_eq(items.peek(), ["a", "d", "c", "b"])
  root.press_key(handle(1), "ArrowUp")
  root.press_key(handle(1), "ArrowDown")
  root.settle()
  assert_eq(items.peek(), ["a", "c", "d", "b"])
  root.dispose()
}
