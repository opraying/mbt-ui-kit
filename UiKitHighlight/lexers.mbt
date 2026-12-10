///|
/// Built-in 12 language lexers + incremental line checkpoint cache with 2ms budget solver.
#derive(Eq, Hash, Debug)
pub(all) enum LanguageId {
  MoonBit
  TypeScript
  Rust
  Go
  Python
  Json
  Toml
  Css
  Html
  Sql
  Bash
  Diff
  Plain
}

///|
/// Resolve a language identifier from a file extension or Markdown info-string name.
pub fn LanguageId::from_name(name : String) -> LanguageId {
  match name.trim().to_lower() {
    "mbt" | "moonbit" => MoonBit
    "ts" | "tsx" | "js" | "jsx" | "mjs" | "cjs" | "typescript" | "javascript" =>
      TypeScript
    "rs" | "rust" => Rust
    "go" | "golang" => Go
    "py" | "python" | "pyi" => Python
    "json" | "jsonc" | "json5" => Json
    "toml" => Toml
    "css" | "scss" => Css
    "html" | "htm" | "xml" | "svg" => Html
    "sql" | "sqlite" | "postgres" => Sql
    "sh" | "bash" | "zsh" | "shell" => Bash
    "diff" | "patch" => Diff
    _ => Plain
  }
}

///|
fn word_table(
  groups : Array[(TokenKind, Array[String])],
) -> Map[String, TokenKind] {
  let m : Map[String, TokenKind] = Map([])
  for g in groups {
    let (kind, list) = g
    for w in list {
      m.set(w, kind)
    }
  }
  m
}

///|
fn moonbit_lexer() -> TableLexer {
  let words = word_table([
    (
      Keyword,
      [
        "fn", "let", "mut", "pub", "priv", "struct", "enum", "trait", "impl", "type",
        "typealias", "suberror", "match", "if", "else", "for", "while", "loop", "break",
        "continue", "return", "guard", "raise", "try", "catch", "in", "as", "is",
        "test", "derive", "using", "extern", "async", "const", "import", "open",
        "extend", "with", "all",
      ],
    ),
    (Number, ["true", "false"]),
    (
      Built,
      [
        "Int", "Int32", "Int64", "UInt", "UInt32", "UInt64", "Double", "Float", "Bool",
        "Char", "Byte", "Bytes", "String", "Array", "Map", "Option", "Result", "Unit",
        "Self", "Some", "None", "Ok", "Err", "Ref",
      ],
    ),
  ])
  table_lexer(
    line_comments=["///|", "//"],
    block_comments=[("/*", "*/")],
    nest_comments=true,
    strings=[
      lex_string("\"", "\"", interp_open="\\{", interp_close="}"),
      lex_string("'", "'"),
      lex_string("#|", "\n", escape=None),
    ],
    words~,
    capital_types=true,
    calls=true,
    decorator=Some('@'),
  )
}

///|
fn ts_lexer() -> TableLexer {
  let words = word_table([
    (
      Keyword,
      [
        "break", "case", "catch", "class", "const", "continue", "debugger", "default",
        "delete", "do", "else", "enum", "export", "extends", "finally", "for", "from",
        "function", "if", "implements", "import", "in", "instanceof", "interface",
        "let", "new", "of", "package", "private", "protected", "public", "return",
        "static", "super", "switch", "throw", "try", "type", "typeof", "var", "void",
        "while", "with", "yield", "async", "await", "as", "satisfies", "keyof", "readonly",
      ],
    ),
    (Number, ["true", "false", "null", "undefined", "NaN", "Infinity"]),
    (Attr, ["this"]),
    (
      Built,
      [
        "string", "number", "boolean", "object", "unknown", "never", "any", "Promise",
        "Array", "Map", "Set", "Record", "console", "Math",
      ],
    ),
  ])
  table_lexer(
    line_comments=["//"],
    block_comments=[("/*", "*/")],
    strings=[
      lex_string("`", "`", multiline=true, interp_open="${", interp_close="}"),
      lex_string("\"", "\""),
      lex_string("'", "'"),
    ],
    words~,
    ident_chars="$",
    capital_types=true,
    calls=true,
    decorator=Some('@'),
    regexps=true,
  )
}

///|
fn rust_lexer() -> TableLexer {
  let words = word_table([
    (
      Keyword,
      [
        "as", "async", "await", "break", "const", "continue", "crate", "dyn", "else",
        "enum", "extern", "fn", "for", "if", "impl", "in", "let", "loop", "match",
        "mod", "move", "mut", "pub", "ref", "return", "static", "struct", "super",
        "trait", "type", "unsafe", "use", "where", "while",
      ],
    ),
    (Number, ["true", "false"]),
    (Attr, ["self", "Self"]),
    (
      Built,
      [
        "bool", "char", "str", "u8", "u16", "u32", "u64", "usize", "i8", "i16", "i32",
        "i64", "isize", "f32", "f64", "String", "Vec", "Option", "Result", "Some",
        "None", "Ok", "Err", "Box", "Arc",
      ],
    ),
  ])
  table_lexer(
    line_comments=["//"],
    block_comments=[("/*", "*/")],
    nest_comments=true,
    strings=[
      lex_string("\"", "\"", multiline=true, prefix="r", escape=None),
      lex_string("\"", "\"", multiline=true, prefix="b"),
      lex_string("\"", "\"", multiline=true),
    ],
    words~,
    capital_types=true,
    calls=true,
    directives=true,
  )
}

///|
fn go_lexer() -> TableLexer {
  let words = word_table([
    (
      Keyword,
      [
        "break", "case", "chan", "const", "continue", "default", "defer", "else",
        "fallthrough", "for", "func", "go", "goto", "if", "import", "interface",
        "map", "package", "range", "return", "select", "struct", "switch", "type",
        "var",
      ],
    ),
    (Number, ["true", "false", "nil", "iota"]),
    (
      Built,
      [
        "any", "bool", "byte", "comparable", "error", "float32", "float64", "int",
        "int8", "int16", "int32", "int64", "rune", "string", "uint", "uint8", "uint16",
        "uint32", "uint64", "uintptr", "append", "cap", "close", "copy", "delete",
        "len", "make", "new", "panic", "recover",
      ],
    ),
  ])
  table_lexer(
    line_comments=["//"],
    block_comments=[("/*", "*/")],
    strings=[
      lex_string("`", "`", escape=None, multiline=true),
      lex_string("\"", "\""),
      lex_string("'", "'"),
    ],
    words~,
    capital_types=true,
    calls=true,
  )
}

///|
fn python_lexer() -> TableLexer {
  let words = word_table([
    (
      Keyword,
      [
        "and", "as", "assert", "async", "await", "break", "class", "continue", "def",
        "del", "elif", "else", "except", "finally", "for", "from", "global", "if",
        "import", "in", "is", "lambda", "nonlocal", "not", "or", "pass", "raise",
        "return", "try", "while", "with", "yield", "match", "case",
      ],
    ),
    (Number, ["True", "False", "None"]),
    (Attr, ["self", "cls"]),
    (
      Built,
      [
        "int", "float", "str", "bool", "list", "dict", "set", "tuple", "bytes", "len",
        "range", "print", "enumerate", "zip", "isinstance", "Exception",
      ],
    ),
  ])
  table_lexer(
    line_comments=["#"],
    strings=[
      lex_string("\"\"\"", "\"\"\"", multiline=true),
      lex_string("'''", "'''", multiline=true),
      lex_string("\"", "\"", prefix="f", interp_open="{", interp_close="}"),
      lex_string("'", "'", prefix="f", interp_open="{", interp_close="}"),
      lex_string("\"", "\"", prefix="r", escape=None),
      lex_string("'", "'", prefix="r", escape=None),
      lex_string("\"", "\"", prefix="b"),
      lex_string("\"", "\""),
      lex_string("'", "'"),
    ],
    words~,
    calls=true,
    decorator=Some('@'),
  )
}

///|
fn json_base_lexer() -> TableLexer {
  let words = word_table([(Number, ["true", "false", "null"])])
  table_lexer(
    line_comments=["//"],
    block_comments=[("/*", "*/")],
    strings=[lex_string("\"", "\"")],
    words~,
    operators=":",
  )
}

///|
fn toml_base_lexer() -> TableLexer {
  let words = word_table([(Number, ["true", "false"])])
  table_lexer(
    line_comments=["#"],
    strings=[
      lex_string("\"\"\"", "\"\"\"", multiline=true),
      lex_string("'''", "'''", escape=None, multiline=true),
      lex_string("\"", "\""),
      lex_string("'", "'", escape=None),
    ],
    words~,
    assign_keys=true,
    operators="=",
  )
}

///|
fn css_base_lexer() -> TableLexer {
  let words = word_table([
    (
      Keyword,
      [
        "important", "from", "to", "and", "or", "not", "only", "screen", "print",
        "all",
      ],
    ),
    (
      Built,
      [
        "px", "em", "rem", "vh", "vw", "rgb", "rgba", "hsl", "var", "calc", "min",
        "max", "clamp", "flex", "grid", "block", "inline", "none", "auto", "inherit",
      ],
    ),
  ])
  table_lexer(
    block_comments=[("/*", "*/")],
    strings=[lex_string("\"", "\""), lex_string("'", "'")],
    words~,
    ident_chars="-",
    keys=true,
    calls=true,
    decorator=Some('@'),
    operators=":+->*~/",
  )
}

///|
fn html_base_lexer() -> TableLexer {
  table_lexer(
    block_comments=[("<!--", "-->")],
    strings=[lex_string("\"", "\""), lex_string("'", "'")],
    ident_chars="-:",
    assign_keys=true,
    operators="</>=!",
  )
}

///|
fn sql_lexer() -> TableLexer {
  let words = word_table([
    (
      Keyword,
      [
        "select", "from", "where", "join", "inner", "left", "right", "outer", "on",
        "as", "insert", "into", "values", "update", "set", "delete", "create", "table",
        "alter", "drop", "index", "primary", "key", "foreign", "references", "not",
        "and", "or", "in", "is", "order", "by", "group", "having", "limit", "offset",
        "union", "all", "distinct", "case", "when", "then", "else", "end", "begin",
        "commit", "rollback", "exists",
      ],
    ),
    (Number, ["true", "false", "null"]),
    (
      Built,
      [
        "int", "integer", "bigint", "text", "varchar", "boolean", "real", "float",
        "timestamp", "date", "count", "sum", "avg", "min", "max", "coalesce",
      ],
    ),
  ])
  table_lexer(
    line_comments=["--"],
    block_comments=[("/*", "*/")],
    strings=[lex_string("'", "'", escape=None, multiline=true)],
    words~,
    fold_case=true,
    calls=true,
    operators="+-*/%=<>!|",
  )
}

///|
fn bash_lexer() -> TableLexer {
  let words = word_table([
    (
      Keyword,
      [
        "if", "then", "elif", "else", "fi", "for", "in", "do", "done", "while", "until",
        "case", "esac", "function", "return", "local", "export", "readonly", "unset",
        "break", "continue", "exit", "source", "trap",
      ],
    ),
    (
      Built,
      [
        "echo", "printf", "cd", "pwd", "ls", "grep", "sed", "awk", "cat", "rm", "cp",
        "mv", "mkdir", "chmod", "git", "curl", "moon", "test",
      ],
    ),
  ])
  table_lexer(
    line_comments=["#"],
    strings=[
      lex_string("\"", "\"", multiline=true, dollar=true),
      lex_string("'", "'", escape=None, multiline=true),
    ],
    words~,
    ident_chars="-",
    variables=true,
    assign_keys=true,
    operators="|&;<>!=+-",
  )
}

///|
fn relabel_json_keys(line : String, tokens : Array[Token]) -> Array[Token] {
  let out : Array[Token] = []
  let mut i = 0
  while i < tokens.length() {
    let tok = tokens[i]
    if tok.kind != TokenKind::String {
      push_token(out, tok.end, tok.kind)
      i = i + 1
      continue
    }
    let mut k = i
    while k + 1 < tokens.length() &&
          (
            tokens[k + 1].kind == TokenKind::String ||
            tokens[k + 1].kind == TokenKind::Escape
          ) {
      k = k + 1
    }
    let end = tokens[k].end
    let mut p = end
    while p < line.length() && (code_at(line, p) == 32 || code_at(line, p) == 9) {
      p = p + 1
    }
    if p < line.length() && code_at(line, p) == 58 {
      push_token(out, end, TokenKind::Attr)
    } else {
      let mut m = i
      while m <= k {
        push_token(out, tokens[m].end, tokens[m].kind)
        m = m + 1
      }
    }
    i = k + 1
  }
  out
}

///|
fn relabel_range(
  tokens : Array[Token],
  start : Int32,
  end : Int32,
  kind : TokenKind,
) -> Array[Token] {
  let out : Array[Token] = []
  let mut from = 0
  for tok in tokens {
    let a = from
    let b = tok.end
    from = b
    if b <= start || a >= end {
      push_token(out, b, tok.kind)
      continue
    }
    if a < start {
      push_token(out, start, tok.kind)
    }
    let mid = if b < end { b } else { end }
    push_token(out, mid, kind)
    if b > end {
      push_token(out, b, tok.kind)
    }
  }
  out
}

///|
fn tokenize_toml(line : String, state : LexState) -> (Array[Token], LexState) {
  let (toks0, next) = toml_base_lexer().tokenize(line, state)
  if state.bits != 0UL {
    return (toks0, next)
  }
  let trimmed = line.trim_start().to_owned()
  let start = line.length() - trimmed.length()
  if trimmed.has_prefix("[") {
    match line.rev_find("]") {
      Some(end) if end > start =>
        return (relabel_range(toks0, start, end + 1, TokenKind::Title), next)
      _ => ()
    }
  }
  (toks0, next)
}

///|
fn tokenize_html(line : String, state : LexState) -> (Array[Token], LexState) {
  let (toks0, next) = html_base_lexer().tokenize(line, state)
  // Color `<tag` and `</tag` identifiers as `Built`
  let out : Array[Token] = []
  let mut from = 0
  let mut after_tag_open = false
  for tok in toks0 {
    let seg = slice_str(line, from, tok.end)
    if tok.kind == TokenKind::Operator &&
      (seg.contains("<") || seg.contains("</")) {
      after_tag_open = true
      push_token(out, tok.end, TokenKind::Punctuation)
    } else if tok.kind == TokenKind::Operator && seg.contains(">") {
      after_tag_open = false
      push_token(out, tok.end, TokenKind::Punctuation)
    } else if after_tag_open && tok.kind == TokenKind::Text {
      after_tag_open = false
      push_token(out, tok.end, TokenKind::Built)
    } else {
      after_tag_open = false
      push_token(out, tok.end, tok.kind)
    }
    from = tok.end
  }
  (out, next)
}

///|
fn tokenize_diff(line : String) -> Array[Token] {
  let n = line.length()
  if n == 0 {
    return []
  }
  if line.has_prefix("+++") ||
    line.has_prefix("---") ||
    line.has_prefix("diff ") ||
    line.has_prefix("index ") {
    return [{ end: n, kind: TokenKind::Keyword, }]
  }
  if line.has_prefix("@@") {
    match line.find("@@") {
      Some(_) => return [{ end: n, kind: TokenKind::Meta, }]
      None => ()
    }
  }
  if line.has_prefix("+") {
    return [{ end: n, kind: TokenKind::String, }]
  }
  if line.has_prefix("-") {
    return [{ end: n, kind: TokenKind::Deletion, }]
  }
  [{ end: n, kind: TokenKind::Text, }]
}

///|
/// Tokenize one line of `lang` starting from `state`.
pub fn tokenize_line(
  lang : LanguageId,
  line : String,
  state : LexState,
) -> (Array[Token], LexState) {
  match lang {
    MoonBit => moonbit_lexer().tokenize(line, state)
    TypeScript => ts_lexer().tokenize(line, state)
    Rust => rust_lexer().tokenize(line, state)
    Go => go_lexer().tokenize(line, state)
    Python => python_lexer().tokenize(line, state)
    Json => {
      let (toks, next) = json_base_lexer().tokenize(line, state)
      (relabel_json_keys(line, toks), next)
    }
    Toml => tokenize_toml(line, state)
    Css => css_base_lexer().tokenize(line, state)
    Html => tokenize_html(line, state)
    Sql => sql_lexer().tokenize(line, state)
    Bash => bash_lexer().tokenize(line, state)
    Diff => (tokenize_diff(line), LexState::initial())
    Plain =>
      if line.length() == 0 {
        ([], LexState::initial())
      } else {
        ([{ end: line.length(), kind: TokenKind::Text, }], LexState::initial())
      }
  }
}

///|
/// Cached line tokenization result with its trailing `LexState`.
#derive(Eq, Debug)
pub(all) struct CachedLine {
  tokens : Array[Token]
  end_state : LexState
  settled : Bool
}

///|
/// Checkpoint-backed incremental syntax cache with a per-frame millisecond budget solver.
pub(all) struct HighlightCache {
  lang : LanguageId
  checkpoint_stride : Int32
  mut lines : Array[CachedLine]
  mut dirty_from : Int32
}

///|
pub fn HighlightCache::new(
  lang : LanguageId,
  checkpoint_stride~ : Int32 = 32,
) -> HighlightCache {
  let stride = if checkpoint_stride < 1 { 1 } else { checkpoint_stride }
  { lang, checkpoint_stride: stride, lines: [], dirty_from: 0, }
}

///|
pub fn HighlightCache::line_count(self : HighlightCache) -> Int32 {
  self.lines.length()
}

///|
pub fn HighlightCache::is_settled(self : HighlightCache) -> Bool {
  self.dirty_from >= self.lines.length()
}

///|
pub fn HighlightCache::tokens_for_line(
  self : HighlightCache,
  idx : Int32,
) -> Array[Token] {
  if idx < 0 || idx >= self.lines.length() {
    []
  } else {
    self.lines[idx].tokens
  }
}

///|
pub fn HighlightCache::state_after_line(
  self : HighlightCache,
  idx : Int32,
) -> LexState {
  if idx < 0 || idx >= self.lines.length() {
    LexState::initial()
  } else {
    self.lines[idx].end_state
  }
}

///|
/// Replace the tracked line count or mark lines dirty starting at `at`.
pub fn HighlightCache::invalidate_from(
  self : HighlightCache,
  at : Int32,
  new_line_count : Int32,
) -> Unit {
  let clamped = if at < 0 { 0 } else { at }
  if clamped < self.dirty_from {
    self.dirty_from = clamped
  }
  while self.lines.length() < new_line_count {
    self.lines.push({
      tokens: [],
      end_state: LexState::initial(),
      settled: false,
    })
  }
  while self.lines.length() > new_line_count {
    ignore(self.lines.pop())
  }
  let mut i = clamped
  while i < self.lines.length() {
    let cur = self.lines[i]
    if cur.settled {
      self.lines[i] = {
        tokens: cur.tokens,
        end_state: cur.end_state,
        settled: false,
      }
    }
    i = i + 1
  }
}

///|
/// Apply a line splice `[at .. at + removed)` -> `added` lines, preserving prefix state
/// and stopping later re-lexing early as soon as `end_state` converges.
pub fn HighlightCache::splice(
  self : HighlightCache,
  at : Int32,
  removed : Int32,
  added : Int32,
) -> Unit {
  let start = if at < 0 {
    0
  } else if at > self.lines.length() {
    self.lines.length()
  } else {
    at
  }
  let rem = if start + removed > self.lines.length() {
    self.lines.length() - start
  } else if removed < 0 {
    0
  } else {
    removed
  }
  let updated : Array[CachedLine] = []
  let mut i = 0
  while i < start {
    updated.push(self.lines[i])
    i = i + 1
  }
  let mut k = 0
  while k < added {
    updated.push({ tokens: [], end_state: LexState::initial(), settled: false, })
    k = k + 1
  }
  let mut j = start + rem
  while j < self.lines.length() {
    let old = self.lines[j]
    updated.push({
      tokens: old.tokens,
      end_state: old.end_state,
      settled: old.settled,
    })
    j = j + 1
  }
  self.lines = updated
  if start < self.dirty_from {
    self.dirty_from = start
  }
}

///|
/// Incrementally solve pending lines within `budget_ms` (default 2.0ms).
/// Returns the next unsettled line index, or `-1` when all lines are settled.
pub fn HighlightCache::solve_budget(
  self : HighlightCache,
  source_lines : Array[String],
  now_ms : () -> Double,
  budget_ms~ : Double = 2.0,
) -> Int32 {
  let total = source_lines.length()
  if self.lines.length() != total {
    self.invalidate_from(
      if self.dirty_from < total {
        self.dirty_from
      } else {
        total
      },
      total,
    )
  }
  let start_ms = now_ms()
  let mut idx = self.dirty_from
  if idx < 0 {
    idx = 0
  }
  while idx < total {
    let in_state = if idx == 0 {
      LexState::initial()
    } else {
      self.lines[idx - 1].end_state
    }
    let prev = self.lines[idx]
    let (toks, next_state) = tokenize_line(
      self.lang,
      source_lines[idx],
      in_state,
    )
    let state_unchanged = prev.settled &&
      prev.end_state == next_state &&
      prev.tokens == toks
    self.lines[idx] = { tokens: toks, end_state: next_state, settled: true, }
    idx = idx + 1
    if state_unchanged {
      // Skip ahead past any already-settled suffix whose input state didn't change
      while idx < total && self.lines[idx].settled {
        idx = idx + 1
      }
      if idx >= total {
        self.dirty_from = total
        return -1
      }
    }
    if idx < total && (idx % 16 == 0 || budget_ms <= 0.0) {
      if now_ms() - start_ms >= budget_ms {
        self.dirty_from = idx
        return idx
      }
    }
  }
  self.dirty_from = total
  -1
}
