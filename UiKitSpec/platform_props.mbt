///|
/// Per-platform prop objects (`macos={…}`, `ios={…}`, …): fields one platform
/// understands, ignored everywhere else. The guest (MoonBit `UiKitSystem` or
/// the generated `verx/native` TS) sends a field to the host only when the
/// app runs on the bag's platform, under the field's `wire` prop name.
#derive(Eq, Debug)
pub(all) struct PlatformPropSpec {
  /// The bag key: one of `platform_bag_keys`.
  platform : String
  /// camelCase field name inside the bag (TS) / snake_case in MoonBit.
  name : String
  ty : ValueType
  /// The host `CustomProp` name the field is sent as.
  wire : String
  doc : String
}

///|
/// Bag keys in canonical order: the six OS keys, then the desktop / mobile
/// rule (`@UiPlatform.is_desktop`).
pub let platform_bag_keys : Array[String] = [
  "ios", "android", "macos", "windows", "linux", "web", "desktop", "mobile",
]

///|
/// TS union types referenced by `Structured(…)` platform props, as
/// `(name, union)`; codegen declares them once.
pub let platform_prop_ts_types : Array[(String, String)] = [
  (
    "IosKeyboardType", "\"default\" | \"email\" | \"number\" | \"decimal\" | \"phone\" | \"url\"",
  ),
  ("AndroidImeAction", "\"done\" | \"next\" | \"search\" | \"go\" | \"send\""),
]

///|
fn pp(
  platform : String,
  name : String,
  wire : String,
  doc : String,
  ty~ : ValueType = Text,
) -> PlatformPropSpec {
  { platform, name, ty, wire, doc, }
}

///|
let ios_text_field_props : Array[PlatformPropSpec] = [
  pp(
    "ios", "textContentType", "iosTextContentType", "UITextContentType (e.g. \"username\", \"password\", \"oneTimeCode\", \"emailAddress\") for AutoFill",
  ),
  pp(
    "ios",
    "keyboardType",
    "iosKeyboardType",
    "Software keyboard layout",
    ty=Structured("IosKeyboardType"),
  ),
]

///|
let android_text_field_props : Array[PlatformPropSpec] = [
  pp(
    "android", "autofillHints", "androidAutofillHints", "View.setAutofillHints, comma-separated (e.g. \"username\", \"password\", \"emailAddress\", \"smsOTPCode\")",
  ),
  pp(
    "android",
    "imeAction",
    "androidImeAction",
    "Soft keyboard Enter action (EditorInfo.IME_ACTION_*)",
    ty=Structured("AndroidImeAction"),
  ),
]

///|
/// `(native control js_name, its platform props)`.
let native_platform_props_table : Array[(String, Array[PlatformPropSpec])] = [
  (
    "NativeButton",
    [
      pp(
        "macos", "keyEquivalent", "macosKeyEquivalent", "NSButton.keyEquivalent: \"\\r\" = default button (Return), \"\\u{1b}\" = cancel (Esc), or a character",
      ),
      pp(
        "macos", "keyModifiers", "macosKeyModifiers", "Modifiers for keyEquivalent, \"+\"-joined: command, shift, option, control",
      ),
      pp(
        "windows", "accessKey", "windowsAccessKey", "UIElement.AccessKey: the Alt key tip that invokes the button (e.g. \"S\")",
      ),
    ],
  ),
  ("NativeTextField", [..ios_text_field_props, ..android_text_field_props]),
  ("NativeSearchField", [..ios_text_field_props, ..android_text_field_props]),
  ("NativeSecureField", [ios_text_field_props[0], ..android_text_field_props]),
]

///|
/// The per-platform props a native control (`js_name`) accepts.
pub fn native_platform_props(js_name : String) -> Array[PlatformPropSpec] {
  for pair in native_platform_props_table {
    if pair.0 == js_name {
      return pair.1
    }
  }
  []
}

///|
pub fn NativeControlSpec::platform_props(
  self : NativeControlSpec,
) -> Array[PlatformPropSpec] {
  native_platform_props(self.js_name)
}

///|
/// The bag keys this control accepts, in `platform_bag_keys` order.
pub fn NativeControlSpec::platform_bags(
  self : NativeControlSpec,
) -> Array[String] {
  let props = self.platform_props()
  platform_bag_keys.filter(fn(k) { props.iter().any(fn(p) { p.platform == k }) })
}

///|
/// The fields of one bag.
pub fn NativeControlSpec::platform_bag(
  self : NativeControlSpec,
  platform : String,
) -> Array[PlatformPropSpec] {
  self.platform_props().filter(fn(p) { p.platform == platform })
}
