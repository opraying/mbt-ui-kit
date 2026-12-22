///|
async test "palette: groups while idle, best match and keywords while searching" {
  let ran : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "GroupedPalette",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitAuthoring.command_palette(
        commands=[
          @UiKitBehaviors.CommandItem::new("new", "New File", group="File"),
          @UiKitBehaviors.CommandItem::new(
            "theme",
            "Toggle Theme",
            group="View",
            keywords=["dark"],
          ),
          @UiKitBehaviors.CommandItem::new("save", "Save All", group="File"),
        ],
        initial=true,
        on_select=fn(id) { ran.push(id) },
        testid="p",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  let field = @UiTesting.Locator::test_id("p-input")
  root.settle()
  let html = root.html()
  let at = fn(s : String) { html.find(s).unwrap_or(-1) }
  // The commands of a group stand together under its name.
  assert_true(at(">File<") >= 0 && at(">File<") < at("New File"))
  assert_true(at("New File") < at("Save All"))
  assert_true(at("Save All") < at(">View<"))
  assert_true(at(">View<") < at("Toggle Theme"))
  root.fire_value(field, "input", "dark")
  root.settle()
  assert_true(root.html().contains("Toggle Theme"))
  assert_false(root.html().contains("New File"))
  assert_false(root.html().contains(">View<"))
  root.press_key(field, "Enter")
  root.settle()
  assert_eq(ran, ["theme"])
  root.dispose()
}
