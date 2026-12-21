///|
/// Standalone iOS UIKit native controls exported from `opraying/ui-kit/ios` (`verx/ios`).
/// Delegates standalone OS-native controls directly to `opraying/ui-kit/UiKitSystem`.

///|
pub fn[Msg, R] ui_button(
  label : String,
  on_press? : () -> Unit,
  bezel~ : @UiKitSystem.NativeBezel = Plain,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.button(
    label,
    on_press?,
    bezel~,
    tint?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_filled_button(
  label : String,
  on_press? : () -> Unit,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.button(
    label,
    on_press?,
    bezel=Filled,
    tint?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_tinted_button(
  label : String,
  on_press? : () -> Unit,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.button(
    label,
    on_press?,
    bezel=Tinted,
    tint?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_switch(
  checked? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_change? : (Bool) -> Unit,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.switch(
    checked?,
    initial~,
    on_change?,
    tint?,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_slider(
  value? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  on_change? : (Double) -> Unit,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.slider(
    value?,
    initial~,
    min~,
    max~,
    on_change?,
    tint?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_segmented_control(
  items : ArrayView[(String, String)],
  selected? : @Ui.Bind[String],
  initial~ : String = "",
  on_change? : (String) -> Unit,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.segmented(
    items,
    selected?,
    initial~,
    on_change?,
    tint?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_stepper(
  value? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  on_change? : (Double) -> Unit,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.stepper(
    value?,
    initial~,
    min~,
    max~,
    step~,
    on_change?,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_search_bar(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  placeholder~ : String = "Search",
  on_change? : (String) -> Unit,
  on_submit? : (String) -> Unit,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.search_field(
    value?,
    initial~,
    placeholder~,
    on_change?,
    on_submit?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_text_field(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  placeholder~ : String = "",
  on_change? : (String) -> Unit,
  on_submit? : (String) -> Unit,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.text_field(
    value?,
    initial~,
    placeholder~,
    on_change?,
    on_submit?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_secure_field(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  placeholder~ : String = "Password",
  on_change? : (String) -> Unit,
  on_submit? : (String) -> Unit,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.secure_field(
    value?,
    initial~,
    placeholder~,
    on_change?,
    on_submit?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_progress_view(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  tint? : @UiKitSystem.ColorToken,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.progress(
    value?,
    min~,
    max~,
    tint?,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_activity_indicator(
  animating~ : Bool = true,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.activity_indicator(animating~, key?, testid?)
}

///|
pub fn[Msg, R] ui_date_picker(
  epoch_ms? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  mode~ : @UiKitSystem.NativeDateMode = Date,
  on_change? : (Double) -> Unit,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.date_picker(
    epoch_ms?,
    initial~,
    mode~,
    on_change?,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_color_well(
  hex? : @Ui.Bind[String],
  initial~ : String = "#0a84ff",
  on_change? : (String) -> Unit,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.color_well(
    hex?,
    initial~,
    on_change?,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ui_blur_view(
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
