///|
test "is_available follows UiPlatform; native controls render nothing off-platform" {
  let own = @UiPlatform.PlatformInfo::new(Android)
  let other = @UiPlatform.PlatformInfo::new(Ios)
  assert_true(@UiPlatform.with_info(own, fn() { is_available() }))
  assert_false(@UiPlatform.with_info(other, fn() { is_available() }))
  let on : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(own, fn() {
    android_button("OK")
  })
  assert_false(on.to_vnode() is Empty)
  let off : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(other, fn() {
    android_button("OK")
  })
  assert_true(off.to_vnode() is Empty)
}
