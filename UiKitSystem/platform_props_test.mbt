///|
fn node_props(node : @Ui.ViewNode[Unit, @Ui.NoEnv]) -> Map[String, String] {
  let out : Map[String, String] = Map([])
  match node.to_vnode() {
    Element(props~, ..) =>
      for p in props {
        match p.1 {
          Str(s) => out[p.0] = s
          other => out[p.0] = @debug.to_string(other)
        }
      }
    _ => ()
  }
  out
}

///|
fn platform_form(
  info : @UiPlatform.PlatformInfo,
) -> (Map[String, String], Map[String, String], Map[String, String]) {
  @UiPlatform.with_info(info, () => {
    let save : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitSystem.button(
      "Save",
      on_press=(),
      macos=@UiKitSystem.MacosButtonProps::new(
        key_equivalent="s",
        key_modifiers="command",
      ),
    )
    let email : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitSystem.text_field(
      ios=@UiKitSystem.IosTextFieldProps::new(
        text_content_type="emailAddress",
        keyboard_type=Email,
      ),
    )
    let pw : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitSystem.secure_field(
      ios=@UiKitSystem.IosTextFieldProps::new(text_content_type="password"),
    )
    (node_props(save), node_props(email), node_props(pw))
  })
}

///|
test "platform props reach the host only on their platform" {
  let (save, email, pw) = platform_form(@UiPlatform.PlatformInfo::new(Macos))
  assert_eq(save.get("macosKeyEquivalent"), Some("s"))
  assert_eq(save.get("macosKeyModifiers"), Some("command"))
  assert_eq(email.get("iosTextContentType"), None)
  assert_eq(pw.get("iosTextContentType"), None)
  let (save, email, pw) = platform_form(@UiPlatform.PlatformInfo::new(Ios))
  assert_eq(save.get("macosKeyEquivalent"), None)
  assert_eq(email.get("iosTextContentType"), Some("emailAddress"))
  assert_eq(email.get("iosKeyboardType"), Some("email"))
  assert_eq(pw.get("iosTextContentType"), Some("password"))
  // Catalyst runs the iOS backend: the ios bag applies.
  let (_, email, _) = platform_form(
    @UiPlatform.PlatformInfo::new(Ios, idiom=Mac, catalyst=true),
  )
  assert_eq(email.get("iosKeyboardType"), Some("email"))
  for
    info in [
      @UiPlatform.PlatformInfo::new(Web),
      @UiPlatform.PlatformInfo::new(Android),
      @UiPlatform.PlatformInfo::new(Windows),
    ] {
    let (save, email, pw) = platform_form(info)
    for m in [save, email, pw] {
      for k, _ in m {
        assert_false(k.has_prefix("macos") || k.has_prefix("ios"))
      }
    }
  }
}

///|
test "MoonBit platform props match the UiKitSpec table" {
  let kb = [
    @UiKitSystem.IosKeyboardType::Default,
    Email,
    Number,
    Decimal,
    Phone,
    Url,
  ]
  let union = @UiKitSpec.platform_prop_ts_types
    .iter()
    .find_first(fn(e) { e.0 == "IosKeyboardType" })
    .unwrap().1
  for k in kb {
    assert_true(union.contains("\"" + k.to_wire() + "\""))
  }
  let (save, email, _) = platform_form(@UiPlatform.PlatformInfo::new(Macos))
  ignore(email)
  for p in @UiKitSpec.native_platform_props("NativeButton") {
    assert_true(save.contains(p.wire))
  }
  let (_, email, pw) = platform_form(@UiPlatform.PlatformInfo::new(Ios))
  for p in @UiKitSpec.native_platform_props("NativeTextField") {
    assert_true(email.contains(p.wire))
  }
  for p in @UiKitSpec.native_platform_props("NativeSecureField") {
    assert_true(pw.contains(p.wire))
  }
}
