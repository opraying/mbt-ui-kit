///|
/// Spec v11 §0.3: the three ways to hold a stateful value (`Bind::signal`,
/// `Bind::of` in an Effect UI component, or no bind) on the bag pilots.

///|
fn stars_on(html : String) -> Int32 {
  html.split("★").count() - 1
}

///|
async test "Bind::signal: Rating writes the caller's signal and follows it" {
  let rating = @Reactive.Graph::default_graph().signal(2)
  let log : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "SignalRating",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(h, _) {
      @UiKitComponents.rating(
        h,
        value=@Ui.Bind::signal(rating),
        on_change=fn(v) { log.push("change:\{v}") },
        testid="r",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  assert_eq(stars_on(root.html()), 2)
  root.fire(@UiTesting.Locator::test_id("r-4"), "click")
  root.settle()
  assert_eq(rating.peek(), 4)
  assert_eq(log, ["change:4"])
  assert_eq(stars_on(root.html()), 4)
  // The owner writes the signal: the instance follows without a parent render.
  ignore(rating.set(1))
  root.settle()
  assert_eq(stars_on(root.html()), 1)
  root.dispose()
}

///|
async test "Bind::of: Rating in an Effect UI component goes through the update" {
  let dispatch : Ref[(Int32) -> Unit] = Ref(fn(_) { () })
  let app : @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] = @Ui.UiComp::make(
    "TeaRating",
    init=fn(ctx) { ctx.set(3) },
    // The owner clamps to 1..=4: the component shows what the model holds.
    update=fn(ctx, v) { ctx.set(if v > 4 { 4 } else { v }) },
    view=fn(h, model) {
      @UiKitComponents.rating(
        h,
        value=@Ui.Bind::of(model, fn(v) { (dispatch.val)(v) }),
        testid="r",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  dispatch.val = fn(v) { root.send(v) }
  root.settle()
  assert_eq(stars_on(root.html()), 3)
  root.fire(@UiTesting.Locator::test_id("r-2"), "click")
  root.settle()
  assert_eq(stars_on(root.html()), 2)
  root.fire(@UiTesting.Locator::test_id("r-5"), "click")
  root.settle()
  assert_eq(stars_on(root.html()), 4)
  root.dispose()
}

///|
async test "no bind: Slider keeps its value; a new initial from the owner re-seeds it" {
  let changes : Array[Double] = []
  let app : @Ui.UiComp[Unit, Double, Double, @Ui.NoEnv] = @Ui.UiComp::make(
    "OwnSlider",
    init=fn(ctx) { ctx.set(10.0) },
    update=fn(ctx, v) { ctx.set(v) },
    view=fn(h, start) {
      @UiKitComponents.slider(
        h,
        initial=start,
        on_change=fn(v) { changes.push(v) },
        testid="s",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  assert_true(root.html().contains("aria-valuenow=\"10\""))
  root.press_key(@UiTesting.Locator::test_id("s"), "ArrowRight")
  root.settle()
  assert_eq(changes, [11.0])
  assert_true(root.html().contains("aria-valuenow=\"11\""))
  root.send(50.0)
  root.settle()
  assert_true(root.html().contains("aria-valuenow=\"50\""))
  root.dispose()
}

///|
async test "Bind::signal: TokenInput tokens and draft live in the caller's signals" {
  let tokens = @Reactive.Graph::default_graph().signal(["a"])
  let draft = @Reactive.Graph::default_graph().signal("")
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "SignalTokens",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(h, _) {
      @UiKitComponents.token_input(
        h,
        tokens=@Ui.Bind::signal(tokens),
        value=@Ui.Bind::signal(draft),
        testid="t",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let field = @UiTesting.Locator::test_id("t-field")
  root.fire_value(field, "input", "b")
  root.settle()
  assert_eq(draft.peek(), "b")
  root.press_key(field, "Enter")
  root.settle()
  assert_eq(tokens.peek(), ["a", "b"])
  assert_eq(draft.peek(), "")
  assert_true(root.text().contains("b"))
  // Owner edits: the chips follow the signal.
  ignore(tokens.set(["z"]))
  root.settle()
  assert_true(root.text().contains("z"))
  assert_false(root.text().contains("a"))
  root.dispose()
}

///|
async test "Bind::of: Styled Slider takes a direct set-value (host ChangeNum), snapped and clamped" {
  let dispatch : Ref[(Double) -> Unit] = Ref(fn(_) { () })
  let app : @Ui.UiComp[Unit, Double, Double, @Ui.NoEnv] = @Ui.UiComp::make(
    "SetValueSlider",
    init=fn(ctx) { ctx.set(20.0) },
    update=fn(ctx, v) { ctx.set(v) },
    view=fn(h, model) {
      @UiKitComponents.slider(
        h,
        value=@Ui.Bind::of(model, fn(v) { (dispatch.val)(v) }),
        testid="s",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  dispatch.val = fn(v) { root.send(v) }
  root.settle()
  let s = @UiTesting.Locator::test_id("s")
  root.fire_value(s, "change", "88.4")
  root.settle()
  assert_eq(root.model(), 88.0)
  root.fire_value(s, "change", "250")
  root.settle()
  assert_eq(root.model(), 100.0)
  root.fire_value(s, "change", "not-a-number")
  root.settle()
  assert_eq(root.model(), 100.0)
  root.dispose()
}
