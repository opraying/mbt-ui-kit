///|
/// Stateful facade props take `@Ui.Bind` + `initial` (bound through
/// `Bind::signal` / `Bind::of`, or unbound with component-held state),
/// and content messages reach the app without a content key.

///|
fn bind_root(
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
fn bind_txt(s : String) -> @Ui.ViewNode[Unit, @Ui.NoEnv] {
  @Ui.ViewBuilder::make("ui:label").prop_str("text", s).text_child(s)
}

///|
async test "Dialog: Bind::signal gets false written on Close; unbound keeps its own state" {
  let open = @Reactive.Graph::default_graph().signal(true)
  let log : Array[String] = []
  let root = @UiTesting.mount_test_root(
    bind_root("DialogBindModes", fn() {
      @Ui.ViewNode::fragment([
        @UiKitComponents.dialog(
          bind_txt("bound-body"),
          open=@Ui.Bind::signal(open),
          title="Bound",
          on_close=fn(_) { log.push("bound-close") },
          testid="db",
        ),
        @UiKitComponents.dialog(
          bind_txt("free-body"),
          initial=true,
          title="Free",
          on_close=fn(_) { log.push("free-close") },
          testid="df",
        ),
      ])
    }),
    (),
  )
  root.settle()
  assert_true(root.html().contains("bound-body"))
  assert_true(root.html().contains("free-body"))
  // Bound: the dialog writes `false` through the bind itself.
  root.fire(@UiTesting.Locator::test_id("db-close"), "click")
  root.settle()
  assert_false(open.peek())
  assert_false(root.html().contains("bound-body"))
  ignore(open.set(true))
  root.settle()
  assert_true(root.html().contains("bound-body"))
  // Unbound: Escape closes the component-held state.
  root.press_key(@UiTesting.Locator::test_id("df"), "Escape")
  root.settle()
  assert_false(root.html().contains("free-body"))
  assert_true(root.html().contains("bound-body"))
  assert_eq(log, ["bound-close", "free-close"])
  root.dispose()
}

///|
async test "Dialog: Return submits and leaves closing to the app" {
  let log : Array[String] = []
  let root = @UiTesting.mount_test_root(
    bind_root("DialogSubmit", fn() {
      @UiKitComponents.dialog(
        bind_txt("rename-body"),
        initial=true,
        title="Rename",
        on_submit=fn(_) { log.push("submit") },
        testid="dr",
      )
    }),
    (),
  )
  root.settle()
  root.press_key(@UiTesting.Locator::test_id("dr"), "Enter")
  root.settle()
  assert_eq(log, ["submit"])
  assert_true(root.html().contains("rename-body"))
  // Return on the Close button is that button's press.
  root.press_key(@UiTesting.Locator::test_id("dr-close"), "Enter")
  root.settle()
  assert_eq(log, ["submit"])
  root.dispose()
}

///|
async test "Collapsible: Bind::signal and unbound modes toggle from the trigger" {
  let open = @Reactive.Graph::default_graph().signal(false)
  let changes : Array[String] = []
  let root = @UiTesting.mount_test_root(
    bind_root("CollapsibleBindModes", fn() {
      @Ui.ViewNode::fragment([
        @UiKitComponents.collapsible(
          "Bound",
          open=@Ui.Bind::signal(open),
          content=bind_txt("bound-inner"),
          on_change=fn(v, _) { changes.push("bound:\{v}") },
          testid="cb",
        ),
        @UiKitComponents.collapsible(
          "Free",
          content=bind_txt("free-inner"),
          on_change=fn(v, _) { changes.push("free:\{v}") },
          testid="cf",
        ),
      ])
    }),
    (),
  )
  root.settle()
  assert_false(root.html().contains("bound-inner"))
  assert_false(root.html().contains("free-inner"))
  root.fire(@UiTesting.Locator::test_id("cb-trigger"), "click")
  root.settle()
  assert_true(open.peek())
  assert_true(root.html().contains("bound-inner"))
  // The caller's signal drives the bound one from outside too.
  ignore(open.set(false))
  root.settle()
  assert_false(root.html().contains("bound-inner"))
  root.fire(@UiTesting.Locator::test_id("cf-trigger"), "click")
  root.settle()
  assert_true(root.html().contains("free-inner"))
  root.fire(@UiTesting.Locator::test_id("cf-trigger"), "click")
  root.settle()
  assert_false(root.html().contains("free-inner"))
  assert_eq(changes, ["bound:true", "free:true", "free:false"])
  root.dispose()
}

///|
async test "Collapsible: Bind::of follows the model snapshot through the setter" {
  let sender : Ref[(Bool) -> Unit] = Ref(fn(_) { () })
  let app : @Ui.UiComp[Unit, Bool, Bool, @Ui.NoEnv] = @Ui.UiComp::make(
    "CollapsibleBindOf",
    init=fn(ctx) { ctx.set(false) },
    update=fn(ctx, v) { ctx.set(v) },
    view=fn(_, model) {
      @UiKitComponents.collapsible(
        "Model",
        open=@Ui.Bind::of(model, fn(v) { (sender.val)(v) }),
        content=@Ui.ViewBuilder::make("ui:label")
          .prop_str("text", "model-inner")
          .text_child("model-inner"),
        testid="cm",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  sender.val = fn(v) { root.send(v) }
  root.settle()
  assert_false(root.html().contains("model-inner"))
  root.fire(@UiTesting.Locator::test_id("cm-trigger"), "click")
  root.settle()
  assert_true(root.html().contains("model-inner"))
  root.fire(@UiTesting.Locator::test_id("cm-trigger"), "click")
  root.settle()
  assert_false(root.html().contains("model-inner"))
  root.dispose()
}

///|
async test "Popover: unbound trigger toggles; Bind::signal gets false on Escape" {
  let open = @Reactive.Graph::default_graph().signal(true)
  let root = @UiTesting.mount_test_root(
    bind_root("PopoverBindModes", fn() {
      @Ui.ViewNode::fragment([
        @UiKitComponents.popover(
          trigger=bind_txt("free-trigger"),
          content=bind_txt("free-panel"),
          testid="pf",
        ),
        @UiKitComponents.popover(
          open=@Ui.Bind::signal(open),
          trigger=bind_txt("bound-trigger"),
          content=bind_txt("bound-panel"),
          testid="pb",
        ),
      ])
    }),
    (),
  )
  root.settle()
  assert_false(root.html().contains("free-panel"))
  assert_true(root.html().contains("bound-panel"))
  root.fire(@UiTesting.Locator::test_id("pf-trigger-wrap"), "click")
  root.settle()
  assert_true(root.html().contains("free-panel"))
  root.fire(@UiTesting.Locator::test_id("pf-overlay"), "dismiss")
  root.settle()
  assert_false(root.html().contains("free-panel"))
  root.press_key(@UiTesting.Locator::test_id("pb-overlay"), "Escape")
  root.settle()
  assert_false(open.peek())
  assert_false(root.html().contains("bound-panel"))
  root.dispose()
}

///|
/// A clickable element emitting `msg` (stands in for a content widget).
fn bind_button(tid : String, msg : String) -> @Ui.ViewNode[String, @Ui.NoEnv] {
  @UiKitAuthoring.slot_el("ui:row_button", "bind-btn", "", testid=tid)
  .on_ex("click", fn(_) { Some(msg) })
  .text_child(tid)
}

///|
async test "Dialog content: a reactive_dyn widget's messages reach the app without a key across re-renders" {
  let open = @Reactive.Graph::default_graph().signal(true)
  let tick = @Reactive.Graph::default_graph().signal(0)
  let log : Array[String] = []
  let app : @Ui.UiComp[Unit, Int32, String, @Ui.NoEnv] = @Ui.UiComp::make(
    "DynInDialog",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) {
      if msg == "bump" {
        ctx.set(ctx.model() + 1)
      } else {
        log.push(msg)
        ctx.set(ctx.model())
      }
    },
    view=fn(h, n) {
      h
      .el("ui:vstack")
      .children([
        h.text("n=\{n}"),
        bind_button("bump", "bump"),
        @UiKitComponents.dialog(
          @Ui.ViewNode::fragment([
            bind_button("plain", "plain"),
            @Ui.reactive_dyn(
              fn() { bind_button("dyn", "dyn:\{tick.get()}") },
              key="dyn",
            ),
          ]),
          open=@Ui.Bind::signal(open),
          testid="dd",
        ),
      ])
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  root.fire(@UiTesting.Locator::test_id("dyn"), "click")
  root.settle()
  for _ in 0..<3 {
    root.fire(@UiTesting.Locator::test_id("bump"), "click")
    root.settle()
  }
  assert_true(root.text().contains("n=3"))
  // The reactive_dyn instance is retained with its mount-time emit chain;
  // its messages still decode after three parent re-renders.
  root.fire(@UiTesting.Locator::test_id("dyn"), "click")
  root.settle()
  ignore(tick.set(1))
  root.settle()
  root.fire(@UiTesting.Locator::test_id("dyn"), "click")
  root.settle()
  root.fire(@UiTesting.Locator::test_id("plain"), "click")
  root.settle()
  assert_eq(log, ["dyn:0", "dyn:0", "dyn:1", "plain"])
  root.dispose()
}
