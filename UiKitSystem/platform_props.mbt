///|
/// macOS-only button props (`macos=` on `button`): sent to the host only
/// when the app runs on macOS. Wire names follow
/// `@UiKitSpec.native_platform_props("NativeButton")`.
#derive(Eq, Debug)
pub(all) struct MacosButtonProps {
  /// `NSButton.keyEquivalent`: `"\r"` makes it the default button (Return),
  /// `"\u{1b}"` the cancel button (Esc), or a character such as `"s"`.
  key_equivalent : String?
  /// Modifiers for `key_equivalent`, `"+"`-joined: `command`, `shift`,
  /// `option`, `control` (e.g. `"command+shift"`).
  key_modifiers : String?
}

///|
pub fn MacosButtonProps::new(
  key_equivalent? : String,
  key_modifiers? : String,
) -> MacosButtonProps {
  { key_equivalent, key_modifiers, }
}

///|
/// iOS software keyboard layout (`UIKeyboardType`).
#derive(Eq, Debug)
pub(all) enum IosKeyboardType {
  Default
  Email
  Number
  Decimal
  Phone
  Url
}

///|
pub fn IosKeyboardType::to_wire(self : IosKeyboardType) -> String {
  match self {
    Default => "default"
    Email => "email"
    Number => "number"
    Decimal => "decimal"
    Phone => "phone"
    Url => "url"
  }
}

///|
/// iOS-only text field props (`ios=` on `text_field` / `search_field` /
/// `secure_field`): sent only when the app runs on iOS.
#derive(Eq, Debug)
pub(all) struct IosTextFieldProps {
  /// `UITextContentType` for AutoFill: `"username"`, `"password"`,
  /// `"newPassword"`, `"oneTimeCode"`, `"emailAddress"`, …
  text_content_type : String?
  keyboard_type : IosKeyboardType?
}

///|
pub fn IosTextFieldProps::new(
  text_content_type? : String,
  keyboard_type? : IosKeyboardType,
) -> IosTextFieldProps {
  { text_content_type, keyboard_type, }
}

///|
fn[Msg, R] apply_macos_button(
  b : @Ui.ViewBuilder[Msg, R],
  props : MacosButtonProps?,
) -> @Ui.ViewBuilder[Msg, R] {
  guard props is Some(p) && @UiPlatform.is_macos() else { return b }
  let mut b = b
  match p.key_equivalent {
    Some(k) => b = b.prop_str("macosKeyEquivalent", k)
    None => ()
  }
  match p.key_modifiers {
    Some(m) => b = b.prop_str("macosKeyModifiers", m)
    None => ()
  }
  b
}

///|
fn[Msg, R] apply_ios_text_field(
  b : @Ui.ViewBuilder[Msg, R],
  props : IosTextFieldProps?,
) -> @Ui.ViewBuilder[Msg, R] {
  guard props is Some(p) && @UiPlatform.is_ios() else { return b }
  let mut b = b
  match p.text_content_type {
    Some(t) => b = b.prop_str("iosTextContentType", t)
    None => ()
  }
  match p.keyboard_type {
    Some(k) => b = b.prop_str("iosKeyboardType", k.to_wire())
    None => ()
  }
  b
}
