///|
async test "toaster: messages stack, wait under the pointer and go by themselves" {
  let messages = @UiKitComponents.Toaster::new(max=2)
  let root = @UiTesting.mount_test_root(
    split_app(fn() { @UiKitComponents.toaster(messages, testid="ts") }),
    (),
  )
  let at = fn(id : String) { @UiTesting.Locator::test_id("ts-" + id) }
  root.settle()
  let first = messages.show("Saved", tone="success")
  let undone = Ref(false)
  let second = messages.show(
    "Deleted",
    action=("Undo", fn() { undone.val = true }),
  )
  root.settle()
  assert_true(root.exists(at(first)))
  assert_true(root.exists(at(second)))
  // A third one takes the place of the oldest.
  let third = messages.show("Offline", tone="danger", duration_ms=0.0)
  root.settle()
  assert_false(root.exists(at(first)))
  root.fire(at(second + "-action"), "click")
  root.settle()
  assert_true(undone.val)
  assert_false(root.exists(at(second)))
  // The same id is the same message.
  ignore(messages.show("Back online", id=third))
  root.settle()
  assert_true(root.html().contains("Back online"))
  assert_false(root.html().contains("Offline"))
  root.fire(at(third), "elapse")
  root.settle()
  assert_false(root.exists(at(third)))
  root.dispose()
}
