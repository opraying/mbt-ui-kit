///|
fn char_at(s : String, i : Int32) -> Char? {
  if i < 0 || i >= s.length() {
    None
  } else {
    let v = s.clamped_view(start=i, end=i + 1)
    let mut c : Char? = None
    for ch in v {
      c = Some(ch)
    }
    c
  }
}

///|
fn slice(s : String, start : Int32, end : Int32) -> String {
  let lo = if start < 0 { 0 } else { start }
  let hi = if end > s.length() { s.length() } else { end }
  if lo >= hi {
    ""
  } else {
    s.clamped_view(start=lo, end=hi).to_owned()
  }
}

///|
fn slice_from(s : String, start : Int32) -> String {
  slice(s, start, s.length())
}

///|
fn has_at(s : String, start : Int32, needle : String) -> Bool {
  slice_from(s, start).has_prefix(needle)
}

///|
fn is_space(c : Char) -> Bool {
  c == ' ' || c == '\t'
}

///|
fn is_ws(c : Char) -> Bool {
  is_space(c) || c == '\n' || c == '\r'
}

///|
/// JS `/\s/` without the unicode flag (streaming repair).
fn is_js_ws(c : Char) -> Bool {
  is_ws(c) || c == '\u{000B}' || c == '\u{000C}' || c == '\u{00A0}'
}

///|
fn is_word(c : Char) -> Bool {
  is_digit(c) || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '_'
}

///|
fn trim_end_ws(s : String) -> String {
  let mut end = s.length()
  while end > 0 {
    match char_at(s, end - 1) {
      Some(c) if is_js_ws(c) => end = end - 1
      _ => break
    }
  }
  slice(s, 0, end)
}

///|
fn run_len(text : String, at : Int32, ch : Char) -> Int32 {
  let mut n = 0
  while char_at(text, at + n) == Some(ch) {
    n = n + 1
  }
  n
}

///|
fn is_js_ws_at(s : String, i : Int32) -> Bool {
  match char_at(s, i) {
    Some(c) => is_js_ws(c)
    None => false
  }
}

///|
fn imin(a : Int32, b : Int32) -> Int32 {
  if a < b {
    a
  } else {
    b
  }
}

///|
fn is_digit(c : Char) -> Bool {
  c >= '0' && c <= '9'
}

///|
fn count_prefix(s : String, c : Char) -> Int32 {
  let mut n = 0
  for ch in s {
    if ch == c {
      n = n + 1
    } else {
      break
    }
  }
  n
}

///|
fn skip_spaces(s : String, start : Int32) -> Int32 {
  let mut i = start
  while i < s.length() {
    match char_at(s, i) {
      Some(c) if is_space(c) => i = i + 1
      _ => break
    }
  }
  i
}

///|
fn find_from(s : String, needle : String, from : Int32) -> Int32? {
  let rest = slice_from(s, from)
  match rest.find(needle) {
    None => None
    Some(rel) => Some(from + rel)
  }
}

///|
/// Index of `close` at or after `from`, not preceded by a backslash. `-1` if missing.
fn find_close(text : String, close : String, from : Int32) -> Int32 {
  let mut at = from
  while at < text.length() {
    match find_from(text, close, at) {
      None => return -1
      Some(i) =>
        if i > 0 && char_at(text, i - 1) == Some('\\') {
          at = i + 1
        } else {
          return i
        }
    }
  }
  -1
}

///|
fn is_http_url(url : String) -> Bool {
  let s = url.trim().to_lower().to_owned()
  s.has_prefix("http://") || s.has_prefix("https://")
}
