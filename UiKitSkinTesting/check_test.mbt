///|
test "every builtin skin passes check_skin" {
  for e in @skins.builtin_skins() {
    let issues = @UiKitSkinTesting.check_skin(e.skin())
    if !issues.is_empty() {
      fail(
        e.name +
        ": " +
        issues.length().to_string() +
        " issues, first " +
        (match issues[0] {
          UnknownPartKey(k)
          | EmptyPart(k)
          | UncompiledPart(k)
          | UnitlessBracketLength(k, _) => k
        }),
      )
    }
  }
}

///|
test "check_skin flags unknown overlay keys and unitless bracket lengths" {
  let skin = @skin.Skin::new(
    "@acme/typo",
    base=@tw.default_design_system(),
    parts=Map([
      ("button.root.primry.md", "h-8"),
      ("card.root", "h-[32] rounded-md"),
    ]),
    palette=@skin.family_palette(@tw.SemanticFamily::Apple),
  )
  let issues = @UiKitSkinTesting.check_skin(skin)
  assert_true(issues.contains(UnknownPartKey("button.root.primry.md")))
  assert_true(
    issues.contains(UnitlessBracketLength("card.root", "h-[32] rounded-md")),
  )
}

///|
test "the SkinCore base table itself has no unitless bracket lengths" {
  for k, v in @skin.base_parts() {
    if @UiKitSkinTesting.has_unitless_bracket_length(v) {
      fail("unitless [digits] in base part " + k + ": " + v)
    }
  }
}
