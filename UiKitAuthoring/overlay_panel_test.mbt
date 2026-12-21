///|
/// Overlay panels keep their own clicks: a click inside a Dialog /
/// AlertDialog panel stops propagation, so it never reaches the backdrop's
/// dismiss (DOM bubbles; native hosts stop at the first click handler).
/// AlertDialog maps Escape on its panel to cancel.

///|
fn panel_label(s : String) -> @Ui.ViewNode[Unit, @Ui.NoEnv] {
  @Ui.ViewBuilder::make("ui:label").prop_str("text", s).text_child(s)
}

///|
fn panel_root(
  name : String,
  view : () -> @Ui.ViewNode[Unit, @Ui.NoEnv],
) -> @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] {
  @Ui.UiComp::make(
    name,
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) { view() },
  )
}

///|
async test "Dialog: a click on the panel stops propagation and keeps it open" {
  let root = @UiTesting.mount_test_root(
    panel_root("DialogPanelClick", fn() {
      @UiKitAuthoring.dialog(
        panel_label("dialog-body"),
        initial=true,
        title="T",
        testid="dlg",
      )
    }),
    (),
  )
  root.settle()
  let ev = @Ui.DomEventPayload::make()
  root.fire_payload(@UiTesting.Locator::test_id("dlg"), "click", ev)
  root.settle()
  assert_true(ev.is_propagation_stopped())
  assert_true(root.html().contains("dialog-body"))
  root.dispose()
}

///|
async test "AlertDialog: panel click stays open; Escape on the panel cancels" {
  let log : Array[String] = []
  let root = @UiTesting.mount_test_root(
    panel_root("AlertPanelKeys", fn() {
      @UiKitAuthoring.alert_dialog(
        initial=true,
        title="Delete?",
        close_on_backdrop=true,
        on_cancel=fn(_) { log.push("cancel") },
        on_confirm=fn(_) { log.push("confirm") },
        testid="ad",
      )
    }),
    (),
  )
  root.settle()
  let ev = @Ui.DomEventPayload::make()
  root.fire_payload(@UiTesting.Locator::test_id("ad"), "click", ev)
  root.settle()
  assert_true(ev.is_propagation_stopped())
  assert_true(root.html().contains("Delete?"))
  root.press_key(@UiTesting.Locator::test_id("ad"), "Escape")
  root.settle()
  assert_eq(log, ["cancel"])
  assert_false(root.html().contains("Delete?"))
  root.dispose()
}
