///|
test "UiKit MVP components render with DesignSystemSpec classes and data-slot contracts" {
  assert_eq(@UiKit.version(), "0.1.0")
  let ds = @UiKit.kit_design_system(AppleHig)
  let btn : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.button(
    "Save",
    design=ds,
    variant="primary",
    size="md",
    on_press="save",
  )
  match btn.to_vnode() {
    Element(tag~, attrs~, events~, ..) => {
      assert_eq(tag, "button")
      assert_true(attrs.contains(("data-slot", "button-root")))
      assert_true(attrs.contains(("role", "button")))
      assert_eq(events.length(), 1)
    }
    _ => fail("expected Element VNode")
  }

  let sw : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.switch_toggle(
    checked=true,
    design=@UiKit.kit_design_system(Cartridge),
    label="Dark Mode",
    on_toggle="toggle",
  )
  match sw.to_vnode() {
    Element(attrs~, ..) => {
      assert_true(attrs.contains(("role", "switch")))
      assert_true(attrs.contains(("data-state", "checked")))
      assert_true(attrs.contains(("aria-checked", "true")))
    }
    _ => fail("expected switch Element")
  }

  let tab_strip : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.tabs(
    [("tokens", "Tokens"), ("gallery", "Gallery")],
    active="gallery",
    design=@UiKit.kit_design_system(Material3),
    on_select=fn(id) { id },
  )
  match tab_strip.to_vnode() {
    Element(attrs~, children~, ..) => {
      assert_true(attrs.contains(("role", "tablist")))
      assert_eq(children.length(), 2)
    }
    _ => fail("expected tablist Element")
  }
}
