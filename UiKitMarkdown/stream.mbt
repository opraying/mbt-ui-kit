///|
#derive(Eq, Debug)
pub(all) struct StreamingSplit {
  completed_prefix : String
  active_tail : String
}

///|
fn strip_quote_prefix(line : String) -> String {
  let mut i = 0
  while i < line.length() {
    match char_at(line, i) {
      Some(' ') | Some('\t') | Some('>') => i = i + 1
      _ => break
    }
  }
  slice_from(line, i)
}

///|
fn parse_fence_open(line : String) -> (Char, Int32)? {
  let content = strip_quote_prefix(line)
  match char_at(content, 0) {
    Some(ch) if ch == '`' || ch == '~' => {
      let len = run_len(content, 0, ch)
      if len >= 3 {
        if ch == '`' {
          let rest = slice_from(content, len)
          if rest.contains("`") {
            return None
          }
        }
        Some((ch, len))
      } else {
        None
      }
    }
    _ => None
  }
}

///|
fn fence_closes(line : String, ch : Char, min_len : Int32) -> Bool {
  let content = strip_quote_prefix(line).trim_end().to_owned()
  if content.length() < min_len {
    return false
  }
  let len = run_len(content, 0, ch)
  len >= min_len && len == content.length()
}

///|
fn partial_fence_closer(line : String, ch : Char, min_len : Int32) -> Bool {
  let content = strip_quote_prefix(line).trim_end().to_owned()
  if content.length() == 0 || content.length() >= min_len {
    return false
  }
  run_len(content, 0, ch) == content.length()
}

///|
fn is_math_fence_open(line : String) -> Bool {
  let t = strip_quote_prefix(line).trim().to_owned()
  t == "$$"
}

///|
fn is_math_fence_close(line : String) -> Bool {
  let t = strip_quote_prefix(line).trim().to_owned()
  t.has_prefix("$$")
}

///|
/// Split `source` at the last block boundary: blank lines outside a fenced
/// code or display-math block advance the sealed cursor; an open fence swallows to EOF.
pub fn split_completed_blocks(source : String) -> StreamingSplit {
  let mut code_fence : (Char, Int32)? = None
  let mut in_math = false
  let mut start = 0
  let mut tail = 0
  while start < source.length() {
    let nl = match find_from(source, "\n", start) {
      None => -1
      Some(i) => i
    }
    let open_end = nl < 0
    let end = if nl < 0 { source.length() } else { nl }
    let next = end + 1
    let line = slice(source, start, end)
    match code_fence {
      Some((ch, len)) =>
        if fence_closes(line, ch, len) {
          code_fence = None
          tail = next
        } else if open_end && partial_fence_closer(line, ch, len) {
          // Hold partial closing fence in active_tail
          break
        }
      None =>
        if in_math {
          if is_math_fence_close(line) {
            in_math = false
            tail = next
          }
        } else {
          match parse_fence_open(line) {
            Some(f) => if !open_end { code_fence = Some(f) }
            None =>
              if is_math_fence_open(line) {
                if !open_end {
                  in_math = true
                }
              } else if line.trim() == "" && !open_end {
                tail = next
              }
          }
        }
    }
    start = next
  }
  let at = imin(tail, source.length())
  {
    completed_prefix: slice(source, 0, at),
    active_tail: slice_from(source, at),
  }
}

///|
fn code_spans(text : String) -> (Array[(Int32, Int32)], (Int32, Int32)?) {
  let spans : Array[(Int32, Int32)] = []
  let mut i = 0
  while i < text.length() {
    if char_at(text, i) == Some('\\') {
      i = i + 2
      continue
    }
    if char_at(text, i) != Some('`') {
      i = i + 1
      continue
    }
    let len = run_len(text, i, '`')
    let mut j = i + len
    let mut closed : Int32? = None
    while j < text.length() {
      if char_at(text, j) == Some('`') {
        let n = run_len(text, j, '`')
        if n == len {
          closed = Some(j + n)
          break
        }
        j = j + n
      } else {
        j = j + 1
      }
    }
    match closed {
      Some(c) => {
        spans.push((i, c))
        i = c
      }
      None => return (spans, Some((i, len)))
    }
  }
  (spans, None)
}

///|
fn outside(
  spans : Array[(Int32, Int32)],
  open : (Int32, Int32)?,
  i : Int32,
) -> Bool {
  for pair in spans {
    if i >= pair.0 && i < pair.1 {
      return false
    }
  }
  match open {
    Some((s, _)) if i >= s => false
    _ => true
  }
}

///|
fn destination_end(text : String, from : Int32) -> Int32? {
  let mut depth = 0
  let mut i = from
  while i < text.length() {
    match char_at(text, i) {
      Some('\\') => i = i + 1
      Some('(') => depth = depth + 1
      Some(')') if depth == 0 => return Some(i + 1)
      Some(')') => depth = depth - 1
      _ => ()
    }
    i = i + 1
  }
  None
}

///|
fn apply_removes(text : String, remove : Array[(Int32, Int32)]) -> String {
  let n = remove.length()
  let mut a = 0
  while a < n {
    let mut b = a + 1
    while b < n {
      if remove[b].0 < remove[a].0 {
        let t = remove[a]
        remove[a] = remove[b]
        remove[b] = t
      }
      b = b + 1
    }
    a = a + 1
  }
  let mut out = ""
  let mut at = 0
  for pair in remove {
    if pair.0 > at {
      out = out + slice(text, at, pair.0)
    }
    if pair.1 > at {
      at = pair.1
    }
  }
  if at < text.length() {
    out = out + slice_from(text, at)
  }
  out
}

///|
fn repair_links(text : String) -> String {
  let (spans, open) = code_spans(text)
  let remove : Array[(Int32, Int32)] = []
  let brackets : Array[Int32] = []
  let mut i = 0
  while i < text.length() {
    if !outside(spans, open, i) {
      i = i + 1
      continue
    }
    match char_at(text, i) {
      Some('\\') => i = i + 2
      Some('[') => {
        brackets.push(i)
        i = i + 1
      }
      Some(']') => {
        if brackets.length() > 0 {
          let start = brackets.pop().unwrap()
          if char_at(text, i + 1) == Some('(') &&
            destination_end(text, i + 2) is None {
            let image = start > 0 && char_at(text, start - 1) == Some('!')
            if image {
              remove.push((start - 1, text.length()))
            } else {
              remove.push((start, start + 1))
              remove.push((i, text.length()))
            }
            brackets.clear()
            break
          }
        }
        i = i + 1
      }
      _ => i = i + 1
    }
  }
  for start in brackets {
    let image = start > 0 && char_at(text, start - 1) == Some('!')
    if image {
      remove.push((start - 1, text.length()))
    } else {
      remove.push((start, start + 1))
    }
  }
  if remove.length() == 0 {
    text
  } else {
    apply_removes(text, remove)
  }
}

///|
fn strip_trailing_emphasis(s : String) -> String {
  let mut end = s.length()
  while end > 0 {
    match char_at(s, end - 1) {
      Some(c) if c == '*' || c == '_' || c == '~' => end = end - 1
      _ => break
    }
  }
  slice(s, 0, end)
}

///|
fn strip_leading_markers(s : String) -> String {
  let mut i = 0
  while i < s.length() {
    match char_at(s, i) {
      Some(c) if c == '*' || c == '_' || c == '~' || c == '$' => i = i + 1
      _ => break
    }
  }
  slice_from(s, i)
}

///|
fn ws_before(s : String, i : Int32) -> Bool {
  i == 0 || is_js_ws_at(s, i - 1)
}

///|
fn word_at(s : String, i : Int32) -> Bool {
  match char_at(s, i) {
    Some(c) => is_word(c)
    None => false
  }
}

///|
fn last_token_at(stack : Array[(String, Int32)], token : String) -> Int32 {
  let mut i = stack.length() - 1
  while i >= 0 {
    if stack[i].0 == token {
      return i
    }
    i = i - 1
  }
  -1
}

///|
fn repair_inline_latex(text : String) -> String {
  let (spans, open_code) = code_spans(text)
  let mut i = 0
  let mut open_dollar : Int32? = None
  let mut open_paren : Int32? = None
  let mut open_bracket : Int32? = None
  while i < text.length() {
    if !outside(spans, open_code, i) {
      i = i + 1
      continue
    }
    if has_at(text, i, "\\(") && open_paren is None {
      open_paren = Some(i)
      i = i + 2
      continue
    }
    if has_at(text, i, "\\)") && open_paren is Some(_) {
      open_paren = None
      i = i + 2
      continue
    }
    if has_at(text, i, "\\[") && open_bracket is None {
      open_bracket = Some(i)
      i = i + 2
      continue
    }
    if has_at(text, i, "\\]") && open_bracket is Some(_) {
      open_bracket = None
      i = i + 2
      continue
    }
    if has_at(text, i, "$$") {
      match open_dollar {
        None => open_dollar = Some(i)
        Some(_) => open_dollar = None
      }
      i = i + 2
      continue
    }
    if char_at(text, i) == Some('\\') {
      i = i + 2
      continue
    }
    i = i + 1
  }
  match open_paren {
    Some(pos) =>
      if slice_from(text, pos + 2).trim() == "" {
        return trim_end_ws(slice(text, 0, pos))
      } else {
        return text + "\\)"
      }
    None => ()
  }
  match open_bracket {
    Some(pos) =>
      if slice_from(text, pos + 2).trim() == "" {
        return trim_end_ws(slice(text, 0, pos))
      } else {
        return text + "\\]"
      }
    None => ()
  }
  match open_dollar {
    Some(pos) =>
      if slice_from(text, pos + 2).trim() == "" {
        return trim_end_ws(slice(text, 0, pos))
      } else {
        return text + "$$"
      }
    None => ()
  }
  text
}

///|
fn split_table_cells(row : String) -> Array[String] {
  let t = row.trim().to_owned()
  let out : Array[String] = []
  let mut start = 0
  let mut escaped = false
  let mut i = 0
  while i < t.length() {
    match char_at(t, i) {
      Some('\\') if !escaped => {
        escaped = true
        i = i + 1
        continue
      }
      Some('|') if !escaped => {
        out.push(slice(t, start, i))
        start = i + 1
      }
      _ => ()
    }
    escaped = false
    i = i + 1
  }
  out.push(slice_from(t, start))
  if t.has_prefix("|") && out.length() > 0 {
    ignore(out.remove(0))
  }
  if t.has_suffix("|") && t.length() > 1 && out.length() > 0 {
    ignore(out.pop())
  }
  out
}

///|
/// Repair a table header followed by an incomplete delimiter row (`| a | b |\n| --`).
fn repair_streaming_table(tail : String) -> String? {
  let body = if tail.has_suffix("\n") {
    slice(tail, 0, tail.length() - 1)
  } else {
    tail
  }
  let nl = match find_from(body, "\n", 0) {
    None => return None
    Some(i) => i
  }
  let header = slice(body, 0, nl)
  let delimiter = slice_from(body, nl + 1)
  if delimiter.contains("\n") || !header.contains("|") {
    return None
  }
  let delim_trimmed = delimiter.trim().to_owned()
  if delim_trimmed == "" {
    return None
  }
  for c in delim_trimmed {
    if c != '|' && c != '-' && c != ':' && c != ' ' && c != '\t' {
      return None
    }
  }
  if !delim_trimmed.contains("-") {
    return Some(header)
  }
  let header_cells = split_table_cells(header)
  let columns = if header_cells.length() > 0 {
    header_cells.length()
  } else {
    1
  }
  let typed = split_table_cells(delim_trimmed)
  let sb = StringBuilder()
  sb.write_string(header)
  sb.write_string("\n|")
  let mut c = 0
  while c < columns {
    let cell = if c < typed.length() { typed[c].trim().to_owned() } else { "" }
    let left = cell.has_prefix(":")
    let right = cell.length() > 1 && cell.has_suffix(":")
    sb.write_string(" ")
    sb.write_string(if left { ":---" } else { "---" })
    if right {
      sb.write_string(":")
    }
    sb.write_string(" |")
    c = c + 1
  }
  Some(sb.to_string())
}

///|
fn repair_inline(text : String) -> String {
  let tex_fixed = repair_inline_latex(text)
  let linked = repair_links(tex_fixed)
  let (spans, open_code) = code_spans(linked)
  let trimmed = trim_end_ws(linked)
  let run_start = strip_trailing_emphasis(trimmed).length()
  let code_after = match open_code {
    None => true
    Some((s, _)) => s > run_start
  }
  if run_start < trimmed.length() && ws_before(trimmed, run_start) && code_after {
    return repair_inline(trim_end_ws(slice(trimmed, 0, run_start)))
  }
  let scan_end = match open_code {
    Some((s, _)) => s
    None => linked.length()
  }
  let stack : Array[(String, Int32)] = []
  let mut i = 0
  while i < scan_end {
    let mut hit_end : Int32? = None
    for pair in spans {
      if pair.0 == i {
        hit_end = Some(pair.1)
        break
      }
    }
    match hit_end {
      Some(e) => {
        i = e
        continue
      }
      None => ()
    }
    match char_at(linked, i) {
      Some('\\') => {
        i = i + 2
        continue
      }
      Some(b) if b == '*' || b == '_' || b == '~' => {
        let len = imin(run_len(linked, i, b), scan_end - i)
        let prev = char_at(linked, i - 1)
        let next = char_at(linked, i + len)
        let next_ok = match next {
          Some(c) => !is_js_ws(c)
          None => false
        }
        let prev_ok = match prev {
          Some(p) => !is_js_ws(p)
          None => false
        }
        let can_open = next_ok && !(b == '_' && word_at(linked, i - 1))
        let can_close = prev_ok && !(b == '_' && word_at(linked, i + len))
        let tokens : Array[String] = if b == '*' && len == 1 {
          ["*"]
        } else if b == '*' && len == 2 {
          ["**"]
        } else if b == '*' && len >= 3 {
          ["*", "**"]
        } else if b == '_' && len == 1 {
          ["_"]
        } else if b == '_' && len == 2 {
          ["__"]
        } else if b == '_' && len >= 3 {
          ["_", "__"]
        } else if b == '~' && len >= 2 {
          ["~~"]
        } else {
          []
        }
        let opened : Array[String] = []
        for token in tokens {
          let at = last_token_at(stack, token)
          if at >= 0 && can_close {
            ignore(stack.remove(at))
          } else if can_open {
            opened.push(token)
          }
        }
        let mut k = opened.length() - 1
        while k >= 0 {
          stack.push((opened[k], i))
          k = k - 1
        }
        i = i + len
      }
      _ => i = i + 1
    }
  }
  let mut out = linked
  let mut code_closer : Int32? = None
  match open_code {
    Some((s, len)) =>
      if slice_from(linked, s + len).trim() == "" {
        out = slice(linked, 0, s)
      } else {
        code_closer = Some(len)
      }
    None => ()
  }
  while code_closer is None && stack.length() > 0 {
    let at = stack[stack.length() - 1].1
    if strip_leading_markers(slice_from(out, at)).trim() == "" {
      out = slice(out, 0, at)
      ignore(stack.pop())
    } else {
      break
    }
  }
  if code_closer is None && stack.length() == 0 {
    return if out.length() != linked.length() { trim_end_ws(out) } else { out }
  }
  out = trim_end_ws(out)
  match code_closer {
    Some(n) => {
      let mut k = 0
      while k < n {
        out = out + "`"
        k = k + 1
      }
    }
    None => ()
  }
  let mut k = stack.length() - 1
  while k >= 0 {
    out = out + stack[k].0
    k = k - 1
  }
  out
}

///|
fn repeat_char(ch : Char, count : Int32) -> String {
  let sb = StringBuilder()
  let mut i = 0
  while i < count {
    sb.write_char(ch)
    i = i + 1
  }
  sb.to_string()
}

///|
/// Close open fences / LaTeX blocks / partial tables / inline ticks / emphasis / dangling links on `tail` only.
pub fn repair_streaming(tail : String) -> String {
  if tail.trim() == "" {
    return tail
  }
  let lines = tail.split("\n").map(l => l.to_owned()).to_array()
  let mut code_fence : (Char, Int32)? = None
  let mut in_math = false
  let mut i = 0
  while i < lines.length() {
    let line = lines[i]
    let is_last = i + 1 == lines.length()
    match code_fence {
      Some((ch, len)) =>
        if fence_closes(line, ch, len) {
          code_fence = None
        } else if is_last &&
          !tail.has_suffix("\n") &&
          partial_fence_closer(line, ch, len) {
          // Strip partial closing fence line and emit clean complete closer
          let kept : Array[String] = []
          let mut j = 0
          while j < i {
            kept.push(lines[j])
            j = j + 1
          }
          let closer = repeat_char(ch, len)
          return kept.join("\n") + "\n" + closer
        }
      None =>
        if in_math {
          if is_math_fence_close(line) {
            in_math = false
          }
        } else {
          match parse_fence_open(line) {
            Some(f) => {
              if is_last && !tail.has_suffix("\n") {
                // Fence opening line still arriving: hold back instead of flashing empty code block
                let kept : Array[String] = []
                let mut j = 0
                while j < i {
                  kept.push(lines[j])
                  j = j + 1
                }
                return kept.join("\n")
              }
              code_fence = Some(f)
            }
            None =>
              if is_math_fence_open(line) {
                if is_last && !tail.has_suffix("\n") {
                  let kept : Array[String] = []
                  let mut j = 0
                  while j < i {
                    kept.push(lines[j])
                    j = j + 1
                  }
                  return kept.join("\n")
                }
                in_math = true
              }
          }
        }
    }
    i = i + 1
  }
  match code_fence {
    Some((ch, len)) => {
      let closer = repeat_char(ch, len)
      if tail.has_suffix("\n") {
        tail + closer
      } else {
        tail + "\n" + closer
      }
    }
    None =>
      if in_math {
        if tail.has_suffix("\n") {
          tail + "$$"
        } else {
          tail + "\n$$"
        }
      } else {
        match repair_streaming_table(tail) {
          Some(t) => t
          None => repair_inline(tail)
        }
      }
  }
}

///|
fn sig_spans(spans : Array[Span]) -> String {
  let parts = spans.map(fn(s) {
    let href = s.href.unwrap_or("")
    "\{span_style_name(s.style)}:\{s.text.length()}:\{href}"
  })
  parts.join("|")
}

///|
fn sig_prefix(s : String, n : Int32) -> String {
  let limit = if n < s.length() { n } else { s.length() }
  let buf = StringBuilder()
  let mut count = 0
  for ch in s {
    if count >= limit {
      break
    }
    buf.write_char(ch)
    count += 1
  }
  buf.to_string()
}

///|
/// Stable digest signature for a parsed `Block` at position `index`.
pub fn block_signature(block : Block, index : Int32) -> String {
  match block {
    Code(text~, language~, line~, end_line~) =>
      "\{index}:code:\{language}:\{line}:\{end_line}:\{text.length()}:\{sig_prefix(text, 32)}"
    Hr(line~, ..) => "\{index}:hr:\{line}"
    Li(spans~, marker~, depth~, line~, ..) =>
      "\{index}:li:\{depth}:\{marker}:\{line}:\{sig_spans(spans)}"
    Table(rows~, line~, end_line~) =>
      "\{index}:table:\{line}:\{end_line}:\{rows.length()}"
    Details(summary~, body~, line~, end_line~) =>
      "\{index}:details:\{line}:\{end_line}:\{summary.length()}:\{body.length()}"
    Math(source~, display~, line~, end_line~) =>
      "\{index}:math:\{math_display_name(display)}:\{line}:\{end_line}:\{source.length()}:\{sig_prefix(source, 32)}"
    Callout(callout~, spans~, line~, ..) =>
      "\{index}:callout:\{callout_kind_name(callout)}:\{line}:\{sig_spans(spans)}"
    H1(spans~, line~, ..) => "\{index}:h1:\{line}:\{sig_spans(spans)}"
    H2(spans~, line~, ..) => "\{index}:h2:\{line}:\{sig_spans(spans)}"
    H3(spans~, line~, ..) => "\{index}:h3:\{line}:\{sig_spans(spans)}"
    P(spans~, line~, ..) => "\{index}:p:\{line}:\{sig_spans(spans)}"
    Quote(spans~, line~, ..) => "\{index}:quote:\{line}:\{sig_spans(spans)}"
  }
}
