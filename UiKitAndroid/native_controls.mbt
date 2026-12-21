///|
/// Standalone Android native widget controls exported from `opraying/ui-kit/android` (`verx/android`).

///|
pub fn[Msg, R] android_button(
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
pub fn[Msg, R] android_switch(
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
pub fn[Msg, R] android_checkbox(
  label : String,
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
  @UiKitSystem.checkbox(
    label,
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
pub fn[Msg, R] android_radio_button(
  label : String,
  selected? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_select? : () -> Unit,
  tint? : @UiKitSystem.ColorToken,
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
    tint?,
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] android_seek_bar(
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
pub fn[Msg, R] android_spinner(
  items : ArrayView[(String, String)],
  title~ : String = "",
  on_select? : (String) -> Unit,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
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
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] android_edit_text(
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
pub fn[Msg, R] android_search_view(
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
pub fn[Msg, R] android_progress_bar(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate~ : Bool = false,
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
    indeterminate~,
    tint?,
    width?,
    grow~,
    key?,
    testid?,
  )
}
