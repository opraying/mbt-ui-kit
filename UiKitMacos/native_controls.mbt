///|
/// Standalone AppKit native controls exported from `opraying/ui-kit/macos` (`verx/macos`).
/// Delegates standalone OS-native controls directly to `opraying/ui-kit/UiKitSystem`.

///|
pub fn[Msg, R] ns_button(
  label : String,
  on_press? : () -> Unit,
  bezel~ : @UiKitSystem.NativeBezel = Push,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  width? : Double,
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
    size~,
    tint?,
    disabled~,
    width?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_glass_button(
  label : String,
  on_press? : () -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  width? : Double,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.button(
    label,
    on_press?,
    bezel=Glass,
    size~,
    tint?,
    disabled~,
    width?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_toolbar_button(
  label : String,
  on_press? : () -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.button(
    label,
    on_press?,
    bezel=Toolbar,
    size~,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_switch(
  checked? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_change? : (Bool) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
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
    size~,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_checkbox(
  label : String,
  checked? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_change? : (Bool) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.checkbox(
    label,
    checked?,
    initial~,
    on_change?,
    size~,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_radio(
  label : String,
  selected? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_select? : () -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.radio(
    label,
    selected?,
    initial~,
    on_select?,
    size~,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_slider(
  value? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  on_change? : (Double) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  width? : Double,
  grow~ : Bool = false,
  disabled~ : Bool = false,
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
    size~,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_segmented(
  items : ArrayView[(String, String)],
  selected? : @Ui.Bind[String],
  initial~ : String = "",
  on_change? : (String) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  width? : Double,
  disabled~ : Bool = false,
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
    size~,
    disabled~,
    width?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_pop_up_button(
  items : ArrayView[(String, String)],
  title~ : String = "",
  on_select? : (String) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  width? : Double,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  let eff_title = if !title.is_empty() {
    title
  } else if items.length() > 0 {
    items[0].1
  } else {
    ""
  }
  @UiKitSystem.menu_button(
    eff_title,
    items,
    on_select?,
    size~,
    disabled~,
    width?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_search_field(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  placeholder~ : String = "Search",
  on_change? : (String) -> Unit,
  on_submit? : (String) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  width? : Double,
  grow~ : Bool = false,
  disabled~ : Bool = false,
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
    size~,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_text_field(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  placeholder~ : String = "",
  on_change? : (String) -> Unit,
  on_submit? : (String) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  width? : Double,
  grow~ : Bool = false,
  disabled~ : Bool = false,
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
    size~,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_secure_field(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  placeholder~ : String = "Password",
  on_change? : (String) -> Unit,
  on_submit? : (String) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
  width? : Double,
  grow~ : Bool = false,
  disabled~ : Bool = false,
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
    size~,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_stepper(
  value? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  on_change? : (Double) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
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
    size~,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_progress_indicator(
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
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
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

///|
pub fn[Msg, R] ns_date_picker(
  epoch_ms? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  mode~ : @UiKitSystem.NativeDateMode = Date,
  on_change? : (Double) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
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
    size~,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_color_well(
  hex? : @Ui.Bind[String],
  initial~ : String = "#0a84ff",
  on_change? : (String) -> Unit,
  size~ : @UiKitSystem.NativeControlSize = Regular,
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
    size~,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ns_glass_effect_view(
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  corner_radius~ : Double = 16.0,
  padding~ : Double = 16.0,
  gap~ : Double = 12.0,
  width? : Double,
  height? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKitSystem.glass_view(
    children~,
    corner_radius~,
    padding~,
    gap~,
    width?,
    height?,
    grow~,
    key?,
    testid?,
  )
}
