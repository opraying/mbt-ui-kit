///|
/// Cached `@core.DrawingStub` renderer for `holt/icons`.
#derive(Eq, Hash, Debug)
pub(all) struct IconCacheKey {
  id : IconId
  size_q : Int32
  rgba : UInt32
  stroke_width_q : Int32
}

///|
/// Cache storing pre-compiled `@core.DrawingStub` icon draw batches.
pub(all) struct IconDrawingCache {
  entries : Map[IconCacheKey, @core.DrawingStub]
}

///|
pub fn IconDrawingCache::new() -> IconDrawingCache {
  { entries: Map([]), }
}

///|
pub fn IconDrawingCache::len(self : IconDrawingCache) -> Int32 {
  self.entries.length()
}

///|
pub fn IconDrawingCache::clear(self : IconDrawingCache) -> Unit {
  self.entries.clear()
}

///|
/// Render `id` to a `@core.DrawingStub`, returning a cached instance when present.
pub fn IconDrawingCache::get_or_render(
  self : IconDrawingCache,
  id : IconId,
  size~ : Double = 24.0,
  color~ : @color.Color = @color.Color::black(),
  stroke_width~ : Double = 2.0,
) -> @core.DrawingStub {
  let key : IconCacheKey = {
    id,
    size_q: (size * 100.0).round().to_int(),
    rgba: color.packed,
    stroke_width_q: (stroke_width * 100.0).round().to_int(),
  }
  match self.entries.get(key) {
    Some(cached) => cached
    None => {
      let drawing = render_icon_drawing(id, size~, color~, stroke_width~)
      self.entries.set(key, drawing)
      drawing
    }
  }
}

///|
/// Unified icon view description pairing vector fallback with optional SF Symbol.
pub(all) struct IconViewSpec {
  id : IconId
  size : Double
  color : @color.Color
  sf_symbol : String?
  prefer_native_symbol : Bool
  drawing : @core.DrawingStub
}

///|
pub fn icon_view_spec(
  id : IconId,
  size~ : Double = 24.0,
  color~ : @color.Color = @color.Color::black(),
  stroke_width~ : Double = 2.0,
  prefer_native_symbol~ : Bool = true,
  cache? : IconDrawingCache,
) -> IconViewSpec {
  let drawing = match cache {
    Some(c) => c.get_or_render(id, size~, color~, stroke_width~)
    None => render_icon_drawing(id, size~, color~, stroke_width~)
  }
  { id, size, color, sf_symbol: id.sf_symbol(), prefer_native_symbol, drawing, }
}

///|
fn flatten_cubic(
  ops : Array[@core.CanvasOpStub],
  sx : Double,
  sy : Double,
  c1x : Double,
  c1y : Double,
  c2x : Double,
  c2y : Double,
  ex : Double,
  ey : Double,
) -> Unit {
  let steps = 10
  let mut i = 1
  while i <= steps {
    let t = i.to_double() / steps.to_double()
    let u = 1.0 - t
    let px = u * u * u * sx +
      3.0 * u * u * t * c1x +
      3.0 * u * t * t * c2x +
      t * t * t * ex
    let py = u * u * u * sy +
      3.0 * u * u * t * c1y +
      3.0 * u * t * t * c2y +
      t * t * t * ey
    ops.push(@core.CanvasOpStub::LineTo(@core.cn(px), @core.cn(py)))
    i = i + 1
  }
}

///|
fn flatten_quad(
  ops : Array[@core.CanvasOpStub],
  sx : Double,
  sy : Double,
  qx : Double,
  qy : Double,
  ex : Double,
  ey : Double,
) -> Unit {
  let steps = 8
  let mut i = 1
  while i <= steps {
    let t = i.to_double() / steps.to_double()
    let u = 1.0 - t
    let px = u * u * sx + 2.0 * u * t * qx + t * t * ex
    let py = u * u * sy + 2.0 * u * t * qy + t * t * ey
    ops.push(@core.CanvasOpStub::LineTo(@core.cn(px), @core.cn(py)))
    i = i + 1
  }
}

///|
fn vector_angle(ux : Double, uy : Double, vx : Double, vy : Double) -> Double {
  let dot = ux * vx + uy * vy
  let len = (ux * ux + uy * uy).sqrt() * (vx * vx + vy * vy).sqrt()
  let ratio = if len == 0.0 { 1.0 } else { dot / len }
  let clamped = if ratio < -1.0 {
    -1.0
  } else if ratio > 1.0 {
    1.0
  } else {
    ratio
  }
  let mut a = @math.acos(clamped)
  if ux * vy - uy * vx < 0.0 {
    a = -a
  }
  a
}

///|
fn flatten_arc(
  ops : Array[@core.CanvasOpStub],
  x1 : Double,
  y1 : Double,
  rx0 : Double,
  ry0 : Double,
  phi_deg : Double,
  large : Bool,
  sweep : Bool,
  x2 : Double,
  y2 : Double,
) -> Unit {
  if rx0 == 0.0 || ry0 == 0.0 {
    ops.push(@core.CanvasOpStub::LineTo(@core.cn(x2), @core.cn(y2)))
    return
  }
  let phi = phi_deg * @math.PI / 180.0
  let cos_p = @math.cos(phi)
  let sin_p = @math.sin(phi)
  let dx = (x1 - x2) / 2.0
  let dy = (y1 - y2) / 2.0
  let x1p = cos_p * dx + sin_p * dy
  let y1p = -sin_p * dx + cos_p * dy
  let mut rx = if rx0 < 0.0 { -rx0 } else { rx0 }
  let mut ry = if ry0 < 0.0 { -ry0 } else { ry0 }
  let lam = x1p * x1p / (rx * rx) + y1p * y1p / (ry * ry)
  if lam > 1.0 {
    let s = lam.sqrt()
    rx = rx * s
    ry = ry * s
  }
  let rx2 = rx * rx
  let ry2 = ry * ry
  let sign = if large == sweep { -1.0 } else { 1.0 }
  let num = (rx2 * ry2 - rx2 * y1p * y1p - ry2 * x1p * x1p).max(0.0)
  let den = rx2 * y1p * y1p + ry2 * x1p * x1p
  let coef = if den == 0.0 { 0.0 } else { sign * (num / den).sqrt() }
  let cxp = coef * (rx * y1p / ry)
  let cyp = coef * (-(ry * x1p) / rx)
  let cx = cos_p * cxp - sin_p * cyp + (x1 + x2) / 2.0
  let cy = sin_p * cxp + cos_p * cyp + (y1 + y2) / 2.0
  let theta1 = vector_angle(1.0, 0.0, (x1p - cxp) / rx, (y1p - cyp) / ry)
  let mut d_theta = vector_angle(
    (x1p - cxp) / rx,
    (y1p - cyp) / ry,
    (-x1p - cxp) / rx,
    (-y1p - cyp) / ry,
  )
  if !sweep && d_theta > 0.0 {
    d_theta = d_theta - @math.PI * 2.0
  }
  if sweep && d_theta < 0.0 {
    d_theta = d_theta + @math.PI * 2.0
  }
  let abs_dt = if d_theta < 0.0 { -d_theta } else { d_theta }
  let steps = (abs_dt / (@math.PI / 12.0)).ceil().to_int().max(4)
  let mut i = 1
  while i < steps {
    let t = theta1 + d_theta * (i.to_double() / steps.to_double())
    let ct = @math.cos(t)
    let st = @math.sin(t)
    let px = cos_p * rx * ct - sin_p * ry * st + cx
    let py = sin_p * rx * ct + cos_p * ry * st + cy
    ops.push(@core.CanvasOpStub::LineTo(@core.cn(px), @core.cn(py)))
    i = i + 1
  }
  ops.push(@core.CanvasOpStub::LineTo(@core.cn(x2), @core.cn(y2)))
}

///|
/// Compile an `IconId` into a target-independent `@core.DrawingStub` without XML parsing.
pub fn render_icon_drawing(
  id : IconId,
  size~ : Double = 24.0,
  color~ : @color.Color = @color.Color::black(),
  stroke_width~ : Double = 2.0,
) -> @core.DrawingStub {
  let spec = lucide_spec(id)
  let scale = if spec.view_box > 0.0 { size / spec.view_box } else { 1.0 }
  let r = color.r().to_double() / 255.0
  let g = color.g().to_double() / 255.0
  let b = color.b().to_double() / 255.0
  let a = color.a().to_double() / 255.0
  let ops : Array[@core.CanvasOpStub] = [
    @core.CanvasOpStub::Save,
    @core.CanvasOpStub::Scale(@core.cn(scale), @core.cn(scale)),
    @core.CanvasOpStub::SetStroke(
      @core.cn(r),
      @core.cn(g),
      @core.cn(b),
      @core.cn(a),
    ),
    @core.CanvasOpStub::SetLineWidth(@core.cn(stroke_width)),
    @core.CanvasOpStub::SetLineCap(@core.CANVAS_LINE_CAP_ROUND),
    @core.CanvasOpStub::SetLineJoin(@core.CANVAS_LINE_JOIN_ROUND),
    @core.CanvasOpStub::BeginPath,
  ]
  let mut cx = 0.0
  let mut cy = 0.0
  let mut sx = 0.0
  let mut sy = 0.0
  for cmd in spec.cmds {
    match cmd {
      MoveTo(x, y) => {
        ops.push(@core.CanvasOpStub::MoveTo(@core.cn(x), @core.cn(y)))
        cx = x
        cy = y
        sx = x
        sy = y
      }
      LineTo(x, y) => {
        ops.push(@core.CanvasOpStub::LineTo(@core.cn(x), @core.cn(y)))
        cx = x
        cy = y
      }
      HLineTo(x) => {
        ops.push(@core.CanvasOpStub::LineTo(@core.cn(x), @core.cn(cy)))
        cx = x
      }
      VLineTo(y) => {
        ops.push(@core.CanvasOpStub::LineTo(@core.cn(cx), @core.cn(y)))
        cy = y
      }
      CubicTo(c1x, c1y, c2x, c2y, ex, ey) => {
        flatten_cubic(ops, cx, cy, c1x, c1y, c2x, c2y, ex, ey)
        cx = ex
        cy = ey
      }
      QuadTo(qx, qy, ex, ey) => {
        flatten_quad(ops, cx, cy, qx, qy, ex, ey)
        cx = ex
        cy = ey
      }
      ArcTo(rx, ry, phi, large, sweep, ex, ey) => {
        flatten_arc(ops, cx, cy, rx, ry, phi, large, sweep, ex, ey)
        cx = ex
        cy = ey
      }
      Close => {
        ops.push(@core.CanvasOpStub::ClosePath)
        cx = sx
        cy = sy
      }
      Rect(x, y, w, h, rx) => {
        let rr = if rx < 0.0 {
          0.0
        } else if rx > w / 2.0 || rx > h / 2.0 {
          (w / 2.0).min(h / 2.0)
        } else {
          rx
        }
        if rr <= 0.0 {
          ops.push(
            @core.CanvasOpStub::Rect(
              @core.cn(x),
              @core.cn(y),
              @core.cn(w),
              @core.cn(h),
            ),
          )
        } else {
          ops.push(@core.CanvasOpStub::MoveTo(@core.cn(x + rr), @core.cn(y)))
          ops.push(
            @core.CanvasOpStub::LineTo(@core.cn(x + w - rr), @core.cn(y)),
          )
          flatten_arc(
            ops,
            x + w - rr,
            y,
            rr,
            rr,
            0.0,
            false,
            true,
            x + w,
            y + rr,
          )
          ops.push(
            @core.CanvasOpStub::LineTo(@core.cn(x + w), @core.cn(y + h - rr)),
          )
          flatten_arc(
            ops,
            x + w,
            y + h - rr,
            rr,
            rr,
            0.0,
            false,
            true,
            x + w - rr,
            y + h,
          )
          ops.push(
            @core.CanvasOpStub::LineTo(@core.cn(x + rr), @core.cn(y + h)),
          )
          flatten_arc(
            ops,
            x + rr,
            y + h,
            rr,
            rr,
            0.0,
            false,
            true,
            x,
            y + h - rr,
          )
          ops.push(@core.CanvasOpStub::LineTo(@core.cn(x), @core.cn(y + rr)))
          flatten_arc(ops, x, y + rr, rr, rr, 0.0, false, true, x + rr, y)
          ops.push(@core.CanvasOpStub::ClosePath)
        }
        cx = x
        cy = y
        sx = x
        sy = y
      }
      Circle(x, y, rad) => {
        let r = if rad < 0.0 { -rad } else { rad }
        if r > 0.0 {
          ops.push(@core.CanvasOpStub::MoveTo(@core.cn(x + r), @core.cn(y)))
          flatten_arc(ops, x + r, y, r, r, 0.0, false, true, x - r, y)
          flatten_arc(ops, x - r, y, r, r, 0.0, false, true, x + r, y)
          ops.push(@core.CanvasOpStub::ClosePath)
        }
        cx = x + r
        cy = y
        sx = x + r
        sy = y
      }
      Line(x1, y1, x2, y2) => {
        ops.push(@core.CanvasOpStub::MoveTo(@core.cn(x1), @core.cn(y1)))
        ops.push(@core.CanvasOpStub::LineTo(@core.cn(x2), @core.cn(y2)))
        cx = x2
        cy = y2
        sx = x1
        sy = y1
      }
    }
  }
  ops.push(@core.CanvasOpStub::Stroke)
  ops.push(@core.CanvasOpStub::Restore)
  { ops, image_uris: [], args: [], prefix_split: 0, }
}
