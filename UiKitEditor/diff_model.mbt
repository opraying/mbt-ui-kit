///|
/// Line-level Myers/LCS `DiffModel` with hunk splitting, context collapsing
#derive(Eq, Debug)
pub(all) enum DiffLineKind {
  Equal
  Added
  Deleted
  HunkHeader
  Spacer
}

///|
#derive(Eq, Debug)
pub(all) struct DiffHunk {
  old_start : Int32 // 0-based line index
  old_count : Int32
  new_start : Int32 // 0-based line index
  new_count : Int32
  old_lines : Array[String]
  new_lines : Array[String]
}

///|
#derive(Eq, Debug)
pub(all) struct UnifiedDiffRow {
  kind : DiffLineKind
  old_line : Int32?
  new_line : Int32?
  text : String
  hunk_index : Int32
}

///|
#derive(Eq, Debug)
pub(all) struct SplitDiffRow {
  left_line : Int32?
  left_text : String
  left_kind : DiffLineKind
  right_line : Int32?
  right_text : String
  right_kind : DiffLineKind
  hunk_index : Int32
}

///|
pub(all) struct DiffModel {
  old_lines : Array[String]
  new_lines : Array[String]
  hunks : Array[DiffHunk]
}

///|
fn split_lines_exact(s : String) -> Array[String] {
  if s == "" {
    return []
  }
  s.split("\n").map(v => v.to_owned()).to_array()
}

///|
priv enum RawOp {
  Keep(old_idx~ : Int32, new_idx~ : Int32)
  Del(old_idx~ : Int32)
  Add(new_idx~ : Int32)
}

///|
fn compute_raw_ops(
  old_lines : Array[String],
  new_lines : Array[String],
) -> Array[RawOp] {
  let n = old_lines.length()
  let m = new_lines.length()
  let mut prefix = 0
  while prefix < n && prefix < m && old_lines[prefix] == new_lines[prefix] {
    prefix = prefix + 1
  }
  let mut suffix = 0
  while suffix < n - prefix &&
        suffix < m - prefix &&
        old_lines[n - 1 - suffix] == new_lines[m - 1 - suffix] {
    suffix = suffix + 1
  }
  let ops : Array[RawOp] = []
  let mut i = 0
  while i < prefix {
    ops.push(Keep(old_idx=i, new_idx=i))
    i = i + 1
  }
  let mid_n = n - prefix - suffix
  let mid_m = m - prefix - suffix
  if mid_n > 0 || mid_m > 0 {
    // Standard O(mid_n * mid_m) LCS table on trimmed middle (fast for hunk edits)
    let dp : Array[Array[Int32]] = []
    let mut r = 0
    while r <= mid_n {
      dp.push(Array::make(mid_m + 1, 0))
      r = r + 1
    }
    let mut r2 = mid_n - 1
    while r2 >= 0 {
      let mut c2 = mid_m - 1
      while c2 >= 0 {
        if old_lines[prefix + r2] == new_lines[prefix + c2] {
          dp[r2][c2] = dp[r2 + 1][c2 + 1] + 1
        } else {
          let a = dp[r2 + 1][c2]
          let b = dp[r2][c2 + 1]
          dp[r2][c2] = if a >= b { a } else { b }
        }
        c2 = c2 - 1
      }
      r2 = r2 - 1
    }
    let mut a = 0
    let mut b = 0
    while a < mid_n && b < mid_m {
      if old_lines[prefix + a] == new_lines[prefix + b] {
        ops.push(Keep(old_idx=prefix + a, new_idx=prefix + b))
        a = a + 1
        b = b + 1
      } else if dp[a + 1][b] >= dp[a][b + 1] {
        ops.push(Del(old_idx=prefix + a))
        a = a + 1
      } else {
        ops.push(Add(new_idx=prefix + b))
        b = b + 1
      }
    }
    while a < mid_n {
      ops.push(Del(old_idx=prefix + a))
      a = a + 1
    }
    while b < mid_m {
      ops.push(Add(new_idx=prefix + b))
      b = b + 1
    }
  }
  let mut k = 0
  while k < suffix {
    ops.push(Keep(old_idx=n - suffix + k, new_idx=m - suffix + k))
    k = k + 1
  }
  ops
}

///|
/// Compute a line-based `DiffModel` between `old_text` and `new_text`, grouping
/// changes separated by <= `2 * context_lines` unchanged lines into shared hunks.
pub fn DiffModel::compute(
  old_text : String,
  new_text : String,
  context_lines~ : Int32 = 3,
) -> DiffModel {
  let old_lines = split_lines_exact(old_text)
  let new_lines = split_lines_exact(new_text)
  let ops = compute_raw_ops(old_lines, new_lines)
  // Identify contiguous change clusters and expand by `context_lines`
  let change_spans : Array[(Int32, Int32)] = []
  let mut i = 0
  while i < ops.length() {
    match ops[i] {
      Keep(..) => i = i + 1
      Del(..) | Add(..) => {
        let start = i
        while i < ops.length() && !(ops[i] is Keep(..)) {
          i = i + 1
        }
        change_spans.push((start, i))
      }
    }
  }
  if change_spans.length() == 0 {
    return { old_lines, new_lines, hunks: [], }
  }
  let ctx = if context_lines < 0 { 0 } else { context_lines }
  let merged_ranges : Array[(Int32, Int32)] = []
  for sp in change_spans {
    let lo = if sp.0 - ctx < 0 { 0 } else { sp.0 - ctx }
    let hi = if sp.1 + ctx > ops.length() { ops.length() } else { sp.1 + ctx }
    if merged_ranges.length() > 0 {
      let last_idx = merged_ranges.length() - 1
      let prev = merged_ranges[last_idx]
      if lo <= prev.1 {
        merged_ranges[last_idx] = (prev.0, hi)
        continue
      }
    }
    merged_ranges.push((lo, hi))
  }
  let hunks : Array[DiffHunk] = []
  for rg in merged_ranges {
    let h_old : Array[String] = []
    let h_new : Array[String] = []
    let mut old_start = -1
    let mut new_start = -1
    let mut old_count = 0
    let mut new_count = 0
    let mut k = rg.0
    while k < rg.1 {
      match ops[k] {
        Keep(old_idx~, new_idx~) => {
          if old_start < 0 {
            old_start = old_idx
          }
          if new_start < 0 {
            new_start = new_idx
          }
          h_old.push(old_lines[old_idx])
          h_new.push(new_lines[new_idx])
          old_count = old_count + 1
          new_count = new_count + 1
        }
        Del(old_idx~) => {
          if old_start < 0 {
            old_start = old_idx
          }
          h_old.push(old_lines[old_idx])
          old_count = old_count + 1
        }
        Add(new_idx~) => {
          if new_start < 0 {
            new_start = new_idx
          }
          h_new.push(new_lines[new_idx])
          new_count = new_count + 1
        }
      }
      k = k + 1
    }
    if old_start < 0 {
      old_start = 0
    }
    if new_start < 0 {
      new_start = 0
    }
    hunks.push({
      old_start,
      old_count,
      new_start,
      new_count,
      old_lines: h_old,
      new_lines: h_new,
    })
  }
  { old_lines, new_lines, hunks, }
}

///|
/// Build unified diff rows with `@@ -a,b +c,d @@` hunk headers.
pub fn DiffModel::unified_rows(self : DiffModel) -> Array[UnifiedDiffRow] {
  let out : Array[UnifiedDiffRow] = []
  let mut h_idx = 0
  for h in self.hunks {
    let header = "@@ -\{h.old_start + 1},\{h.old_count} +\{h.new_start + 1},\{h.new_count} @@"
    out.push({
      kind: HunkHeader,
      old_line: None,
      new_line: None,
      text: header,
      hunk_index: h_idx,
    })
    let ops = compute_raw_ops(h.old_lines, h.new_lines)
    for op in ops {
      match op {
        Keep(old_idx~, new_idx~) =>
          out.push({
            kind: Equal,
            old_line: Some(h.old_start + old_idx),
            new_line: Some(h.new_start + new_idx),
            text: h.old_lines[old_idx],
            hunk_index: h_idx,
          })
        Del(old_idx~) =>
          out.push({
            kind: Deleted,
            old_line: Some(h.old_start + old_idx),
            new_line: None,
            text: h.old_lines[old_idx],
            hunk_index: h_idx,
          })
        Add(new_idx~) =>
          out.push({
            kind: Added,
            old_line: None,
            new_line: Some(h.new_start + new_idx),
            text: h.new_lines[new_idx],
            hunk_index: h_idx,
          })
      }
    }
    h_idx = h_idx + 1
  }
  out
}

///|
/// Build aligned side-by-side diff rows, pairing deleted/added blocks with `Spacer` padding.
pub fn DiffModel::split_rows(self : DiffModel) -> Array[SplitDiffRow] {
  let out : Array[SplitDiffRow] = []
  let mut h_idx = 0
  for h in self.hunks {
    let ops = compute_raw_ops(h.old_lines, h.new_lines)
    let mut i = 0
    while i < ops.length() {
      match ops[i] {
        Keep(old_idx~, new_idx~) => {
          out.push({
            left_line: Some(h.old_start + old_idx),
            left_text: h.old_lines[old_idx],
            left_kind: Equal,
            right_line: Some(h.new_start + new_idx),
            right_text: h.new_lines[new_idx],
            right_kind: Equal,
            hunk_index: h_idx,
          })
          i = i + 1
        }
        Del(..) | Add(..) => {
          let dels : Array[Int32] = []
          let adds : Array[Int32] = []
          while i < ops.length() && !(ops[i] is Keep(..)) {
            match ops[i] {
              Del(old_idx~) => dels.push(old_idx)
              Add(new_idx~) => adds.push(new_idx)
              Keep(..) => ()
            }
            i = i + 1
          }
          let rows = if dels.length() > adds.length() {
            dels.length()
          } else {
            adds.length()
          }
          let mut r = 0
          while r < rows {
            let (ll, lt, lk) = if r < dels.length() {
              let oi = dels[r]
              (Some(h.old_start + oi), h.old_lines[oi], DiffLineKind::Deleted)
            } else {
              (None, "", DiffLineKind::Spacer)
            }
            let (rl, rt, rk) = if r < adds.length() {
              let ni = adds[r]
              (Some(h.new_start + ni), h.new_lines[ni], DiffLineKind::Added)
            } else {
              (None, "", DiffLineKind::Spacer)
            }
            out.push({
              left_line: ll,
              left_text: lt,
              left_kind: lk,
              right_line: rl,
              right_text: rt,
              right_kind: rk,
              hunk_index: h_idx,
            })
            r = r + 1
          }
        }
      }
    }
    h_idx = h_idx + 1
  }
  out
}
