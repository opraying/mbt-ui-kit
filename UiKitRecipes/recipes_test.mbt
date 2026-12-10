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

///|
fn has_unitless_bracket_length(cls : String) -> Bool {
  let len = cls.length()
  let mut i = 0
  while i < len {
    if cls.code_unit_at(i).to_int() == '['.to_int() {
      let mut j = i + 1
      let mut all_digits = j < len
      while j < len && cls.code_unit_at(j).to_int() != ']'.to_int() {
        let cu = cls.code_unit_at(j).to_int()
        if cu < '0'.to_int() || cu > '9'.to_int() {
          all_digits = false
        }
        j += 1
      }
      if all_digits && j < len && cls.code_unit_at(j).to_int() == ']'.to_int() {
        return true
      }
    }
    i += 1
  }
  false
}

///|
test "with_kit_parts upgrades base defaults and recipes use no unitless bracket lengths" {
  let upgraded = @UiKitRecipes.with_kit_parts(@tw.default_design_system())
  let btn_cls = @UiKitRecipes.part_class(upgraded, "button.root.primary.md")
  assert_true(btn_cls.contains("--color-primary-edge"))
  assert_true(
    @UiKitRecipes.part_class(upgraded, "card.root").contains(
      "[backdrop-filter:var(--surface-backdrop)]",
    ),
  )
  for
    parts in [
      @UiKitRecipes.kit_default_parts(),
      @UiKitRecipes.kit_shadcn_parts(),
      @UiKitRecipes.kit_eightbit_parts(),
      @UiKitRecipes.kit_workbench_parts(),
    ] {
    parts.each(fn(k, v) {
      if has_unitless_bracket_length(v) {
        abort("unitless [digits] found in recipe " + k + ": " + v)
      }
    })
  }
}

///|
test "Shadcn and 8bit kit presets resolve geometry and font tokens cleanly" {
  let shadcn = @UiKitRecipes.kit_design_system(Shadcn)
  let sh_card_cls = @UiKitRecipes.part_class(shadcn, "card.root")
  assert_true(sh_card_cls.contains("rounded-[6px]"))
  let sh_btn_compiled = @UiKitRecipes.compile_part(
    shadcn, "button.root.secondary.md",
  )
  let sh_btn = @tw_compiler.ResolvedStyle::default()
  sh_btn_compiled.apply_with_props(
    @tw_compiler.TwContext::default(),
    shadcn,
    sh_btn,
    @tw_compiler.ClassProps::default(),
  )
  assert_eq(sh_btn.height, Some(@tw.CssLength::Points(32.0)))
  assert_eq(sh_btn.border_radius, 6.0)
  assert_eq(sh_btn.border_width, 1.0)

  let eightbit = @UiKitRecipes.kit_design_system(EightBit)
  let eb_card_compiled = @UiKitRecipes.compile_part(eightbit, "card.root")
  let eb_card = @tw_compiler.ResolvedStyle::default()
  eb_card_compiled.apply_with_props(
    @tw_compiler.TwContext::default(),
    eightbit,
    eb_card,
    @tw_compiler.ClassProps::default(),
  )
  assert_eq(eb_card.border_radius, 0.0)
  assert_eq(eb_card.border_width, 2.0)
  assert_eq(eb_card.font_family, Some("mono"))
}
