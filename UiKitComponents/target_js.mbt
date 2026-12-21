///|
/// Kernel-local target predicate (`js`). Keeps `UiKitComponents` free of
/// `opraying/ui-core/UiPlatform` (Component Authoring Spec §7).
fn is_web_target() -> Bool {
  true
}
