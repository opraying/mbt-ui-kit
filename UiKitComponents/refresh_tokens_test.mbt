///|
fn ptr_app(log : Ref[Array[String]]) -> @Ui.UiComp[Unit, Unit, Bool, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "PtrApp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(h, _m) {
      h
      .el("ui:vstack")
      .children([
        @UiKitComponents.pull_to_refresh(
          h,
          title="Syncing",
          indicator="inline",
          on_refresh=fn() { log.val.push("refresh") },
          children=[@Ui.ViewBuilder::make("ui:label").text_child("Feed body")],
          testid="ptr",
        ),
        @UiKitComponents.pull_to_refresh(
          h,
          indicator="native",
          refreshing=true,
          children=[@Ui.ViewBuilder::make("ui:label").text_child("Native")],
          testid="ptr-native",
        ),
        @UiKitComponents.pull_to_refresh(
          h,
          disabled=true,
          on_refresh=fn() { log.val.push("disabled-refresh") },
          testid="ptr-off",
        ),
      ])
    },
  )
}

///|
async test "§6.6 PullToRefresh: native control, refresh once, inline status" {
  let log : Ref[Array[String]] = Ref([])
  let root = @UiTesting.mount_test_root(ptr_app(log), ())
  root.settle()
  assert_true(root.text().contains("Feed body"))
  let html = root.html()
  assert_true(html.contains("<ui:scroll data-slot=\"ptr-root\""))
  assert_true(html.contains("<ui:refresh_control data-slot=\"ptr-control\""))
  // Disabled: no refresh control at all; native indicator: no inline row.
  assert_false(root.exists(@UiTesting.Locator::test_id("ptr-off-control")))
  assert_false(html.contains("ptr-status"))
  // A pull (host `refresh` event) commits refreshing=true and emits once;
  // a second pull while refreshing is ignored.
  root.fire(@UiTesting.Locator::test_id("ptr-control"), "refresh")
  root.settle()
  root.fire(@UiTesting.Locator::test_id("ptr-control"), "refresh")
  root.settle()
  assert_eq(log.val, ["refresh"])
  let after = root.html()
  assert_true(after.contains("aria-busy=\"true\""))
  // indicator="inline" shows the status row with the title.
  assert_true(after.contains("data-slot=\"ptr-status\""))
  assert_true(root.text().contains("Syncing"))
  root.dispose()
}

///|
fn tokens_app(
  log : Ref[Array[String]],
) -> @Ui.UiComp[Unit, Unit, Bool, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "TokensApp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(h, _m) {
      @UiKitComponents.token_input(
        h,
        initial_tokens=["alpha", "beta"],
        placeholder="Add tag",
        on_add=fn(t) { log.val.push("add:\{t}") },
        on_remove=fn(t) { log.val.push("remove:\{t}") },
        testid="tags",
      )
    },
  )
}

///|
async test "§6.6 TokenInput: comma / Enter add, × / Backspace remove, no dupes" {
  let log : Ref[Array[String]] = Ref([])
  let root = @UiTesting.mount_test_root(tokens_app(log), ())
  root.settle()
  let field = @UiTesting.Locator::test_id("tags-field")
  assert_true(root.text().contains("alpha"))
  // Placeholder only while there are no tokens.
  assert_false(root.html().contains("placeholder=\"Add tag\""))
  root.fire_value(field, "input", "gamma,")
  root.settle()
  root.fire_value(field, "input", "alpha,")
  root.settle()
  root.fire_value(field, "input", "delta")
  root.press_key(field, "Enter")
  root.settle()
  assert_eq(log.val, ["add:gamma", "add:delta"])
  for t in ["alpha", "beta", "gamma", "delta"] {
    assert_true(root.text().contains(t), msg="missing \{t}")
  }
  // × on the first chip, then Backspace on the empty draft drops the last.
  root.fire(@UiTesting.Locator::test_id("tags-remove-0"), "click")
  root.settle()
  root.press_key(field, "Backspace")
  root.settle()
  assert_eq(log.val, ["add:gamma", "add:delta", "remove:alpha", "remove:delta"])
  assert_false(root.text().contains("alpha"))
  assert_true(root.text().contains("gamma"))
  root.dispose()
}

///|
test "§6.6 agent commands: PullToRefresh refresh, TokenInput add / remove" {
  let ptr = @spec.PropBag::of([("refreshing", Bool(false))])
  let out = @UiKitAuthoring.bag_command("PullToRefresh", ptr, "refresh", "").unwrap()
  assert_eq(out.events.length(), 1)
  assert_eq(out.events[0].0, "refresh")
  let busy = @spec.PropBag::of([("refreshing", Bool(true))])
  let again = @UiKitAuthoring.bag_command("PullToRefresh", busy, "refresh", "").unwrap()
  assert_eq(again.events.length(), 0)
  let tags = @spec.PropBag::of([
    ("tokens", @UiKitAuthoring.encode_str_array(["a"])),
  ])
  let add = @UiKitAuthoring.bag_command("TokenInput", tags, "add", " b ").unwrap()
  assert_eq(add.result, "b")
  assert_eq(add.events[0].0, "add")
  let dup = @UiKitAuthoring.bag_command("TokenInput", tags, "add", "a").unwrap()
  assert_eq(dup.events.length(), 0)
  let rm = @UiKitAuthoring.bag_command("TokenInput", tags, "remove", "a").unwrap()
  assert_eq(rm.events[0].0, "remove")
  assert_true(
    @UiKitAuthoring.bag_command("TokenInput", tags, "add", "  ") is Err(_),
  )
  // "add" stays unsupported on other components.
  assert_true(@UiKitAuthoring.bag_command("Input", tags, "add", "x") is Err(_))
}
