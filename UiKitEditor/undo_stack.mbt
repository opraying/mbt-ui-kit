///|
/// Grouped undo/redo stack (`UndoStack`) with time-windowed coalescing
/// (`typing_pause_ms = 1000.0`, `< 32` graphemes per run), UAX #29-aligned
/// `snap_to_grapheme`, minimal grapheme-aligned `words_changed` diffing, and
/// cross-platform `undo_step_of` key arbitration.

///|
#derive(Eq, Debug)
pub(all) enum TypingKind {
  InsertText
  DeleteText
  OtherEdit
}

///|
#derive(Eq, Debug)
pub(all) enum UndoStep {
  Undo
  Redo
}

///|
#derive(Eq, Debug)
pub(all) struct UndoSnapshot {
  text : String
  cursor : Int32
  anchor : Int32
}

///|
pub fn UndoSnapshot::new(
  text : String,
  cursor : Int32,
  anchor~ : Int32 = -1,
) -> UndoSnapshot {
  let len = text.length()
  let c = cursor.clamp(min=0, max=len)
  let a = if anchor < 0 { c } else { anchor.clamp(min=0, max=len) }
  { text, cursor: c, anchor: a, }
}

///|
fn decode_utf16_at(text : String, i : Int32) -> (Int32, Int32) {
  let n = text.length()
  if i < 0 || i >= n {
    return (0, i)
  }
  let c0 = text.code_unit_at(i).to_int()
  if c0 >= 0xD800 && c0 <= 0xDBFF && i + 1 < n {
    let c1 = text.code_unit_at(i + 1).to_int()
    if c1 >= 0xDC00 && c1 <= 0xDFFF {
      let cp = 0x10000 + ((c0 - 0xD800) << 10) + (c1 - 0xDC00)
      return (cp, i + 2)
    }
  }
  (c0, i + 1)
}

///|
fn is_grapheme_extend(cp : Int32) -> Bool {
  (cp >= 0x0300 && cp <= 0x036F) ||
  (cp >= 0x1AB0 && cp <= 0x1AFF) ||
  (cp >= 0x1DC0 && cp <= 0x1DFF) ||
  (cp >= 0x20D0 && cp <= 0x20FF) ||
  (cp >= 0xFE00 && cp <= 0xFE0F) ||
  (cp >= 0xFE20 && cp <= 0xFE2F) ||
  (cp >= 0xE0100 && cp <= 0xE01EF) ||
  (cp >= 0x1F3FB && cp <= 0x1F3FF)
}

///|
fn is_regional_indicator(cp : Int32) -> Bool {
  cp >= 0x1F1E6 && cp <= 0x1F1FF
}

///|
/// Return sorted UTF-16 code-unit boundary offsets partitioning `text` into
/// grapheme clusters (`[0, ..., text.length()]`).
pub fn grapheme_boundaries(text : String) -> Array[Int32] {
  let n = text.length()
  let bounds : Array[Int32] = [0]
  if n == 0 {
    return bounds
  }
  let mut i = 0
  let mut prev_cp = -1
  let mut prev_zwj = false
  let mut ri_run = 0
  while i < n {
    let (cp, next_i) = decode_utf16_at(text, i)
    if i > 0 {
      let join_crlf = prev_cp == 0x0D && cp == 0x0A
      let join_zwj = prev_zwj && cp != 0x0A && cp != 0x0D
      let join_extend = is_grapheme_extend(cp) || cp == 0x200D
      let join_ri = is_regional_indicator(cp) &&
        is_regional_indicator(prev_cp) &&
        ri_run % 2 == 1
      let should_break = !(join_crlf || join_zwj || join_extend || join_ri) ||
        prev_cp == 0x0A ||
        (prev_cp == 0x0D && cp != 0x0A)
      if should_break {
        bounds.push(i)
      }
    }
    if is_regional_indicator(cp) {
      ri_run = ri_run + 1
    } else if !is_grapheme_extend(cp) && cp != 0x200D {
      ri_run = 0
    }
    prev_zwj = cp == 0x200D
    prev_cp = cp
    i = next_i
  }
  bounds.push(n)
  bounds
}

///|
/// Count extended grapheme clusters in `text`.
pub fn grapheme_count(text : String) -> Int32 {
  let b = grapheme_boundaries(text)
  if b.length() <= 1 {
    0
  } else {
    b.length() - 1
  }
}

///|
/// Snap a UTF-16 offset onto the nearest valid grapheme cluster boundary so
/// surrogate pairs, combining marks, regional indicators, and ZWJ sequences are
/// never split. Defaults to snapping backward (`forward=false`).
pub fn snap_to_grapheme(
  text : String,
  offset : Int32,
  forward~ : Bool = false,
) -> Int32 {
  let n = text.length()
  if offset <= 0 || n == 0 {
    return 0
  }
  if offset >= n {
    return n
  }
  let bounds = grapheme_boundaries(text)
  if forward {
    for b in bounds {
      if b >= offset {
        return b
      }
    }
    n
  } else {
    let mut best = 0
    for b in bounds {
      if b <= offset {
        best = b
      } else {
        break
      }
    }
    best
  }
}

///|
/// Return the previous grapheme cluster boundary strictly before `offset`, or `0`.
pub fn prev_grapheme_boundary(text : String, offset : Int32) -> Int32 {
  let snapped = snap_to_grapheme(text, offset)
  if snapped <= 0 {
    return 0
  }
  let bounds = grapheme_boundaries(text)
  let mut prev = 0
  for b in bounds {
    if b >= snapped {
      return prev
    }
    prev = b
  }
  prev
}

///|
/// Return the next grapheme cluster boundary strictly after `offset`, or `text.length()`.
pub fn next_grapheme_boundary(text : String, offset : Int32) -> Int32 {
  let n = text.length()
  let snapped = snap_to_grapheme(text, offset)
  if snapped >= n {
    return n
  }
  let bounds = grapheme_boundaries(text)
  for b in bounds {
    if b > snapped {
      return b
    }
  }
  n
}

///|
/// Compute the minimal grapheme-boundary-aligned `TextEdit` transforming `before`
/// into `after` using common prefix/suffix scanning.
pub fn words_changed(before : String, after : String) -> TextEdit {
  if before == after {
    return { offset: 0, deleted: "", inserted: "", }
  }
  let bb = grapheme_boundaries(before)
  let ab = grapheme_boundaries(after)
  let bn = bb.length() - 1
  let an = ab.length() - 1
  let mut pi = 0
  while pi < bn && pi < an {
    let bs = before.clamped_view(start=bb[pi], end=bb[pi + 1]).to_owned()
    let as_ = after.clamped_view(start=ab[pi], end=ab[pi + 1]).to_owned()
    if bs == as_ {
      pi = pi + 1
    } else {
      break
    }
  }
  let mut bi = bn
  let mut ai = an
  while bi > pi && ai > pi {
    let bs = before.clamped_view(start=bb[bi - 1], end=bb[bi]).to_owned()
    let as_ = after.clamped_view(start=ab[ai - 1], end=ab[ai]).to_owned()
    if bs == as_ {
      bi = bi - 1
      ai = ai - 1
    } else {
      break
    }
  }
  let start = bb[pi]
  {
    offset: start,
    deleted: before.clamped_view(start~, end=bb[bi]).to_owned(),
    inserted: after.clamped_view(start=ab[pi], end=ab[ai]).to_owned(),
  }
}

///|
priv struct UndoEntry {
  before : UndoSnapshot
  mut after : UndoSnapshot
  kind : TypingKind
  mut last_ms : Double
  mut run_graphemes : Int32
  mut seal : Bool
}

///|
pub struct UndoStack {
  max_depth : Int32
  typing_pause_ms : Double
  max_run_graphemes : Int32
  priv undo_entries : Array[UndoEntry]
  priv redo_entries : Array[UndoEntry]
}

///|
pub fn UndoStack::new(
  max_depth~ : Int32 = 1000,
  typing_pause_ms~ : Double = 1000.0,
  max_run_graphemes~ : Int32 = 32,
) -> UndoStack {
  {
    max_depth: max_depth.max(1),
    typing_pause_ms: typing_pause_ms.max(0.0),
    max_run_graphemes: max_run_graphemes.max(1),
    undo_entries: [],
    redo_entries: [],
  }
}

///|
pub fn UndoStack::can_undo(self : UndoStack) -> Bool {
  !self.undo_entries.is_empty()
}

///|
pub fn UndoStack::can_redo(self : UndoStack) -> Bool {
  !self.redo_entries.is_empty()
}

///|
pub fn UndoStack::undo_count(self : UndoStack) -> Int32 {
  self.undo_entries.length()
}

///|
pub fn UndoStack::redo_count(self : UndoStack) -> Int32 {
  self.redo_entries.length()
}

///|
/// Prevent the next edit from coalescing into the current undo entry.
pub fn UndoStack::break_coalescing(self : UndoStack) -> Unit {
  if !self.undo_entries.is_empty() {
    let last_idx = self.undo_entries.length() - 1
    self.undo_entries[last_idx].seal = true
  }
}

///|
/// Clear both undo and redo history.
pub fn UndoStack::clear(self : UndoStack) -> Unit {
  self.undo_entries.clear()
  self.redo_entries.clear()
}

///|
fn contains_newline(s : String) -> Bool {
  let mut i = 0
  while i < s.length() {
    let c = s.code_unit_at(i).to_int()
    if c == 10 || c == 13 {
      return true
    }
    i = i + 1
  }
  false
}

///|
/// Record an edit `(before -> after)` of `kind` at timestamp `now_ms`.
/// Consecutive compatible `InsertText` or `DeleteText` edits within
/// `typing_pause_ms` and `< max_run_graphemes` coalesce into one undo step
/// unless separated by a newline, cursor jump, or `break_coalescing()`.
pub fn UndoStack::record(
  self : UndoStack,
  before : UndoSnapshot,
  after : UndoSnapshot,
  kind : TypingKind,
  now_ms : Double,
) -> Unit {
  if before.text == after.text {
    return
  }
  let diff = words_changed(before.text, after.text)
  let delta_graphemes = match kind {
    InsertText => grapheme_count(diff.inserted).max(1)
    DeleteText => grapheme_count(diff.deleted).max(1)
    OtherEdit => 1
  }
  let has_newline = contains_newline(diff.inserted) ||
    contains_newline(diff.deleted)
  let mut merged = false
  if !self.undo_entries.is_empty() && kind != OtherEdit && !has_newline {
    let last_idx = self.undo_entries.length() - 1
    let top = self.undo_entries[last_idx]
    let dt = now_ms - top.last_ms
    let within_pause = dt >= 0.0 && dt <= self.typing_pause_ms
    let within_run = top.run_graphemes + delta_graphemes <
      self.max_run_graphemes
    let continuous_cursor = match kind {
      InsertText =>
        before.text == top.after.text &&
        before.cursor == top.after.cursor &&
        after.cursor >= before.cursor
      DeleteText =>
        before.text == top.after.text &&
        before.cursor == top.after.cursor &&
        after.cursor <= before.cursor
      OtherEdit => false
    }
    if !top.seal &&
      top.kind == kind &&
      within_pause &&
      within_run &&
      continuous_cursor {
      top.after = after
      top.last_ms = now_ms
      top.run_graphemes = top.run_graphemes + delta_graphemes
      merged = true
    }
  }
  if !merged {
    self.undo_entries.push({
      before,
      after,
      kind,
      last_ms: now_ms,
      run_graphemes: delta_graphemes,
      seal: has_newline || kind == OtherEdit,
    })
    while self.undo_entries.length() > self.max_depth {
      ignore(self.undo_entries.remove(0))
    }
  }
  self.redo_entries.clear()
}

///|
/// Pop the most recent undo entry and return its `before` snapshot.
pub fn UndoStack::undo(self : UndoStack) -> UndoSnapshot? {
  match self.undo_entries.pop() {
    Some(entry) => {
      self.redo_entries.push(entry)
      Some(entry.before)
    }
    None => None
  }
}

///|
/// Pop the most recent redo entry and return its `after` snapshot.
pub fn UndoStack::redo(self : UndoStack) -> UndoSnapshot? {
  match self.redo_entries.pop() {
    Some(entry) => {
      entry.seal = true
      self.undo_entries.push(entry)
      Some(entry.after)
    }
    None => None
  }
}

///|
/// Cross-platform undo/redo shortcut resolver:
/// - Apple: `Cmd+Z` -> `Undo`, `Cmd+Shift+Z` -> `Redo`
/// - Win/Linux: `Ctrl+Z` -> `Undo`, `Ctrl+Shift+Z` or `Ctrl+Y` -> `Redo`
pub fn undo_step_of(
  key : String,
  ctrl~ : Bool = false,
  alt~ : Bool = false,
  shift~ : Bool = false,
  meta~ : Bool = false,
  apple~ : Bool = false,
) -> UndoStep? {
  if alt {
    return None
  }
  let k = key.to_lower()
  if apple {
    if meta && !ctrl && k == "z" {
      if shift {
        Some(Redo)
      } else {
        Some(Undo)
      }
    } else {
      None
    }
  } else if ctrl && !meta {
    if k == "z" {
      if shift {
        Some(Redo)
      } else {
        Some(Undo)
      }
    } else if k == "y" && !shift {
      Some(Redo)
    } else {
      None
    }
  } else {
    None
  }
}
