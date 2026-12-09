///|
/// The rules of a number taken in a range with a step, shared by the
/// controls that take one: where a value snaps to, how far a key moves
/// it, where it sits along a control (on a linear or a logarithmic scale)
/// how it reads as text; and the rules of a number typed as text
/// (`NumberInput`): which text is a number or on the way to one, what
/// other keyboards' digits and signs read as, and how a step moves the
/// text. Values are `Double`, JS's numbers.

///|
/// The fraction of a range a page key moves a value by (WAI-ARIA's slider
/// pattern: "a larger amount than the step").
const NUMERIC_PAGE : Double = 0.1

///|
/// The fraction of a range one key moves a value by when it has no step.
const NUMERIC_FREE_STEP : Double = 0.01

///|
/// How values spread along a control.
#derive(Eq, Debug)
pub(all) enum NumericScale {
  /// Evenly: halfway along is halfway from `min` to `max`.
  Linear
  /// By orders of magnitude: each tenth of the way multiplies the value by
  /// the same factor (a volume, a frequency, a zoom). It needs `min` above
  /// 0; with a lower `min` the scale is linear.
  Logarithmic
}

///|
/// `"logarithmic"` is `Logarithmic`, anything else `Linear`.
pub fn NumericScale::of_text(text : String) -> NumericScale {
  if text == "logarithmic" {
    Logarithmic
  } else {
    Linear
  }
}

///|
/// A range of numbers with a step and a scale, made valid whatever it was
/// given: a non-finite `min` is 0, a `max` below `min` is `min`, a step
/// that is not positive (or not finite) is none (any value), and a
/// logarithmic scale needs `min > 0`, else it is linear.
#derive(Eq, Debug)
pub struct NumericRange {
  min : Double
  max : Double
  step : Double
  scale : NumericScale
}

///|
pub fn NumericRange::new(
  min : Double,
  max : Double,
  step : Double,
  scale : NumericScale,
) -> NumericRange {
  let min = if numeric_finite(min) { min } else { 0.0 }
  let max = if numeric_finite(max) && max >= min { max } else { min }
  let step = if numeric_finite(step) && step > 0.0 { step } else { 0.0 }
  let scale = match scale {
    Logarithmic if min > 0.0 && max > min => Logarithmic
    _ => Linear
  }
  { min, max, step, scale, }
}

///|
pub fn NumericRange::min(self : NumericRange) -> Double {
  self.min
}

///|
pub fn NumericRange::max(self : NumericRange) -> Double {
  self.max
}

///|
/// The step (0: any value).
pub fn NumericRange::step(self : NumericRange) -> Double {
  self.step
}

///|
/// `v` held to the range; `NaN` is `min`.
pub fn NumericRange::clamp(self : NumericRange, v : Double) -> Double {
  if v.is_nan() || v < self.min {
    self.min
  } else if v > self.max {
    self.max
  } else {
    v
  }
}

///|
/// The value nearest `v` that the range takes: `min`, `min` plus a whole
/// number of steps, or `max` (so the last step may be shorter, and `max`
/// is always reachable). Steps count from `min`, not from 0. Equidistant
/// values take the higher. The result carries no more decimals than the
/// step and `min` (`0.1 + 0.2` snaps to `0.3`).
pub fn NumericRange::snap(self : NumericRange, v : Double) -> Double {
  let v = self.clamp(v)
  if self.step == 0.0 {
    return v
  }
  let k = ((v - self.min) / self.step).floor()
  let lo = self.min + k * self.step
  let hi = if lo + self.step < self.max { lo + self.step } else { self.max }
  let nearest = if v - lo < hi - v { lo } else { hi }
  self.clamp(self.round(nearest))
}

///|
/// The decimals of the step and `min`.
fn NumericRange::decimals(self : NumericRange) -> Int32 {
  let ds = numeric_decimals(self.step)
  let dm = numeric_decimals(self.min)
  if ds > dm {
    ds
  } else {
    dm
  }
}

///|
/// `v` rounded to the decimals of the step and `min`.
fn NumericRange::round(self : NumericRange, v : Double) -> Double {
  let scale = numeric_pow10(self.decimals())
  (v * scale).round() / scale
}

///|
/// Where `v` sits along the range, from 0 at `min` to 1 at `max`.
pub fn NumericRange::fraction(self : NumericRange, v : Double) -> Double {
  let v = self.clamp(v)
  if self.max <= self.min {
    return 0.0
  }
  let f = match self.scale {
    Linear => (v - self.min) / (self.max - self.min)
    Logarithmic => numeric_ln(v / self.min) / numeric_ln(self.max / self.min)
  }
  numeric_unit(f)
}

///|
/// The value at `fraction` of the way from `min` to `max` (not snapped).
pub fn NumericRange::value_at(self : NumericRange, fraction : Double) -> Double {
  let f = if fraction.is_nan() { 0.0 } else { numeric_unit(fraction) }
  let v = match self.scale {
    Linear => self.min + (self.max - self.min) * f
    Logarithmic => self.min * @math.pow(self.max / self.min, f)
  }
  self.clamp(v)
}

///|
/// `v` moved by `steps` steps (negative: down) and snapped: what an arrow
/// key and a screen reader's increment do. Without a step, a hundredth of
/// the range is one. From a value off the grid (the app's), the first step
/// lands on the grid in its direction rather than one step away.
pub fn NumericRange::step_by(
  self : NumericRange,
  v : Double,
  steps : Double,
) -> Double {
  let step = if self.step > 0.0 {
    self.step
  } else {
    (self.max - self.min) * NUMERIC_FREE_STEP
  }
  let from = self.clamp(v)
  let next = from + steps * step
  if self.step > 0.0 {
    let grid = self.snap(from)
    if (grid - from).abs() > step * 1.0e-9 &&
      ((steps > 0.0 && grid > from) || (steps < 0.0 && grid < from)) {
      return grid
    }
    self.snap(next)
  } else {
    self.clamp(next)
  }
}

///|
/// `v` moved a tenth of the way along the range (`direction` 1 up, -1
/// down), on its scale, and snapped, by at least one step: what Page Up
/// and Page Down do.
pub fn NumericRange::page(
  self : NumericRange,
  v : Double,
  direction : Double,
) -> Double {
  let from = self.clamp(v)
  let next = self.snap(
    self.value_at(self.fraction(from) + direction * NUMERIC_PAGE),
  )
  if next == self.snap(from) {
    self.step_by(from, direction)
  } else {
    next
  }
}

///|
/// `v` as text, with the decimals of the step and `min` and no trailing
/// zeros (`2.5`, `3`, never `-0`): what screen readers say.
pub fn NumericRange::format(self : NumericRange, v : Double) -> String {
  let text = numeric_fixed(v, self.decimals())
  if !text.contains(".") {
    return text
  }
  // Trailing zeros, then a bare point.
  let chars = text.to_array()
  let mut end = chars.length()
  while end > 0 && chars[end - 1] == '0' {
    end = end - 1
  }
  if end > 0 && chars[end - 1] == '.' {
    end = end - 1
  }
  let out = String::from_array(chars[:end])
  if out == "-0" {
    "0"
  } else {
    out
  }
}

///|
/// A number's text with its other spellings made ASCII: full-width digits,
/// signs and dot, the minus sign (U+2212) and the ideographic full stop;
/// and a decimal comma (a full-width one too), which the decimal key of
/// many languages' keyboards types, read as the decimal point while the
/// text has no point of its own.
pub fn normalize_number_text(text : String) -> String {
  let sb = StringBuilder()
  let mut points = 0
  let mut commas = 0
  for c in text {
    let code = c.to_int()
    let d = if code >= 0xFF10 && code <= 0xFF19 {
      (code - 0xFF10 + '0'.to_int()).to_char().unwrap_or(c)
    } else if code == 0xFF0B {
      '+'
    } else if code == 0xFF0D || code == 0x2212 {
      '-'
    } else if code == 0xFF0E || code == 0x3002 {
      '.'
    } else if code == 0xFF0C {
      ','
    } else {
      c
    }
    if d == '.' {
      points = points + 1
    } else if d == ',' {
      commas = commas + 1
    }
    sb.write_char(d)
  }
  let ascii = sb.to_string()
  if points == 0 && commas == 1 {
    ascii.replace(old=",", new=".")
  } else {
    ascii
  }
}

///|
/// Whether `text` is a number or on the way to one, as the user types it:
/// digits with at most one decimal point and one sign, the sign first. The
/// empty text, `-`, `+`, `.`, `-.` and `1.` are on the way.
pub fn is_number_text(text : String) -> Bool {
  let mut first = true
  let mut point = false
  for c in text {
    if c == '+' || c == '-' {
      if !first {
        return false
      }
    } else if c == '.' {
      if point {
        return false
      }
      point = true
    } else if c < '0' || c > '9' {
      return false
    }
    first = false
  }
  true
}

///|
/// The number `text` reads as (surrounding white space aside): none for
/// the empty text and the ones on the way to a number (`-`, `.`), `1` for
/// `1.`, `0.5` for `.5`.
pub fn parse_number(text : String) -> Double? {
  let text = numeric_trim(text)
  if !is_number_text(text) {
    return None
  }
  let mut negative = false
  let mut mantissa = 0.0
  let mut fraction_digits = 0
  let mut digits = 0
  let mut point = false
  for c in text {
    if c == '-' {
      negative = true
    } else if c == '.' {
      point = true
    } else if c >= '0' && c <= '9' {
      digits = digits + 1
      mantissa = mantissa * 10.0 + (c.to_int() - '0'.to_int()).to_double()
      if point {
        fraction_digits = fraction_digits + 1
      }
    }
  }
  if digits == 0 {
    return None
  }
  // One division by a power of ten rounds once: `0.3`, not
  // `0.30000000000000004`.
  let v = mantissa / numeric_pow10(fraction_digits)
  if !numeric_finite(v) {
    None
  } else if negative {
    Some(-v)
  } else {
    Some(v)
  }
}

///|
/// `step` times `n`, with the step's decimals and no float noise (`0.3`
/// times 10 is `3`, not `3.0000000000000004`): a page of steps.
pub fn numeric_steps(step : Double, n : Double) -> Double {
  let scale = numeric_pow10(numeric_decimals(step))
  (step * scale * n).round() / scale
}

///|
/// `v` plus `delta`, with the decimals of both and no float noise (`0.1`
/// plus `0.2` is `0.3`): a step from a value that may be off any grid.
pub fn numeric_offset(v : Double, delta : Double) -> Double {
  let dv = numeric_decimals(v)
  let dd = numeric_decimals(delta)
  let scale = numeric_pow10(if dv > dd { dv } else { dd })
  let r = ((v + delta) * scale).round() / scale
  if numeric_finite(r) {
    r
  } else {
    v + delta
  }
}

///|
/// `v` held to `min` and `max`, either of which may be absent.
pub fn numeric_clamp_to(v : Double, min : Double?, max : Double?) -> Double {
  let v = match min {
    Some(lo) if v < lo || v.is_nan() => lo
    _ => v
  }
  match max {
    Some(hi) if v > hi => hi
    _ => v
  }
}

///|
/// The digits after the point of a number's text.
fn numeric_text_fraction_digits(text : String) -> Int32 {
  let mut seen = false
  let mut n = 0
  for c in text {
    if seen {
      n = n + 1
    } else if c == '.' {
      seen = true
    }
  }
  n
}

///|
/// The text a step up (`up`) or down by `step` makes of `text`, held to
/// `min` and `max`: an empty text, or one on the way to a number, counts as
/// 0; the result keeps the decimals of the text, of the step and of a bound
/// it was held to (`0.1` up by `0.2` is `0.3`, `99.5` up by 1 to at most
/// 100 is `100.0`). `None` when the step would not move the value the way
/// it goes (at a bound, or outside the range on the other side).
pub fn numeric_step_text(
  text : String,
  up : Bool,
  step : Double,
  min : Double?,
  max : Double?,
) -> String? {
  let current = parse_number(text)
  let from = current.unwrap_or(0.0)
  let mut next = if up { from + step } else { from - step }
  let td = numeric_text_fraction_digits(numeric_trim(text))
  let sd = numeric_decimals(step)
  let mut digits = if td > sd { td } else { sd }
  match min {
    Some(lo) if next < lo => {
      next = lo
      let d = numeric_decimals(lo)
      if d > digits {
        digits = d
      }
    }
    _ => ()
  }
  match max {
    Some(hi) if next > hi => {
      next = hi
      let d = numeric_decimals(hi)
      if d > digits {
        digits = d
      }
    }
    _ => ()
  }
  match current {
    Some(c) => {
      let moved = if up { next > c } else { next < c }
      if !moved {
        return None
      }
    }
    None => ()
  }
  Some(numeric_fixed(next, digits))
}

///|
/// Whether `numeric_step_text` of the same arguments moves the value (is
/// `Some`), from the numbers alone: no text is made.
pub fn numeric_can_step_text(
  text : String,
  up : Bool,
  step : Double,
  min : Double?,
  max : Double?,
) -> Bool {
  match parse_number(text) {
    None => true
    Some(current) => {
      let next = numeric_clamp_to(
        if up {
          current + step
        } else {
          current - step
        },
        min,
        max,
      )
      if up {
        next > current
      } else {
        next < current
      }
    }
  }
}

///|
/// How many decimals `x` has (at most 10): 0 for `5`, 1 for `0.5`, 2 for
/// `0.25`.
pub fn numeric_decimals(x : Double) -> Int32 {
  if !numeric_finite(x) {
    return 0
  }
  let mut v = x.abs()
  let mut d = 0
  while d < 10 &&
        (v - v.round()).abs() > 1.0e-9 * (if v > 1.0 { v } else { 1.0 }) {
    v = v * 10.0
    d = d + 1
  }
  d
}

///|
/// `v` with exactly `digits` decimals (`numeric_fixed(2.5, 2)` is `2.50`),
/// never a sign on zero; beyond 15 significant digits, its shortest text.
fn numeric_fixed(v : Double, digits : Int32) -> String {
  if !numeric_finite(v) {
    return v.to_string()
  }
  let n = (v * numeric_pow10(digits)).round()
  if !(n.abs() < 9.0e15) {
    return number_text(v)
  }
  let negative = n < 0.0
  let mut body = n.abs().to_int64().to_string()
  if digits > 0 {
    while body.length() <= digits {
      body = "0" + body
    }
    let chars = body.to_array()
    let cut = chars.length() - digits
    let sb = StringBuilder()
    for i, c in chars {
      if i == cut {
        sb.write_char('.')
      }
      sb.write_char(c)
    }
    body = sb.to_string()
  }
  if negative {
    "-" + body
  } else {
    body
  }
}

///|
/// `text` without white space at either end.
fn numeric_trim(text : String) -> String {
  let chars = text.to_array()
  let mut start = 0
  let mut end = chars.length()
  let space = (c : Char) => {
    c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\u{3000}'
  }
  while start < end && space(chars[start]) {
    start = start + 1
  }
  while end > start && space(chars[end - 1]) {
    end = end - 1
  }
  if start == 0 && end == chars.length() {
    text
  } else {
    String::from_array(chars[start:end])
  }
}

///|
fn numeric_finite(x : Double) -> Bool {
  !x.is_nan() && !x.is_inf()
}

///|
fn numeric_unit(f : Double) -> Double {
  if f < 0.0 {
    0.0
  } else if f > 1.0 {
    1.0
  } else {
    f
  }
}

///|
fn numeric_pow10(d : Int32) -> Double {
  let mut scale = 1.0
  for _ in 0..<d {
    scale = scale * 10.0
  }
  scale
}

///|
/// Natural logarithm of `x > 0` (the core `math` package is not imported
/// here): `x = m·2^k` with `m` in `[1, 2)`, `ln m = 2·atanh((m-1)/(m+1))`.
fn numeric_ln(x : Double) -> Double {
  if !(x > 0.0) || x.is_inf() {
    return 0.0
  }
  let mut m = x
  let mut k = 0.0
  while m >= 2.0 {
    m = m / 2.0
    k = k + 1.0
  }
  while m < 1.0 {
    m = m * 2.0
    k = k - 1.0
  }
  let z = (m - 1.0) / (m + 1.0)
  let z2 = z * z
  let mut term = z
  let mut sum = 0.0
  for i = 0; i < 40; i = i + 1 {
    sum = sum + term / (2 * i + 1).to_double()
    term = term * z2
  }
  2.0 * sum + k * 0.6931471805599453
}
