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

///|
/// Android soft keyboard Enter action (`EditorInfo.IME_ACTION_*`).
#derive(Eq, Debug)
pub(all) enum AndroidImeAction {
  Done
  Next
  Search
  Go
  Send
}

///|
pub fn AndroidImeAction::to_wire(self : AndroidImeAction) -> String {
  match self {
    Done => "done"
    Next => "next"
    Search => "search"
    Go => "go"
    Send => "send"
  }
}

///|
/// Android-only text field props (`android=` on `text_field` /
/// `search_field` / `secure_field`): sent only when the app runs on Android.
#derive(Eq, Debug)
pub(all) struct AndroidTextFieldProps {
  /// `View.setAutofillHints`, comma-separated: `"username"`, `"password"`,
  /// `"emailAddress"`, `"phone"`, `"smsOTPCode"`, …
  autofill_hints : String?
  ime_action : AndroidImeAction?
}

///|
pub fn AndroidTextFieldProps::new(
  autofill_hints? : String,
  ime_action? : AndroidImeAction,
) -> AndroidTextFieldProps {
  { autofill_hints, ime_action, }
}

///|
/// Windows-only button props (`windows=` on `button`): sent only when the
/// app runs on Windows.
#derive(Eq, Debug)
pub(all) struct WindowsButtonProps {
  /// `UIElement.AccessKey`: the Alt key tip that invokes the button.
  access_key : String?
}

///|
pub fn WindowsButtonProps::new(access_key? : String) -> WindowsButtonProps {
  { access_key, }
}

///|
fn[Msg, R] apply_android_text_field(
  b : @Ui.ViewBuilder[Msg, R],
  props : AndroidTextFieldProps?,
) -> @Ui.ViewBuilder[Msg, R] {
  guard props is Some(p) && @UiPlatform.is_android() else { return b }
  let mut b = b
  match p.autofill_hints {
    Some(h) => b = b.prop_str("androidAutofillHints", h)
    None => ()
  }
  match p.ime_action {
    Some(a) => b = b.prop_str("androidImeAction", a.to_wire())
    None => ()
  }
  b
}

///|
fn[Msg, R] apply_windows_button(
  b : @Ui.ViewBuilder[Msg, R],
  props : WindowsButtonProps?,
) -> @Ui.ViewBuilder[Msg, R] {
  guard props is Some(p) && @UiPlatform.is_windows() else { return b }
  match p.access_key {
    Some(k) => b.prop_str("windowsAccessKey", k)
    None => b
  }
}
