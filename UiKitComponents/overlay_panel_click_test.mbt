///|
/// Facade Dialog / Sheet panels stop click propagation, so a click inside
/// the panel never reaches the backdrop's dismiss on DOM, matching native
/// hosts (which stop at the first click handler).

///|
fn panel_click_root(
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
fn panel_click_label(s : String) -> @Ui.ViewNode[Unit, @Ui.NoEnv] {
  @Ui.ViewBuilder::make("ui:label").prop_str("text", s).text_child(s)
}

///|
async test "facade Dialog and Sheet panels stop click propagation and stay open" {
  let root = @UiTesting.mount_test_root(
    panel_click_root("FacadePanelClick", fn() {
      @Ui.ViewNode::fragment([
        @UiKitComponents.dialog(
          panel_click_label("fd-body"),
          initial=true,
          title="D",
          testid="fd",
        ),
        @UiKitComponents.sheet(
          initial=true,
          title="S",
          children=[panel_click_label("fs-body")],
          testid="fs",
        ),
      ])
    }),
    (),
  )
  root.settle()
  for tid in ["fd", "fs"] {
    let ev = @Ui.DomEventPayload::make()
    root.fire_payload(@UiTesting.Locator::test_id(tid), "click", ev)
    root.settle()
    assert_true(ev.is_propagation_stopped())
  }
  assert_true(root.html().contains("fd-body"))
  assert_true(root.html().contains("fs-body"))
  root.dispose()
}
