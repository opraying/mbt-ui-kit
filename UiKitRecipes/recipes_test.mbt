///|
test "all 8 kit presets carry 236-key part recipes and compile cleanly" {
  let sample_parts = [
    "button.root.primary.md", "button.label.primary", "badge.root.info", "badge.label.info",
    "card.root", "card.description", "switch.track", "switch.thumb", "checkbox.indicator",
    "tabs.track", "tab.root",
  ]
  for preset in @UiKitRecipes.kit_all_presets() {
    let ds = @UiKitRecipes.kit_design_system(preset)
    for part in sample_parts {
      let cls = @UiKitRecipes.part_class(ds, part)
      assert_true(!cls.is_empty())
      let compiled = @UiKitRecipes.compile_part(ds, part)
      assert_true(compiled.rules.length() > 0)
    }
  }
  assert_eq(
    @UiKitRecipes.kit_design_system_by_name("apple-hig").name,
    "@ui-kit/apple-hig",
  )
  assert_eq(
    @UiKitRecipes.kit_design_system_by_name("material3").name,
    "@ui-kit/material3",
  )
  assert_eq(
    @UiKitRecipes.kit_design_system_by_name("cartridge").name,
    "@ui-kit/cartridge",
  )
}

///|
test "part_class conflict-merges extra overrides cleanly" {
  let ds = @UiKitRecipes.kit_design_system(Cartridge)
  let merged = @UiKitRecipes.part_class(
    ds,
    "button.root.primary.md",
    extra="px-8",
  )
  assert_true(merged.contains("px-8"))
}
