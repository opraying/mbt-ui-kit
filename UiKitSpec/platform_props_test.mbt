///|
test "platform props: known bags, unique wire names, real controls" {
  let names = @UiKitSpec.native_control_specs().map(fn(s) { s.js_name })
  let wires : Map[String, String] = Map([])
  for s in @UiKitSpec.native_control_specs() {
    for p in s.platform_props() {
      assert_true(@UiKitSpec.platform_bag_keys.contains(p.platform))
      assert_false(p.doc.is_empty())
      // The wire name is prefixed by its platform so hosts can't confuse
      // one platform's field with another's.
      assert_true(p.wire.has_prefix(p.platform))
      match wires.get(p.wire) {
        Some(owner) => assert_eq(owner, p.platform + "." + p.name)
        None => wires[p.wire] = p.platform + "." + p.name
      }
      match p.ty {
        Structured(t) =>
          assert_true(
            @UiKitSpec.platform_prop_ts_types.iter().any(fn(e) { e.0 == t }),
          )
        _ => ()
      }
    }
  }
  assert_true(names.contains("NativeButton"))
  let btn = @UiKitSpec.native_control_specs().filter(fn(s) {
      s.js_name == "NativeButton"
    })[0]
  assert_eq(btn.platform_bags(), ["macos", "windows"])
  assert_eq(btn.platform_bag("macos").map(fn(p) { p.name }), [
    "keyEquivalent", "keyModifiers",
  ])
  let tf = @UiKitSpec.native_control_specs().filter(fn(s) {
      s.js_name == "NativeTextField"
    })[0]
  assert_eq(tf.platform_bags(), ["ios", "android"])
  assert_eq(tf.platform_bag("android").map(fn(p) { p.wire }), [
    "androidAutofillHints", "androidImeAction",
  ])
}
