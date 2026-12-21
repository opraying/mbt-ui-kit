///|
test "is_watch_form_factor matches watchos and form_factor_wire=watch" {
  assert_true(@watch.is_watch_form_factor("watchos", "phone"))
  assert_true(@watch.is_watch_form_factor("android", "watch"))
  assert_false(@watch.is_watch_form_factor("android", "phone"))
}

///|
test "cross-watch compact components construct valid ViewNode trees" {
  let picker = @watch.rotary_crown_picker("Goal", "10k", testid="goal")
  let alias_picker = @watch.digital_crown_picker("Goal", "10k", testid="goal")
  let stack : @Ui.ViewNode[Unit, @Ui.NoEnv] = @watch.watch_face_stack(
    "Today",
    children=[picker, alias_picker],
    testid="face",
  )
  ignore(stack)
}
