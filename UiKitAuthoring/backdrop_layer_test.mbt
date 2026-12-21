///|
/// Dialog and CommandPalette backdrops are window-level layers: the
/// `fixed inset-0` layout (component-owned) plus the `dialog.backdrop` dim
/// (skin part).
async test "Dialog and CommandPalette backdrops are fixed full-window dims" {
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "BackdropLayer",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.ViewNode::fragment([
        @UiKitAuthoring.dialog(
          @Ui.ViewBuilder::make("ui:label")
          .prop_str("text", "dialog-body")
          .text_child("dialog-body"),
          initial=true,
          testid="dlg",
        ),
        @UiKitAuthoring.command_palette(initial=true, commands=[], testid="cmd"),
        @UiKitAuthoring.command_palette(
          state=@UiKitBehaviors.CommandPaletteState::new([
            @UiKitBehaviors.CommandItem::new("a", "Alpha"),
          ]),
          initial=true,
          testid="scmd",
        ),
      ])
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let html = root.html()
  let mut backdrops = 0
  for chunk in html.split("data-slot=\"dialog-backdrop\"") {
    ignore(chunk)
    backdrops += 1
  }
  assert_eq(backdrops - 1, 3)
  let mut fixed_dims = 0
  for chunk in html.split("<") {
    let tag = chunk.to_owned()
    if tag.contains("dialog-backdrop") &&
      tag.contains("fixed") &&
      tag.contains("inset-0") &&
      tag.contains("bg-[#00000066]") {
      fixed_dims += 1
    }
  }
  assert_eq(fixed_dims, 3)
  root.dispose()
}

///|
async test "stateful CommandPalette: panel click stays open; Escape dismisses" {
  let dismissed : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "StatefulPalette",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitAuthoring.command_palette(
        state=@UiKitBehaviors.CommandPaletteState::new([
          @UiKitBehaviors.CommandItem::new("a", "Alpha"),
        ]),
        initial=true,
        on_dismiss=fn() { dismissed.push("dismiss") },
        testid="scmd",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let ev = @Ui.DomEventPayload::make()
  root.fire_payload(@UiTesting.Locator::test_id("scmd"), "click", ev)
  root.settle()
  assert_true(ev.is_propagation_stopped())
  assert_true(root.html().contains("Alpha"))
  root.press_key(@UiTesting.Locator::test_id("scmd"), "Escape")
  root.settle()
  assert_eq(dismissed, ["dismiss"])
  assert_false(root.html().contains("Alpha"))
  root.dispose()
}
