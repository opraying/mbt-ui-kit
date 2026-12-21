///|
/// Spec v11 P4b-2: the facade overlays that replaced the `UiKitReactive`
/// duplicates (`sheet_panel`, `modal_dialog`, `menu_popup`,
/// `progress_ring`).

///|
fn silent_root(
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
fn txt(s : String) -> @Ui.ViewNode[Unit, @Ui.NoEnv] {
  @Ui.ViewBuilder::make("ui:label").prop_str("text", s).text_child(s)
}

///|
async test "Sheet: title row, content slot, Close commits open=false and dismisses" {
  let open = @Reactive.Graph::default_graph().signal(true)
  let log : Array[String] = []
  let root = @UiTesting.mount_test_root(
    silent_root("SheetFacade", fn() {
      @UiKitComponents.sheet(
        open=@Ui.Bind::signal(open),
        side="left",
        title="Inspector",
        children=[txt("sheet-body")],
        on_dismiss=fn() { log.push("dismiss") },
        testid="sh",
      )
    }),
    (),
  )
  root.settle()
  let html = root.html()
  assert_true(html.contains("Inspector"))
  assert_true(html.contains("sheet-body"))
  assert_true(html.contains("data-side=\"left\""))
  root.fire(@UiTesting.Locator::test_id("sh-close"), "click")
  root.settle()
  assert_false(open.peek())
  assert_eq(log, ["dismiss"])
  assert_false(root.html().contains("sheet-body"))
  root.dispose()
}

///|
async test "Dialog: title row Close and Escape both go through on_close" {
  let open = @Reactive.Graph::default_graph().signal(true)
  let log : Array[String] = []
  let root = @UiTesting.mount_test_root(
    silent_root("DialogFacade", fn() {
      @UiKitComponents.dialog(
        txt("dialog-body"),
        open=@Ui.Bind::signal(open),
        title="Confirm",
        on_close=fn(_) {
          log.push("close")
          ignore(open.set(false))
        },
        testid="dl",
      )
    }),
    (),
  )
  root.settle()
  assert_true(root.html().contains("Confirm"))
  assert_true(root.html().contains("dialog-body"))
  root.fire(@UiTesting.Locator::test_id("dl-close"), "click")
  root.settle()
  assert_eq(log, ["close"])
  assert_false(root.html().contains("dialog-body"))
  ignore(open.set(true))
  root.settle()
  root.press_key(@UiTesting.Locator::test_id("dl"), "Escape")
  root.settle()
  assert_eq(log, ["close", "close"])
  assert_false(root.html().contains("dialog-body"))
  root.dispose()
}

///|
async test "Menu: separator entries render as separators between items" {
  let picked : Array[String] = []
  let root = @UiTesting.mount_test_root(
    silent_root("MenuFacade", fn() {
      @UiKitComponents.menu(
        items=[
          @UiKitComponents.Item::new("a", label="Alpha"),
          @UiKitComponents.Item::separator(),
          @UiKitComponents.Item::new("b", label="Beta"),
        ],
        on_select=fn(id) { picked.push(id) },
        testid="m",
      )
    }),
    (),
  )
  root.settle()
  let html = root.html()
  assert_eq(html.split("data-slot=\"separator-root\"").count() - 1, 1)
  assert_eq(html.split("data-slot=\"menu-item\"").count() - 1, 2)
  root.dispose()
}

///|
async test "Progress ring variant: canvas indicator with the value" {
  let root = @UiTesting.mount_test_root(
    silent_root("RingFacade", fn() {
      @UiKitComponents.progress(
        value=0.5,
        variant="ring",
        size=32,
        label="Half",
        tone="success",
        testid="pr",
      )
    }),
    (),
  )
  root.settle()
  let html = root.html()
  assert_true(html.contains("data-slot=\"progress-ring\""))
  assert_true(html.contains("aria-valuenow=\"50\""))
  assert_true(html.contains("Half"))
  assert_false(html.contains("data-slot=\"progress-track\""))
  root.dispose()
}
