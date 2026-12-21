///|
/// §6.6 indicator gaps: Meter (HTML meter tones), Rating, PageIndicator.
fn indicators_app(
  log : Ref[Array[String]],
) -> @Ui.UiComp[Unit, Unit, Bool, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "IndicatorsApp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(h, _m) {
      h
      .el("ui:vstack")
      .children([
        @UiKitComponents.meter(h, value=0.5, label="Disk", testid="m-plain"),
        // optimum high: value in the high region is good, low region danger
        @UiKitComponents.meter(
          h,
          value=90.0,
          max=100.0,
          low=20.0,
          high=80.0,
          optimum=100.0,
          testid="m-good",
        ),
        @UiKitComponents.meter(
          h,
          value=50.0,
          max=100.0,
          low=20.0,
          high=80.0,
          optimum=100.0,
          testid="m-warn",
        ),
        @UiKitComponents.meter(
          h,
          value=10.0,
          max=100.0,
          low=20.0,
          high=80.0,
          optimum=100.0,
          testid="m-danger",
        ),
        @UiKitComponents.rating(
          h,
          initial=2,
          label="Stars",
          on_change=fn(v) { log.val.push("rate:\{v}") },
          testid="rate",
        ),
        @UiKitComponents.rating(
          h,
          initial=4,
          read_only=true,
          on_change=fn(v) { log.val.push("ro:\{v}") },
          testid="rate-ro",
        ),
        @UiKitComponents.page_indicator(
          h,
          count=3,
          page=1,
          on_change=fn(p) { log.val.push("page:\{p}") },
          testid="dots",
        ),
      ])
    },
  )
}

///|
async test "§6.6 Meter / Rating / PageIndicator: tones, stars, dots, change" {
  let log : Ref[Array[String]] = Ref([])
  let root = @UiTesting.mount_test_root(indicators_app(log), ())
  root.settle()
  let html = root.html()
  for
    t in [
      ("m-plain", "neutral"),
      ("m-good", "good"),
      ("m-warn", "warn"),
      ("m-danger", "danger"),
    ] {
    // The meter root carries data-state before its id; take the nearest
    // root opening tag preceding this testid.
    let at = html.find("id=\"\{t.0}\"").unwrap()
    let pre = html[:at].to_owned()
    let open = pre.rev_find("data-slot=\"meter-root\"").unwrap()
    assert_true(
      pre[open:].has_prefix("data-slot=\"meter-root\" data-state=\"\{t.1}\""),
      msg="tone of \{t.0}",
    )
  }
  assert_true(html.contains("aria-valuenow=\"90\""))
  assert_true(root.text().contains("Disk"))
  // Rating: 2 of 5 on; press star 4; read-only ignores presses.
  assert_eq(html.split("★").count() - 1, 2 + 4)
  root.fire(@UiTesting.Locator::test_id("rate-4"), "click")
  root.fire(@UiTesting.Locator::test_id("rate-ro-1"), "click")
  // PageIndicator: active dot ignores presses, others emit their index.
  root.fire(@UiTesting.Locator::test_id("dots-1"), "click")
  root.fire(@UiTesting.Locator::test_id("dots-2"), "click")
  root.settle()
  assert_eq(log.val, ["rate:4", "page:2"])
  let after = root.html()
  assert_true(after.contains("aria-label=\"Page 3 of 3\""))
  assert_true(after.contains("aria-readonly=\"true\""))
  root.dispose()
}
