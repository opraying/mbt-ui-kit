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
  // The dimming is a sibling of the panel, which would fade along inside it.
  assert_true(
    html.find("data-slot=\"sheet-backdrop\"").unwrap() <
    html.find("data-slot=\"sheet-panel\"").unwrap(),
  )
  let layer = html[:html.find("data-slot=\"sheet-backdrop\"").unwrap()].to_owned()
  assert_false(layer.contains("starting:opacity-0"))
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

///|
async test "Spinner: pure RGBA canvas ring with optional label" {
  let root = @UiTesting.mount_test_root(
    silent_root("SpinnerFacade", fn() {
      @UiKitComponents.spinner(label="Loading…", size=12, testid="sp")
    }),
    (),
  )
  root.settle()
  let html = root.html()
  assert_true(html.contains("data-slot=\"spinner-row\""))
  assert_true(html.contains("data-slot=\"spinner-indicator\""))
  assert_true(html.contains("data-slot=\"spinner-ring\""))
  assert_true(html.contains("Loading…"))
  root.dispose()
}

///|
async test "Field: wraps child control with label and error" {
  let root = @UiTesting.mount_test_root(
    silent_root("FieldFacade", fn() {
      @UiKitComponents.field(
        label="Email",
        error="Required",
        children=[@UiKitComponents.input(kind="email", testid="email-in")],
        testid="email-field",
      )
    }),
    (),
  )
  root.settle()
  let html = root.html()
  assert_true(html.contains("data-slot=\"field-root\""))
  assert_true(html.contains("Email"))
  assert_true(html.contains("Required"))
  assert_true(html.contains("data-testid=\"email-in\""))
  assert_true(html.contains("type=\"email\""))
  root.dispose()
}

///|
async test "EmptyState: icon, action button callback, and extra children" {
  let clicked : Ref[Int32] = Ref(0)
  let root = @UiTesting.mount_test_root(
    silent_root("EmptyFacade", fn() {
      @UiKitComponents.empty_state(
        title="No items",
        detail="Create one to start",
        icon=@Ui.ViewBuilder::make("ui:label").text_child("*"),
        action_label="Create",
        on_action=fn() { clicked.val += 1 },
        children=[@Ui.ViewBuilder::make("ui:label").text_child("Alt")],
        testid="empty",
      )
    }),
    (),
  )
  root.settle()
  let html = root.html()
  assert_true(html.contains("No items"))
  assert_true(html.contains("Create one to start"))
  assert_true(html.contains("Create"))
  assert_true(html.contains("Alt"))
  root.fire(@UiTesting.Locator::test_id("empty-action"), "click")
  root.settle()
  assert_eq(clicked.val, 1)
  root.dispose()
}
