///|
test "40-bit LexState packs and unpacks mode, depth, and interpolation stack" {
  let st = @highlight.LexState::pack(33, 4, 0x12345UL)
  assert_eq(st.mode(), 33)
  assert_eq(st.depth(), 4)
  assert_eq(st.stack(), 0x12345UL)
  assert_true(st.bits <= 0xFFFFFFFFFFUL)
}

///|
test "MoonBit nested block comments and interpolation span multiple lines" {
  let lines = [
    "/* outer /* inner", "still comment */ still outer", "*/ fn main() { let x = \"hi \\{name}\" }",
  ]
  let cache = @highlight.HighlightCache::new(@highlight.LanguageId::MoonBit)
  let rem = cache.solve_budget(lines, () => 0.0, budget_ms=10.0)
  assert_eq(rem, -1)
  assert_true(cache.state_after_line(0).mode() >= @highlight.LEX_MODE_COMMENT)
  assert_eq(cache.state_after_line(0).depth(), 1)
  assert_eq(cache.state_after_line(1).depth(), 0)
  assert_true(cache.state_after_line(1).mode() >= @highlight.LEX_MODE_COMMENT)
  assert_eq(cache.state_after_line(2), @highlight.LexState::initial())

  let spans2 = @highlight.expand_tokens(cache.tokens_for_line(2))
  assert_true(spans2.any(s => s.kind == @highlight.TokenKind::Keyword))
  assert_true(spans2.any(s => s.kind == @highlight.TokenKind::String))
  assert_true(spans2.any(s => s.kind == @highlight.TokenKind::Escape))
}

///|
test "TypeScript multiline template literal interpolation preserves stack" {
  let lines = ["const msg = `hello ${", "  user.name} world`"]
  let (toks0, st0) = @highlight.tokenize_line(
    @highlight.LanguageId::TypeScript,
    lines[0],
    @highlight.LexState::initial(),
  )
  assert_true(toks0.length() > 0)
  assert_true(st0.stack() != 0UL)
  let (toks1, st1) = @highlight.tokenize_line(
    @highlight.LanguageId::TypeScript,
    lines[1],
    st0,
  )
  assert_eq(st1, @highlight.LexState::initial())
  let spans1 = @highlight.expand_tokens(toks1)
  assert_true(spans1.any(s => s.kind == @highlight.TokenKind::String))
  assert_true(spans1.any(s => s.kind == @highlight.TokenKind::Attr))
}

///|
test "all 12 languages tokenize cleanly and settle open tokens" {
  let samples : Array[(@highlight.LanguageId, String)] = [
    (MoonBit, "pub fn add(a : Int) -> Int { a + 1 }"),
    (TypeScript, "export const re = /abc/gi;"),
    (Rust, "pub fn main() { let x = r\"raw\"; }"),
    (Go, "func f() int { return 42 }"),
    (Python, "@dec\ndef f(x): return f\"hi {x}\""),
    (Json, "{\"name\": \"holt\", \"ok\": true}"),
    (Toml, "[package]\nname = \"holt\""),
    (Css, "@media screen { color: #fff; }"),
    (Html, "<div class=\"box\">hi</div>"),
    (Sql, "select id, name from users where active = true"),
    (Bash, "echo \"hello $USER\""),
    (Diff, "+added line\n-removed line"),
  ]
  for item in samples {
    let (lang, text) = item
    let line = text.split("\n").map(v => v.to_owned()).to_array()[0]
    let (toks, _) = @highlight.tokenize_line(
      lang,
      line,
      @highlight.LexState::initial(),
    )
    assert_true(toks.length() > 0)
  }
  assert_eq(
    @highlight.TokenKind::Operator.settle("typeof"),
    Some(@highlight.TokenKind::Keyword),
  )
  assert_eq(@highlight.TokenKind::Operator.settle("+"), None)
  assert_eq(
    @highlight.TokenKind::Storage.settle("fn"),
    Some(@highlight.TokenKind::Keyword),
  )
  assert_eq(
    @highlight.TokenKind::Storage.settle("f32"),
    Some(@highlight.TokenKind::Built),
  )
  assert_true(@highlight.TokenKind::Keyword.style().light is Some(_))
}

///|
test "HighlightCache 2ms budget solver suspends and resumes incrementally" {
  let lines : Array[String] = []
  let mut i = 0
  while i < 40 {
    lines.push("let v_\{i} = \{i}")
    i = i + 1
  }
  let tick = Ref(0.0)
  let now = () => {
    let cur = tick.val
    tick.val = cur + 2.5
    cur
  }
  let cache = @highlight.HighlightCache::new(@highlight.LanguageId::MoonBit)
  let next1 = cache.solve_budget(lines, now, budget_ms=2.0)
  assert_eq(next1, 16)
  assert_false(cache.is_settled())
  let next2 = cache.solve_budget(lines, now, budget_ms=2.0)
  assert_eq(next2, 32)
  let next3 = cache.solve_budget(lines, now, budget_ms=2.0)
  assert_eq(next3, -1)
  assert_true(cache.is_settled())
  // Splice one line and solve again
  lines[5] = "let v_5 = 999"
  cache.splice(5, 1, 1)
  assert_false(cache.is_settled())
  assert_eq(cache.solve_budget(lines, () => 0.0, budget_ms=5.0), -1)
  assert_true(cache.is_settled())
}
