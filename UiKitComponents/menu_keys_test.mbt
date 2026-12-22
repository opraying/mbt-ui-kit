///|
fn lit_rows(html : String) -> Int32 {
  html.split("data-highlighted").count() - 1
}

///|
async test "Menu: arrows skip separators and disabled rows, wrap, Return picks" {
  let picked : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Keys0",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.menu(
        items=[
          @UiKitComponents.Item::new("new", label="New"),
          @UiKitComponents.Item::separator(),
          @UiKitComponents.Item::new("no", label="No", disabled=true),
          @UiKitComponents.Item::new("dup", label="Duplicate"),
        ],
        on_select=fn(id) { picked.push(id) },
        testid="m",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let menu = @UiTesting.Locator::test_id("m")
  root.press_key(menu, "Enter")
  root.settle()
  assert_eq(picked, [])
  assert_eq(lit_rows(root.html()), 0)
  for key in ["ArrowDown", "ArrowDown", "ArrowDown", "ArrowUp"] {
    root.press_key(menu, key)
    root.settle()
    assert_eq(lit_rows(root.html()), 1)
  }
  root.press_key(menu, "Enter")
  root.settle()
  assert_eq(picked, ["dup"])
  root.dispose()
}

///|
async test "Select: an arrow opens it on the current value, Return changes it" {
  let changes : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Keys1",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.select(
        items=["a", "b", "c"].map(fn(id) {
          @UiKitComponents.Item::new(id, label=id)
        }),
        initial_value="b",
        on_change=fn(id) { changes.push(id) },
        testid="s",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let trigger = @UiTesting.Locator::test_id("s-trigger")
  let list = @UiTesting.Locator::test_id("s-list")
  assert_false(root.html().contains("s-list"))
  root.press_key(trigger, "ArrowDown")
  root.settle()
  assert_eq(lit_rows(root.html()), 1)
  root.press_key(list, "ArrowDown")
  root.settle()
  root.press_key(list, "Enter")
  root.settle()
  assert_eq(changes, ["c"])
  assert_false(root.html().contains("s-list"))
  // The next opening starts from the new value, not from the old highlight.
  root.press_key(trigger, "ArrowUp")
  root.settle()
  root.press_key(list, "Home")
  root.settle()
  root.press_key(list, "Enter")
  root.settle()
  assert_eq(changes, ["c", "a"])
  root.dispose()
}

///|
async test "MenuBar: Left and Right switch menus, Return picks" {
  let picked : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Keys2",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.menu_bar(
        menus=[
          @UiKitComponents.Item::new("file", label="File", children=[
            @UiKitComponents.Item::new("open", label="Open"),
          ]),
          @UiKitComponents.Item::new("edit", label="Edit", children=[
            @UiKitComponents.Item::new("undo", label="Undo"),
          ]),
        ],
        initial="file",
        on_select=fn(id, _) { picked.push(id) },
        testid="mb",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  root.press_key(@UiTesting.Locator::test_id("mb-file-list"), "ArrowRight")
  root.settle()
  assert_false(root.html().contains("mb-file-list"))
  assert_true(root.html().contains("mb-edit-list"))
  let edit = @UiTesting.Locator::test_id("mb-edit-list")
  root.press_key(edit, "ArrowDown")
  root.settle()
  root.press_key(edit, "Enter")
  root.settle()
  assert_eq(picked, ["undo"])
  assert_false(root.html().contains("mb-edit-list"))
  root.dispose()
}

///|
async test "AlertDialog: Return confirms, except when it is destructive" {
  for destructive in [false, true] {
    let confirmed = Ref(0)
    let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
      "Alert",
      init=fn(ctx) { ctx.set(()) },
      update=fn(ctx, _) { ctx.set(()) },
      view=fn(_, _) {
        @UiKitComponents.alert_dialog(
          initial=true,
          title="Sure?",
          destructive~,
          on_confirm=fn(_) { confirmed.val += 1 },
          testid="a",
        )
      },
    )
    let root = @UiTesting.mount_test_root(app, ())
    root.settle()
    // On a focused button Return is that button's, not the default's.
    root.press_key(@UiTesting.Locator::test_id("a-cancel"), "Enter")
    root.settle()
    assert_eq(confirmed.val, 0)
    root.press_key(@UiTesting.Locator::test_id("a"), "Enter")
    root.settle()
    assert_eq(confirmed.val, if destructive { 0 } else { 1 })
    root.dispose()
  }
}

///|
async test "MenuBar: a submenu opens with Right, Left leaves it, Return picks in it" {
  let picked : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Keys3",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.menu_bar(
        menus=[
          @UiKitComponents.Item::new("file", label="File", children=[
            @UiKitComponents.Item::new("open", label="Open"),
            @UiKitComponents.Item::new("recent", label="Recent", children=[
              @UiKitComponents.Item::new("no", label="No", disabled=true),
              @UiKitComponents.Item::new("a", label="A"),
              @UiKitComponents.Item::new("more", label="More", children=[
                @UiKitComponents.Item::new("deep", label="Deep"),
              ]),
            ]),
          ]),
          @UiKitComponents.Item::new("edit", label="Edit", children=[
            @UiKitComponents.Item::new("undo", label="Undo"),
          ]),
        ],
        initial="file",
        on_select=fn(id, _) { picked.push(id) },
        testid="mb",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let file = @UiTesting.Locator::test_id("mb-file-list")
  let sub = "mb-file-recent-list"
  let press = async fn(key : String) {
    root.press_key(file, key)
    root.settle()
  }
  press("ArrowUp")
  assert_false(root.html().contains(sub))
  press("ArrowRight")
  assert_true(root.html().contains(sub))
  assert_true(
    root.html().contains("mb-edit") && !root.html().contains("mb-edit-list"),
  )
  press("ArrowLeft")
  assert_false(root.html().contains(sub))
  assert_true(root.html().contains("mb-file-list"))
  // Return opens it too; two levels down, the deepest row is what is picked.
  press("Enter")
  press("ArrowDown")
  press("ArrowRight")
  assert_true(root.html().contains("mb-file-recent-more-list"))
  press("Enter")
  assert_eq(picked, ["deep"])
  assert_false(root.html().contains("mb-file-list"))
  root.dispose()
}

///|
async test "ContextMenu: a secondary click opens it at the pointer, nested rows are picked" {
  let picked : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Keys4",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.context_menu(
        content=@Ui.ViewNode::text("file.txt"),
        items=[
          @UiKitComponents.Item::new("copy", label="Copy"),
          @UiKitComponents.Item::new("off", label="Off", disabled=true, children=[
            @UiKitComponents.Item::new("never", label="Never"),
          ]),
          @UiKitComponents.Item::new("share", label="Share", children=[
            @UiKitComponents.Item::new("mail", label="Mail"),
          ]),
        ],
        on_select=fn(id, _) { picked.push(id) },
        testid="cm",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let target = @UiTesting.Locator::test_id("cm")
  let list = @UiTesting.Locator::test_id("cm-list")
  assert_false(root.html().contains("cm-list"))
  root.fire_value(target, "contextmenu", "12,30.5")
  root.settle()
  assert_true(root.html().contains("cm-list"))
  // The disabled submenu is skipped.
  for key in ["ArrowDown", "ArrowDown", "ArrowRight"] {
    root.press_key(list, key)
    root.settle()
  }
  assert_true(root.html().contains("cm-share-list"))
  root.press_key(list, "Enter")
  root.settle()
  assert_eq(picked, ["mail"])
  assert_false(root.html().contains("cm-list"))
  root.dispose()
}

///|
async test "Menu: nested items open beside it, details and check marks show" {
  let picked : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Keys5",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.menu(
        items=[
          @UiKitComponents.Item::new(
            "a",
            label="A",
            detail="First",
            checked=true,
          ),
          @UiKitComponents.Item::new("export", label="Export", children=[
            @UiKitComponents.Item::new("png", label="PNG"),
            @UiKitComponents.Item::new("svg", label="SVG"),
          ]),
        ],
        on_select=fn(id) { picked.push(id) },
        testid="m",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let menu = @UiTesting.Locator::test_id("m")
  assert_true(root.html().contains("First"))
  assert_true(root.html().contains("aria-checked=\"true\""))
  for key in ["ArrowUp", "ArrowRight", "ArrowDown"] {
    root.press_key(menu, key)
    root.settle()
  }
  assert_true(root.html().contains("m-export-list"))
  root.press_key(menu, "Enter")
  root.settle()
  assert_eq(picked, ["svg"])
  assert_false(root.html().contains("m-export"))
  root.dispose()
}

///|
async test "TreeView, DataTable, lazy_list: a secondary click selects the row and opens its menu" {
  let items = fn(id : String) -> Array[@UiKitComponents.Item] {
    if id == "b" {
      []
    } else {
      [@UiKitComponents.Item::new("open", label="Open " + id)]
    }
  }
  for kind in ["tree", "table", "list"] {
    let log : Array[String] = []
    let on_select = fn(id : String) { log.push("select " + id) }
    let on_row_menu = fn(id : String, item : String) {
      log.push("\{item} \{id}")
    }
    let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
      "Rows",
      init=fn(ctx) { ctx.set(()) },
      update=fn(ctx, _) { ctx.set(()) },
      view=fn(_, _) {
        match kind {
          "tree" =>
            @UiKitComponents.tree_view(
              rows=["a", "b"].map(fn(id) { @behaviors.TreeViewRow::new(id, id) }),
              row_testid_prefix="v-row-",
              on_select~,
              row_menu=items,
              on_row_menu~,
              testid="v",
            )
          "table" =>
            @UiKitComponents.data_table(
              table_columns=@behaviors.TableColumns::new([
                @behaviors.ColumnSpec::new("name", "Name"),
              ]),
              rows_fn=fn() {
                ["a", "b"].map(fn(id) { @behaviors.DataTableRow::new(id, [id]) })
              },
              on_select~,
              row_menu=items,
              on_row_menu~,
              testid="v",
            )
          _ =>
            @UiKitComponents.lazy_list(
              fn() { ["a", "b"] },
              key=fn(id) { id },
              render=fn(id, _) { @Ui.ViewNode::text(id) },
              height=100.0,
              on_select~,
              row_menu=items,
              on_row_menu~,
              testid="v",
            )
        }
      },
    )
    let root = @UiTesting.mount_test_root(app, ())
    root.settle()
    let row = fn(id : String) { @UiTesting.Locator::test_id("v-row-" + id) }
    // A row without items has no menu and is left alone.
    root.fire_value(row("b"), "contextmenu", "5,6")
    root.settle()
    assert_false(root.html().contains("v-menu-list"))
    assert_eq(log, [])
    root.fire_value(row("a"), "contextmenu", "5,6")
    root.settle()
    assert_true(root.html().contains("Open a"))
    root.fire(@UiTesting.Locator::test_id("v-menu-open"), "click")
    root.settle()
    assert_eq(log, ["select a", "open a"])
    assert_false(root.html().contains("v-menu-list"))
    root.dispose()
  }
}

///|
async test "Menu and Select: typed letters go to the row that begins with them" {
  let picked : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Typed",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.ViewNode::fragment([
        @UiKitComponents.menu(
          items=[
            @UiKitComponents.Item::new("copy", label="Copy"),
            @UiKitComponents.Item::new("cut", label="Cut", disabled=true),
            @UiKitComponents.Item::new("clear", label="Clear all"),
            @UiKitComponents.Item::new("share", label="Share", children=[
              @UiKitComponents.Item::new("mail", label="Mail"),
              @UiKitComponents.Item::new("notes", label="Notes"),
            ]),
          ],
          on_select=fn(id) { picked.push(id) },
          testid="m",
        ),
        @UiKitComponents.select(
          items=["Berlin", "Lisbon", "London", "Osaka"].map(fn(name) {
            @UiKitComponents.Item::new(name.to_lower(), label=name)
          }),
          initial_value="berlin",
          on_change=fn(id) { picked.push(id) },
          testid="s",
        ),
      ])
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let menu = @UiTesting.Locator::test_id("m")
  // What cannot be chosen is passed over; the submenu has its own rows.
  for key in ["s", "Enter", "n", "Enter"] {
    root.press_key(menu, key)
    root.settle()
  }
  assert_eq(picked, ["notes"])
  picked.clear()
  // Closed, letters change the value; the next one narrows it down.
  let trigger = @UiTesting.Locator::test_id("s-trigger")
  for key in ["l", "o"] {
    root.press_key(trigger, key)
    root.settle()
  }
  assert_eq(picked, ["lisbon", "london"])
  assert_false(root.html().contains("s-list"))
  // Open, they only light the row.
  root.press_key(trigger, "ArrowDown")
  root.settle()
  let list = @UiTesting.Locator::test_id("s-list")
  root.press_key(list, "b")
  root.settle()
  assert_eq(picked.length(), 2)
  root.press_key(list, "Enter")
  root.settle()
  assert_eq(picked, ["lisbon", "london", "berlin"])
  root.dispose()
}

///|
async test "Select and Menu: headings are shown, keys pass over them" {
  let picked : Array[String] = []
  let items = [
    @UiKitComponents.Item::separator(label="Mine"),
    @UiKitComponents.Item::new("home", label="Home", icon="house"),
    @UiKitComponents.Item::separator(label="Shared"),
    @UiKitComponents.Item::new("team", label="Team"),
    @UiKitComponents.Item::new("off", label="Holidays", disabled=true),
  ]
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Headings",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.ViewNode::fragment([
        @UiKitComponents.menu(
          items~,
          on_select=fn(id) { picked.push(id) },
          testid="m",
        ),
        @UiKitComponents.select(
          items~,
          initial_value="home",
          initial_open=true,
          on_change=fn(id) { picked.push(id) },
          testid="s",
        ),
      ])
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  assert_eq(root.html().split("menu-heading").count(), 5)
  assert_true(root.html().contains("Shared"))
  for list in ["m", "s-list"] {
    let list = @UiTesting.Locator::test_id(list)
    // Past the end: over the row that is off, and around.
    for key in ["Home", "ArrowDown", "ArrowDown", "ArrowDown", "Enter"] {
      root.press_key(list, key)
      root.settle()
    }
  }
  assert_eq(picked, ["team", "team"])
  root.dispose()
}

///|
test "Item: the label of a heading survives the wire" {
  let heading = @UiKitComponents.Item::separator(label="Mine")
  assert_eq(@UiKitComponents.Item::from_json(heading.to_json()), Some(heading))
}
