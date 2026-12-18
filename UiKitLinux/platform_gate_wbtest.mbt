///|
test "is_available follows UiPlatform; native controls render nothing off-platform" {
  let own = @UiPlatform.PlatformInfo::new(Linux)
  let other = @UiPlatform.PlatformInfo::new(Macos)
  assert_true(@UiPlatform.with_info(own, fn() { is_available() }))
  assert_false(@UiPlatform.with_info(other, fn() { is_available() }))
  let on : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(own, fn() {
    gtk_button("OK")
  })
  assert_false(on.to_vnode() is Empty)
  let off : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(other, fn() {
    gtk_button("OK")
  })
  assert_true(off.to_vnode() is Empty)
}
