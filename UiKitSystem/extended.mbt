///|
/// Extended standalone OS-native system controls (`radio`, `stepper`,
/// `secure_field`, `text_area`, `date_picker`, `color_well`, `glass_view`).

///|
fn[Msg, R] custom_system_builder(
  kind : String,
  chrome : String,
  size : SystemControlSize,
  tint : ColorToken?,
  disabled : Bool?,
  width : Double?,
  height : Double?,
  grow : Bool?,
  key : String?,
  testid : String?,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Custom(kind).tag())
    .prop_str("chrome", chrome)
    .prop_str("nativeControlSize", size.to_wire())
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    None,
    None,
    disabled,
  )
}

///|
/// Standalone OS-native radio button.
pub fn[Msg, R] radio(
  label : String,
  selected? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_select? : () -> Unit,
  size? : SystemControlSize,
  tint? : ColorToken,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let eff_sz = size.unwrap_or(Regular)
  let cur = match selected {
    Some(bn) => bn.peek()
    None => initial
  }
  let mut b = custom_system_builder(
      "radio",
      "system:radio",
      eff_sz,
      tint,
      disabled,
      width,
      height,
      None,
      key,
      testid,
    )
    .prop_str("title", label)
    .prop_bool("checked", cur)
  match selected {
    Some(bn) if bn.signal_id() is Some(_) =>
      b = b.dyn_attr("ui_prop:checked", fn() {
        if bn.get() {
          "true"
        } else {
          "false"
        }
      })
    _ => ()
  }
  let is_dis = disabled.unwrap_or(false)
  if !is_dis {
    b = b.on_ex("click", fn(_) {
      match selected {
        Some(bn) => bn.set(true)
        None => ()
      }
      match on_select {
        Some(cb) => cb()
        None => ()
      }
      None
    })
  }
  b.to_node()
}

///|
/// Standalone OS-native numeric stepper.
pub fn[Msg, R] stepper(
  value? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  on_change? : (Double) -> Unit,
  size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let eff_sz = size.unwrap_or(Regular)
  let b0 = custom_system_builder(
      "stepper",
      "system:stepper",
      eff_sz,
      None,
      disabled,
      width,
      height,
      None,
      key,
      testid,
    )
    .prop_num("min", min)
    .prop_num("max", max)
    .prop_num("step", step)
  apply_bind_num(b0, "num_value", "change", value, initial, on_change, disabled).to_node()
}

///|
/// Standalone OS-native secure password field.
pub fn[Msg, R] secure_field(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  placeholder~ : String = "Password",
  on_change? : (String) -> Unit,
  on_submit? : (String) -> Unit,
  size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  tooltip? : String,
  ios? : IosTextFieldProps,
  android? : AndroidTextFieldProps,
) -> @Ui.ViewNode[Msg, R] {
  let b0 = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::TextField.tag())
    .attr("role", "textbox")
    .prop_str("chrome", system_chrome_wire(SearchField, size))
    .prop_bool("__secure", true)
  let mut b = apply_bind_str(
    b0, "value", "input", value, initial, on_change, disabled,
  )
  b = apply_payload_event(
    b,
    "submit",
    fn(p) { Some(p.value()) },
    on_submit,
    disabled,
  )
  if !placeholder.is_empty() {
    b = b.attr("placeholder", placeholder).prop_str("placeholder", placeholder)
  }
  b = apply_ios_text_field(b, ios)
  b = apply_android_text_field(b, android)
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    None,
    tooltip,
    disabled,
  )
  b.to_node()
}

///|
/// Standalone OS-native multi-line text area.
pub fn[Msg, R] text_area(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  placeholder~ : String = "",
  on_change? : (String) -> Unit,
  size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let eff_sz = size.unwrap_or(Regular)
  let mut b0 = custom_system_builder(
    "text_area",
    "system:textarea",
    eff_sz,
    None,
    disabled,
    width,
    height,
    grow,
    key,
    testid,
  ).prop_bool("multiline", true)
  if !placeholder.is_empty() {
    b0 = b0.prop_str("placeholder", placeholder)
  }
  apply_bind_str(b0, "value", "input", value, initial, on_change, disabled).to_node()
}

///|
/// Standalone OS-native date/time picker.
pub fn[Msg, R] date_picker(
  epoch_ms? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  mode~ : NativeDateMode = Date,
  on_change? : (Double) -> Unit,
  size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let eff_sz = size.unwrap_or(Regular)
  let b0 = custom_system_builder(
      "date_picker",
      "system:datepicker",
      eff_sz,
      None,
      disabled,
      width,
      height,
      None,
      key,
      testid,
    )
    .prop_str("dateMode", mode.to_wire())
    .prop_num("dateModeCode", mode.to_code())
  apply_bind_num(
    b0, "num_value", "change", epoch_ms, initial, on_change, disabled,
  ).to_node()
}

///|
/// Standalone OS-native color well.
pub fn[Msg, R] color_well(
  hex? : @Ui.Bind[String],
  initial~ : String = "#0a84ff",
  on_change? : (String) -> Unit,
  size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let eff_sz = size.unwrap_or(Regular)
  let b0 = custom_system_builder(
    "color_well",
    "system:colorwell",
    eff_sz,
    None,
    disabled,
    width,
    height,
    None,
    key,
    testid,
  )
  apply_bind_str(b0, "value", "change", hex, initial, on_change, disabled).to_node()
}

///|
/// Native OS translucency / Liquid Glass material container.
pub fn[Msg, R] glass_view(
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  corner_radius~ : Double = 16.0,
  padding~ : Double = 16.0,
  gap~ : Double = 12.0,
  material~ : String = "regular",
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  custom_view_node(
    "glass_view",
    props=[("chrome", Str("system:glass")), ("material", Str(material))],
    spacing=gap,
    padding=@UiHostCore.Insets::all(padding),
    corner_radius~,
    width?,
    height?,
    grow?,
    key?,
    testid?,
    children~,
  )
}
