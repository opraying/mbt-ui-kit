///|
async test "a Field with an error tells it to whatever control is in it" {
  let error = @Reactive.Graph::default_graph().signal("")
  let root = @UiTesting.mount_test_root(
    silent_root("FieldError", fn() {
      @Ui.reactive_dyn(key="field", fn() {
        @UiKitComponents.field(label="Password", error=error.get(), children=[
          @UiKitComponents.secure_field(testid="pw"),
        ])
      })
    }),
    (),
  )
  root.settle()
  assert_false(root.html().contains("aria-invalid=\"true\""))
  assert_true(
    root.html().contains("group-aria-invalid/field:border-destructive"),
  )
  ignore(error.set("At least eight characters"))
  root.settle()
  assert_true(root.html().contains("aria-invalid=\"true\""))
  root.dispose()
}
