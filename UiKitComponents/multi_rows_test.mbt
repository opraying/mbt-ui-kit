///|
/// The same five rows as a tree or a long list, several to choose.
fn rows_of(
  kind : String,
  one : @Ui.Signal[String?],
  ids : @Ui.Signal[Array[String]],
) -> @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] {
  let names = ["a", "b", "c", "d", "e"]
  @Ui.UiComp::make(
    "Rows",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      if kind == "tree" {
        @UiKitComponents.tree_view(
          rows=names.map(fn(id) {
            @behaviors.TreeViewRow::new(
              id,
              "Row " + id,
              depth=if id == "a" { 0 } else { 1 },
              has_children=id == "a",
              expanded=id == "a",
              disabled=id == "c",
            )
          }),
          multiple=true,
          selected=@Ui.Bind::signal(one),
          selected_ids=@Ui.Bind::signal(ids),
          row_menu=fn(_) { [@UiKitComponents.Item::new("open", label="Open")] },
          row_testid_prefix="v-row-",
          testid="v",
        )
      } else {
        @UiKitComponents.lazy_list(
          fn() { names },
          key=fn(id) { id },
          render=fn(id, _) { @Ui.ViewNode::text(id) },
          height=400.0,
          multiple=true,
          selected=@Ui.Bind::signal(one, set=fn(id) { ignore(one.set(id)) })
            |> b => {
              @Ui.Bind::of(b.get().unwrap_or(""), fn(id) { b.set(Some(id)) })
            },
          selected_ids=@Ui.Bind::signal(ids),
          text_of=fn(id) { "Row " + id },
          row_menu=fn(_) { [@UiKitComponents.Item::new("open", label="Open")] },
          testid="v",
        )
      }
    },
  )
}

///|
async test "tree and long list: Command, Shift, the arrows and Copy" {
  for kind in ["tree", "list"] {
    let one : @Ui.Signal[String?] = @Ui.owned_signal(None)
    let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal([])
    let root = @UiTesting.mount_test_root(rows_of(kind, one, ids), ())
    root.settle()
    let all = @UiTesting.Locator::test_id("v")
    let click = async fn(id : String, meta : Bool, shift : Bool) {
      root.fire_payload(
        @UiTesting.Locator::test_id("v-row-" + id),
        "click",
        @Ui.DomEventPayload::make(meta_key=meta, shift_key=shift),
      )
      root.settle()
    }
    let press = async fn(key : String, meta : Bool, shift : Bool) {
      root.fire_payload(
        all,
        "keydown",
        @Ui.DomEventPayload::make(key~, meta_key=meta, shift_key=shift),
      )
      root.settle()
    }
    assert_true(root.html().contains("aria-multiselectable=\"true\""))
    click("b", false, false)
    click("e", true, false)
    assert_eq(ids.peek(), ["b", "e"])
    assert_eq(one.peek(), Some("e"))
    assert_eq(root.html().split("aria-selected=\"true\"").count() - 1, 2)
    // Not the disabled row of the tree.
    click("b", false, false)
    click("d", false, true)
    assert_eq(
      ids.peek(),
      if kind == "tree" {
        ["b", "d"]
      } else {
        ["b", "c", "d"]
      },
    )
    let ev = @Ui.DomEventPayload::make()
    root.fire_payload(all, "copy", ev)
    assert_eq(
      ev.copied_text(),
      Some(if kind == "tree" { "Row b\nRow d" } else { "Row b\nRow c\nRow d" }),
    )
    press("ArrowDown", false, true)
    assert_eq(ids.peek().last(), Some("e"))
    press("ArrowUp", false, false)
    assert_eq(ids.peek(), ["d"])
    press("a", true, false)
    assert_eq(ids.peek().length(), if kind == "tree" { 4 } else { 5 })
    // Typed letters find a row; the tree skips the one that is disabled.
    press("PageUp", false, false)
    assert_eq(ids.peek(), ["a"])
    press("PageDown", false, true)
    assert_eq(ids.peek().length(), if kind == "tree" { 4 } else { 5 })
    click("a", false, false)
    for key in ["r", "o", "w", "d"] {
      press(key, false, false)
    }
    assert_eq(ids.peek(), ["d"])
    press("a", true, false)
    // The menu of a chosen row is for all of them, another row's for it alone.
    root.fire_value(
      @UiTesting.Locator::test_id("v-row-b"),
      "contextmenu",
      "5,6",
    )
    root.settle()
    assert_true(ids.peek().length() > 1)
    click("e", false, false)
    root.fire_value(
      @UiTesting.Locator::test_id("v-row-b"),
      "contextmenu",
      "5,6",
    )
    root.settle()
    assert_eq(ids.peek(), ["b"])
    root.dispose()
  }
}

///|
async test "a tree that scrolls mounts what is in view, and what is gone to" {
  let one : @Ui.Signal[String?] = @Ui.owned_signal(None)
  let closed : @Ui.Signal[Bool] = @Ui.owned_signal(false)
  let rows = Array::makei(20000, fn(i) {
    @behaviors.TreeViewRow::new(
      "\{i}",
      "Row \{i}",
      depth=if i == 0 { 0 } else { 1 },
      has_children=i == 0,
      expanded=i == 0,
    )
  })
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Scrolls",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.reactive_dyn(key="t", fn() {
        @UiKitComponents.tree_view(
          rows=if closed.get() { rows[:1].to_owned() } else { rows },
          viewport_height=280.0,
          selected=@Ui.Bind::signal(one),
          on_toggle=fn(_) { ignore(closed.set(true)) },
          row_testid_prefix="v-row-",
          testid="v",
        )
      })
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let mounted = fn() { root.html().split("role=\"treeitem\"").count() - 1 }
  let has = fn(i : Int32) { root.html().contains("\"v-row-\{i}\"") }
  let press = async fn(key : String) {
    root.press_key(@UiTesting.Locator::test_id("v"), key)
    root.settle()
  }
  assert_true(has(0) && !has(60))
  assert_true(mounted() < 60)
  root.fire_value(@UiTesting.Locator::test_id("v-body"), "scroll", "0,280000")
  root.settle()
  assert_true(has(10000) && !has(0))
  assert_true(mounted() < 60)
  press("End")
  assert_eq(one.peek(), Some("19999"))
  assert_true(has(19999) && !has(10000))
  // The app chooses a row: it comes into view.
  ignore(one.set(Some("5000")))
  root.settle()
  assert_true(has(5000) && !has(19999))
  // Left goes to the folder far above, and closes it.
  press("ArrowLeft")
  assert_eq(one.peek(), Some("0"))
  assert_true(has(0))
  press("ArrowLeft")
  assert_true(has(0) && !has(1))
  assert_eq(mounted(), 1)
  root.dispose()
}
