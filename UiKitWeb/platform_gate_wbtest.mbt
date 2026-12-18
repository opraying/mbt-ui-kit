///|
test "is_available follows UiPlatform" {
  let web = @UiPlatform.PlatformInfo::new(Web)
  let mac = @UiPlatform.PlatformInfo::new(Macos)
  assert_true(@UiPlatform.with_info(web, fn() { is_available() }))
  assert_false(@UiPlatform.with_info(mac, fn() { is_available() }))
}
