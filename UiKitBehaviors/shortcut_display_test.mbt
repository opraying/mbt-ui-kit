///|
test "display_shortcut turns Cmd accelerators into Apple glyphs" {
  assert_eq(@state.display_shortcut("Cmd+N"), "⌘N")
  assert_eq(@state.display_shortcut("Cmd+Shift+s"), "⇧⌘S")
  assert_eq(@state.display_shortcut("Cmd++"), "⌘+")
  assert_eq(@state.display_shortcut("Cmd+Enter"), "⌘↩")
  assert_eq(@state.display_shortcut("Ctrl+N"), "Ctrl+N")
  assert_eq(@state.display_shortcut("⌘K"), "⌘K")
  assert_eq(@state.display_shortcut(""), "")
}
