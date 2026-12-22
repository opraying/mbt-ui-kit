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

///|
async test "tree: dragging chosen rows, a refused place, Escape" {
  let one : @Ui.Signal[String?] = @Ui.owned_signal(Some("a"))
  let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal(["a", "b"])
  let moves : Array[(Array[String], String, @behaviors.TreeDrop)] = []
  let rows = Array::makei(400, fn(i) {
    let id = if i < 3 { ["a", "b", "f"][i] } else { "\{i}" }
    @behaviors.TreeViewRow::new(id, id, has_children=id == "f")
  })
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Drag",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.tree_view(
        rows~,
        multiple=true,
        viewport_height=280.0,
        row_height=20.0,
        selected=@Ui.Bind::signal(one),
        selected_ids=@Ui.Bind::signal(ids),
        on_move=fn(ids, to, drop) { moves.push((ids, to, drop)) },
        can_drop=fn(_, to, _) { to != "5" },
        row_testid_prefix="v-row-",
        testid="v",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let pan = async fn(id : String, phase : String, dy : Double) {
    root.fire_value(
      @UiTesting.Locator::test_id("v-row-" + id),
      "pan_" + phase,
      "8,10,8,\{10.0 + dy},0,\{dy},0,0,1",
    )
    root.settle()
  }
  let html = fn() { root.html() }
  // Both chosen ones, into the folder: from the first row 40 down.
  pan("a", "start", 6.0)
  pan("a", "move", 40.0)
  assert_true(html().contains("ring-inset"))
  assert_eq(html().split("opacity-50").count() - 1, 2)
  pan("a", "end", 40.0)
  assert_eq(moves, [(["a", "b"], "f", Inside)])
  assert_false(html().contains("ring-inset"))
  moves.clear()
  // Another row goes alone, and is chosen; a line shows where.
  pan("4", "start", 6.0)
  assert_eq(ids.peek(), ["4"])
  pan("4", "move", 47.0)
  assert_true(html().contains("row-drop"))
  pan("4", "end", 47.0)
  assert_eq(moves, [(["4"], "6", After)])
  moves.clear()
  // Not where the app says no.
  pan("4", "start", 6.0)
  pan("4", "move", 20.0)
  pan("4", "end", 20.0)
  assert_eq(moves, [])
  // Escape ends it, whatever the pointer does after.
  pan("4", "start", 6.0)
  root.press_key(@UiTesting.Locator::test_id("v"), "Escape")
  root.settle()
  pan("4", "move", 60.0)
  pan("4", "end", 60.0)
  assert_eq(moves, [])
  // Far down: the row in hand stays, the drop is where the pointer is.
  pan("a", "start", 6.0)
  root.fire_value(@UiTesting.Locator::test_id("v-body"), "scroll", "0,4000")
  root.settle()
  assert_true(html().contains("v-row-a\""))
  assert_false(html().contains("v-row-b\""))
  pan("a", "move", 4100.0)
  pan("a", "end", 4100.0)
  assert_eq(moves, [(["a"], "205", After)])
  assert_false(html().contains("v-row-a\""))
  root.dispose()
}

///|
async test "tree: a closed folder opens under a drag, Option moves rows" {
  let opened : Array[String] = []
  let moves : Array[(Array[String], String, @behaviors.TreeDrop)] = []
  let one : @Ui.Signal[String?] = @Ui.owned_signal(Some("b"))
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Rest",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.tree_view(
        rows=[
          @behaviors.TreeViewRow::new("f", "f", has_children=true),
          @behaviors.TreeViewRow::new("a", "a"),
          @behaviors.TreeViewRow::new("b", "b"),
        ],
        viewport_height=100.0,
        row_height=20.0,
        selected=@Ui.Bind::signal(one),
        on_toggle=fn(id) { opened.push(id) },
        on_move=fn(ids, to, drop) { moves.push((ids, to, drop)) },
        row_testid_prefix="r-",
        testid="r",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let pan = async fn(phase : String, dy : Double) {
    root.fire_value(
      @UiTesting.Locator::test_id("r-b"),
      "pan_" + phase,
      "8,10,8,\{10.0 + dy},0,\{dy},0,0,1",
    )
    root.settle()
  }
  pan("start", -20.0)
  // Between two rows nothing opens.
  pan("move", -14.0)
  pan("hold", -14.0)
  assert_eq(opened, [])
  pan("move", -40.0)
  pan("hold", -40.0)
  assert_eq(opened, ["f"])
  pan("cancel", -40.0)
  let press = async fn(key : String) {
    root.fire_payload(
      @UiTesting.Locator::test_id("r"),
      "keydown",
      @Ui.DomEventPayload::make(key~, alt_key=true),
    )
    root.settle()
  }
  press("ArrowUp")
  assert_eq(moves, [(["b"], "a", Before)])
  press("ArrowDown")
  assert_eq(moves.length(), 1)
  assert_eq(one.peek(), Some("b"))
  root.dispose()
}

///|
async test "lazy_list: several rows dragged together, and moved with Option" {
  let data = @Ui.owned_signal(Array::makei(60, fn(i) { "k\{i}" }))
  let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal(["k0", "k2"])
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Rows",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.lazy_list(
        fn() { data.get() },
        key=fn(s) { s },
        render=fn(s, _) { @Ui.ViewBuilder::make("span").text_child(s) },
        row_height=20.0,
        height=200.0,
        multiple=true,
        selected_ids=@Ui.Bind::signal(ids),
        on_move=fn(moving, to, drop) {
          ignore(
            data.set(
              @behaviors.move_rows(data.peek(), fn(s) { s }, moving, to, drop),
            ),
          )
        },
        testid="l",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let pan = async fn(phase : String, dy : Double) {
    root.fire_value(
      @UiTesting.Locator::test_id("l-row-k0"),
      "pan_" + phase,
      "8,10,8,\{10.0 + dy},0,\{dy},0,0,1",
    )
    root.settle()
  }
  pan("start", 6.0)
  pan("move", 104.0)
  assert_true(root.html().contains("row-drop"))
  assert_eq(root.html().split("opacity-50").count() - 1, 2)
  // Scrolled far on, the row in hand is still there.
  root.fire_value(@UiTesting.Locator::test_id("l-body"), "scroll", "0,800")
  root.settle()
  assert_true(root.html().contains("l-row-k0\""))
  assert_false(root.html().contains("l-row-k2\""))
  root.fire_value(@UiTesting.Locator::test_id("l-body"), "scroll", "0,0")
  pan("end", 104.0)
  assert_eq(data.peek()[0:6].to_owned(), ["k1", "k3", "k4", "k5", "k0", "k2"])
  root.fire_payload(
    @UiTesting.Locator::test_id("l"),
    "keydown",
    @Ui.DomEventPayload::make(key="ArrowUp", alt_key=true),
  )
  root.settle()
  assert_eq(data.peek()[0:6].to_owned(), ["k1", "k3", "k4", "k0", "k2", "k5"])
  root.dispose()
}
