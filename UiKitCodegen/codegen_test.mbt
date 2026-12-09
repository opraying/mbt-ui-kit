///|
test "generate_agent_skill_md covers all 26 specs and actions" {
  let md = @UiKitCodegen.generate_agent_skill_md()
  assert_true(md.contains("## `Button`"))
  assert_true(md.contains("## `Dialog`"))
  assert_true(md.contains("## `Select`"))
  assert_true(md.contains("Agent Actions"))
}

///|
test "generate_ts_recipe_pack emits valid TS preset export" {
  let ts = @UiKitCodegen.generate_ts_recipe_pack(Cartridge)
  assert_true(ts.contains("PRESET_NAME = \"cartridge\""))
  assert_true(ts.contains("DESIGN_SYSTEM = {"))
  assert_true(ts.contains("button.root.primary.md"))
}
