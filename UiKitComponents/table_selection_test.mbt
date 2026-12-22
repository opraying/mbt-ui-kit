///|
async test "data_table: several rows, and sorting keeps them" {
  let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal([])
  let one = @Ui.owned_signal("")
  let changes : Array[Array[String]] = []
  let columns = @behaviors.TableColumns::new([
    @behaviors.ColumnSpec::new("name", "Name", sortable=true),
  ])
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Table",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.data_table(
        table_columns=columns,
        rows_fn=fn() {
          [("1", "c"), ("2", "a"), ("3", "b"), ("4", "d")].map(fn(r) {
            @behaviors.DataTableRow::new(r.0, [r.1])
          })
        },
        multiple=true,
        selected_ids=@Ui.Bind::signal(ids),
        selected_id=@Ui.Bind::signal(one),
        on_selection_change=fn(next) { changes.push(next) },
        row_menu=fn(_) { [@UiKitComponents.Item::new("open", label="Open")] },
        testid="t",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let click = async fn(id : String, meta : Bool, shift : Bool) {
    root.fire_payload(
      @UiTesting.Locator::test_id("t-row-" + id),
      "click",
      @Ui.DomEventPayload::make(meta_key=meta, shift_key=shift),
    )
    root.settle()
  }
  let key = async fn(key : String, meta : Bool, shift : Bool) {
    root.fire_payload(
      @UiTesting.Locator::test_id("t"),
      "keydown",
      @Ui.DomEventPayload::make(key~, meta_key=meta, shift_key=shift),
    )
    root.settle()
  }
  assert_true(root.html().contains("aria-multiselectable=\"true\""))
  click("1", false, false)
  click("3", true, false)
  assert_eq(ids.peek(), ["1", "3"])
  assert_eq(one.peek(), "3")
  assert_eq(changes, [["1"], ["1", "3"]])
  // Shown as a, b, c, d now: 2, 3, 1, 4. The same rows are chosen.
  root.fire(@UiTesting.Locator::test_id("t-col-name"), "click")
  root.settle()
  assert_eq(ids.peek(), ["1", "3"])
  let selected = root.html().split("aria-selected=\"true\"").count() - 1
  assert_eq(selected, 2)
  click("2", false, false)
  click("1", false, true)
  assert_eq(ids.peek(), ["2", "3", "1"])
  // The keyboard goes on from the row chosen last.
  key("ArrowDown", false, true)
  assert_eq(ids.peek(), ["2", "3", "1", "4"])
  key("ArrowUp", false, false)
  assert_eq(ids.peek(), ["1"])
  key("a", true, false)
  assert_eq(ids.peek(), ["2", "3", "1", "4"])
  // A menu on a chosen row is for all of them, on another one for that row.
  root.fire_value(@UiTesting.Locator::test_id("t-row-3"), "contextmenu", "5,6")
  root.settle()
  assert_eq(ids.peek().length(), 4)
  // The app has the last word.
  ignore(ids.set(["4"]))
  root.settle()
  root.fire_value(@UiTesting.Locator::test_id("t-row-3"), "contextmenu", "5,6")
  root.settle()
  assert_eq(ids.peek(), ["3"])
  root.dispose()
}
