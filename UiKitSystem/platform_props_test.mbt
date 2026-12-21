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
fn node_dyn_attr_keys(node : @Ui.ViewNode[Unit, @Ui.NoEnv]) -> Array[String] {
  let out : Array[String] = []
  match node.to_vnode() {
    Element(dyn_attrs~, ..) =>
      for p in dyn_attrs {
        out.push(p.0)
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
      on_press=fn() { () },
      macos=@UiKitSystem.MacosButtonProps::new(
        key_equivalent="s",
        key_modifiers="command",
      ),
      windows=@UiKitSystem.WindowsButtonProps::new(access_key="S"),
    )
    let email : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitSystem.text_field(
      ios=@UiKitSystem.IosTextFieldProps::new(
        text_content_type="emailAddress",
        keyboard_type=Email,
      ),
      android=@UiKitSystem.AndroidTextFieldProps::new(
        autofill_hints="emailAddress",
        ime_action=Next,
      ),
    )
    let pw : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitSystem.secure_field(
      ios=@UiKitSystem.IosTextFieldProps::new(text_content_type="password"),
      android=@UiKitSystem.AndroidTextFieldProps::new(
        autofill_hints="password",
        ime_action=Done,
      ),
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
  let (save, email, pw) = platform_form(@UiPlatform.PlatformInfo::new(Android))
  assert_eq(email.get("androidAutofillHints"), Some("emailAddress"))
  assert_eq(email.get("androidImeAction"), Some("next"))
  assert_eq(pw.get("androidImeAction"), Some("done"))
  assert_eq(save.get("windowsAccessKey"), None)
  let (save, email, _) = platform_form(@UiPlatform.PlatformInfo::new(Windows))
  assert_eq(save.get("windowsAccessKey"), Some("S"))
  assert_eq(email.get("androidAutofillHints"), None)
  // Each bag reaches only its own platform.
  let prefixes = ["macos", "ios", "android", "windows"]
  for
    info in [
      @UiPlatform.PlatformInfo::new(Web),
      @UiPlatform.PlatformInfo::new(Linux),
      @UiPlatform.PlatformInfo::new(Macos),
      @UiPlatform.PlatformInfo::new(Ios),
      @UiPlatform.PlatformInfo::new(Android),
      @UiPlatform.PlatformInfo::new(Windows),
    ] {
    let (save, email, pw) = platform_form(info)
    for m in [save, email, pw] {
      for k, _ in m {
        for pre in prefixes {
          if k.has_prefix(pre) {
            assert_eq(pre, info.os.name(), msg=k)
          }
        }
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
  let ime = [@UiKitSystem.AndroidImeAction::Done, Next, Search, Go, Send]
  let ime_union = @UiKitSpec.platform_prop_ts_types
    .iter()
    .find_first(fn(e) { e.0 == "AndroidImeAction" })
    .unwrap().1
  for a in ime {
    assert_true(ime_union.contains("\"" + a.to_wire() + "\""))
  }
  // Every spec field is sent by the MoonBit builder on its platform.
  let os_of = fn(bag : String) {
    match bag {
      "macos" => @UiPlatform.Os::Macos
      "ios" => Ios
      "android" => Android
      "windows" => Windows
      "linux" => Linux
      _ => Web
    }
  }
  for p in @UiKitSpec.native_platform_props("NativeButton") {
    let (save, _, _) = platform_form(
      @UiPlatform.PlatformInfo::new(os_of(p.platform)),
    )
    assert_true(save.contains(p.wire), msg=p.wire)
  }
  for p in @UiKitSpec.native_platform_props("NativeTextField") {
    let (_, email, _) = platform_form(
      @UiPlatform.PlatformInfo::new(os_of(p.platform)),
    )
    assert_true(email.contains(p.wire), msg=p.wire)
  }
  for p in @UiKitSpec.native_platform_props("NativeSecureField") {
    let (_, _, pw) = platform_form(
      @UiPlatform.PlatformInfo::new(os_of(p.platform)),
    )
    assert_true(pw.contains(p.wire), msg=p.wire)
  }
}

///|
test "UiKitSystem Bind::signal attaches dyn_attr and writes through Bind::of/uncontrolled" {
  let flag = @Reactive.Signal::new(true)
  let num = @Reactive.Signal::new(0.4)
  let text = @Reactive.Signal::new("hi")
  let sw_sig : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitSystem.switch(
    checked=@Ui.Bind::signal(flag),
    testid="sw-sig",
  )
  assert_true(node_dyn_attr_keys(sw_sig).contains("ui_prop:checked"))
  assert_eq(node_props(sw_sig).get("checked"), Some("Bool(true)"))

  let sld_sig : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitSystem.slider(
    value=@Ui.Bind::signal(num),
    testid="sld-sig",
  )
  assert_true(node_dyn_attr_keys(sld_sig).contains("ui_num:num_value"))

  let tf_sig : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitSystem.text_field(
    value=@Ui.Bind::signal(text),
    testid="tf-sig",
  )
  assert_true(node_dyn_attr_keys(tf_sig).contains("ui_prop:value"))
  assert_eq(node_props(tf_sig).get("value"), Some("hi"))

  let sw_of : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitSystem.switch(
    checked=@Ui.Bind::of(true, fn(_) { () }),
    testid="sw-of",
  )
  assert_eq(node_dyn_attr_keys(sw_of), [])
  assert_eq(node_props(sw_of).get("checked"), Some("Bool(true)"))

  let sw_free : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitSystem.switch(
    initial=true,
    testid="sw-free",
  )
  assert_eq(node_dyn_attr_keys(sw_free), [])
  assert_eq(node_props(sw_free).get("checked"), Some("Bool(true)"))
}
