///|
test "is_available follows UiPlatform; native controls render nothing off-platform" {
  let own = @UiPlatform.PlatformInfo::new(Macos)
  let other = @UiPlatform.PlatformInfo::new(Windows)
  assert_true(@UiPlatform.with_info(own, fn() { is_available() }))
  assert_false(@UiPlatform.with_info(other, fn() { is_available() }))
  let on : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(own, fn() {
    ns_button("OK")
  })
  assert_false(on.to_vnode() is Empty)
  let off : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(other, fn() {
    ns_button("OK")
  })
  assert_true(off.to_vnode() is Empty)
  // Containers keep their children everywhere (the host falls back to a
  // plain surface where the native material is missing).
  let glass : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(other, fn() {
    ns_glass_effect_view(
      children=[
        @Ui.ViewBuilder::make("ui:label").prop_str("text", "x").text_child("x"),
      ],
    )
  })
  assert_false(glass.to_vnode() is Empty)
  let spacer : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiPlatform.with_info(other, fn() {
    traffic_light_spacer()
  })
  assert_true(spacer.to_vnode() is Empty)
}
