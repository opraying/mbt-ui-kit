///|
/// Spec v11 §0.3 on the typed `Switch`: an Effect UI component binds the
/// model value with `Bind::of`; the click goes through `update`.
async test "Switch Bind::of: a click dispatches and the model decides" {
  let dispatch : Ref[(Bool) -> Unit] = Ref(fn(_) { () })
  let changes : Array[Bool] = []
  let locked = Ref(false)
  let app : @Ui.UiComp[Unit, Bool, Bool, @Ui.NoEnv] = @Ui.UiComp::make(
    "TeaSwitch",
    init=fn(ctx) { ctx.set(false) },
    update=fn(ctx, next) {
      ctx.set(if locked.val { ctx.model() } else { next })
    },
    view=fn(h, on) {
      @UiKitAuthoring.switch(
        h,
        checked=@Ui.Bind::of(on, fn(v) { (dispatch.val)(v) }),
        on_change=fn(v, _) { changes.push(v) },
        testid="sw",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  dispatch.val = fn(v) { root.send(v) }
  root.settle()
  let sw = @UiTesting.Locator::test_id("sw")
  assert_true(root.html().contains("aria-checked=\"false\""))
  root.fire(sw, "click")
  root.settle()
  assert_true(root.html().contains("aria-checked=\"true\""))
  // The owner refuses: the switch keeps showing the model value.
  locked.val = true
  root.fire(sw, "click")
  root.settle()
  assert_true(root.html().contains("aria-checked=\"true\""))
  assert_eq(changes, [true, false])
  root.dispose()
}
