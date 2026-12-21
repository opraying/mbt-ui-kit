///|
/// macOS-idiomatic declarative components (`opraying/ui-kit/macos`).

///|
/// Whether this platform module applies to the running platform (macOS).
/// Every function here can be imported and called on every platform; off
/// this platform its native controls render nothing (an empty node).
pub fn is_available() -> Bool {
  @UiPlatform.is_macos()
}

///|
/// Spacer matching macOS traffic-light button width (`76px` default).
/// Renders nothing off macOS, where there are no traffic lights.
pub fn[Msg, R] traffic_light_spacer(
  width~ : Double = 76.0,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  let mut b = @Ui.ViewBuilder::make("ui:vstack")
    .prop_num("width", width)
    .prop_str("class", "h-full shrink-0")
  match key {
    Some(k) if !k.is_empty() => b = b.key(k)
    _ => ()
  }
  match testid {
    Some(t) if !t.is_empty() =>
      b = b.attr("data-testid", t).prop_str("testid", t)
    _ => ()
  }
  b.children([])
}

///|
/// macOS 26 Liquid Glass container (`NSGlassEffectView` with `NSVisualEffectView` fallback).
pub fn[Msg, R] glass_panel(
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  corner_radius~ : Double = 16.0,
  padding~ : Double = 16.0,
  gap~ : Double = 12.0,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKitSystem.glass_view(
    children~,
    corner_radius~,
    padding~,
    gap~,
    key?,
    testid?,
  )
}

///|
/// Native AppKit bezel push button (`NSBezelStyle::glass` on macOS 26+).
pub fn[Msg, R] native_button(
  label : String,
  on_press? : () -> Unit,
  bezel~ : @UiKitSystem.NativeBezel = Glass,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKitSystem.button(label, on_press?, bezel~, size~, key?, testid?)
}

///|
/// Native AppKit `NSSwitch`.
pub fn[Msg, R] native_switch(
  checked? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_change? : (Bool) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKitSystem.switch(checked?, initial~, on_change?, size~, key?, testid?)
}

///|
/// Native AppKit continuous `NSSlider`.
pub fn[Msg, R] native_slider(
  value? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  on_change? : (Double) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKitSystem.slider(
    value?,
    initial~,
    min~,
    max~,
    on_change?,
    size~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
/// Native AppKit `NSProgressIndicator` bar.
pub fn[Msg, R] native_progress(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate~ : Bool = false,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKitSystem.progress(
    value?,
    min~,
    max~,
    indeterminate~,
    size~,
    width?,
    grow~,
    key?,
    testid?,
  )
}
