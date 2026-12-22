///|
/// Portable standalone OS-native system controls (`opraying/ui-kit/UiKitSystem`).
/// Emits canonical `ui:*` ViewNodes with `ChromeMode::System`, single-channel
/// `Unit` callbacks, `Bind[T]` state binding, and zero `ui-native` dependency.

///|
fn[Msg, R] apply_system_identity(
  builder : @Ui.ViewBuilder[Msg, R],
  key : String?,
  testid : String?,
  ref_ : @Ui.ElemRef[Unit]?,
  tooltip : String?,
  disabled : Bool?,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = builder
  match key {
    Some(k) if !k.is_empty() => b = b.key(k)
    _ => ()
  }
  match testid {
    Some(id) if !id.is_empty() =>
      b = b.attr("data-testid", id).prop_str("testid", id)
    _ => ()
  }
  match ref_ {
    Some(r) => b = b.ref_(r)
    None => ()
  }
  match tooltip {
    Some(t) => b = b.attr("title", t).prop_str("tooltip", t)
    None => ()
  }
  match disabled {
    Some(d) => b = b.bool_attr("disabled", d).prop_bool("disabled", d)
    None => ()
  }
  b
}

///|
fn[Msg, R] apply_system_layout(
  builder : @Ui.ViewBuilder[Msg, R],
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = builder
  match width {
    Some(v) => b = b.prop_num("width", v)
    None => ()
  }
  match height {
    Some(v) => b = b.prop_num("height", v)
    None => ()
  }
  match min_width {
    Some(v) => b = b.prop_num("min_width", v)
    None => ()
  }
  match max_width {
    Some(v) => b = b.prop_num("max_width", v)
    None => ()
  }
  match min_height {
    Some(v) => b = b.prop_num("min_height", v)
    None => ()
  }
  match max_height {
    Some(v) => b = b.prop_num("max_height", v)
    None => ()
  }
  match grow {
    Some(g) => b = b.prop_bool("grow", g)
    None => ()
  }
  match flex_grow {
    Some(v) => b = b.prop_num("flex_grow", v)
    None => ()
  }
  match flex_shrink {
    Some(v) => b = b.prop_num("flex_shrink", v)
    None => ()
  }
  b
}

///|
fn[Msg, R] apply_unit_event(
  builder : @Ui.ViewBuilder[Msg, R],
  event_name : String,
  on_unit : (() -> Unit)?,
  disabled : Bool?,
) -> @Ui.ViewBuilder[Msg, R] {
  let is_dis = disabled.unwrap_or(false)
  match on_unit {
    Some(cb) if !is_dis =>
      builder.on_ex(event_name, fn(_) {
        cb()
        None
      })
    _ => builder
  }
}

///|
fn[Msg, T, R] apply_payload_event(
  builder : @Ui.ViewBuilder[Msg, R],
  event_name : String,
  extract : (@Ui.DomEventPayload) -> T?,
  on_unit : ((T) -> Unit)?,
  disabled : Bool?,
) -> @Ui.ViewBuilder[Msg, R] {
  let is_dis = disabled.unwrap_or(false)
  match on_unit {
    Some(cb) if !is_dis =>
      builder.on_ex(event_name, fn(p) {
        match extract(p) {
          Some(v) => cb(v)
          None => ()
        }
        None
      })
    _ => builder
  }
}

///|
fn[Msg, R] apply_bind_bool(
  builder : @Ui.ViewBuilder[Msg, R],
  prop_name : String,
  event_name : String,
  bind : @Ui.Bind[Bool]?,
  initial : Bool,
  on_change : ((Bool) -> Unit)?,
  disabled : Bool?,
) -> (@Ui.ViewBuilder[Msg, R], Bool) {
  let cur = match bind {
    Some(bn) => bn.peek()
    None => initial
  }
  let mut b = builder.prop_bool(prop_name, cur)
  match bind {
    Some(bn) if bn.signal_id() is Some(_) =>
      b = b.dyn_attr("ui_prop:" + prop_name, fn() {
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
    match (bind, on_change) {
      (Some(bn), Some(cb)) =>
        b = b.on_ex(event_name, fn(p) {
          let v = p.checked()
          bn.set(v)
          cb(v)
          None
        })
      (Some(bn), None) =>
        b = b.on_ex(event_name, fn(p) {
          bn.set(p.checked())
          None
        })
      (None, Some(cb)) =>
        b = b.on_ex(event_name, fn(p) {
          cb(p.checked())
          None
        })
      (None, None) => ()
    }
  }
  (b, cur)
}

///|
fn[Msg, R] apply_bind_num(
  builder : @Ui.ViewBuilder[Msg, R],
  prop_name : String,
  event_name : String,
  bind : @Ui.Bind[Double]?,
  initial : Double,
  on_change : ((Double) -> Unit)?,
  disabled : Bool?,
) -> @Ui.ViewBuilder[Msg, R] {
  let cur = match bind {
    Some(bn) => bn.peek()
    None => initial
  }
  let mut b = builder.prop_num(prop_name, cur)
  match bind {
    Some(bn) if bn.signal_id() is Some(_) =>
      b = b.dyn_attr("ui_num:" + prop_name, fn() { bn.get().to_string() })
    _ => ()
  }
  let is_dis = disabled.unwrap_or(false)
  if !is_dis {
    match (bind, on_change) {
      (Some(bn), Some(cb)) =>
        b = b.on_ex(event_name, fn(p) {
          match @UiHostCore.parse_double_wire(p.value()) {
            Some(v) => {
              bn.set(v)
              cb(v)
            }
            None => ()
          }
          None
        })
      (Some(bn), None) =>
        b = b.on_ex(event_name, fn(p) {
          match @UiHostCore.parse_double_wire(p.value()) {
            Some(v) => bn.set(v)
            None => ()
          }
          None
        })
      (None, Some(cb)) =>
        b = b.on_ex(event_name, fn(p) {
          match @UiHostCore.parse_double_wire(p.value()) {
            Some(v) => cb(v)
            None => ()
          }
          None
        })
      (None, None) => ()
    }
  }
  b
}

///|
fn[Msg, R] apply_bind_str(
  builder : @Ui.ViewBuilder[Msg, R],
  prop_name : String,
  event_name : String,
  bind : @Ui.Bind[String]?,
  initial : String,
  on_change : ((String) -> Unit)?,
  disabled : Bool?,
) -> @Ui.ViewBuilder[Msg, R] {
  let cur = match bind {
    Some(bn) => bn.peek()
    None => initial
  }
  let mut b = builder.prop_str(prop_name, cur)
  match bind {
    Some(bn) if bn.signal_id() is Some(_) =>
      b = b.dyn_attr("ui_prop:" + prop_name, fn() { bn.get() })
    _ => ()
  }
  let is_dis = disabled.unwrap_or(false)
  if !is_dis {
    match (bind, on_change) {
      (Some(bn), Some(cb)) =>
        b = b.on_ex(event_name, fn(p) {
          let v = p.value()
          bn.set(v)
          cb(v)
          None
        })
      (Some(bn), None) =>
        b = b.on_ex(event_name, fn(p) {
          bn.set(p.value())
          None
        })
      (None, Some(cb)) =>
        b = b.on_ex(event_name, fn(p) {
          cb(p.value())
          None
        })
      (None, None) => ()
    }
  }
  b
}

///|
/// Standalone OS-native push / glass / toolbar / accent button.
pub fn[Msg, R] button(
  title : String,
  on_press? : () -> Unit,
  bezel~ : SystemBezel = Automatic,
  size? : SystemControlSize,
  symbol? : String,
  tint? : ColorToken,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  macos? : MacosButtonProps,
  windows? : WindowsButtonProps,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Button.tag())
    .attr("role", "button")
    .attr("aria-label", title)
    .prop_str("title", title)
    .prop_str("chrome", system_chrome_wire(Button(bezel.to_fabric()), size))
  b = apply_unit_event(b, "click", on_press, disabled)
  b = apply_macos_button(b, macos)
  b = apply_windows_button(b, windows)
  match bezel.to_variant_token() {
    Some(v) => b = b.prop_str("variant", v)
    None => ()
  }
  match symbol {
    Some(s) => b = b.prop_str("symbol", s)
    None => ()
  }
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(
      b,
      width?,
      height?,
      min_width?,
      max_width?,
      min_height?,
      max_height?,
      grow?,
      flex_grow?,
      flex_shrink?,
    ),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.text_child(title)
}

///|
/// Standalone OS-native checkbox.
pub fn[Msg, R] checkbox(
  title : String,
  checked? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_change? : (Bool) -> Unit,
  size? : SystemControlSize,
  tint? : ColorToken,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let b0 = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Checkbox.tag())
    .attr("role", "checkbox")
    .attr("aria-label", title)
    .prop_str("title", title)
    .prop_str("chrome", system_chrome_wire(Checkbox, size))
  let (b1, cur) = apply_bind_bool(
    b0, "checked", "change", checked, initial, on_change, disabled,
  )
  let mut b = b1.attr("aria-checked", if cur { "true" } else { "false" })
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.text_child(title)
}

///|
/// Standalone OS-native toggle switch.
pub fn[Msg, R] switch(
  checked? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_change? : (Bool) -> Unit,
  title? : String,
  size? : SystemControlSize,
  tint? : ColorToken,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let b0 = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Switch.tag())
    .attr("role", "switch")
    .prop_str("chrome", system_chrome_wire(Switch, size))
  let (b1, cur) = apply_bind_bool(
    b0, "checked", "change", checked, initial, on_change, disabled,
  )
  let mut b = b1.attr("aria-checked", if cur { "true" } else { "false" })
  match title {
    Some(t) if !t.is_empty() => b = b.attr("aria-label", t).prop_str("title", t)
    _ => ()
  }
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  match title {
    Some(t) if !t.is_empty() => b.text_child(t)
    _ => b.to_node()
  }
}

///|
/// Standalone OS-native segmented control.
pub fn[Msg, R] segmented(
  items : ArrayView[(String, String)],
  selected? : @Ui.Bind[String],
  initial~ : String = "",
  on_change? : (String) -> Unit,
  size? : SystemControlSize,
  tint? : ColorToken,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let b0 = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Segmented.tag())
    .attr("role", "radiogroup")
    .prop_str("items", @UiHostCore.encode_items(items))
    .prop_str("chrome", system_chrome_wire(Segmented, size))
  let mut b = apply_bind_str(
    b0, "selected", "change", selected, initial, on_change, disabled,
  )
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, min_width?, max_width?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.to_node()
}

///|
/// Standalone OS-native range slider.
pub fn[Msg, R] slider(
  value? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  on_change? : (Double) -> Unit,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  step? : Double,
  size? : SystemControlSize,
  tint? : ColorToken,
  disabled? : Bool,
  width? : Double,
  min_width? : Double,
  max_width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let b0 = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Slider.tag())
    .attr("role", "slider")
    .prop_num("min", min)
    .prop_num("max", max)
    // The track takes the design's accent, as an app's accent colour would.
    .prop_str("class", "accent-primary")
    .prop_str("chrome", system_chrome_wire(Slider, size))
  let mut b = apply_bind_num(
    b0, "num_value", "change", value, initial, on_change, disabled,
  )
  match step {
    Some(s) => b = b.prop_num("step", s)
    None => ()
  }
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, min_width?, max_width?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.to_node()
}

///|
/// Standalone OS-native progress bar.
pub fn[Msg, R] progress(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate~ : Bool = false,
  size? : SystemControlSize,
  tint? : ColorToken,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Progress.tag())
    .attr("role", "progressbar")
    .prop_num("min", min)
    .prop_num("max", max)
    .prop_bool("indeterminate", indeterminate)
    .prop_str("chrome", system_chrome_wire(Progress, size))
  match value {
    Some(v) => b = b.prop_num("num_value", v)
    None => ()
  }
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    None,
  )
  b.to_node()
}

///|
/// Standalone reactive OS-native progress bar updating via signal binding.
pub fn[Msg, R] dyn_progress(
  value : () -> Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate? : () -> Bool,
  size? : SystemControlSize,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Progress.tag())
    .attr("role", "progressbar")
    .prop_num("min", min)
    .prop_num("max", max)
    .prop_str("chrome", system_chrome_wire(Progress, size))
    .dyn_attr("ui_num:num_value", fn() { value().to_string() })
  match indeterminate {
    Some(ind) =>
      b = b.dyn_attr("ui_prop:indeterminate", fn() {
        if ind() {
          "true"
        } else {
          "false"
        }
      })
    None => b = b.prop_bool("indeterminate", false)
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    None,
  )
  b.to_node()
}

///|
/// Standalone OS-native spinner / activity indicator.
pub fn[Msg, R] activity_indicator(
  animating~ : Bool = true,
  size? : SystemControlSize,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  progress(indeterminate=animating, size?, key?, testid?)
}

///|
/// Standalone OS-native single-line text field.
pub fn[Msg, R] text_field(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  on_change? : (String) -> Unit,
  placeholder? : String,
  on_submit? : (String) -> Unit,
  on_key_down? : (String) -> Unit,
  size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  ios? : IosTextFieldProps,
  android? : AndroidTextFieldProps,
) -> @Ui.ViewNode[Msg, R] {
  let b0 = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::TextField.tag())
    .attr("role", "textbox")
    .prop_str("chrome", system_chrome_wire(SearchField, size))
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
  match placeholder {
    Some(ph) if !ph.is_empty() =>
      b = b.attr("placeholder", ph).prop_str("placeholder", ph)
    _ => ()
  }
  match on_key_down {
    Some(cb) =>
      b = b.on_key_down(fn(k) {
        cb(k)
        None
      })
    None => ()
  }
  b = apply_ios_text_field(b, ios)
  b = apply_android_text_field(b, android)
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, min_width?, max_width?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.to_node()
}

///|
/// Standalone OS-native search field.
pub fn[Msg, R] search_field(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  on_change? : (String) -> Unit,
  placeholder? : String,
  on_submit? : (String) -> Unit,
  on_key_down? : (String) -> Unit,
  size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  ios? : IosTextFieldProps,
  android? : AndroidTextFieldProps,
) -> @Ui.ViewNode[Msg, R] {
  let b0 = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::SearchField.tag())
    .attr("role", "searchbox")
    .prop_str("chrome", system_chrome_wire(SearchField, size))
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
  match placeholder {
    Some(ph) if !ph.is_empty() =>
      b = b.attr("placeholder", ph).prop_str("placeholder", ph)
    _ => ()
  }
  match on_key_down {
    Some(cb) =>
      b = b.on_key_down(fn(k) {
        cb(k)
        None
      })
    None => ()
  }
  b = apply_ios_text_field(b, ios)
  b = apply_android_text_field(b, android)
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, min_width?, max_width?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.to_node()
}

///|
/// Standalone OS-native popup / dropdown menu button.
pub fn[Msg, R] menu_button(
  title : String,
  items : ArrayView[(String, String)],
  on_select? : (String) -> Unit,
  bezel~ : SystemBezel = Automatic,
  size? : SystemControlSize,
  symbol? : String,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::MenuButton.tag())
    .attr("role", "button")
    .attr("aria-label", title)
    .prop_str("title", title)
    .prop_str("items", @UiHostCore.encode_items(items))
    .prop_str("chrome", system_chrome_wire(PopUp, size))
  b = apply_payload_event(
    b,
    "select",
    fn(p) { Some(p.value()) },
    on_select,
    disabled,
  )
  match bezel.to_variant_token() {
    Some(v) => b = b.prop_str("variant", v)
    None => ()
  }
  match symbol {
    Some(s) => b = b.prop_str("symbol", s)
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.text_child(title)
}

///|
/// Standalone anchored popover on the OS popover material (no arrow).
pub fn[Msg, R] popover(
  open? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_open_change? : (Bool) -> Unit,
  title? : String,
  symbol? : String,
  bezel~ : SystemBezel = Automatic,
  anchor_width? : Double,
  width? : Double,
  height? : Double,
  surface~ : SurfaceToken = Popover,
  corner_radius~ : Double = 10.0,
  disabled? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let state : Ref[Bool] = Ref(
    match open {
      Some(bn) => bn.peek()
      None => initial
    },
  )
  let set_open = fn(next : Bool) {
    state.val = next
    match open {
      Some(bn) => bn.set(next)
      None => ()
    }
    match on_open_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let mut b = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Popover.tag())
    .attr("role", "dialog")
    .prop_bool("open", state.val)
  match open {
    Some(bn) if bn.signal_id() is Some(_) =>
      b = b.dyn_attr("ui_prop:open", fn() {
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
    b = b
      .on_ex("click", fn(_) {
        let cur = match open {
          Some(bn) => bn.peek()
          None => state.val
        }
        set_open(!cur)
        None
      })
      .on_ex("dismiss", fn(_) {
        set_open(false)
        None
      })
  }
  match title {
    Some(t) => b = b.attr("aria-label", t).prop_str("title", t)
    Option::None => ()
  }
  match symbol {
    Some(s) => b = b.prop_str("symbol", s)
    Option::None => ()
  }
  match bezel.to_variant_token() {
    Some(v) => b = b.prop_str("variant", v)
    Option::None => ()
  }
  match anchor_width {
    Some(aw) => b = b.prop_num("anchor_width", aw)
    Option::None => ()
  }
  b = apply_system_identity(
    apply_full_layout(b, width?, height?, surface~, corner_radius~),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.children(children)
}

///|
/// Standalone OS-native pull-to-refresh control.
pub fn[Msg, R] refresh_control(
  refreshing? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  on_refresh? : () -> Unit,
  title? : String,
  tint? : ColorToken,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let cur = match refreshing {
    Some(bn) => bn.peek()
    None => initial
  }
  let mut b : @Ui.ViewBuilder[Msg, R] = @Ui.ViewBuilder::make(
    @UiHostCore.NativeKind::RefreshControl.tag(),
  ).prop_bool("checked", cur)
  match refreshing {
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
  b = b.on_ex("refresh", fn(_) {
    match refreshing {
      Some(bn) => bn.set(true)
      None => ()
    }
    match on_refresh {
      Some(cb) => cb()
      None => ()
    }
    None
  })
  match title {
    Some(t) => b = b.prop_str("title", t)
    Option::None => ()
  }
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    Option::None => ()
  }
  b = apply_system_identity(
    b,
    key,
    testid,
    Option::None,
    Option::None,
    Option::None,
  )
  b.children([])
}

///|
/// Standalone OS-native hyperlink button.
pub fn[Msg, R] link(
  title : String,
  href~ : String,
  on_navigate? : (String) -> Unit,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let on_press : (() -> Unit)? = match on_navigate {
    Some(cb) => Some(fn() { cb(href) })
    None => None
  }
  button(title, on_press?, disabled?, key?, testid?)
}
