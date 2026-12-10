///|
/// Cross-block TextView selection, atom masking, and `cut_doc`.
#derive(Eq, Debug)
pub(all) enum TextSelectionFormat {
  Plain
  Markdown
  Html
}

///|
#derive(Eq, Debug)
pub(all) struct TextSelectionOptions {
  format : TextSelectionFormat
}

///|
pub fn TextSelectionOptions::default() -> TextSelectionOptions {
  { format: Plain, }
}

///|
#derive(Eq, Debug)
pub(all) struct ReportedSelection {
  text : String
  start : Int32?
}

///|
pub(all) enum DocumentSource {
  Markdown(String)
  Html(String)
  NoSource
}

///|
const ATOM_MASK : Char = '\u{0001}'

///|
const FORMULA_MASK_A : Char = '\u{0002}'

///|
const FORMULA_MASK_B : Char = '\u{0003}'

///|
#derive(Eq)
priv enum AtomKind {
  InlineMath
  BlockMath
  ImageAtom
}

///|
fn repeat_mask_like(s : String, ch : Char) -> String {
  let sb = StringBuilder()
  let mut i = 0
  while i < s.length() {
    sb.write_char(ch)
    i = i + 1
  }
  sb.to_string()
}

///|
fn mask_inlines(
  inlines : Array[RichInline],
  f : (AtomKind, String) -> String,
) -> Array[RichInline] {
  let out : Array[RichInline] = []
  for inl in inlines {
    match inl {
      Math(tex~) => out.push(Math(tex=f(InlineMath, tex)))
      Image(alt~, src~) => out.push(Image(alt=f(ImageAtom, alt), src~))
      Strong(kids) => out.push(Strong(mask_inlines(kids, f)))
      Em(kids) => out.push(Em(mask_inlines(kids, f)))
      Link(text~, href~) => out.push(Link(text=mask_inlines(text, f), href~))
      other => out.push(other)
    }
  }
  out
}

///|
fn mask_blocks(
  blocks : Array[RichBlock],
  f : (AtomKind, String) -> String,
) -> Array[RichBlock] {
  let out : Array[RichBlock] = []
  for blk in blocks {
    match blk {
      Paragraph(inls) => out.push(Paragraph(mask_inlines(inls, f)))
      Heading(level~, content~) =>
        out.push(Heading(level~, content=mask_inlines(content, f)))
      MathBlock(tex~) => out.push(MathBlock(tex=f(BlockMath, tex)))
      Blockquote(kids) => out.push(Blockquote(mask_blocks(kids, f)))
      Callout(kind~, blocks~) =>
        out.push(Callout(kind~, blocks=mask_blocks(blocks, f)))
      List(ordered~, start~, items~) => {
        let out_items : Array[RichListItem] = []
        for it in items {
          out_items.push({
            checked: it.checked,
            ordered: it.ordered,
            number: it.number,
            blocks: mask_blocks(it.blocks, f),
          })
        }
        out.push(List(ordered~, start~, items=out_items))
      }
      Table(rows~) => {
        let out_rows : Array[Array[RichTableCell]] = []
        for row in rows {
          let out_row : Array[RichTableCell] = []
          for cell in row {
            out_row.push({
              header: cell.header,
              content: mask_inlines(cell.content, f),
            })
          }
          out_rows.push(out_row)
        }
        out.push(Table(rows=out_rows))
      }
      other => out.push(other)
    }
  }
  out
}

///|
fn mask_atoms(doc : RichDoc, f : (AtomKind, String) -> String) -> RichDoc {
  { blocks: mask_blocks(doc.blocks, f), }
}

///|
fn strip_list_markers(text : String) -> String {
  let lines = text.split("\n").map(v => v.to_owned()).to_array()
  let out : Array[String] = []
  for line in lines {
    match line.find("\t") {
      Some(tab) => {
        let cell = line
          .clamped_view(start=0, end=tab)
          .to_owned()
          .trim_end()
          .to_owned()
        let is_bullet = cell == "•" ||
          cell == "◦" ||
          cell == "▪" ||
          cell == "☐" ||
          cell == "☑"
        let is_num = if cell.has_suffix(".") && cell.length() > 1 {
          let mut ok = true
          let mut i = 0
          while i < cell.length() - 1 {
            let c = cell.code_unit_at(i).to_int()
            if c < 48 || c > 57 {
              ok = false
              break
            }
            i = i + 1
          }
          ok
        } else {
          false
        }
        if is_bullet || is_num {
          out.push(
            line.clamped_view(start=tab + 1, end=line.length()).to_owned(),
          )
        } else {
          out.push(line)
        }
      }
      None => out.push(line)
    }
  }
  out.join("\n")
}

///|
fn is_ws_char(c : Char) -> Bool {
  c == ' ' || c == '\t' || c == '\n' || c == '\r'
}

///|
fn compact_with_offsets(plain : String) -> (String, Array[(Int32, Int32)]) {
  let sb = StringBuilder()
  let ranges : Array[(Int32, Int32)] = []
  let mut idx = 0
  for c in plain {
    let step = if c.to_int() > 0xFFFF { 2 } else { 1 }
    if !is_ws_char(c) && c != ATOM_MASK {
      sb.write_char(c)
      ranges.push((idx, idx + step))
    }
    idx = idx + step
  }
  (sb.to_string(), ranges)
}

///|
fn compact_query(text : String) -> String {
  let sb = StringBuilder()
  for c in text {
    if !is_ws_char(c) {
      sb.write_char(c)
    }
  }
  sb.to_string()
}

///|
fn locate_range(
  target_text : String,
  query : String,
  hint_start : Int32?,
) -> (Int32, Int32)? {
  let q = compact_query(query)
  if q == "" {
    return None
  }
  let (hay, ranges) = compact_with_offsets(target_text)
  let mut pos = 0
  let mut best : (Int32, Int32)? = None
  let mut best_dist = 2147483647
  while pos <= hay.length() - q.length() {
    let rest = hay.clamped_view(start=pos, end=hay.length()).to_owned()
    match rest.find(q) {
      None => break
      Some(rel) => {
        let hit_char_idx = {
          let prefix = hay.clamped_view(start=0, end=pos + rel).to_owned()
          let mut cnt = 0
          for _ in prefix {
            cnt = cnt + 1
          }
          cnt
        }
        let q_chars = {
          let mut cnt = 0
          for _ in q {
            cnt = cnt + 1
          }
          cnt
        }
        if hit_char_idx + q_chars <= ranges.length() {
          let from = ranges[hit_char_idx].0
          let to = ranges[hit_char_idx + q_chars - 1].1
          match hint_start {
            Some(h) => {
              let dist = if from >= h { from - h } else { h - from }
              if dist < best_dist {
                best_dist = dist
                best = Some((from, to))
              }
            }
            None => return Some((from, to))
          }
        }
        pos = pos + rel + 1
      }
    }
  }
  best
}

///|
fn widen_atoms(masked : String, from0 : Int32, to0 : Int32) -> (Int32, Int32) {
  let mut from = from0
  let mut to = to0
  while from > 0 && masked.code_unit_at(from - 1).to_int() == 1 {
    from = from - 1
  }
  while to < masked.length() && masked.code_unit_at(to).to_int() == 1 {
    to = to + 1
  }
  (from, to)
}

///|
fn cut_inlines(
  inlines : Array[RichInline],
  from : Int32,
  to : Int32,
  pos : Ref[Int32],
) -> Array[RichInline] {
  let out : Array[RichInline] = []
  for inl in inlines {
    match inl {
      Text(t) => {
        let start = pos.val
        let end = start + t.length()
        pos.val = end
        let a = if from > start { from } else { start }
        let b = if to < end { to } else { end }
        if a < b {
          out.push(
            Text(t.clamped_view(start=a - start, end=b - start).to_owned()),
          )
        }
      }
      Code(t) => {
        let start = pos.val
        let end = start + t.length()
        pos.val = end
        let a = if from > start { from } else { start }
        let b = if to < end { to } else { end }
        if a < b {
          out.push(
            Code(t.clamped_view(start=a - start, end=b - start).to_owned()),
          )
        }
      }
      Math(tex~) => {
        let start = pos.val
        let end = start + tex.length()
        pos.val = end
        if (from <= start && end <= to) || (from < end && to > start) {
          out.push(Math(tex~))
        }
      }
      Image(alt~, src~) => {
        let start = pos.val
        let end = start + alt.length()
        pos.val = end
        if from < end && to > start {
          out.push(Image(alt~, src~))
        }
      }
      Strong(kids) => {
        let sub = cut_inlines(kids, from, to, pos)
        if sub.length() > 0 {
          out.push(Strong(sub))
        }
      }
      Em(kids) => {
        let sub = cut_inlines(kids, from, to, pos)
        if sub.length() > 0 {
          out.push(Em(sub))
        }
      }
      Link(text~, href~) => {
        let sub = cut_inlines(text, from, to, pos)
        if sub.length() > 0 {
          out.push(Link(text=sub, href~))
        }
      }
      HardBreak => {
        let start = pos.val
        pos.val = start + 1
        if from <= start && start < to {
          out.push(HardBreak)
        }
      }
    }
  }
  out
}

///|
fn cut_blocks(
  blocks : Array[RichBlock],
  from : Int32,
  to : Int32,
  pos : Ref[Int32],
) -> Array[RichBlock] {
  let out : Array[RichBlock] = []
  let mut idx = 0
  while idx < blocks.length() {
    if idx > 0 {
      pos.val = pos.val + 2
    }
    match blocks[idx] {
      Paragraph(inls) => {
        let sub = cut_inlines(inls, from, to, pos)
        if sub.length() > 0 {
          out.push(Paragraph(sub))
        }
      }
      Heading(level~, content~) => {
        let sub = cut_inlines(content, from, to, pos)
        if sub.length() > 0 {
          out.push(Heading(level~, content=sub))
        }
      }
      CodeBlock(lang~, code~) => {
        let start = pos.val
        let end = start + code.length()
        pos.val = end
        let a = if from > start { from } else { start }
        let b = if to < end { to } else { end }
        if a < b {
          out.push(
            CodeBlock(
              lang~,
              code=code.clamped_view(start=a - start, end=b - start).to_owned(),
            ),
          )
        }
      }
      MathBlock(tex~) => {
        let start = pos.val
        let end = start + tex.length()
        pos.val = end
        if from < end && to > start {
          out.push(MathBlock(tex~))
        }
      }
      Blockquote(kids) => {
        let sub = cut_blocks(kids, from, to, pos)
        if sub.length() > 0 {
          out.push(Blockquote(sub))
        }
      }
      Callout(kind~, blocks~) => {
        let sub = cut_blocks(blocks, from, to, pos)
        if sub.length() > 0 {
          out.push(Callout(kind~, blocks=sub))
        }
      }
      List(ordered~, start~, items~) => {
        let kept_items : Array[RichListItem] = []
        let mut k = 0
        while k < items.length() {
          if k > 0 {
            pos.val = pos.val + 1
          }
          let sub = cut_blocks(items[k].blocks, from, to, pos)
          if sub.length() > 0 {
            kept_items.push({
              checked: items[k].checked,
              ordered: items[k].ordered,
              number: items[k].number,
              blocks: sub,
            })
          }
          k = k + 1
        }
        if kept_items.length() > 0 {
          out.push(List(ordered~, start~, items=kept_items))
        }
      }
      Table(rows~) => {
        let kept_rows : Array[Array[RichTableCell]] = []
        let mut r = 0
        while r < rows.length() {
          if r > 0 {
            pos.val = pos.val + 1
          }
          let kept_row : Array[RichTableCell] = []
          let mut c = 0
          while c < rows[r].length() {
            if c > 0 {
              pos.val = pos.val + 1
            }
            let sub = cut_inlines(rows[r][c].content, from, to, pos)
            if sub.length() > 0 {
              kept_row.push({ header: rows[r][c].header, content: sub, })
            }
            c = c + 1
          }
          if kept_row.length() > 0 {
            kept_rows.push(kept_row)
          }
          r = r + 1
        }
        if kept_rows.length() > 0 {
          out.push(Table(rows=kept_rows))
        }
      }
      ThematicBreak => ()
    }
    idx = idx + 1
  }
  out
}

///|
/// Slice `doc` to the range `[from, to)` in `doc.plain_text()` coordinates.
pub fn cut_doc(doc : RichDoc, from : Int32, to : Int32) -> RichDoc {
  let pos : Ref[Int32] = { val: 0, }
  { blocks: cut_blocks(doc.blocks, from, to, pos), }
}

///|
/// Resolve a platform-reported cross-block selection of `doc` into `Plain`, `Markdown`, or `Html`.
pub fn selected_text(
  doc : RichDoc,
  source : DocumentSource,
  reported : ReportedSelection,
  format : TextSelectionFormat,
) -> String {
  let text = reported.text
  if text == "" || format == Plain {
    return text
  }
  let plain = doc.plain_text()
  let masked = mask_atoms(doc, (_, s) => repeat_mask_like(s, ATOM_MASK)).plain_text()
  let unmarked = strip_list_markers(text)
  let toggle : Ref[Int32] = { val: 0, }
  let formulas = mask_atoms(doc, (kind, s) => {
    if kind == InlineMath {
      toggle.val = 1 - toggle.val
      repeat_mask_like(
        s,
        if toggle.val == 1 {
          FORMULA_MASK_A
        } else {
          FORMULA_MASK_B
        },
      )
    } else {
      s
    }
  }).plain_text()
  let mut found = locate_range(plain, unmarked, reported.start)
  if found is None {
    found = locate_range(formulas, unmarked, reported.start)
  }
  if found is None {
    found = locate_range(masked, unmarked, reported.start)
  }
  match found {
    None =>
      match format {
        Html => {
          let sb = StringBuilder()
          sb.write_string("<p>")
          write_html_escaped(text, sb)
          sb.write_string("</p>")
          sb.to_string()
        }
        _ => text
      }
    Some((from0, to0)) => {
      let (from, to) = widen_atoms(masked, from0, to0)
      let all_outside = fn(s : String) -> Bool {
        for c in s {
          if !is_ws_char(c) && c != ATOM_MASK {
            return false
          }
        }
        true
      }
      let all = all_outside(masked.clamped_view(start=0, end=from).to_owned()) &&
        all_outside(
          masked.clamped_view(start=to, end=masked.length()).to_owned(),
        )
      match (format, source, all) {
        (Markdown, Markdown(src), true) => return src
        (Html, Html(src), true) => return src
        _ => ()
      }
      let part = if all { doc } else { cut_doc(doc, from, to) }
      match format {
        Html => part.to_html()
        _ => part.to_markdown()
      }
    }
  }
}
