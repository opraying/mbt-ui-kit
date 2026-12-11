///|
test "P4c catalog: core + widget entries cover exactly the ComponentSpec catalog" {
  let reg = @UiKitComponents.catalog_registry()
  @UiKitComponents.add_all(reg, @widgets.widget_bag_defs())
  let names = reg.names()
  let spec_names = @spec.all_component_specs().map(fn(s) { s.js_name })
  names.sort()
  spec_names.sort()
  assert_eq(names, spec_names)
  assert_eq(names.length(), 50)
}
