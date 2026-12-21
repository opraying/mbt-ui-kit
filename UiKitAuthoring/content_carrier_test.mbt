///|
/// The default content carrier (`pack_content` without `key`) is one
/// process-wide key for every application `Msg` type; the box is re-typed
/// on the way out. These tests pin the invariant that makes the re-type
/// sound: a packed message only reaches the clawback of the container that
/// packed it, and a position that changes its content `Msg` type is
/// switched by `key` (a remount), never reconciled in place.

///|
fn[M] carrier_button(tid : String, msg : M) -> @Ui.ViewNode[M, @Ui.NoEnv] {
  @UiKitAuthoring.slot_el("ui:row_button", "carrier-btn", "", testid=tid)
  .on_ex("click", fn(_) { Some(msg) })
  .text_child(tid)
}

///|
async test "content carrier: containers with different content Msg types decode side by side" {
  let log : Array[String] = []
  let app : @Ui.UiComp[Unit, Int32, String, @Ui.NoEnv] = @Ui.UiComp::make(
    "CarrierSideBySide",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) {
      log.push(msg)
      // Re-render on every message: the carrier must survive re-renders.
      ctx.set(ctx.model() + 1)
    },
    view=fn(_, _) {
      @Ui.ViewNode::fragment([
        @UiKitAuthoring.card(children=[carrier_button("int-btn", 7)]).map(fn(
          i,
        ) {
          "int:\{i}"
        }),
        @UiKitAuthoring.card(children=[carrier_button("str-btn", "hi")]),
        @UiKitAuthoring.card(children=[carrier_button("bool-btn", true)]).map(fn(
          b,
        ) {
          "bool:\{b}"
        }),
      ])
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  for _ in 0..<2 {
    root.fire(@UiTesting.Locator::test_id("int-btn"), "click")
    root.settle()
    root.fire(@UiTesting.Locator::test_id("str-btn"), "click")
    root.settle()
    root.fire(@UiTesting.Locator::test_id("bool-btn"), "click")
    root.settle()
  }
  assert_eq(log, ["int:7", "hi", "bool:true", "int:7", "hi", "bool:true"])
  root.dispose()
}

///|
async test "content carrier: a position switching content Msg type by key remounts and decodes" {
  let log : Array[String] = []
  let flip : Ref[() -> Unit] = Ref(fn() { () })
  let app : @Ui.UiComp[Unit, Bool, String, @Ui.NoEnv] = @Ui.UiComp::make(
    "CarrierSwitchByKey",
    init=fn(ctx) { ctx.set(true) },
    update=fn(ctx, msg) {
      if msg == "flip" {
        ctx.set(!ctx.model())
      } else {
        log.push(msg)
        ctx.set(ctx.model())
      }
    },
    view=fn(_, ints) {
      if ints {
        @UiKitAuthoring.card(
          children=[carrier_button("slot-btn", 1)],
          key="int-card",
        ).map(fn(i) { "int:\{i}" })
      } else {
        @UiKitAuthoring.card(
          children=[carrier_button("slot-btn", "s")],
          key="str-card",
        ).map(fn(s) { "str:" + s })
      }
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  flip.val = fn() { root.send("flip") }
  root.settle()
  let btn = @UiTesting.Locator::test_id("slot-btn")
  root.fire(btn, "click")
  root.settle()
  (flip.val)()
  root.settle()
  root.fire(btn, "click")
  root.settle()
  (flip.val)()
  root.settle()
  root.fire(btn, "click")
  root.settle()
  assert_eq(log, ["int:1", "str:s", "int:1"])
  root.dispose()
}
