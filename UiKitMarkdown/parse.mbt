///|
fn push_span(
  spans : Array[Span],
  text : String,
  style : SpanStyle,
  href : String?,
) -> Unit {
  if text == "" {
    return
  }
  if spans.length() > 0 {
    let last = spans[spans.length() - 1]
    if last.style == style && last.href == href {
      spans[spans.length() - 1] = { text: last.text + text, style, href, }
      return
    }
  }
  spans.push({ text, style, href, })
}

///|
/// Scan one line's inline markup: `code`, **bold**, *em* / _em_, [text](url).
/// Applies CJK-friendly flanking (`\u{FDD0}`) so `**涨幅：**5%` parses cleanly.
/// Unterminated markers stay literal.
pub fn parse_inline(text : String) -> Array[Span] {
  let (marked, _) = mark_cjk_flanks(text)
  let spans : Array[Span] = []
  let mut plain = ""
  let mut i = 0
  fn flush() -> Unit {
    push_span(spans, plain, SpanStyle::Plain, None)
    plain = ""
  }
  while i < marked.length() {
    let ch = char_at(marked, i)
    if ch == Some('\\') && i + 1 < marked.length() {
      match char_at(marked, i + 1) {
        Some(n) => plain = plain + n.to_string()
        None => ()
      }
      i = i + 2
      continue
    }
    if ch == Some('`') {
      let end = find_close(marked, "`", i + 1)
      if end > i {
        flush()
        push_span(
          spans,
          CODE_PAD + slice(marked, i + 1, end) + CODE_PAD,
          SpanStyle::Code,
          None,
        )
        i = end + 1
        continue
      }
    }
    if has_at(marked, i, "**") {
      let end = find_close(marked, "**", i + 2)
      if end > i + 1 {
        let open_after = char_at(marked, i + 2)
        let close_before = char_at(marked, end - 1)
        let close_after = char_at(marked, end + 2)
        let close_ok = match (close_before, close_after) {
          (Some(cb), Some(ca)) =>
            !(is_unicode_punctuation(cb) &&
            !is_js_ws(ca) &&
            !is_unicode_punctuation(ca))
          _ => true
        }
        if open_after != Some(' ') && close_ok {
          flush()
          for inner in parse_inline(slice(marked, i + 2, end)) {
            let style = if inner.style == SpanStyle::Code {
              SpanStyle::Code
            } else {
              SpanStyle::Bold
            }
            push_span(spans, inner.text, style, None)
          }
          i = end + 2
          continue
        }
      }
    }
    if ch == Some('*') || ch == Some('_') {
      let mark = match ch {
        Some(c) => c.to_string()
        None => "*"
      }
      let end = find_close(marked, mark, i + 1)
      if end > i + 1 && char_at(marked, i + 1) != Some(' ') {
        flush()
        push_span(spans, slice(marked, i + 1, end), SpanStyle::Em, None)
        i = end + 1
        continue
      }
    }
    if ch == Some('[') {
      let close = find_close(marked, "]", i + 1)
      if close > i && char_at(marked, close + 1) == Some('(') {
        let paren = find_close(marked, ")", close + 2)
        if paren > close {
          flush()
          let dest = slice(marked, close + 2, paren).trim().to_owned()
          let href = if is_http_url(dest) { Some(dest) } else { None }
          push_span(spans, slice(marked, i + 1, close), SpanStyle::Link, href)
          i = paren + 1
          continue
        }
      }
    }
    match ch {
      Some(c) => plain = plain + c.to_string()
      None => ()
    }
    i = i + 1
  }
  flush()
  strip_cjk_marks_from_spans(spans)
}

///|
fn is_hr(line : String) -> Bool {
  let mut i = 0
  while i < 3 && char_at(line, i) == Some(' ') {
    i = i + 1
  }
  match char_at(line, i) {
    Some(c) if c == '-' || c == '*' || c == '_' => {
      let mut n = 0
      while char_at(line, i) == Some(c) {
        n = n + 1
        i = i + 1
      }
      if n < 3 {
        return false
      }
      i = skip_spaces(line, i)
      i >= line.length()
    }
    _ => false
  }
}

///|
fn match_heading(line : String) -> (Int32, String)? {
  let n = count_prefix(line, '#')
  if n < 1 || n > 3 {
    return None
  }
  if char_at(line, n) != Some(' ') {
    return None
  }
  Some((n, slice_from(line, n + 1)))
}

///|
fn match_task(line : String) -> (Int32, Bool, String)? {
  let indent = skip_spaces(line, 0)
  match char_at(line, indent) {
    Some(c) if c == '-' || c == '*' || c == '+' => {
      if !has_at(line, indent + 1, " [") {
        return None
      }
      match char_at(line, indent + 3) {
        Some(m) if m == ' ' || m == 'x' || m == 'X' =>
          if has_at(line, indent + 4, "] ") {
            Some((indent, m == 'x' || m == 'X', slice_from(line, indent + 6)))
          } else {
            None
          }
        _ => None
      }
    }
    _ => None
  }
}

///|
fn match_bullet(line : String) -> (Int32, String)? {
  let indent = skip_spaces(line, 0)
  match char_at(line, indent) {
    Some(c) if c == '-' || c == '*' || c == '+' =>
      if char_at(line, indent + 1) == Some(' ') {
        Some((indent, slice_from(line, indent + 2)))
      } else {
        None
      }
    _ => None
  }
}

///|
fn match_ordered(line : String) -> (Int32, String, String)? {
  let indent = skip_spaces(line, 0)
  let mut i = indent
  let mut digits = 0
  while digits < 3 {
    match char_at(line, i) {
      Some(c) if is_digit(c) => {
        digits = digits + 1
        i = i + 1
      }
      _ => break
    }
  }
  if digits == 0 || !has_at(line, i, ". ") {
    return None
  }
  Some((indent, slice(line, indent, i), slice_from(line, i + 2)))
}

///|
fn is_details_open(line : String) -> Bool {
  line.trim().to_lower() == "<details>"
}

///|
fn is_details_close(line : String) -> Bool {
  line.trim().to_lower() == "</details>"
}

///|
fn parse_summary_line(line : String) -> String? {
  let t = line.trim().to_owned()
  let low = t.to_lower()
  if !low.has_prefix("<summary>") {
    return None
  }
  match low.find("</summary>") {
    None => None
    Some(end) => {
      let after = slice_from(t, end + 10).trim().to_owned()
      if after != "" {
        None
      } else {
        Some(slice(t, 9, end))
      }
    }
  }
}

///|
fn parse_callout(first : String) -> (CalloutKind, String)? {
  let t = first.trim().to_owned()
  if !t.has_prefix("[!") {
    return None
  }
  match find_from(t, "]", 2) {
    None => None
    Some(br) => {
      let kind_s = slice(t, 2, br).to_upper()
      let kind : CalloutKind? = match kind_s {
        "NOTE" => Some(CalloutKind::Note)
        "TIP" => Some(CalloutKind::Tip)
        "IMPORTANT" => Some(CalloutKind::Important)
        "WARNING" => Some(CalloutKind::Warning)
        "CAUTION" => Some(CalloutKind::Caution)
        _ => None
      }
      match kind {
        None => None
        Some(k) => Some((k, slice_from(t, br + 1).trim().to_owned()))
      }
    }
  }
}

///|
fn is_table_row(line : String) -> Bool {
  match parse_table_row(line, false) {
    None => false
    Some(_) => true
  }
}

///|
fn parse_table_row(line : String, header : Bool) -> Array[TableCell]? {
  if !line.has_prefix("|") {
    return None
  }
  let mut end = line.length()
  while end > 0 && is_space(char_at(line, end - 1).unwrap_or('x')) {
    end = end - 1
  }
  if end < 2 || char_at(line, end - 1) != Some('|') {
    return None
  }
  let inner = slice(line, 1, end - 1)
  if inner.length() == 0 {
    return None
  }
  let cells : Array[TableCell] = []
  for part in inner.split("|") {
    cells.push(TableCell::{
      spans: parse_inline(part.to_owned().trim().to_owned()),
      header,
    })
  }
  Some(cells)
}

///|
fn is_table_sep(line : String) -> Bool {
  if !line.contains("-") {
    return false
  }
  let mut i = skip_spaces(line, 0)
  if char_at(line, i) == Some('|') {
    i = i + 1
  }
  fn cell() -> Bool {
    i = skip_spaces(line, i)
    if char_at(line, i) == Some(':') {
      i = i + 1
    }
    let mut dashes = 0
    while char_at(line, i) == Some('-') {
      dashes = dashes + 1
      i = i + 1
    }
    if dashes == 0 {
      return false
    }
    if char_at(line, i) == Some(':') {
      i = i + 1
    }
    i = skip_spaces(line, i)
    true
  }

  if !cell() || char_at(line, i) != Some('|') {
    return false
  }
  i = i + 1
  let mut cells = 1
  while i < line.length() {
    if !cell() {
      return false
    }
    cells = cells + 1
    if char_at(line, i) == Some('|') {
      i = i + 1
      i = skip_spaces(line, i)
      if i >= line.length() {
        break
      }
    } else {
      break
    }
  }
  i = skip_spaces(line, i)
  cells >= 2 && i >= line.length()
}

///|
fn is_table_start(lines : Array[String], i : Int32) -> Bool {
  if i >= lines.length() || !is_table_row(lines[i]) {
    return false
  }
  if i + 1 >= lines.length() {
    return false
  }
  is_table_sep(lines[i + 1])
}

///|
fn is_quote_line(line : String) -> Bool {
  line.has_prefix("> ") || line == ">"
}

///|
fn alone_math(line : String) -> String? {
  let t = line.trim().to_owned()
  if t.length() < 5 || !t.has_prefix("$$") || !t.has_suffix("$$") {
    return None
  }
  let inner = slice(t, 2, t.length() - 2)
  if inner.length() == 0 {
    None
  } else {
    Some(inner)
  }
}

///|
fn is_block_boundary(lines : Array[String], i : Int32, line : String) -> Bool {
  line.trim().to_owned() == "" ||
  line.has_prefix("```") ||
  line.has_prefix("#") ||
  is_quote_line(line) ||
  is_hr(line) ||
  match_task(line) is Some(_) ||
  match_bullet(line) is Some(_) ||
  match_ordered(line) is Some(_) ||
  is_table_start(lines, i) ||
  is_details_open(line) ||
  line.trim().to_owned() == "$$" ||
  (alone_math(line) is Some(_) && !line.contains("|"))
}

///|
pub fn parse_markdown(src : String) -> Array[Block] {
  let normalized = normalize_latex_delimiters(src)
  let lines = normalized.split("\n").map(l => l.to_owned()).to_array()
  let blocks : Array[Block] = []
  let mut i = 0
  while i < lines.length() {
    let line = lines[i]
    let start = i
    if line.trim().to_owned() == "" {
      i = i + 1
      continue
    }
    if line.has_prefix("```") {
      let language = slice_from(line, 3).trim().to_owned()
      let body : Array[String] = []
      i = i + 1
      while i < lines.length() && !lines[i].has_prefix("```") {
        body.push(lines[i])
        i = i + 1
      }
      if i < lines.length() {
        i = i + 1
      }
      blocks.push(
        Block::Code(text=body.join("\n"), language~, line=start, end_line=i),
      )
      continue
    }
    if is_details_open(line) {
      i = i + 1
      let mut summary_raw = ""
      if i < lines.length() {
        match parse_summary_line(lines[i]) {
          Some(s) => {
            summary_raw = s
            i = i + 1
          }
          None => ()
        }
      }
      let body : Array[String] = []
      while i < lines.length() && !is_details_close(lines[i]) {
        body.push(lines[i])
        i = i + 1
      }
      if i < lines.length() {
        i = i + 1
      }
      let summary_src = if summary_raw == "" { "Details" } else { summary_raw }
      blocks.push(
        Block::Details(
          summary=parse_inline(summary_src),
          body=body.join("\n"),
          line=start,
          end_line=i,
        ),
      )
      continue
    }
    if line.trim().to_owned() == "$$" {
      let body : Array[String] = []
      i = i + 1
      while i < lines.length() && lines[i].trim().to_owned() != "$$" {
        body.push(lines[i])
        i = i + 1
      }
      if i < lines.length() {
        i = i + 1
      }
      blocks.push(
        Block::Math(
          source=body.join("\n"),
          display=MathDisplay::Block,
          line=start,
          end_line=i,
        ),
      )
      continue
    }
    match alone_math(line) {
      Some(source) if !line.contains("|") => {
        blocks.push(
          Block::Math(
            source~,
            display=MathDisplay::Block,
            line=start,
            end_line=i + 1,
          ),
        )
        i = i + 1
        continue
      }
      _ => ()
    }
    if is_hr(line) {
      blocks.push(Block::Hr(line=start, end_line=i + 1))
      i = i + 1
      continue
    }
    match match_heading(line) {
      Some((n, rest)) => {
        let spans = parse_inline(rest)
        let b = match n {
          1 => Block::H1(spans~, line=start, end_line=i + 1)
          2 => Block::H2(spans~, line=start, end_line=i + 1)
          _ => Block::H3(spans~, line=start, end_line=i + 1)
        }
        blocks.push(b)
        i = i + 1
        continue
      }
      None => ()
    }
    if is_table_start(lines, i) {
      let rows : Array[Array[TableCell]] = []
      match parse_table_row(lines[i], true) {
        Some(header) => rows.push(header)
        None => ()
      }
      i = i + 2
      while i < lines.length() {
        match parse_table_row(lines[i], false) {
          None => break
          Some(row) => {
            rows.push(row)
            i = i + 1
          }
        }
      }
      blocks.push(Block::Table(rows~, line=start, end_line=i))
      continue
    }
    if is_quote_line(line) {
      let body : Array[String] = []
      while i < lines.length() && is_quote_line(lines[i]) {
        let q = lines[i]
        body.push(if q == ">" { "" } else { slice_from(q, 2) })
        i = i + 1
      }
      let first = if body.length() > 0 { body[0] } else { "" }
      match parse_callout(first) {
        Some((kind, rest0)) => {
          let rest : Array[String] = [rest0]
          let mut k = 1
          while k < body.length() {
            rest.push(body[k])
            k = k + 1
          }
          blocks.push(
            Block::Callout(
              callout=kind,
              spans=parse_inline(rest.join("\n").trim().to_owned()),
              line=start,
              end_line=i,
            ),
          )
        }
        None =>
          blocks.push(
            Block::Quote(
              spans=parse_inline(body.join("\n")),
              line=start,
              end_line=i,
            ),
          )
      }
      continue
    }
    match match_task(line) {
      Some((indent, checked, text)) => {
        blocks.push(
          Block::Li(
            spans=parse_inline(text),
            marker=if checked { "☑" } else { "☐" },
            depth=if indent >= 2 { 1 } else { 0 },
            checked=Some(checked),
            line=start,
            end_line=i + 1,
          ),
        )
        i = i + 1
        continue
      }
      None => ()
    }
    match match_bullet(line) {
      Some((indent, text)) => {
        blocks.push(
          Block::Li(
            spans=parse_inline(text),
            marker="•",
            depth=if indent >= 2 { 1 } else { 0 },
            checked=None,
            line=start,
            end_line=i + 1,
          ),
        )
        i = i + 1
        continue
      }
      None => ()
    }
    match match_ordered(line) {
      Some((indent, n, text)) => {
        blocks.push(
          Block::Li(
            spans=parse_inline(text),
            marker=n + ".",
            depth=if indent >= 2 { 1 } else { 0 },
            checked=None,
            line=start,
            end_line=i + 1,
          ),
        )
        i = i + 1
        continue
      }
      None => ()
    }
    let body : Array[String] = []
    while i < lines.length() {
      let l = lines[i]
      if is_block_boundary(lines, i, l) {
        break
      }
      body.push(l)
      i = i + 1
    }
    blocks.push(
      Block::P(spans=parse_inline(body.join(" ")), line=start, end_line=i),
    )
  }
  blocks
}

///|
fn is_cjk(c : Char) -> Bool {
  let u = c.to_int()
  (u >= 0x1100 && u <= 0x115F) ||
  u == 0x2329 ||
  u == 0x232A ||
  (u >= 0x2E80 && u <= 0xA4CF) ||
  (u >= 0xAC00 && u <= 0xD7A3) ||
  (u >= 0xF900 && u <= 0xFAFF) ||
  (u >= 0xFE10 && u <= 0xFE6F) ||
  (u >= 0xFF00 && u <= 0xFF60) ||
  (u >= 0xFFE0 && u <= 0xFFE6)
}

///|
fn fmin(a : Double, b : Double) -> Double {
  if a < b {
    a
  } else {
    b
  }
}

///|
fn fmax(a : Double, b : Double) -> Double {
  if a > b {
    a
  } else {
    b
  }
}

///|
/// Estimate a column floor (rem-ish) from cell text.
pub fn column_floor(text : String) -> Double {
  let mut content = 0.0
  for ch in text {
    if is_ws(ch) {
      content = content + 0.3
    } else if is_cjk(ch) {
      content = content + 1.0
    } else {
      content = content + 0.6
    }
  }
  fmin(content + 2.0, fmax(10.0, fmin(30.0, content / 2.0)))
}
