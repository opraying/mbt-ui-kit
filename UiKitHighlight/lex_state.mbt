///|
/// 40-bit packed cross-line lexer state:
/// - bits 0..7:   mode (0 = code, 1+k = block comment k, 32+j = string j, 0xFE = custom)
/// - bits 8..15:  depth of nested block comments
/// - bits 16..39: up to 3 interpolation stack entries, 8 bits each:
///                ((string_index + 1) << 3) | open_braces (0..7)
#derive(Eq, Hash, Debug)
pub(all) struct LexState {
  bits : UInt64
}

///|
pub const LEX_MODE_COMMENT : Int32 = 1

///|
pub const LEX_MODE_STRING : Int32 = 32

///|
pub fn LexState::initial() -> LexState {
  { bits: 0UL, }
}

///|
pub fn LexState::from_bits(bits : UInt64) -> LexState {
  { bits: bits & 0xFFFFFFFFFFUL, }
}

///|
pub fn LexState::pack(mode : Int32, depth : Int32, stack : UInt64) -> LexState {
  let m = (mode & 0xff).to_uint64()
  let d = (depth & 0xff).to_uint64()
  let s = stack & 0xffffffUL
  { bits: m | (d << 8) | (s << 16), }
}

///|
pub fn LexState::mode(self : LexState) -> Int32 {
  (self.bits & 0xffUL).to_int()
}

///|
pub fn LexState::depth(self : LexState) -> Int32 {
  ((self.bits >> 8) & 0xffUL).to_int()
}

///|
pub fn LexState::stack(self : LexState) -> UInt64 {
  (self.bits >> 16) & 0xffffffUL
}

///|
/// String literal rule for `TableLexer`.
pub(all) struct LexString {
  open : String
  close : String
  escape : Char?
  multiline : Bool
  interp_open : String
  interp_close : String
  prefix : String
  dollar : Bool
  kind : TokenKind
}

///|
pub fn lex_string(
  open : String,
  close : String,
  escape~ : Char? = Some('\\'),
  multiline~ : Bool = false,
  interp_open~ : String = "",
  interp_close~ : String = "",
  prefix~ : String = "",
  dollar~ : Bool = false,
  kind~ : TokenKind = TokenKind::String,
) -> LexString {
  {
    open,
    close,
    escape,
    multiline,
    interp_open,
    interp_close,
    prefix,
    dollar,
    kind,
  }
}

///|
pub(all) struct TableLexer {
  line_comments : Array[String]
  block_comments : Array[(String, String)]
  nest_comments : Bool
  strings : Array[LexString]
  words : Map[String, TokenKind]
  fold_case : Bool
  ident_chars : String
  capital_types : Bool
  calls : Bool
  keys : Bool
  assign_keys : Bool
  decorator : Char?
  directives : Bool
  regexps : Bool
  variables : Bool
  operators : String
  has_prefixes : Bool
}

///|
pub fn table_lexer(
  line_comments~ : Array[String] = [],
  block_comments~ : Array[(String, String)] = [],
  nest_comments~ : Bool = false,
  strings~ : Array[LexString] = [],
  words~ : Map[String, TokenKind] = Map([]),
  fold_case~ : Bool = false,
  ident_chars~ : String = "",
  capital_types~ : Bool = false,
  calls~ : Bool = false,
  keys~ : Bool = false,
  assign_keys~ : Bool = false,
  decorator~ : Char? = None,
  directives~ : Bool = false,
  regexps~ : Bool = false,
  variables~ : Bool = false,
  operators~ : String = "+-*/%=<>!&|^~?:.",
) -> TableLexer {
  let mut has_prefixes = false
  for s in strings {
    if s.prefix != "" {
      has_prefixes = true
      break
    }
  }
  {
    line_comments,
    block_comments,
    nest_comments,
    strings,
    words,
    fold_case,
    ident_chars,
    capital_types,
    calls,
    keys,
    assign_keys,
    decorator,
    directives,
    regexps,
    variables,
    operators,
    has_prefixes,
  }
}

///|
priv struct LexCursor {
  line : String
  tokens : Array[Token]
  mut mode : Int32
  mut depth : Int32
  mut stack : UInt64
  mut prev_dot : Bool
  mut regex_ok : Bool
}

///|
fn code_at(s : String, i : Int32) -> Int32 {
  s.code_unit_at(i).to_int()
}

///|
fn has_prefix_at(s : String, i : Int32, pat : String) -> Bool {
  let n = pat.length()
  if i + n > s.length() {
    return false
  }
  let mut k = 0
  while k < n {
    if s.code_unit_at(i + k) != pat.code_unit_at(k) {
      return false
    }
    k = k + 1
  }
  true
}

///|
fn slice_str(s : String, start : Int32, end : Int32) -> String {
  if start >= end {
    ""
  } else {
    s.clamped_view(start~, end~).to_owned()
  }
}

///|
fn is_ascii_digit(c : Int32) -> Bool {
  c >= 48 && c <= 57
}

///|
fn is_ascii_alpha(c : Int32) -> Bool {
  (c >= 97 && c <= 122) || (c >= 65 && c <= 90)
}

///|
fn is_ascii_upper(c : Int32) -> Bool {
  c >= 65 && c <= 90
}

///|
fn is_ident_byte(c : Int32) -> Bool {
  c == 95 || is_ascii_alpha(c) || is_ascii_digit(c)
}

///|
fn str_contains_code(s : String, code : Int32) -> Bool {
  let mut i = 0
  while i < s.length() {
    if code_at(s, i) == code {
      return true
    }
    i = i + 1
  }
  false
}

///|
fn ident_start_at(s : String, i : Int32, extra : String) -> Bool {
  if i >= s.length() {
    return false
  }
  let c = code_at(s, i)
  if c < 128 {
    c == 95 ||
    is_ascii_alpha(c) ||
    (c != 45 && c != 46 && extra != "" && str_contains_code(extra, c))
  } else {
    true
  }
}

///|
fn ident_part_at(s : String, i : Int32, extra : String) -> Bool {
  if i >= s.length() {
    return false
  }
  let c = code_at(s, i)
  if c < 128 {
    is_ident_byte(c) || (extra != "" && str_contains_code(extra, c))
  } else {
    true
  }
}

///|
fn step_unit(s : String, i : Int32) -> Int32 {
  let c = code_at(s, i)
  if c >= 0xD800 && c <= 0xDBFF && i + 1 < s.length() {
    let c2 = code_at(s, i + 1)
    if c2 >= 0xDC00 && c2 <= 0xDFFF {
      return 2
    }
  }
  1
}

///|
fn dollar_end(line : String, i : Int32) -> Int32 {
  let n = line.length()
  let mut j = i + 1
  if j < n && code_at(line, j) == 123 { // '{'
    while j < n && code_at(line, j) != 125 {
      j = j + 1
    }
    return if j + 1 < n { j + 1 } else { n }
  }
  if j < n {
    let c = code_at(line, j)
    if str_contains_code("@*#?$!-0123456789", c) {
      return j + 1
    }
  }
  while j < n && is_ident_byte(code_at(line, j)) {
    j = j + 1
  }
  j
}

///|
fn TableLexer::starts_comment(
  self : TableLexer,
  line : String,
  i : Int32,
) -> Bool {
  for p in self.line_comments {
    if has_prefix_at(line, i, p) {
      return true
    }
  }
  for b in self.block_comments {
    if has_prefix_at(line, i, b.0) {
      return true
    }
  }
  false
}

///|
fn TableLexer::string_start(
  self : TableLexer,
  st : LexCursor,
  i : Int32,
  prefix : String,
) -> (Int32, Bool) {
  let mut k = 0
  while k < self.strings.length() {
    let s = self.strings[k]
    if s.prefix == prefix && has_prefix_at(st.line, i, s.open) {
      let e = i + s.open.length()
      push_token(st.tokens, e, s.kind)
      st.mode = LEX_MODE_STRING + k
      st.prev_dot = false
      return (e, true)
    }
    k = k + 1
  }
  (i, false)
}

///|
fn TableLexer::in_comment(
  self : TableLexer,
  st : LexCursor,
  i : Int32,
) -> Int32 {
  let idx = st.mode - LEX_MODE_COMMENT
  if idx < 0 || idx >= self.block_comments.length() {
    st.mode = 0
    return st.line.length()
  }
  let (open_c, close_c) = self.block_comments[idx]
  let line = st.line
  let n = line.length()
  let mut j = i
  while j < n {
    if self.nest_comments && has_prefix_at(line, j, open_c) {
      st.depth = st.depth + 1
      j = j + open_c.length()
      continue
    }
    if has_prefix_at(line, j, close_c) {
      j = j + close_c.length()
      if st.depth > 0 {
        st.depth = st.depth - 1
        continue
      }
      st.mode = 0
      break
    }
    j = j + 1
  }
  push_token(st.tokens, j, TokenKind::Comment)
  j
}

///|
fn TableLexer::in_string(self : TableLexer, st : LexCursor, i : Int32) -> Int32 {
  let k = st.mode - LEX_MODE_STRING
  if k < 0 || k >= self.strings.length() {
    st.mode = 0
    return st.line.length()
  }
  let s = self.strings[k]
  let line = st.line
  let n = line.length()
  let mut j = i
  while j < n {
    let c = code_at(line, j)
    match s.escape {
      Some(esc) if c == esc.to_int() => {
        push_token(st.tokens, j, s.kind)
        let e = if j + 1 < n { j + 1 + step_unit(line, j + 1) } else { n }
        push_token(st.tokens, e, TokenKind::Escape)
        j = e
        continue
      }
      _ => ()
    }
    if has_prefix_at(line, j, s.close) {
      let e = j + s.close.length()
      push_token(st.tokens, e, s.kind)
      st.mode = 0
      st.regex_ok = false
      return e
    }
    if s.interp_open != "" && has_prefix_at(line, j, s.interp_open) {
      push_token(st.tokens, j, s.kind)
      let e = j + s.interp_open.length()
      push_token(st.tokens, e, TokenKind::Escape)
      if st.stack >> 16 == 0UL && k + 1 < 32 {
        st.stack = (st.stack << 8) | ((k + 1).to_uint64() << 3)
        st.mode = 0
        st.regex_ok = true
        return e
      }
      j = e
      continue
    }
    if s.dollar &&
      c == 36 &&
      j + 1 < n &&
      (is_ident_byte(code_at(line, j + 1)) || code_at(line, j + 1) == 123) {
      push_token(st.tokens, j, s.kind)
      let e = dollar_end(line, j)
      push_token(st.tokens, e, TokenKind::Attr)
      j = e
      continue
    }
    j = j + 1
  }
  push_token(st.tokens, n, s.kind)
  n
}

///|
fn assign_ahead(line : String, i0 : Int32, extra : String) -> Bool {
  let n = line.length()
  let mut i = i0
  while i < n && code_at(line, i) == 46 {
    i = i + 1
    if i < n && code_at(line, i) == 34 {
      i = i + 1
      while i < n && code_at(line, i) != 34 {
        if code_at(line, i) == 92 {
          i = i + 1
        }
        i = i + 1
      }
      i = i + 1
    } else if has_prefix_at(line, i, "${") {
      while i < n && code_at(line, i) != 125 {
        i = i + 1
      }
      i = i + 1
    } else {
      while i < n && ident_part_at(line, i, extra) {
        i = i + step_unit(line, i)
      }
    }
  }
  while i < n && (code_at(line, i) == 32 || code_at(line, i) == 9) {
    i = i + 1
  }
  i < n && code_at(line, i) == 61 && (i + 1 == n || code_at(line, i + 1) != 61)
}

///|
fn TableLexer::code_step(self : TableLexer, st : LexCursor, i : Int32) -> Int32 {
  let line = st.line
  let n = line.length()
  let c = code_at(line, i)
  if c == 32 || c == 9 || c == 13 || c == 12 {
    let mut j = i + 1
    while j < n {
      let d = code_at(line, j)
      if d == 32 || d == 9 || d == 13 || d == 12 {
        j = j + 1
      } else {
        break
      }
    }
    push_token(st.tokens, j, TokenKind::Text)
    return j
  }
  if st.stack != 0UL {
    let top = (st.stack & 0xffUL).to_int()
    let str_idx = (top >> 3) - 1
    let braces = top & 7
    if str_idx >= 0 && str_idx < self.strings.length() {
      let s = self.strings[str_idx]
      if c == 123 && s.interp_close == "}" {
        if braces < 7 {
          st.stack = st.stack + 1UL
        }
        push_token(st.tokens, i + 1, TokenKind::Punctuation)
        return i + 1
      }
      if (braces == 0 || s.interp_close != "}") &&
        has_prefix_at(line, i, s.interp_close) {
        st.stack = st.stack >> 8
        st.mode = LEX_MODE_STRING + str_idx
        let e = i + s.interp_close.length()
        push_token(st.tokens, e, TokenKind::Escape)
        return e
      }
      if c == 125 && braces > 0 {
        st.stack = st.stack - 1UL
        push_token(st.tokens, i + 1, TokenKind::Punctuation)
        return i + 1
      }
    }
  }
  let mut k = 0
  while k < self.block_comments.length() {
    let open_c = self.block_comments[k].0
    if has_prefix_at(line, i, open_c) {
      st.mode = LEX_MODE_COMMENT + k
      st.depth = 0
      let e = i + open_c.length()
      push_token(st.tokens, e, TokenKind::Comment)
      return e
    }
    k = k + 1
  }
  for p in self.line_comments {
    if has_prefix_at(line, i, p) {
      push_token(st.tokens, n, TokenKind::Comment)
      return n
    }
  }
  let (sj, sok) = self.string_start(st, i, "")
  if sok {
    return sj
  }
  if self.directives && c == 35 {
    let mut only_ws = true
    let mut p = 0
    while p < i {
      let pc = code_at(line, p)
      if pc != 32 && pc != 9 {
        only_ws = false
        break
      }
      p = p + 1
    }
    if only_ws {
      let mut j = i + 1
      while j < n && (code_at(line, j) == 32 || code_at(line, j) == 9) {
        j = j + 1
      }
      while j < n && is_ident_byte(code_at(line, j)) {
        j = j + 1
      }
      push_token(st.tokens, j, TokenKind::Meta)
      return j
    }
  }
  match self.decorator {
    Some(dec) if c == dec.to_int() &&
      i + 1 < n &&
      ident_start_at(line, i + 1, self.ident_chars) => {
      let mut j = i + 1
      while j < n &&
            (ident_part_at(line, j, self.ident_chars) || code_at(line, j) == 46) {
        j = j + step_unit(line, j)
      }
      push_token(st.tokens, j, TokenKind::Meta)
      return j
    }
    _ => ()
  }
  if self.variables && c == 36 && i + 1 < n {
    let j = dollar_end(line, i)
    if j > i + 1 {
      push_token(st.tokens, j, TokenKind::Attr)
      st.prev_dot = false
      st.regex_ok = false
      return j
    }
  }
  // Numbers
  if is_ascii_digit(c) ||
    (
      c == 46 &&
      i + 1 < n &&
      is_ascii_digit(code_at(line, i + 1)) &&
      !st.prev_dot
    ) {
    let hex = c == 48 &&
      i + 1 < n &&
      (code_at(line, i + 1) == 120 || code_at(line, i + 1) == 88)
    let mut j = i + 1
    while j < n {
      let d = code_at(line, j)
      if is_ident_byte(d) {
        j = j + 1
        continue
      }
      if d == 46 && j + 1 < n && is_ascii_digit(code_at(line, j + 1)) {
        j = j + 1
        continue
      }
      if d == 43 || d == 45 {
        let e = code_at(line, j - 1)
        if (!hex && (e == 101 || e == 69)) || (hex && (e == 112 || e == 80)) {
          j = j + 1
          continue
        }
      }
      break
    }
    push_token(st.tokens, j, TokenKind::Number)
    st.prev_dot = false
    st.regex_ok = false
    return j
  }
  // Identifiers / keywords
  if ident_start_at(line, i, self.ident_chars) {
    let mut j = i
    while j < n && ident_part_at(line, j, self.ident_chars) {
      j = j + step_unit(line, j)
    }
    let word = slice_str(line, i, j)
    if j < n && self.has_prefixes {
      let (pk, pok) = self.string_start(st, j, word)
      if pok {
        return pk
      }
    }
    let key = if self.fold_case { word.to_lower() } else { word }
    let mut kind = TokenKind::Text
    let mut matched_kw = false
    if !st.prev_dot {
      match self.words.get(key) {
        Some(kw) => {
          kind = kw
          matched_kw = true
        }
        None => ()
      }
    }
    if !matched_kw {
      let mut m = j
      while m < n && (code_at(line, m) == 32 || code_at(line, m) == 9) {
        m = m + 1
      }
      let next = if m < n { code_at(line, m) } else { 0 }
      if self.keys && next == 58 && (m + 1 >= n || code_at(line, m + 1) != 58) {
        kind = TokenKind::Attr
      } else if self.assign_keys && assign_ahead(line, m, self.ident_chars) {
        kind = TokenKind::Attr
      } else if self.calls &&
        (next == 40 || (next == 33 && m + 1 < n && code_at(line, m + 1) == 40)) {
        kind = TokenKind::Title
      } else if st.prev_dot {
        kind = TokenKind::Attr
      } else if self.capital_types && is_ascii_upper(code_at(line, i)) {
        kind = TokenKind::Built
      }
    }
    push_token(st.tokens, j, kind)
    st.prev_dot = false
    st.regex_ok = kind == TokenKind::Keyword
    return j
  }
  // Regexp literal
  if self.regexps &&
    c == 47 &&
    st.regex_ok &&
    i + 1 < n &&
    code_at(line, i + 1) != 47 &&
    code_at(line, i + 1) != 42 {
    let mut j = i + 1
    let mut in_class = false
    let mut closed = false
    while j < n {
      let d = code_at(line, j)
      if d == 92 {
        j = j + 2
        continue
      }
      if d == 91 {
        in_class = true
      } else if d == 93 {
        in_class = false
      } else if d == 47 && !in_class {
        closed = true
        break
      }
      j = j + 1
    }
    if closed {
      j = j + 1
      while j < n && code_at(line, j) >= 97 && code_at(line, j) <= 122 {
        j = j + 1
      }
      push_token(st.tokens, j, TokenKind::Regexp)
      st.regex_ok = false
      return j
    }
  }
  if str_contains_code("()[]{},;", c) {
    push_token(st.tokens, i + 1, TokenKind::Punctuation)
    st.prev_dot = false
    st.regex_ok = c != 41 && c != 93 && c != 125
    return i + 1
  }
  if c == 46 {
    push_token(st.tokens, i + 1, TokenKind::Punctuation)
    st.prev_dot = true
    st.regex_ok = false
    return i + 1
  }
  if str_contains_code(self.operators, c) {
    let mut j = i + 1
    while j < n &&
          str_contains_code(self.operators, code_at(line, j)) &&
          !self.starts_comment(line, j) {
      j = j + 1
    }
    push_token(st.tokens, j, TokenKind::Operator)
    st.prev_dot = false
    st.regex_ok = true
    return j
  }
  let step = step_unit(line, i)
  push_token(st.tokens, i + step, TokenKind::Text)
  st.prev_dot = false
  i + step
}

///|
/// Tokenize a single line starting from cross-line `state`, returning `(tokens, next_state)`.
pub fn TableLexer::tokenize(
  self : TableLexer,
  line : String,
  state : LexState,
) -> (Array[Token], LexState) {
  let st : LexCursor = {
    line,
    tokens: [],
    mode: state.mode(),
    depth: state.depth(),
    stack: state.stack(),
    prev_dot: false,
    regex_ok: true,
  }
  let mut i = 0
  while i < line.length() {
    if st.mode >= LEX_MODE_STRING {
      i = self.in_string(st, i)
    } else if st.mode >= LEX_MODE_COMMENT {
      i = self.in_comment(st, i)
    } else {
      i = self.code_step(st, i)
    }
  }
  if st.mode >= LEX_MODE_STRING {
    let idx = st.mode - LEX_MODE_STRING
    if idx < 0 || idx >= self.strings.length() || !self.strings[idx].multiline {
      st.mode = 0
      st.stack = 0UL
    }
  }
  (st.tokens, LexState::pack(st.mode, st.depth, st.stack))
}
