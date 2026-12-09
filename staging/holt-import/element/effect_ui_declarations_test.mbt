///|
test "ComponentSurface::effect_ui_declarations emits deterministic typed vocabulary" {
  let first = @element.generate_effect_ui_declarations()
  let second = @element.generate_effect_ui_declarations()
  assert_eq(first, second)
  assert_true(first.contains("import * as View from \"effect/ui/View\";"))
  assert_true(first.contains("export class HoltElement<"))
  assert_true(first.contains("export interface ButtonProps"))
  assert_true(first.contains("export interface TextFieldProps"))
  assert_true(first.contains("export interface SwitchProps"))
  assert_true(first.contains("export interface PopoverProps"))
  assert_false(first.contains("native?: boolean | undefined;"))
  assert_true(first.contains("export const name = \"holt\";"))
  assert_true(first.contains("export const tags:"))
  assert_true(
    first.contains("export const vocabulary: View.Vocabulary<Elements>"),
  )
  assert_true(
    first.contains("export const component: Component.Define<Elements>"),
  )
  // Must not leak JSX namespace into effect/ui generated vocabulary
  assert_false(first.contains("JSX.Element"))
}

///|
test "ComponentSurface::effect_ui_mbt_declarations_shards emits deterministic bounded MoonBit vocabulary" {
  let s1 = @element.generate_effect_ui_mbt_declarations_shards()
  let s2 = @element.generate_effect_ui_mbt_declarations_shards()
  assert_eq(s1, s2)
  assert_true(s1.length() >= 4)
  let joined = s1.map(fn(p) { p.1 }).join("\n")
  assert_true(joined.contains("pub fn[Msg, R] holt_view("))
  assert_true(joined.contains("pub fn[Msg, R] holt_button("))
  assert_true(joined.contains("pub fn[Msg, R] holt_checkbox("))
  assert_true(
    joined.contains("pub fn holt_component_tags() -> FixedArray[String]"),
  )
  assert_true(joined.contains("pub fn[Msg, R] holt_popover("))
  assert_true(joined.contains("pub fn[Msg, R] holt_text_field("))
  assert_true(joined.contains("pub fn[Msg, R] holt_switch("))
  assert_true(joined.contains("pub fn[Msg, R] holt_slider("))
  for pair in s1 {
    let (_, src) = pair
    let mut lines = 0
    for i in 0..<src.length() {
      if src.code_unit_at(i).to_int() == 10 {
        lines += 1
      }
    }
    assert_true(lines <= 900)
  }
}
