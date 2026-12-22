///|
/// Control glyphs (chevrons, check, cross, plus, minus) rasterised to an
/// anti-aliased RGBA `ui:custom:canvas`. Text characters ("⌄", "✓", "×")
/// sit on the font baseline and change shape with the fallback font, so they
/// never centre inside a control. Kernel packages cannot import
/// `UiKitIcons` (host protocol), hence this small self-contained set.

///|
#derive(Eq, Hash)
pub(all) enum Glyph {
  ChevronDown
  ChevronUp
  ChevronRight
  Check
  Cross
  Plus
  Minus
  Filter
}

///|
/// Stroke segments in the 24x24 Lucide grid.
fn Glyph::segments(self : Glyph) -> Array[(Double, Double, Double, Double)] {
  match self {
    ChevronDown => [(6.0, 9.0, 12.0, 15.0), (12.0, 15.0, 18.0, 9.0)]
    ChevronRight => [(9.0, 6.0, 15.0, 12.0), (15.0, 12.0, 9.0, 18.0)]
    ChevronUp => [(6.0, 15.0, 12.0, 9.0), (12.0, 9.0, 18.0, 15.0)]
    Check => [(4.0, 12.0, 9.0, 17.0), (9.0, 17.0, 20.0, 6.0)]
    Cross => [(6.0, 6.0, 18.0, 18.0), (18.0, 6.0, 6.0, 18.0)]
    Plus => [(5.0, 12.0, 19.0, 12.0), (12.0, 5.0, 12.0, 19.0)]
    Minus => [(5.0, 12.0, 19.0, 12.0)]
    Filter =>
      [(3.0, 6.0, 21.0, 6.0), (7.0, 12.0, 17.0, 12.0), (10.0, 18.0, 14.0, 18.0)]
  }
}

///|
/// Raster pixels per layout point: crisp on 2x and 3x displays.
const GLYPH_SCALE : Int32 = 3

///|
/// The browser canvas takes straight alpha, native hosts premultiplied.
#cfg(target="js")
let glyph_premultiplied : Bool = false

///|
#cfg(not(target="js"))
let glyph_premultiplied : Bool = true

///|
fn segment_distance(
  px : Double,
  py : Double,
  s : (Double, Double, Double, Double),
) -> Double {
  let (x0, y0, x1, y1) = s
  let dx = x1 - x0
  let dy = y1 - y0
  let t = (((px - x0) * dx + (py - y0) * dy) / (dx * dx + dy * dy))
    .max(0.0)
    .min(1.0)
  let ex = px - (x0 + t * dx)
  let ey = py - (y0 + t * dy)
  (ex * ex + ey * ey).sqrt()
}

///|
fn glyph_rgba(
  glyph : Glyph,
  px : Int32,
  color : UInt32,
  stroke : Double,
) -> Bytes {
  let segs = glyph.segments()
  let unit = 24.0 / px.to_double()
  let buf = FixedArray::make(px * px * 4, b'\x00')
  let ch = fn(shift : Int32) { ((color >> shift) & 0xFFU).to_double() }
  let (r, g, b) = (ch(16), ch(8), ch(0))
  for y in 0..<px {
    for x in 0..<px {
      let cx = (x.to_double() + 0.5) * unit
      let cy = (y.to_double() + 0.5) * unit
      let mut d = 1.0e9
      for s in segs {
        d = d.min(segment_distance(cx, cy, s))
      }
      // One raster pixel of coverage falloff around the stroke edge.
      let a = ((stroke / 2.0 - d) / unit + 0.5).max(0.0).min(1.0)
      if a > 0.0 {
        let k = if glyph_premultiplied { a } else { 1.0 }
        let off = (y * px + x) * 4
        buf[off] = (r * k).round().to_int().to_byte()
        buf[off + 1] = (g * k).round().to_int().to_byte()
        buf[off + 2] = (b * k).round().to_int().to_byte()
        buf[off + 3] = (a * 255.0).round().to_int().to_byte()
      }
    }
  }
  Bytes::from_array(buf[:])
}

///|
let glyph_cache : Map[(Glyph, Int32, UInt32, Double), Bytes] = Map([])

///|
/// A `size`x`size` glyph in `color` (RGB24, take it from the env palette).
pub fn[Msg, R] glyph_view(
  glyph : Glyph,
  color~ : UInt32,
  size~ : Int32 = 14,
  stroke~ : Double = 2.0,
) -> @Ui.ViewNode[Msg, R] {
  let px = size.max(1) * GLYPH_SCALE
  let key = (glyph, px, color, stroke)
  let bytes = match glyph_cache.get(key) {
    Some(b) => b
    None => {
      let b = glyph_rgba(glyph, px, color, stroke)
      glyph_cache[key] = b
      b
    }
  }
  comp_canvas(
    size,
    size,
    class="shrink-0 pointer-events-none",
    rgba=Some((px, px, bytes)),
  )
}
