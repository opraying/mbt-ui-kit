///|
test "is_available follows UiPlatform; native controls render nothing off-platform" {
  let own = @UiPlatform.PlatformInfo::new(Ios)
  let other = @UiPlatform.PlatformInfo::new(Android)
  assert_true(@UiPlatform.with_info(own, fn() { is_available() }))
  assert_false(@UiPlatform.with_info(other, fn() { is_available() }))
  let on : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(own, fn() {
    ui_switch()
  })
  assert_false(on.to_vnode() is Empty)
  let off : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(other, fn() {
    ui_switch()
  })
  assert_true(off.to_vnode() is Empty)
  // iPadOS / tvOS / watchOS / visionOS report os ios (E1), so they count.
  let pad = @UiPlatform.PlatformInfo::new(Ios, idiom=Pad)
  assert_true(@UiPlatform.with_info(pad, fn() { is_available() }))
  let blur : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(other, fn() {
    ui_blur_view(
      children=[
        @Ui.ViewBuilder::make("ui:label").prop_str("text", "x").text_child("x"),
      ],
    )
  })
  assert_false(blur.to_vnode() is Empty)
}
