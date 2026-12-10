///|
/// `DisplayMap`: soft-wrap Fenwick tree + `FoldSet` code folding
#derive(Eq, Debug)
pub(all) struct FoldRange {
  start_line : Int32 // header line (remains visible)
  end_line : Int32 // last folded line (inclusive; lines start_line+1..=end_line hidden)
}

///|
pub(all) struct FoldSet {
  ranges : Array[FoldRange]
}

///|
pub fn FoldSet::empty() -> FoldSet {
  { ranges: [], }
}

///|
pub fn FoldSet::fold(
  self : FoldSet,
  start_line : Int32,
  end_line : Int32,
) -> Unit {
  if end_line <= start_line {
    return
  }
  // Remove overlapping/contained folds and insert sorted
  let kept : Array[FoldRange] = []
  let mut inserted = false
  for r in self.ranges {
    if r.end_line < start_line {
      kept.push(r)
    } else if r.start_line > end_line {
      if !inserted {
        kept.push({ start_line, end_line, })
        inserted = true
      }
      kept.push(r)
    }
  }
  if !inserted {
    kept.push({ start_line, end_line, })
  }
  self.ranges.clear()
  for r in kept {
    self.ranges.push(r)
  }
}

///|
pub fn FoldSet::unfold(self : FoldSet, line : Int32) -> Bool {
  let mut removed = false
  let kept : Array[FoldRange] = []
  for r in self.ranges {
    if line >= r.start_line && line <= r.end_line {
      removed = true
    } else {
      kept.push(r)
    }
  }
  if removed {
    self.ranges.clear()
    for r in kept {
      self.ranges.push(r)
    }
  }
  removed
}

///|
pub fn FoldSet::toggle(
  self : FoldSet,
  start_line : Int32,
  end_line : Int32,
) -> Bool {
  for r in self.ranges {
    if r.start_line == start_line {
      ignore(self.unfold(start_line))
      return false
    }
  }
  self.fold(start_line, end_line)
  true
}

///|
pub fn FoldSet::is_line_hidden(self : FoldSet, line : Int32) -> Bool {
  for r in self.ranges {
    if line > r.start_line && line <= r.end_line {
      return true
    }
  }
  false
}

///|
pub fn FoldSet::fold_at_header(self : FoldSet, line : Int32) -> FoldRange? {
  for r in self.ranges {
    if r.start_line == line {
      return Some(r)
    }
  }
  None
}

///|
#derive(Eq, Debug)
pub(all) enum WrapMode {
  NoWrap
  SoftWrap(cols~ : Int32)
}

///|
#derive(Eq, Debug)
pub(all) struct DisplayRow {
  display_row : Int32
  source_line : Int32
  sub_row : Int32
  col_start : Int32
  col_end : Int32
  folded_count : Int32 // > 0 when this line closes with a fold placeholder
}

///|
/// Maps between buffer lines and display rows with O(log N) Fenwick wrap sums + folding.
pub(all) struct DisplayMap {
  mut line_count : Int32
  mut wrap_mode : WrapMode
  folds : FoldSet
  mut extra_rows : Array[Int32] // per source line: wrap_rows - 1 (0 if hidden or unwrapped)
  mut fenwick : Array[Int32] // 1-based Fenwick tree over extra_rows
}

///|
pub fn DisplayMap::new(
  buf : TextBuffer,
  wrap_mode~ : WrapMode = WrapMode::NoWrap,
) -> DisplayMap {
  let dm : DisplayMap = {
    line_count: buf.line_count(),
    wrap_mode,
    folds: FoldSet::empty(),
    extra_rows: [],
    fenwick: [],
  }
  dm.rebuild(buf)
  dm
}

///|
fn compute_wrap_subrows(line_len : Int32, wrap_mode : WrapMode) -> Int32 {
  match wrap_mode {
    NoWrap => 1
    SoftWrap(cols~) =>
      if cols <= 0 || line_len <= cols {
        1
      } else {
        (line_len + cols - 1) / cols
      }
  }
}

///|
fn fenwick_build(extra : Array[Int32]) -> Array[Int32] {
  let n = extra.length()
  let tree = Array::make(n + 1, 0)
  let mut i = 0
  while i < n {
    tree[i + 1] = tree[i + 1] + extra[i]
    i = i + 1
  }
  let mut idx = 1
  while idx <= n {
    let parent = idx + (idx & -idx)
    if parent <= n {
      tree[parent] = tree[parent] + tree[idx]
    }
    idx = idx + 1
  }
  tree
}

///|
fn fenwick_prefix(tree : Array[Int32], count : Int32) -> Int32 {
  let mut s = 0
  let mut i = if count > tree.length() - 1 { tree.length() - 1 } else { count }
  while i > 0 {
    s = s + tree[i]
    i = i - (i & -i)
  }
  s
}

///|
/// Recompute wrap rows and Fenwick index for `buf`.
pub fn DisplayMap::rebuild(self : DisplayMap, buf : TextBuffer) -> Unit {
  let n = buf.line_count()
  self.line_count = n
  let extra : Array[Int32] = Array::make(n, 0)
  let mut l = 0
  while l < n {
    if !self.folds.is_line_hidden(l) {
      let line_len = buf.line_end_offset(l) - buf.line_start_offset(l)
      let rows = compute_wrap_subrows(line_len, self.wrap_mode)
      extra[l] = rows - 1
    }
    l = l + 1
  }
  self.extra_rows = extra
  self.fenwick = fenwick_build(extra)
}

///|
pub fn DisplayMap::set_wrap_mode(
  self : DisplayMap,
  buf : TextBuffer,
  mode : WrapMode,
) -> Unit {
  self.wrap_mode = mode
  self.rebuild(buf)
}

///|
fn DisplayMap::hidden_before(self : DisplayMap, line : Int32) -> Int32 {
  let mut hidden = 0
  for r in self.folds.ranges {
    if r.start_line >= line {
      break
    }
    let last = if r.end_line < line { r.end_line } else { line - 1 }
    if last > r.start_line {
      hidden = hidden + (last - r.start_line)
    }
  }
  hidden
}

///|
pub fn DisplayMap::total_rows(self : DisplayMap) -> Int32 {
  let hidden = self.hidden_before(self.line_count)
  let extra = fenwick_prefix(self.fenwick, self.line_count)
  self.line_count - hidden + extra
}

///|
/// First display row of 0-based buffer `line` (clamped if `line` is hidden inside a fold).
pub fn DisplayMap::display_row_of_line(
  self : DisplayMap,
  line : Int32,
) -> Int32 {
  let mut l = if line < 0 {
    0
  } else if line >= self.line_count {
    self.line_count - 1
  } else {
    line
  }
  for r in self.folds.ranges {
    if l > r.start_line && l <= r.end_line {
      l = r.start_line
      break
    }
  }
  l - self.hidden_before(l) + fenwick_prefix(self.fenwick, l)
}

///|
/// Find `(source_line, sub_row)` at `display_row`.
pub fn DisplayMap::line_of_display_row(
  self : DisplayMap,
  display_row : Int32,
) -> (Int32, Int32) {
  if self.line_count == 0 {
    return (0, 0)
  }
  let target = if display_row < 0 { 0 } else { display_row }
  let mut lo = 0
  let mut hi = self.line_count - 1
  let mut best = 0
  while lo <= hi {
    let mid = (lo + hi) / 2
    let r = self.display_row_of_line(mid)
    if r <= target {
      best = mid
      lo = mid + 1
    } else {
      hi = mid - 1
    }
  }
  // Ensure `best` is not a hidden line inside a fold
  for r in self.folds.ranges {
    if best > r.start_line && best <= r.end_line {
      best = r.start_line
      break
    }
  }
  let base_row = self.display_row_of_line(best)
  let sub = target - base_row
  let max_sub = if best < self.extra_rows.length() {
    self.extra_rows[best]
  } else {
    0
  }
  (best, if sub > max_sub { max_sub } else { sub })
}

///|
/// Slice visible `DisplayRow`s `[start_row .. start_row + count)` from `buf`.
pub fn DisplayMap::visible_rows(
  self : DisplayMap,
  buf : TextBuffer,
  start_row : Int32,
  count : Int32,
) -> Array[DisplayRow] {
  let total = self.total_rows()
  if count <= 0 || start_row >= total {
    return []
  }
  let s_row = if start_row < 0 { 0 } else { start_row }
  let end_row = if s_row + count > total { total } else { s_row + count }
  let (start_line, sub0) = self.line_of_display_row(s_row)
  let mut sub = sub0
  let out : Array[DisplayRow] = []
  let mut cur_row = s_row
  let mut line = start_line
  while cur_row < end_row && line < self.line_count {
    if self.folds.is_line_hidden(line) {
      line = line + 1
      continue
    }
    let line_len = buf.line_end_offset(line) - buf.line_start_offset(line)
    let sub_rows = if line < self.extra_rows.length() {
      self.extra_rows[line] + 1
    } else {
      1
    }
    let folded_count = match self.folds.fold_at_header(line) {
      Some(r) => r.end_line - r.start_line
      None => 0
    }
    while sub < sub_rows && cur_row < end_row {
      let (col_start, col_end) = match self.wrap_mode {
        NoWrap => (0, line_len)
        SoftWrap(cols~) => {
          let cs = sub * cols
          let ce = if cs + cols > line_len { line_len } else { cs + cols }
          (cs, ce)
        }
      }
      out.push({
        display_row: cur_row,
        source_line: line,
        sub_row: sub,
        col_start,
        col_end,
        folded_count: if sub == sub_rows - 1 {
          folded_count
        } else {
          0
        },
      })
      cur_row = cur_row + 1
      sub = sub + 1
    }
    sub = 0
    line = line + 1
  }
  out
}
