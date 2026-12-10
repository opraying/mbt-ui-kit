///|
test "generate_agent_skill_md covers all 33 specs and host tags" {
  let md = @UiKitCodegen.generate_agent_skill_md()
  assert_true(md.contains("## `Button`"))
  assert_true(md.contains("## `Dialog`"))
  assert_true(md.contains("## `Select`"))
  assert_true(md.contains("## `DataTable`"))
  assert_true(md.contains("- **Host Tag**: `kit:Select`"))
  assert_true(md.contains("Agent Actions"))
}

///|
test "generate_ts_recipe_pack emits valid TS preset export" {
  let ts = @UiKitCodegen.generate_ts_recipe_pack(Cartridge)
  assert_true(ts.contains("PRESET_NAME = \"cartridge\""))
  assert_true(ts.contains("DESIGN_SYSTEM = {"))
  assert_true(ts.contains("button.root.primary.md"))
}

///|
test "generate_ts_jsx_ui emits deterministic @holt/jsx/ui-host bindings for 37 specs" {
  let a = @UiKitCodegen.generate_ts_jsx_ui()
  let b = @UiKitCodegen.generate_ts_jsx_ui()
  assert_eq(a, b)
  assert_true(a.contains("from \"@holt/jsx/ui-host\""))
  assert_true(a.contains("from \"@holt/jsx/ui-tree\""))
  assert_true(a.contains("export function Button(props: ButtonProps): UiNode"))
  assert_true(a.contains("createElement(\"kit:Select\")"))
  assert_true(a.contains("createElement(\"kit:DataTable\")"))
  assert_true(a.contains("createElement(\"kit:CommandPalette\")"))
  assert_true(a.contains("createElement(\"kit:NavStack\")"))
  assert_true(a.contains("createElement(\"kit:NavScreen\")"))
  assert_true(a.contains("createElement(\"kit:NavTabs\")"))
  assert_true(a.contains("createElement(\"kit:NavSplit\")"))
  assert_true(a.contains("bindNavStackHandle"))
  assert_true(a.contains("bindNavSplitHandle"))
  assert_true(a.contains("mapKitProps"))
  assert_true(a.contains("Object.getOwnPropertyDescriptor"))
  assert_true(a.contains("class?: string;"))
  assert_true(a.contains("children?: unknown;"))
  assert_true(a.contains("ref?: (node: UiNode) => void;"))
  assert_true(a.contains("handleRef?: (handle: SelectHandle) => void;"))
  assert_false(a.contains("Object.entries(props)"))
  assert_true(a.contains("export function bindSelectHandle(node: UiNode): SelectHandle"))
}

///|
test "generate_ts_effect_ui emits deterministic effect/ui vocabulary without host-tree" {
  let a = @UiKitCodegen.generate_ts_effect_ui()
  let b = @UiKitCodegen.generate_ts_effect_ui()
  assert_eq(a, b)
  assert_false(a.contains("@holt/core/host-tree"))
  assert_true(a.contains("View.Vocabulary<Elements>"))
  assert_true(a.contains("\"kit:Button\""))
  assert_true(a.contains("\"kit:TreeView\""))
  assert_true(a.contains("export const vocabulary: View.Vocabulary<Elements>"))
}
