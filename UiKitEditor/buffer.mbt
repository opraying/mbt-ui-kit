///|
/// Chunked `TextBuffer` (piece/chunk array with per-chunk line counts and UTF-16 lengths)
/// plus grouped undo/redo stacks and `(line, col) <-> offset` coordinate mapping.
const CHUNK_TARGET : Int32 = 256

///|
const CHUNK_MAX : Int32 = 512

///|
pub(all) struct TextChunk {
  text : String
  len : Int32
  newlines : Int32
}

///|
fn count_newlines(s : String) -> Int32 {
  let mut n = 0
  let mut i = 0
  while i < s.length() {
    if s.code_unit_at(i).to_int() == 10 {
      n = n + 1
    }
    i = i + 1
  }
  n
}

///|
fn make_chunk(text : String) -> TextChunk {
  { text, len: text.length(), newlines: count_newlines(text), }
}

///|
fn split_into_chunks(text : String) -> Array[TextChunk] {
  if text.length() == 0 {
    return []
  }
  let out : Array[TextChunk] = []
  let mut i = 0
  while i < text.length() {
    let mut end = i + CHUNK_TARGET
    if end > text.length() {
      end = text.length()
    }
    // Avoid splitting a UTF-16 surrogate pair
    if end < text.length() {
      let c = text.code_unit_at(end - 1).to_int()
      if c >= 0xD800 && c <= 0xDBFF {
        end = end + 1
      }
    }
    out.push(make_chunk(text.clamped_view(start=i, end~).to_owned()))
    i = end
  }
  out
}

///|
#derive(Eq, Debug)
pub(all) struct TextEdit {
  offset : Int32
  deleted : String
  inserted : String
}

///|
#derive(Eq, Debug)
pub(all) struct UndoGroup {
  edits : Array[TextEdit]
  group_id : Int32
}

///|
pub(all) struct TextBuffer {
  mut chunks : Array[TextChunk]
  mut total_len : Int32
  mut total_newlines : Int32
  mut version : Int32
  undo_stack : Array[UndoGroup]
  redo_stack : Array[UndoGroup]
  mut next_group_id : Int32
  mut active_group_open : Bool
  lang : @highlight.LanguageId
}

///|
pub fn TextBuffer::from_string(
  text : String,
  lang~ : @highlight.LanguageId = @highlight.LanguageId::Plain,
) -> TextBuffer {
  let chunks = split_into_chunks(text)
  let mut nl = 0
  for ch in chunks {
    nl = nl + ch.newlines
  }
  {
    chunks,
    total_len: text.length(),
    total_newlines: nl,
    version: 0,
    undo_stack: [],
    redo_stack: [],
    next_group_id: 1,
    active_group_open: false,
    lang,
  }
}

///|
pub fn TextBuffer::empty() -> TextBuffer {
  TextBuffer::from_string("")
}

///|
pub fn TextBuffer::len(self : TextBuffer) -> Int32 {
  self.total_len
}

///|
pub fn TextBuffer::line_count(self : TextBuffer) -> Int32 {
  self.total_newlines + 1
}

///|
pub fn TextBuffer::version(self : TextBuffer) -> Int32 {
  self.version
}

///|
pub fn TextBuffer::to_string(self : TextBuffer) -> String {
  let sb = StringBuilder()
  for ch in self.chunks {
    sb.write_string(ch.text)
  }
  sb.to_string()
}

///|
pub fn TextBuffer::slice(
  self : TextBuffer,
  start : Int32,
  end : Int32,
) -> String {
  let a = if start < 0 {
    0
  } else if start > self.total_len {
    self.total_len
  } else {
    start
  }
  let b = if end < a {
    a
  } else if end > self.total_len {
    self.total_len
  } else {
    end
  }
  if a >= b {
    return ""
  }
  let sb = StringBuilder()
  let mut pos = 0
  for ch in self.chunks {
    let ch_end = pos + ch.len
    if ch_end > a && pos < b {
      let lo = if a > pos { a - pos } else { 0 }
      let hi = if b < ch_end { b - pos } else { ch.len }
      sb.write_string(ch.text.clamped_view(start=lo, end=hi).to_owned())
    }
    if ch_end >= b {
      break
    }
    pos = ch_end
  }
  sb.to_string()
}

///|
fn TextBuffer::apply_raw_replace(
  self : TextBuffer,
  offset : Int32,
  del_len : Int32,
  inserted : String,
) -> Unit {
  let clamped_off = if offset < 0 {
    0
  } else if offset > self.total_len {
    self.total_len
  } else {
    offset
  }
  let end_off = if clamped_off + del_len > self.total_len {
    self.total_len
  } else if del_len < 0 {
    clamped_off
  } else {
    clamped_off + del_len
  }
  let next_chunks : Array[TextChunk] = []
  let mut pos = 0
  let mut inserted_done = false
  for ch in self.chunks {
    let ch_end = pos + ch.len
    if ch_end <= clamped_off {
      next_chunks.push(ch)
    } else if pos >= end_off {
      if !inserted_done {
        for ic in split_into_chunks(inserted) {
          next_chunks.push(ic)
        }
        inserted_done = true
      }
      next_chunks.push(ch)
    } else {
      let prefix_end = if clamped_off > pos { clamped_off - pos } else { 0 }
      if prefix_end > 0 {
        let p = ch.text.clamped_view(start=0, end=prefix_end).to_owned()
        next_chunks.push(make_chunk(p))
      }
      if !inserted_done {
        for ic in split_into_chunks(inserted) {
          next_chunks.push(ic)
        }
        inserted_done = true
      }
      if ch_end > end_off {
        let suffix_start = end_off - pos
        let s = ch.text.clamped_view(start=suffix_start, end=ch.len).to_owned()
        next_chunks.push(make_chunk(s))
      }
    }
    pos = ch_end
  }
  if !inserted_done {
    for ic in split_into_chunks(inserted) {
      next_chunks.push(ic)
    }
  }
  // Coalesce tiny adjacent chunks so chunk count stays bounded
  let coalesced : Array[TextChunk] = []
  for ch in next_chunks {
    if ch.len == 0 {
      continue
    }
    if coalesced.length() > 0 {
      let last_idx = coalesced.length() - 1
      let last = coalesced[last_idx]
      if last.len + ch.len <= CHUNK_TARGET && last.len + ch.len <= CHUNK_MAX {
        coalesced[last_idx] = make_chunk(last.text + ch.text)
        continue
      }
    }
    coalesced.push(ch)
  }
  self.chunks = coalesced
  let mut total = 0
  let mut nl = 0
  for ch in self.chunks {
    total = total + ch.len
    nl = nl + ch.newlines
  }
  self.total_len = total
  self.total_newlines = nl
  self.version = self.version + 1
}

///|
pub fn TextBuffer::close_undo_group(self : TextBuffer) -> Unit {
  self.active_group_open = false
}

///|
/// Replace `[from, to)` with `inserted`, recording an undoable `TextEdit`.
pub fn TextBuffer::replace(
  self : TextBuffer,
  from : Int32,
  to : Int32,
  inserted : String,
  merge_undo~ : Bool = false,
) -> TextEdit {
  let a = if from < 0 {
    0
  } else if from > self.total_len {
    self.total_len
  } else {
    from
  }
  let b = if to < a {
    a
  } else if to > self.total_len {
    self.total_len
  } else {
    to
  }
  let deleted = self.slice(a, b)
  self.apply_raw_replace(a, b - a, inserted)
  let edit : TextEdit = { offset: a, deleted, inserted, }
  self.redo_stack.clear()
  if merge_undo && self.active_group_open && self.undo_stack.length() > 0 {
    let last_idx = self.undo_stack.length() - 1
    self.undo_stack[last_idx].edits.push(edit)
  } else {
    let gid = self.next_group_id
    self.next_group_id = gid + 1
    self.undo_stack.push({ edits: [edit], group_id: gid, })
    self.active_group_open = merge_undo
  }
  edit
}

///|
pub fn TextBuffer::insert(
  self : TextBuffer,
  offset : Int32,
  text : String,
  merge_undo~ : Bool = false,
) -> TextEdit {
  self.replace(offset, offset, text, merge_undo~)
}

///|
pub fn TextBuffer::delete(
  self : TextBuffer,
  from : Int32,
  to : Int32,
  merge_undo~ : Bool = false,
) -> TextEdit {
  self.replace(from, to, "", merge_undo~)
}

///|
pub fn TextBuffer::undo(self : TextBuffer) -> Bool {
  if self.undo_stack.length() == 0 {
    return false
  }
  self.active_group_open = false
  let grp = self.undo_stack.pop().unwrap()
  let mut i = grp.edits.length() - 1
  while i >= 0 {
    let e = grp.edits[i]
    self.apply_raw_replace(e.offset, e.inserted.length(), e.deleted)
    i = i - 1
  }
  self.redo_stack.push(grp)
  true
}

///|
pub fn TextBuffer::redo(self : TextBuffer) -> Bool {
  if self.redo_stack.length() == 0 {
    return false
  }
  self.active_group_open = false
  let grp = self.redo_stack.pop().unwrap()
  for e in grp.edits {
    self.apply_raw_replace(e.offset, e.deleted.length(), e.inserted)
  }
  self.undo_stack.push(grp)
  true
}

///|
/// Start offset (in code units) of 0-based `line`.
pub fn TextBuffer::line_start_offset(self : TextBuffer, line : Int32) -> Int32 {
  if line <= 0 {
    return 0
  }
  if line >= self.line_count() {
    return self.total_len
  }
  let mut target_nl = line
  let mut pos = 0
  for ch in self.chunks {
    if ch.newlines < target_nl {
      target_nl = target_nl - ch.newlines
      pos = pos + ch.len
      continue
    }
    let mut i = 0
    while i < ch.len {
      if ch.text.code_unit_at(i).to_int() == 10 {
        target_nl = target_nl - 1
        if target_nl == 0 {
          return pos + i + 1
        }
      }
      i = i + 1
    }
    pos = pos + ch.len
  }
  self.total_len
}

///|
/// End offset (excluding trailing `\n`) of 0-based `line`.
pub fn TextBuffer::line_end_offset(self : TextBuffer, line : Int32) -> Int32 {
  if line < 0 {
    return 0
  }
  if line >= self.line_count() - 1 {
    return self.total_len
  }
  let next_start = self.line_start_offset(line + 1)
  if next_start > 0 {
    next_start - 1
  } else {
    0
  }
}

///|
pub fn TextBuffer::line_text(self : TextBuffer, line : Int32) -> String {
  if line < 0 || line >= self.line_count() {
    return ""
  }
  let s = self.line_start_offset(line)
  let e = self.line_end_offset(line)
  self.slice(s, e)
}

///|
pub fn TextBuffer::lines(self : TextBuffer) -> Array[String] {
  let out : Array[String] = []
  let n = self.line_count()
  let mut i = 0
  while i < n {
    out.push(self.line_text(i))
    i = i + 1
  }
  out
}

///|
/// Convert a code-unit `offset` to 0-based `(line, col)`.
pub fn TextBuffer::offset_to_line_col(
  self : TextBuffer,
  offset : Int32,
) -> (Int32, Int32) {
  let clamped = if offset < 0 {
    0
  } else if offset > self.total_len {
    self.total_len
  } else {
    offset
  }
  let mut line = 0
  let mut line_start = 0
  let mut pos = 0
  for ch in self.chunks {
    let ch_end = pos + ch.len
    if ch_end < clamped {
      if ch.newlines > 0 {
        let mut i = ch.len - 1
        while i >= 0 {
          if ch.text.code_unit_at(i).to_int() == 10 {
            line_start = pos + i + 1
            break
          }
          i = i - 1
        }
        line = line + ch.newlines
      }
      pos = ch_end
      continue
    }
    let limit = clamped - pos
    let mut i = 0
    while i < limit {
      if ch.text.code_unit_at(i).to_int() == 10 {
        line = line + 1
        line_start = pos + i + 1
      }
      i = i + 1
    }
    return (line, clamped - line_start)
  }
  (line, clamped - line_start)
}

///|
/// Convert 0-based `(line, col)` to a clamped code-unit offset.
pub fn TextBuffer::line_col_to_offset(
  self : TextBuffer,
  line : Int32,
  col : Int32,
) -> Int32 {
  let max_line = self.line_count() - 1
  let l = if line < 0 { 0 } else if line > max_line { max_line } else { line }
  let start = self.line_start_offset(l)
  let end = self.line_end_offset(l)
  let c = if col < 0 {
    0
  } else if start + col > end {
    end - start
  } else {
    col
  }
  start + c
}
