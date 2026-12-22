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
  ChevronLeft
  Check
  Cross
  Plus
  Minus
  Filter
  Search
  Calendar
}

///|
/// Stroke segments in the 24x24 Lucide grid.
fn Glyph::segments(self : Glyph) -> Array[(Double, Double, Double, Double)] {
  match self {
    ChevronDown => [(6.0, 9.0, 12.0, 15.0), (12.0, 15.0, 18.0, 9.0)]
    ChevronRight => [(9.0, 6.0, 15.0, 12.0), (15.0, 12.0, 9.0, 18.0)]
    ChevronLeft => [(15.0, 6.0, 9.0, 12.0), (9.0, 12.0, 15.0, 18.0)]
    Calendar =>
      [
        (4.0, 5.0, 20.0, 5.0),
        (20.0, 5.0, 20.0, 20.0),
        (20.0, 20.0, 4.0, 20.0),
        (4.0, 20.0, 4.0, 5.0),
        (4.0, 10.0, 20.0, 10.0),
        (8.0, 3.0, 8.0, 7.0),
        (16.0, 3.0, 16.0, 7.0),
      ]
    ChevronUp => [(6.0, 15.0, 12.0, 9.0), (12.0, 9.0, 18.0, 15.0)]
    Check => [(4.0, 12.0, 9.0, 17.0), (9.0, 17.0, 20.0, 6.0)]
    Cross => [(6.0, 6.0, 18.0, 18.0), (18.0, 6.0, 6.0, 18.0)]
    Plus => [(5.0, 12.0, 19.0, 12.0), (12.0, 5.0, 12.0, 19.0)]
    Minus => [(5.0, 12.0, 19.0, 12.0)]
    Filter =>
      [(3.0, 6.0, 21.0, 6.0), (7.0, 12.0, 17.0, 12.0), (10.0, 18.0, 14.0, 18.0)]
    Search => {
      // The lens as a polygon: finer than a raster pixel at any control size.
      let corner = fn(i : Int32) {
        let a = i.to_double() * @math.PI / 16.0
        (11.0 + 8.0 * @math.cos(a), 11.0 + 8.0 * @math.sin(a))
      }
      let lens = Array::makei(32, fn(i) {
        let (x0, y0) = corner(i)
        let (x1, y1) = corner(i + 1)
        (x0, y0, x1, y1)
      })
      lens.push((16.65, 16.65, 21.0, 21.0))
      lens
    }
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

///|
/// The outline of an icon by its name, as a draw batch for a canvas of the
/// given size. `UiKitIcons` puts its set here when it is linked in; this
/// package cannot name it, and draws no icons without it.
pub let item_icons : Ref[(String, Double) -> Bytes?] = Ref(fn(_, _) { None })

///|
/// The icon of an `Item`, in the colour of the text beside it. `None` for an
/// empty or an unknown name.
pub fn[Msg, R] item_icon(
  name : String,
  size~ : Int32 = 14,
) -> @Ui.ViewNode[Msg, R]? {
  guard !name.is_empty() else { return None }
  guard (item_icons.val)(name, size.to_double()) is Some(batch) else {
    return None
  }
  Some(
    comp_canvas(
      size,
      size,
      class="shrink-0 pointer-events-none",
      draw_batch=Some(batch),
      current_color=true,
    ),
  )
}

///|
/// The name of a few rows of an open list.
pub fn[Msg, R] list_heading(
  label : String,
  design? : @tw.DesignSystemSpec,
) -> @Ui.ViewNode[Msg, R] {
  slot_el("ui:label", "menu-heading", part_class("command.heading", design~))
  .prop_str("text", label)
  .text_child(label)
}

///|
/// What a button of a group shows: the icon and the label of its item, or the
/// icon alone. The label then is what is read aloud (see `with_item_name`).
fn[Msg, R] item_face(
  icon : String,
  label : @Ui.ViewNode[Msg, R],
  ink~ : String,
  icons_only~ : Bool,
) -> Array[@Ui.ViewNode[Msg, R]] {
  match item_icon(icon) {
    Some(node) => {
      // The classes of the label, for the colour they give.
      let node = comp_row(class=ink, children=[node])
      if icons_only {
        [node]
      } else {
        [comp_row(class="items-center gap-1.5", children=[node, label])]
      }
    }
    None => [label]
  }
}

///|
fn[Msg, R] with_item_name(
  b : @Ui.ViewBuilder[Msg, R],
  label : String,
  icons_only~ : Bool,
) -> @Ui.ViewBuilder[Msg, R] {
  if icons_only {
    b.attr("aria-label", label)
  } else {
    b
  }
}

///|
/// An arc of `fraction` of a circle, clockwise from the top, with round ends;
/// `track` is the colour of the rest (RGB24, `None`: empty). `stroke` is the
/// width of the line in the 24 grid of the glyphs.
fn ring_rgba(
  px : Int32,
  fraction : Double,
  color : UInt32,
  track : UInt32?,
  stroke : Double,
) -> Bytes {
  let unit = 24.0 / px.to_double()
  let radius = 12.0 - stroke / 2.0 - 0.25
  let sweep = fraction.max(0.0).min(1.0) * 2.0 * @math.PI
  // The round end reaches back over the start when the circle is almost full.
  let end_x = 12.0 + radius * @math.sin(sweep)
  let end_y = 12.0 - radius * @math.cos(sweep)
  let ch = fn(c : UInt32, shift : Int32) { ((c >> shift) & 0xFFU).to_double() }
  let cover = fn(d : Double) {
    ((stroke / 2.0 - d) / unit + 0.5).max(0.0).min(1.0)
  }
  let buf = FixedArray::make(px * px * 4, b'\x00')
  for y in 0..<px {
    for x in 0..<px {
      let dx = (x.to_double() + 0.5) * unit - 12.0
      let dy = (y.to_double() + 0.5) * unit - 12.0
      let line = ((dx * dx + dy * dy).sqrt() - radius).abs()
      let mut around = @math.atan2(dx, -dy)
      if around < 0.0 {
        around += 2.0 * @math.PI
      }
      let near = fn(cx : Double, cy : Double) {
        let ex = dx + 12.0 - cx
        let ey = dy + 12.0 - cy
        (ex * ex + ey * ey).sqrt()
      }
      let on = if fraction <= 0.0 {
        0.0
      } else if around <= sweep {
        cover(line)
      } else {
        cover(near(12.0, 12.0 - radius).min(near(end_x, end_y)))
      }
      let (under, base) = match track {
        Some(t) => (cover(line) * (1.0 - on), t)
        None => (0.0, 0U)
      }
      let a = on + under
      if a > 0.0 {
        let k = if glyph_premultiplied { 1.0 } else { 1.0 / a }
        let off = (y * px + x) * 4
        let mix = fn(shift : Int32) {
          ((ch(color, shift) * on + ch(base, shift) * under) * k)
          .round()
          .to_int()
          .to_byte()
        }
        buf[off] = mix(16)
        buf[off + 1] = mix(8)
        buf[off + 2] = mix(0)
        buf[off + 3] = (a * 255.0).round().to_int().to_byte()
      }
    }
  }
  Bytes::from_array(buf[:])
}

///|
let ring_cache : Map[(Int32, Int32, UInt32, UInt32?, Double), Bytes] = Map([])

///|
/// A `size`x`size` ring filled to `fraction` (0..1), sharp on every display.
/// See `ring_rgba` for `track` and `stroke`; colours are RGB24.
pub fn[Msg, R] ring_view(
  size : Int32,
  fraction : Double,
  color~ : UInt32,
  track? : UInt32,
  stroke~ : Double = 2.5,
) -> @Ui.ViewNode[Msg, R] {
  let px = size.max(1) * (if size > 64 { 2 } else { GLYPH_SCALE })
  // No display shows steps finer than this.
  let steps = (fraction.max(0.0).min(1.0) * 400.0).round()
  let key = (px, steps.to_int(), color, track, stroke)
  let bytes = match ring_cache.get(key) {
    Some(b) => b
    None => {
      if ring_cache.length() >= 128 {
        ring_cache.clear()
      }
      let b = ring_rgba(px, steps / 400.0, color, track, stroke)
      ring_cache[key] = b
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

///|
/// A turning ring for work of unknown length.
pub fn[Msg, R] spinner_view(
  color~ : UInt32,
  size~ : Int32 = 16,
) -> @Ui.ViewNode[Msg, R] {
  comp_col(class="shrink-0 animate-spin", children=[
    ring_view(size, 0.75, color~),
  ])
}

///|
/// The mark of something that folds: points at the title, and turns down when
/// what belongs to it shows.
pub fn[Msg, R] fold_mark(
  open : Bool,
  color~ : UInt32,
  size~ : Int32 = 12,
) -> @Ui.ViewNode[Msg, R] {
  @Ui.ViewBuilder::make("ui:vstack")
  .prop_str(
    "class",
    "shrink-0 transition-transform duration-200 ease-out " +
    (if open { "rotate-90" } else { "rotate-0" }),
  )
  .children([glyph_view(ChevronRight, color~, size~, stroke=2.5)])
}
