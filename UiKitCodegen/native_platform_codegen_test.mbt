///|
test "verx/native: per-platform prop objects are typed and platform-gated" {
  let ts = @UiKitCodegen.generate_ts_native_controls()
  assert_true(ts.contains("import { platform } from \"./info.ts\";"))
  assert_true(
    ts.contains(
      "export type IosKeyboardType = \"default\" | \"email\" | \"number\" | \"decimal\" | \"phone\" | \"url\";",
    ),
  )
  assert_true(ts.contains("export interface NativeButtonMacosProps {"))
  assert_true(ts.contains("  keyEquivalent?: string | undefined;"))
  assert_true(ts.contains("  macos?: NativeButtonMacosProps | undefined;"))
  assert_true(
    ts.contains(
      "    ...(props.macos !== undefined && platform.is(\"macos\")\n      ? {\n          macosKeyEquivalent: props.macos.keyEquivalent,\n          macosKeyModifiers: props.macos.keyModifiers,\n        }\n      : undefined),\n",
    ),
  )
  assert_true(ts.contains("export interface NativeTextFieldIosProps {"))
  assert_true(ts.contains("  keyboardType?: IosKeyboardType | undefined;"))
  assert_true(
    ts.contains("          iosKeyboardType: props.ios.keyboardType,\n"),
  )
  // Every bag field in the spec reaches the generated shim under its wire name.
  for s in @spec.native_control_specs() {
    for p in s.platform_props() {
      assert_true(ts.contains("\{p.wire}: props.\{p.platform}.\{p.name},"))
    }
  }
}
