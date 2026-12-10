///|
/// CJK-friendly CommonMark emphasis flanking.
/// Noncharacter U+FDD0 placed beside `*` or `~` runs where the CJK-friendly rule
/// allows opening or closing (`**涨幅：**5%`, `这是**「重点」**吗`) so the parser
/// treats the boundary as a letter and strips `CJK_FLANK_MARK` from output spans.
pub const CJK_FLANK_MARK : Char = '\u{FDD0}'

///|
priv enum FlankSide {
  Before
  After
}

///|
priv enum CharClass {
  Whitespace
  Punctuation
  Other
}

///|
/// Whether `c` is a CJK character under the CommonMark CJK-friendly amendment.
pub fn is_cjk_char(c : Char) -> Bool {
  let u = c.to_int()
  (u >= 0x1100 && u <= 0x11FF) ||
  u == 0x20A9 ||
  (u >= 0x2329 && u <= 0x232A) ||
  (u >= 0x2630 && u <= 0x2637) ||
  (u >= 0x268A && u <= 0x268F) ||
  (u >= 0x2E80 && u <= 0x2E99) ||
  (u >= 0x2E9B && u <= 0x2EF3) ||
  (u >= 0x2F00 && u <= 0x2FD5) ||
  (u >= 0x2FF0 && u <= 0x303E) ||
  (u >= 0x3041 && u <= 0x3096) ||
  (u >= 0x3099 && u <= 0x30FF) ||
  (u >= 0x3105 && u <= 0x312F) ||
  (u >= 0x3131 && u <= 0x318E) ||
  (u >= 0x3190 && u <= 0x31E5) ||
  (u >= 0x31EF && u <= 0x321E) ||
  (u >= 0x3220 && u <= 0x3247) ||
  (u >= 0x3250 && u <= 0xA48C) ||
  (u >= 0xA490 && u <= 0xA4C6) ||
  (u >= 0xA960 && u <= 0xA97C) ||
  (u >= 0xAC00 && u <= 0xD7A3) ||
  (u >= 0xD7B0 && u <= 0xD7C6) ||
  (u >= 0xD7CB && u <= 0xD7FB) ||
  (u >= 0xF900 && u <= 0xFAFF) ||
  (u >= 0xFE10 && u <= 0xFE19) ||
  (u >= 0xFE30 && u <= 0xFE52) ||
  (u >= 0xFE54 && u <= 0xFE66) ||
  (u >= 0xFE68 && u <= 0xFE6B) ||
  (u >= 0xFF01 && u <= 0xFFBE) ||
  (u >= 0xFFC2 && u <= 0xFFC7) ||
  (u >= 0xFFCA && u <= 0xFFCF) ||
  (u >= 0xFFD2 && u <= 0xFFD7) ||
  (u >= 0xFFDA && u <= 0xFFDC) ||
  (u >= 0xFFE0 && u <= 0xFFE6) ||
  (u >= 0xFFE8 && u <= 0xFFEE) ||
  (u >= 0x16FE0 && u <= 0x16FE4) ||
  (u >= 0x16FF0 && u <= 0x16FF6) ||
  (u >= 0x17000 && u <= 0x18CDA) ||
  (u >= 0x18CFF && u <= 0x18D20) ||
  (u >= 0x1B000 && u <= 0x1B128) ||
  u == 0x1B132 ||
  (u >= 0x1B150 && u <= 0x1B152) ||
  u == 0x1B155 ||
  (u >= 0x1B164 && u <= 0x1B168) ||
  (u >= 0x1B170 && u <= 0x1B2FB) ||
  (u >= 0x20000 && u <= 0x3FFFD)
}

///|
/// Unicode punctuation / symbol check for CommonMark flanking classification.
pub fn is_unicode_punctuation(c : Char) -> Bool {
  let u = c.to_int()
  if u < 128 {
    return (u >= 33 && u <= 47) ||
      (u >= 58 && u <= 64) ||
      (u >= 91 && u <= 96) ||
      (u >= 123 && u <= 126)
  }
  // General Unicode punctuation, currency/math symbols, CJK symbols & punctuation,
  // vertical/small forms, fullwidth ASCII punctuation & halfwidth punctuation.
  (u >= 0x00A1 && u <= 0x00BF) ||
  u == 0x00D7 ||
  u == 0x00F7 ||
  (u >= 0x2000 && u <= 0x206F) ||
  (u >= 0x20A0 && u <= 0x20CF) ||
  (u >= 0x2100 && u <= 0x2BFF) ||
  (u >= 0x2E00 && u <= 0x2E7F) ||
  (u >= 0x3001 && u <= 0x3020) ||
  u == 0x3030 ||
  u == 0x30FB ||
  (u >= 0xFE10 && u <= 0xFE19) ||
  (u >= 0xFE30 && u <= 0xFE6B) ||
  (u >= 0xFF01 && u <= 0xFF0F) ||
  (u >= 0xFF1A && u <= 0xFF20) ||
  (u >= 0xFF3B && u <= 0xFF40) ||
  (u >= 0xFF5B && u <= 0xFF65) ||
  (u >= 0xFFE0 && u <= 0xFFEE)
}

///|
fn char_class(c : Char?) -> CharClass {
  match c {
    None => Whitespace
    Some(ch) =>
      if is_js_ws(ch) {
        Whitespace
      } else if is_unicode_punctuation(ch) {
        Punctuation
      } else {
        Other
      }
  }
}

///|
fn is_delim_marker(c : Char?) -> Bool {
  match c {
    Some('*') | Some('_') | Some('~') => true
    _ => false
  }
}

///|
fn starts_quote_line(chars : Array[Char], idx : Int32) -> Bool {
  let mut i = idx
  while i > 0 && chars[i - 1] != '\n' {
    i = i - 1
  }
  while i < idx {
    let ch = chars[i]
    if ch != ' ' && ch != '\t' && ch != '>' {
      return false
    }
    i = i + 1
  }
  true
}

///|
fn cjk_before(chars : Array[Char], idx : Int32) -> Bool {
  if idx <= 0 {
    return false
  }
  let c = chars[idx - 1]
  let u = c.to_int()
  if u >= 0xE0100 && u <= 0xE01EF {
    return true
  }
  if u >= 0xFE00 && u <= 0xFE0E {
    return idx >= 2 && is_cjk_char(chars[idx - 2])
  }
  is_cjk_char(c)
}

///|
fn is_escaped_at(chars : Array[Char], idx : Int32) -> Bool {
  let mut backslashes = 0
  let mut i = idx - 1
  while i >= 0 && chars[i] == '\\' {
    backslashes = backslashes + 1
    i = i - 1
  }
  backslashes % 2 == 1
}

///|
fn flank_side(
  chars : Array[Char],
  start : Int32,
  before : Char?,
  after : Char?,
) -> FlankSide? {
  if is_delim_marker(before) || is_delim_marker(after) {
    return None
  }
  match (char_class(before), char_class(after)) {
    (Other, Punctuation) => {
      let after_cjk = match after {
        Some(c) => is_cjk_char(c)
        None => false
      }
      if after_cjk || cjk_before(chars, start) {
        Some(After)
      } else {
        None
      }
    }
    (Punctuation, Other) => {
      let before_cjk = match before {
        Some(c) => is_cjk_char(c)
        None => false
      }
      let after_cjk = match after {
        Some(c) => is_cjk_char(c)
        None => false
      }
      if (before_cjk || after_cjk) && !starts_quote_line(chars, start) {
        Some(Before)
      } else {
        None
      }
    }
    _ => None
  }
}

///|
/// Insert `CJK_FLANK_MARK` (`\u{FDD0}`) beside `*` or `~` delimiter runs where
/// the CJK-friendly CommonMark amendment permits opening/closing.
/// Returns `(marked_string, offsets_in_source)`.
pub fn mark_cjk_flanks(source : String) -> (String, Array[Int32]) {
  if !source.contains("*") && !source.contains("~") {
    return (source, [])
  }
  let chars = source.to_array()
  let mut has_non_ascii = false
  for c in chars {
    if c.to_int() >= 128 {
      has_non_ascii = true
      break
    }
  }
  if !has_non_ascii {
    return (source, [])
  }
  let marks : Array[Int32] = []
  let out = StringBuilder()
  let mut copied = 0
  let mut i = 0
  let n = chars.length()
  while i < n {
    let marker = chars[i]
    if marker != '*' && marker != '~' {
      i = i + 1
      continue
    }
    let start = i
    while i < n && chars[i] == marker {
      i = i + 1
    }
    if is_escaped_at(chars, start) {
      continue
    }
    let before = if start > 0 { Some(chars[start - 1]) } else { None }
    let after = if i < n { Some(chars[i]) } else { None }
    match flank_side(chars, start, before, after) {
      None => ()
      Some(side) => {
        let at = match side {
          Before => start
          After => i
        }
        let mut k = copied
        while k < at {
          out.write_char(chars[k])
          k = k + 1
        }
        out.write_char(CJK_FLANK_MARK)
        marks.push(at)
        copied = at
      }
    }
  }
  if marks.length() == 0 {
    (source, [])
  } else {
    let mut k = copied
    while k < n {
      out.write_char(chars[k])
      k = k + 1
    }
    (out.to_string(), marks)
  }
}

///|
/// Remove `CJK_FLANK_MARK` (`\u{FDD0}`) from a string.
pub fn strip_cjk_marks(text : String) -> String {
  if !text.contains("\u{FDD0}") {
    return text
  }
  let sb = StringBuilder()
  for c in text {
    if c != CJK_FLANK_MARK {
      sb.write_char(c)
    }
  }
  sb.to_string()
}

///|
/// Remove `CJK_FLANK_MARK` from every `Span.text`, merging adjacent equal spans.
pub fn strip_cjk_marks_from_spans(spans : Array[Span]) -> Array[Span] {
  let out : Array[Span] = []
  for sp in spans {
    let cleaned = strip_cjk_marks(sp.text)
    if cleaned != "" {
      if out.length() > 0 {
        let last = out[out.length() - 1]
        if last.style == sp.style && last.href == sp.href {
          out[out.length() - 1] = {
            text: last.text + cleaned,
            style: sp.style,
            href: sp.href,
          }
          continue
        }
      }
      out.push({ text: cleaned, style: sp.style, href: sp.href, })
    }
  }
  out
}
