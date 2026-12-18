///|
/// Standalone Android native widget controls exported from `opraying/ui-kit/android` (`verx/android`).

///|
pub fn[Msg, R] android_button(
  label : String,
  on_press? : Msg,
  on_click? : () -> Unit,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.button(
    label,
    on_press?,
    on_click?,
    bezel=Filled,
    tint?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
    id~,
  )
}

///|
pub fn[Msg, R] android_switch(
  checked~ : Bool = false,
  on_change? : (Bool) -> Msg,
  on_toggle? : (Bool) -> Unit,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.switch_toggle(
    checked~,
    on_change?,
    on_toggle?,
    tint?,
    disabled~,
    key?,
    testid?,
    id~,
  )
}

///|
pub fn[Msg, R] android_checkbox(
  label : String,
  checked~ : Bool = false,
  on_change? : (Bool) -> Msg,
  on_toggle? : (Bool) -> Unit,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.checkbox(
    label,
    checked~,
    on_change?,
    on_toggle?,
    tint?,
    disabled~,
    key?,
    testid?,
    id~,
  )
}

///|
pub fn[Msg, R] android_radio_button(
  label : String,
  selected~ : Bool = false,
  on_select? : Msg,
  on_click? : () -> Unit,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.radio(
    label,
    selected~,
    on_select?,
    on_click?,
    tint?,
    disabled~,
    key?,
    testid?,
    id~,
  )
}

///|
pub fn[Msg, R] android_seek_bar(
  value~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  on_change? : (Double) -> Msg,
  on_value? : (Double) -> Unit,
  tint? : @UiKitSystem.ColorToken,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.slider(
    value~,
    min~,
    max~,
    on_change?,
    on_value?,
    tint?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
    id~,
  )
}

///|
pub fn[Msg, R] android_spinner(
  items : ArrayView[(String, String)],
  title~ : String = "",
  on_select? : (String) -> Msg,
  on_pick? : (String) -> Unit,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.popup_select(
    items,
    title~,
    on_select?,
    on_pick?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
    id~,
  )
}

///|
pub fn[Msg, R] android_edit_text(
  value~ : String = "",
  placeholder~ : String = "",
  on_edit? : (String) -> Msg,
  on_change? : (String) -> Unit,
  on_submit? : (String) -> Msg,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.text_field(
    value~,
    placeholder~,
    on_edit?,
    on_change?,
    on_submit?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
    id~,
  )
}

///|
pub fn[Msg, R] android_search_view(
  value~ : String = "",
  placeholder~ : String = "Search",
  on_edit? : (String) -> Msg,
  on_change? : (String) -> Unit,
  on_submit? : (String) -> Msg,
  disabled~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.search_field(
    value~,
    placeholder~,
    on_edit?,
    on_change?,
    on_submit?,
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
    id~,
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
  id~ : String = "",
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
    id~,
  )
}
