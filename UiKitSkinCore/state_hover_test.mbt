///|
/// What the pointer does must not take back that something is chosen: a part
/// with a `selected:` or `checked:` background and a hover one says what it
/// looks like when both hold.
test "a chosen part keeps its background under the pointer" {
  let missing : Array[String] = []
  for part, classes in @UiKitSkinCore.base_parts() {
    let words = classes.split(" ").map(fn(w) { w.to_owned() }).collect()
    if !words.iter().any(fn(w) { w.has_prefix("hover:bg-") }) {
      continue
    }
    for state in ["selected", "checked"] {
      if words.iter().any(fn(w) { w.has_prefix("\{state}:bg-") }) &&
        !words.iter().any(fn(w) { w.has_prefix("\{state}:hover:bg-") }) {
        missing.push("\{part} \{state}")
      }
    }
  }
  assert_eq(missing, [])
}
