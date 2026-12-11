///|
/// Touch selection handle drag state machine (`SelectionHandle`,
/// `SelectionHandleDrag`) and magnifying loupe geometry (`LoupeGeometry`,
/// `compute_loupe`). Handles cross-over (`Start <-> End`) without losing or
/// collapsing non-empty selections, prefers `End` on handle overlap, and
/// enforces grapheme cluster boundaries.

///|
#derive(Eq, Hash, Debug)
pub(all) enum SelectionHandle {
  Start
  End
}

///|
pub struct SelectionHandleDrag {
  mut active_val : SelectionHandle
  mut start_val : Int32
  mut end_val : Int32
}

///|
pub fn SelectionHandleDrag::new(
  start : Int32,
  end : Int32,
  active~ : SelectionHandle = End,
) -> SelectionHandleDrag {
  let lo = start.min(end).max(0)
  let hi = start.max(end).max(0)
  { active_val: active, start_val: lo, end_val: hi, }
}

///|
pub fn SelectionHandleDrag::start(self : SelectionHandleDrag) -> Int32 {
  self.start_val
}

///|
pub fn SelectionHandleDrag::end(self : SelectionHandleDrag) -> Int32 {
  self.end_val
}

///|
pub fn SelectionHandleDrag::active(
  self : SelectionHandleDrag,
) -> SelectionHandle {
  self.active_val
}

///|
/// Set which handle is currently grabbed (`Start` or `End`).
pub fn SelectionHandleDrag::begin(
  self : SelectionHandleDrag,
  handle : SelectionHandle,
) -> Unit {
  self.active_val = handle
}

///|
/// Hit-test pointer `(px, py)` against `(start_x, start_y)` and `(end_x, end_y)`.
/// When both handles overlap within `radius`, prefers `End`.
pub fn SelectionHandleDrag::hit_test(
  start_x : Double,
  start_y : Double,
  end_x : Double,
  end_y : Double,
  px : Double,
  py : Double,
  radius~ : Double = 22.0,
) -> SelectionHandle? {
  let r = radius.max(0.0)
  let r2 = r * r
  let d_end = (px - end_x) * (px - end_x) + (py - end_y) * (py - end_y)
  let d_start = (px - start_x) * (px - start_x) +
    (py - start_y) * (py - start_y)
  if d_end <= r2 && d_end <= d_start {
    Some(End)
  } else if d_start <= r2 {
    Some(Start)
  } else {
    None
  }
}

///|
/// Drag the active handle toward `raw_offset` within `text`:
/// - snaps to grapheme boundaries (`snap_to_grapheme`)
/// - flips `Start <-> End` cleanly on cross-over while anchoring the opposite end
/// - preserves at least 1 grapheme cluster when handles meet on non-empty text
pub fn SelectionHandleDrag::drag_to(
  self : SelectionHandleDrag,
  text : String,
  raw_offset : Int32,
) -> (Int32, Int32, SelectionHandle) {
  let n = text.length()
  if n == 0 {
    self.start_val = 0
    self.end_val = 0
    return (0, 0, self.active_val)
  }
  self.start_val = snap_to_grapheme(text, self.start_val.clamp(min=0, max=n))
  self.end_val = snap_to_grapheme(text, self.end_val.clamp(min=0, max=n))
  if self.start_val > self.end_val {
    let tmp = self.start_val
    self.start_val = self.end_val
    self.end_val = tmp
  }
  let pos = snap_to_grapheme(text, raw_offset)
  match self.active_val {
    Start =>
      if pos < self.end_val {
        self.start_val = pos
      } else if pos > self.end_val {
        let anchor = self.end_val
        self.start_val = anchor
        self.end_val = pos
        self.active_val = End
      } else if self.end_val > 0 {
        self.start_val = prev_grapheme_boundary(text, self.end_val)
      } else {
        self.start_val = 0
        self.end_val = next_grapheme_boundary(text, 0)
      }
    End =>
      if pos > self.start_val {
        self.end_val = pos
      } else if pos < self.start_val {
        let anchor = self.start_val
        self.end_val = anchor
        self.start_val = pos
        self.active_val = Start
      } else if self.start_val < n {
        self.end_val = next_grapheme_boundary(text, self.start_val)
      } else {
        self.end_val = n
        self.start_val = prev_grapheme_boundary(text, n)
      }
  }
  (self.start_val, self.end_val, self.active_val)
}

///|
#derive(Eq, Debug)
pub(all) struct LoupeGeometry {
  x : Double
  y : Double
  width : Double
  height : Double
  sample_x : Double
  sample_y : Double
  flipped_below : Bool
}

///|
/// Compute viewport-clamped magnifying loupe box above `(caret_x, caret_y)`,
/// flipping below the caret if insufficient top margin remains.
pub fn compute_loupe(
  caret_x : Double,
  caret_y : Double,
  viewport_w : Double,
  viewport_h : Double,
  loupe_w~ : Double = 112.0,
  loupe_h~ : Double = 44.0,
  gap~ : Double = 24.0,
  margin~ : Double = 8.0,
) -> LoupeGeometry {
  let vw = viewport_w.max(0.0)
  let vh = viewport_h.max(0.0)
  let lw = loupe_w.max(0.0).min(vw)
  let lh = loupe_h.max(0.0).min(vh)
  let m = margin.max(0.0)
  let max_x = (vw - lw - m).max(m)
  let x = (caret_x - lw / 2.0).clamp(min=m, max=max_x)
  let above_y = caret_y - gap - lh
  let (y, flipped_below) = if above_y >= m {
    (above_y, false)
  } else {
    let max_y = (vh - lh - m).max(m)
    let below_y = (caret_y + gap).clamp(min=m, max=max_y)
    (below_y, true)
  }
  {
    x,
    y,
    width: lw,
    height: lh,
    sample_x: caret_x.clamp(min=0.0, max=vw),
    sample_y: caret_y.clamp(min=0.0, max=vh),
    flipped_below,
  }
}
