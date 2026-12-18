///|
test "is_available follows the watch idiom" {
  let watch = @UiPlatform.PlatformInfo::new(Ios, idiom=Watch)
  let phone = @UiPlatform.PlatformInfo::new(Ios)
  assert_true(@UiPlatform.with_info(watch, fn() { is_available() }))
  assert_false(@UiPlatform.with_info(phone, fn() { is_available() }))
  // Wear OS: the Android host refines the idiom to watch.
  let wear = @UiPlatform.PlatformInfo::new(Android, idiom=Watch)
  assert_true(@UiPlatform.with_info(wear, fn() { is_available() }))
}
