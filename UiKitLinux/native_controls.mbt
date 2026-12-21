///|
/// Standalone Linux GTK4 / Libadwaita native controls exported from `opraying/ui-kit/linux` (`verx/linux`).

///|
pub fn[Msg, R] gtk_button(
  label : String,
  on_press? : () -> Unit,
  bezel~ : @UiKitSystem.NativeBezel = Push,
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
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] gtk_switch(
  checked? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_change? : (Bool) -> Unit,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !is_available() {
    return @Ui.ViewNode::empty()
  }
  @UiKitSystem.switch(checked?, initial~, on_change?, disabled~, key?, testid?)
}

///|
pub fn[Msg, R] gtk_check_button(
  label : String,
  checked? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_change? : (Bool) -> Unit,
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
    disabled~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] gtk_scale(
  value? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  on_change? : (Double) -> Unit,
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
    disabled~,
    width?,
    grow~,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] gtk_spin_button(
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
pub fn[Msg, R] gtk_drop_down(
  items : ArrayView[(String, String)],
  title~ : String = "",
  on_select? : (String) -> Unit,
  disabled~ : Bool = false,
  width? : Double,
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
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] gtk_search_entry(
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
pub fn[Msg, R] gtk_entry(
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
pub fn[Msg, R] gtk_password_entry(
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
pub fn[Msg, R] gtk_progress_bar(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate~ : Bool = false,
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
    width?,
    grow~,
    key?,
    testid?,
  )
}
