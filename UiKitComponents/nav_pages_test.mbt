///|
async test "nav_pages: pages below stay, a page that left goes after its way out" {
  let stack = @Reactive.Graph::default_graph().signal(["list"])
  let back = fn() {
    let left = stack.peek().copy()
    ignore(left.pop())
    ignore(stack.set(left))
  }
  let root = @UiTesting.mount_test_root(
    split_app(fn() {
      @UiKitComponents.nav_pages(
        pages=fn() { stack.get() },
        page=fn(name) { @UiKitComponents.button("On " + name, testid=name) },
        on_back=back,
        testid="np",
      )
    }),
    (),
  )
  let at = fn(id : String) { @UiTesting.Locator::test_id(id) }
  let settle = async fn() {
    root.fire(at("np"), "elapse")
    root.settle()
  }
  root.settle()
  ignore(stack.set(["list", "item"]))
  root.settle()
  settle()
  assert_true(root.exists(at("list")))
  assert_true(root.exists(at("item")))
  root.fire_value(at("np"), "layout", "0,0,400,300")
  // Not far enough, and slowly.
  root.fire_value(at("np"), "pan_start", "0,0,20,0,20,0,0.1,0,1")
  root.fire_value(at("np"), "pan_end", "0,0,60,0,60,0,0.1,0,1")
  root.settle()
  settle()
  assert_eq(stack.peek(), ["list", "item"])
  // A flick.
  root.fire_value(at("np"), "pan_start", "0,0,20,0,20,0,1.5,0,1")
  root.fire_value(at("np"), "pan_end", "0,0,60,0,60,0,1.5,0,1")
  root.settle()
  assert_eq(stack.peek(), ["list"])
  assert_true(root.exists(at("item")))
  settle()
  assert_false(root.exists(at("item")))
  assert_true(root.exists(at("list")))
  root.dispose()
}
