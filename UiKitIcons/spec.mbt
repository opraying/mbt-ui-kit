///|
/// One piece of an icon's outline, in the units of its 24x24 box.
#derive(Eq, Debug)
pub(all) enum PathCmd {
  MoveTo(Double, Double)
  LineTo(Double, Double)
  CubicTo(Double, Double, Double, Double, Double, Double)
  Close
  /// Left, top, width, height and the radius of the corners.
  Rect(Double, Double, Double, Double, Double)
  /// Centre and radius.
  Circle(Double, Double, Double)
}

///|
/// Static icon specification: its outline and an optional SF Symbol.
#derive(Eq, Debug)
pub(all) struct IconSpec {
  id : IconId
  view_box : Double
  cmds : Array[PathCmd]
  sf_symbol : String?
  default_stroke_width : Double
}

///|
/// The outline of an icon.
pub fn lucide_spec(id : IconId) -> IconSpec {
  {
    id,
    view_box: 24.0,
    cmds: icon_cmds(id),
    sf_symbol: id.sf_symbol(),
    default_stroke_width: 2.0,
  }
}

///|
/// The same outline as one path of the canvas, so that a single stroke draws
/// it: round ends, round corners, and no darker spots where lines meet.
fn outline_path(cmds : ArrayView[PathCmd]) -> Array[@UiCanvas.PathVerb] {
  let out : Array[@UiCanvas.PathVerb] = []
  // A quarter of a circle of radius 1 as a cubic.
  let k = 0.5522847498
  for cmd in cmds {
    match cmd {
      MoveTo(x, y) => out.push(MoveTo(x, y))
      LineTo(x, y) => out.push(LineTo(x, y))
      CubicTo(a, b, c, d, x, y) => out.push(CubicTo(a, b, c, d, x, y))
      Close => out.push(Close)
      Circle(x, y, r) => round_box(out, x - r, y - r, 2.0 * r, 2.0 * r, r, k)
      Rect(x, y, w, h, r) =>
        round_box(out, x, y, w, h, r.min(w / 2.0).min(h / 2.0), k)
    }
  }
  out
}

///|
fn round_box(
  out : Array[@UiCanvas.PathVerb],
  x : Double,
  y : Double,
  w : Double,
  h : Double,
  r : Double,
  k : Double,
) -> Unit {
  let (right, bottom, c) = (x + w, y + h, r * (1.0 - k))
  out.push(MoveTo(x + r, y))
  out.push(LineTo(right - r, y))
  if r > 0.0 {
    out.push(CubicTo(right - c, y, right, y + c, right, y + r))
  }
  out.push(LineTo(right, bottom - r))
  if r > 0.0 {
    out.push(CubicTo(right, bottom - c, right - c, bottom, right - r, bottom))
  }
  out.push(LineTo(x + r, bottom))
  if r > 0.0 {
    out.push(CubicTo(x + c, bottom, x, bottom - c, x, bottom - r))
  }
  out.push(LineTo(x, y + r))
  if r > 0.0 {
    out.push(CubicTo(x, y + c, x + c, y, x + r, y))
  }
  out.push(Close)
}
