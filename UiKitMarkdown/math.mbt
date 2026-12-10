///|
/// Rewrite `\(...\)` / `\[...\]` outside fenced / inline code to `$$...$$`.
pub fn normalize_latex_delimiters(source : String) -> String {
  if !source.contains("\\(") && !source.contains("\\[") {
    return source
  }
  let mut out = ""
  let mut i = 0
  let mut fence : String? = None
  while i < source.length() {
    match fence {
      Some(f) =>
        if has_at(source, i, f) {
          out = out + f
          i = i + f.length()
          fence = None
        } else {
          match char_at(source, i) {
            Some(c) => out = out + c.to_string()
            None => ()
          }
          i = i + 1
        }
      None =>
        if has_at(source, i, "```") {
          let mut n = 3
          while char_at(source, i + n) == Some('`') {
            n = n + 1
          }
          let f = slice(source, i, i + n)
          fence = Some(f)
          out = out + f
          i = i + n
        } else if char_at(source, i) == Some('`') {
          match find_from(source, "`", i + 1) {
            Some(end) => {
              out = out + slice(source, i, end + 1)
              i = end + 1
            }
            None => {
              match char_at(source, i) {
                Some(c) => out = out + c.to_string()
                None => ()
              }
              i = i + 1
            }
          }
        } else if has_at(source, i, "\\[") {
          match find_from(source, "\\]", i + 2) {
            Some(end) => {
              out = out + "$$" + slice(source, i + 2, end) + "$$"
              i = end + 2
            }
            None => {
              out = out + "\\["
              i = i + 2
            }
          }
        } else if has_at(source, i, "\\(") {
          match find_from(source, "\\)", i + 2) {
            Some(end) => {
              out = out + "$$" + slice(source, i + 2, end) + "$$"
              i = end + 2
            }
            None => {
              out = out + "\\("
              i = i + 2
            }
          }
        } else {
          match char_at(source, i) {
            Some(c) => out = out + c.to_string()
            None => ()
          }
          i = i + 1
        }
    }
  }
  out
}

///|
#derive(Eq, Debug)
pub(all) enum MathSegment {
  Text(String)
  Math(source~ : String, display~ : MathDisplay)
}

///|
/// Split a paragraph that may contain `$$...$$` into text / math segments.
pub fn split_math_segments(text : String) -> Array[MathSegment] {
  let segments : Array[MathSegment] = []
  let mut plain = ""
  let mut i = 0
  fn flush() -> Unit {
    if plain != "" {
      segments.push(MathSegment::Text(plain))
      plain = ""
    }
  }

  while i < text.length() {
    if has_at(text, i, "$$") {
      match find_from(text, "$$", i + 2) {
        Some(end) if end > i => {
          flush()
          let body = slice(text, i + 2, end)
          let display = if body.contains("\n") ||
            (i == 0 && end + 2 >= text.length()) {
            MathDisplay::Block
          } else {
            MathDisplay::Inline
          }
          segments.push(MathSegment::Math(source=body, display~))
          i = end + 2
          continue
        }
        _ => ()
      }
    }
    match char_at(text, i) {
      Some(c) => plain = plain + c.to_string()
      None => ()
    }
    i = i + 1
  }
  flush()
  segments
}

///|
fn is_cmd_end(s : String, at : Int32) -> Bool {
  match char_at(s, at) {
    None => true
    Some(c) => !is_word(c)
  }
}

///|
fn replace_cmd(s : String, cmd : String, glyph : String) -> String {
  let needle = "\\" + cmd
  let mut out = ""
  let mut i = 0
  while i < s.length() {
    if has_at(s, i, needle) && is_cmd_end(s, i + needle.length()) {
      out = out + glyph
      i = i + needle.length()
    } else {
      match char_at(s, i) {
        Some(c) => out = out + c.to_string()
        None => ()
      }
      i = i + 1
    }
  }
  out
}

///|
fn collapse_ws(s : String) -> String {
  let mut out = ""
  let mut in_ws = false
  for c in s {
    if is_js_ws(c) {
      if !in_ws {
        out = out + " "
        in_ws = true
      }
    } else {
      in_ws = false
      out = out + c.to_string()
    }
  }
  out.trim().to_owned()
}

///|
fn replace_brace_wrap(s : String, open : String, prefix : String) -> String {
  let mut out = ""
  let mut i = 0
  while i < s.length() {
    if has_at(s, i, open) {
      match find_from(s, "}", i + open.length()) {
        Some(end) => {
          out = out + prefix + "(" + slice(s, i + open.length(), end) + ")"
          i = end + 1
          continue
        }
        None => ()
      }
    }
    match char_at(s, i) {
      Some(c) => out = out + c.to_string()
      None => ()
    }
    i = i + 1
  }
  out
}

///|
fn replace_sqrt(s : String) -> String {
  let mut out = ""
  let mut i = 0
  while i < s.length() {
    if has_at(s, i, "\\sqrt") {
      let mut j = i + 5
      while is_js_ws_at(s, j) {
        j = j + 1
      }
      if char_at(s, j) == Some('{') {
        match find_from(s, "}", j + 1) {
          Some(end) => {
            out = out + "√(" + slice(s, j + 1, end) + ")"
            i = end + 1
            continue
          }
          None => ()
        }
      }
    }
    match char_at(s, i) {
      Some(c) => out = out + c.to_string()
      None => ()
    }
    i = i + 1
  }
  out
}

///|
/// Default paint: TeX source as shaped monospace text (no `$$` wrappers).
pub fn shaped_math_text(source : String) -> String {
  let body = collapse_ws(source)
  if body.length() == 0 {
    return "\u{2205}"
  }
  let mut out = body
  out = replace_cmd(out, "times", "×")
  out = replace_cmd(out, "cdot", "·")
  out = replace_cmd(out, "pm", "±")
  out = replace_cmd(out, "neq", "≠")
  out = replace_cmd(out, "leq", "≤")
  out = replace_cmd(out, "geq", "≥")
  out = replace_cmd(out, "infty", "∞")
  out = replace_cmd(out, "alpha", "α")
  out = replace_cmd(out, "beta", "β")
  out = replace_cmd(out, "gamma", "γ")
  out = replace_cmd(out, "pi", "π")
  out = replace_cmd(out, "theta", "θ")
  out = replace_cmd(out, "sum", "∑")
  out = replace_cmd(out, "prod", "∏")
  out = replace_cmd(out, "int", "∫")
  out = replace_sqrt(out)
  out = replace_brace_wrap(out, "^{", "^")
  out = replace_brace_wrap(out, "_{", "_")
  out
}
