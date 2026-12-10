///|
#derive(Eq, Debug)
pub(all) struct CursorRange {
  id : Int32
  anchor : Int32
  head : Int32
  goal_col : Int32?
}

///|
pub fn CursorRange::start(self : CursorRange) -> Int32 {
  if self.anchor <= self.head {
    self.anchor
  } else {
    self.head
  }
}

///|
pub fn CursorRange::end(self : CursorRange) -> Int32 {
  if self.anchor >= self.head {
    self.anchor
  } else {
    self.head
  }
}

///|
pub fn CursorRange::is_empty(self : CursorRange) -> Bool {
  self.anchor == self.head
}

///|
pub fn CursorRange::is_reversed(self : CursorRange) -> Bool {
  self.head < self.anchor
}

///|
#derive(Eq, Debug)
pub(all) enum CursorMove {
  Left
  Right
  Up
  Down
  LineStart
  LineEnd
}

///|
pub(all) struct SelectionSet {
  mut ranges : Array[CursorRange]
  mut primary_id : Int32
  mut next_id : Int32
  mut whole_word : Bool
}

///|
pub fn SelectionSet::single(pos : Int32) -> SelectionSet {
  {
    ranges: [{ id: 1, anchor: pos, head: pos, goal_col: None, }],
    primary_id: 1,
    next_id: 2,
    whole_word: false,
  }
}

///|
pub fn SelectionSet::primary(self : SelectionSet) -> CursorRange {
  for r in self.ranges {
    if r.id == self.primary_id {
      return r
    }
  }
  self.ranges[0]
}

///|
pub fn SelectionSet::count(self : SelectionSet) -> Int32 {
  self.ranges.length()
}

///|
fn merge_sorted_ranges(input : Array[CursorRange]) -> Array[CursorRange] {
  if input.length() <= 1 {
    return input
  }
  let sorted : Array[CursorRange] = []
  for r in input {
    sorted.push(r)
  }
  let n = sorted.length()
  let mut i = 0
  while i < n {
    let mut j = i + 1
    while j < n {
      if sorted[j].start() < sorted[i].start() ||
        (
          sorted[j].start() == sorted[i].start() &&
          sorted[j].end() < sorted[i].end()
        ) {
        let tmp = sorted[i]
        sorted[i] = sorted[j]
        sorted[j] = tmp
      }
      j = j + 1
    }
    i = i + 1
  }
  let out : Array[CursorRange] = [sorted[0]]
  let mut k = 1
  while k < sorted.length() {
    let cur = sorted[k]
    let last_idx = out.length() - 1
    let prev = out[last_idx]
    let overlaps = if prev.is_empty() && cur.is_empty() {
      prev.start() == cur.start()
    } else {
      cur.start() < prev.end()
    }
    if overlaps {
      let s = if prev.start() < cur.start() {
        prev.start()
      } else {
        cur.start()
      }
      let e = if prev.end() > cur.end() { prev.end() } else { cur.end() }
      let reversed = cur.is_reversed()
      out[last_idx] = {
        id: cur.id,
        anchor: if reversed {
          e
        } else {
          s
        },
        head: if reversed {
          s
        } else {
          e
        },
        goal_col: cur.goal_col,
      }
    } else {
      out.push(cur)
    }
    k = k + 1
  }
  out
}

///|
pub fn SelectionSet::add_range(
  self : SelectionSet,
  anchor : Int32,
  head : Int32,
) -> Unit {
  let id = self.next_id
  self.next_id = id + 1
  let next = []
  for r in self.ranges {
    next.push(r)
  }
  next.push({ id, anchor, head, goal_col: None, })
  self.ranges = merge_sorted_ranges(next)
  self.primary_id = id
}

///|
fn is_word_code(c : Int32) -> Bool {
  c == 95 ||
  (c >= 97 && c <= 122) ||
  (c >= 65 && c <= 90) ||
  (c >= 48 && c <= 57)
}

///|
fn word_range_at(text : String, offset : Int32) -> (Int32, Int32) {
  let n = text.length()
  let mut pos = if offset < 0 { 0 } else if offset > n { n } else { offset }
  if pos == n && pos > 0 && is_word_code(text.code_unit_at(pos - 1).to_int()) {
    pos = pos - 1
  } else if pos < n && !is_word_code(text.code_unit_at(pos).to_int()) {
    if pos > 0 && is_word_code(text.code_unit_at(pos - 1).to_int()) {
      pos = pos - 1
    } else {
      return (offset, offset)
    }
  } else if n == 0 || !is_word_code(text.code_unit_at(pos).to_int()) {
    return (offset, offset)
  }
  let mut a = pos
  while a > 0 && is_word_code(text.code_unit_at(a - 1).to_int()) {
    a = a - 1
  }
  let mut b = pos + 1
  while b < n && is_word_code(text.code_unit_at(b).to_int()) {
    b = b + 1
  }
  (a, b)
}

///|
fn is_whole_word_match(text : String, a : Int32, b : Int32) -> Bool {
  if a > 0 && is_word_code(text.code_unit_at(a - 1).to_int()) {
    return false
  }
  if b < text.length() && is_word_code(text.code_unit_at(b).to_int()) {
    return false
  }
  true
}

///|
fn SelectionSet::overlaps_any(
  self : SelectionSet,
  a : Int32,
  b : Int32,
) -> Bool {
  for r in self.ranges {
    if r.start() < b && r.end() > a {
      return true
    }
  }
  false
}

///|
/// Select the word at primary caret, or add the next unselected occurrence.
pub fn SelectionSet::select_next_occurrence(
  self : SelectionSet,
  buf : TextBuffer,
) -> Bool {
  let p = self.primary()
  let text = buf.to_string()
  if p.is_empty() {
    let (a, b) = word_range_at(text, p.head)
    if a == b {
      return false
    }
    let next = []
    for r in self.ranges {
      if r.id == p.id {
        next.push({ id: r.id, anchor: a, head: b, goal_col: None, })
      } else {
        next.push(r)
      }
    }
    self.ranges = merge_sorted_ranges(next)
    self.whole_word = true
    return true
  }
  let query = buf.slice(p.start(), p.end())
  if query == "" {
    return false
  }
  let qlen = query.length()
  let mut at = p.end()
  let mut wrapped = false
  while true {
    let hay = text.clamped_view(start=at, end=text.length()).to_owned()
    match hay.find(query) {
      Some(rel) => {
        let hit = at + rel
        if (!self.whole_word || is_whole_word_match(text, hit, hit + qlen)) &&
          !self.overlaps_any(hit, hit + qlen) {
          self.add_range(hit, hit + qlen)
          return true
        }
        at = hit + 1
      }
      None =>
        if !wrapped && p.end() > 0 {
          wrapped = true
          at = 0
        } else {
          return false
        }
    }
    if wrapped && at >= p.start() {
      return false
    }
  }
  false
}

///|
/// Select all occurrences of the primary selection (or word at caret).
pub fn SelectionSet::select_all_occurrences(
  self : SelectionSet,
  buf : TextBuffer,
) -> Bool {
  let mut p = self.primary()
  let text = buf.to_string()
  if p.is_empty() {
    let (a, b) = word_range_at(text, p.head)
    if a == b {
      return false
    }
    p = { id: p.id, anchor: a, head: b, goal_col: None, }
    self.whole_word = true
  }
  let query = text.clamped_view(start=p.start(), end=p.end()).to_owned()
  if query == "" {
    return false
  }
  let qlen = query.length()
  let out : Array[CursorRange] = []
  let mut at = 0
  while at <= text.length() - qlen {
    let hay = text.clamped_view(start=at, end=text.length()).to_owned()
    match hay.find(query) {
      None => break
      Some(rel) => {
        let hit = at + rel
        if !self.whole_word || is_whole_word_match(text, hit, hit + qlen) {
          let id = self.next_id
          self.next_id = id + 1
          out.push({ id, anchor: hit, head: hit + qlen, goal_col: None, })
          self.primary_id = id
        }
        at = hit + qlen
      }
    }
  }
  if out.length() > 0 {
    self.ranges = out
    true
  } else {
    false
  }
}

///|
/// Add a cursor on the line immediately above (`dir = -1`) or below (`dir = 1`).
pub fn SelectionSet::add_cursor_vertical(
  self : SelectionSet,
  buf : TextBuffer,
  dir : Int32,
) -> Bool {
  let mut edge = self.primary().head
  for r in self.ranges {
    if (dir < 0 && r.head < edge) || (dir > 0 && r.head > edge) {
      edge = r.head
    }
  }
  let (line, col) = buf.offset_to_line_col(edge)
  let target_line = line + (if dir < 0 { -1 } else { 1 })
  if target_line < 0 || target_line >= buf.line_count() {
    return false
  }
  let goal = self.primary().goal_col.unwrap_or(col)
  let next_off = buf.line_col_to_offset(target_line, goal)
  let id = self.next_id
  self.next_id = id + 1
  let next = []
  for r in self.ranges {
    next.push(r)
  }
  next.push({ id, anchor: next_off, head: next_off, goal_col: Some(goal), })
  self.ranges = merge_sorted_ranges(next)
  self.primary_id = id
  true
}

///|
/// Move every cursor in `self` according to `dir` (preserving `goal_col` vertically).
pub fn SelectionSet::move_all(
  self : SelectionSet,
  buf : TextBuffer,
  dir : CursorMove,
  expand~ : Bool = false,
) -> Unit {
  let n = buf.len()
  let next : Array[CursorRange] = []
  for r in self.ranges {
    let mut next_head = r.head
    let mut next_goal : Int32? = None
    match dir {
      Left =>
        next_head = if !expand && !r.is_empty() {
          r.start()
        } else if r.head > 0 {
          r.head - 1
        } else {
          0
        }
      Right =>
        next_head = if !expand && !r.is_empty() {
          r.end()
        } else if r.head < n {
          r.head + 1
        } else {
          n
        }
      LineStart => {
        let (l, _) = buf.offset_to_line_col(r.head)
        next_head = buf.line_start_offset(l)
      }
      LineEnd => {
        let (l, _) = buf.offset_to_line_col(r.head)
        next_head = buf.line_end_offset(l)
      }
      Up => {
        let (l, c) = buf.offset_to_line_col(r.head)
        let goal = r.goal_col.unwrap_or(c)
        next_goal = Some(goal)
        next_head = if l > 0 { buf.line_col_to_offset(l - 1, goal) } else { 0 }
      }
      Down => {
        let (l, c) = buf.offset_to_line_col(r.head)
        let goal = r.goal_col.unwrap_or(c)
        next_goal = Some(goal)
        next_head = if l + 1 < buf.line_count() {
          buf.line_col_to_offset(l + 1, goal)
        } else {
          n
        }
      }
    }
    let next_anchor = if expand { r.anchor } else { next_head }
    next.push({
      id: r.id,
      anchor: next_anchor,
      head: next_head,
      goal_col: next_goal,
    })
  }
  self.ranges = merge_sorted_ranges(next)
}

///|
/// Insert `text` at every cursor/selection simultaneously, updating offsets cleanly.
pub fn SelectionSet::insert_all(
  self : SelectionSet,
  buf : TextBuffer,
  text : String,
) -> Unit {
  buf.close_undo_group()
  let sorted = merge_sorted_ranges(self.ranges)
  let updated : Array[CursorRange] = Array::make(sorted.length(), {
    id: 0,
    anchor: 0,
    head: 0,
    goal_col: None,
  })
  // Apply from back to front so earlier offsets stay valid, while tracking cumulative delta
  let mut i = sorted.length() - 1
  while i >= 0 {
    let r = sorted[i]
    ignore(
      buf.replace(r.start(), r.end(), text, merge_undo=i < sorted.length() - 1),
    )
    i = i - 1
  }
  // Recompute forward cumulative cursor offsets after all edits
  let mut delta = 0
  let mut k = 0
  while k < sorted.length() {
    let r = sorted[k]
    let pos = r.start() + delta + text.length()
    delta = delta + text.length() - (r.end() - r.start())
    updated[k] = { id: r.id, anchor: pos, head: pos, goal_col: None, }
    k = k + 1
  }
  self.ranges = updated
}

///|
/// Backspace at every cursor/selection simultaneously.
pub fn SelectionSet::backspace_all(
  self : SelectionSet,
  buf : TextBuffer,
) -> Unit {
  buf.close_undo_group()
  let sorted = merge_sorted_ranges(self.ranges)
  let del_ranges : Array[(Int32, Int32, Int32)] = []
  for r in sorted {
    let a = if r.is_empty() {
      if r.start() > 0 {
        r.start() - 1
      } else {
        0
      }
    } else {
      r.start()
    }
    del_ranges.push((r.id, a, r.end()))
  }
  let mut i = del_ranges.length() - 1
  while i >= 0 {
    let (_, a, b) = del_ranges[i]
    if b > a {
      ignore(buf.delete(a, b, merge_undo=i < del_ranges.length() - 1))
    }
    i = i - 1
  }
  let updated : Array[CursorRange] = []
  let mut delta = 0
  for item in del_ranges {
    let (id, a, b) = item
    let pos = a + delta
    delta = delta - (b - a)
    updated.push({ id, anchor: pos, head: pos, goal_col: None, })
  }
  self.ranges = merge_sorted_ranges(updated)
}
