///|
/// `Progress` ring variant (`variant="ring"`): a determinate circular
/// indicator rasterised to an RGBA `ui:custom:canvas` so every host draws
/// it identically. Colours come from the active skin palette
/// (`BagCtx::palette`), the fill follows `tone` like the bar indicator,
/// and the track is the fill tinted over the surface.

///|
/// Ring track colour: the fill tinted ~22% over the surface (the shadcn
/// `primary/20` / M3 tinted-track convention; a border-coloured track reads
/// as filled on strong-outline skins).
fn ring_track_tint(fill : UInt32, surface : UInt32) -> UInt32 {
  fn ch(c : UInt32, shift : Int32) -> Int32 {
    ((c >> shift) & 0xFFU).reinterpret_as_int()
  }

  fn mix(shift : Int32) -> UInt32 {
    ((ch(fill, shift) * 22 + ch(surface, shift) * 78 + 50) / 100).reinterpret_as_uint() <<
    shift
  }

  mix(16) | mix(8) | mix(0)
}

///|
/// Ring fill colour for `tone` (`success` / `warning` / `danger`, else
/// the palette accent).
fn ring_fill(pal : @skin.SemanticPalette, tone : String) -> UInt32 {
  match tone {
    "success" => pal.success
    "danger" => pal.danger
    "warning" => 0xF59E0BU
    _ => pal.accent
  }
}

///|
/// Rasterise a `size`×`size` ring filled clockwise from 12 o'clock to
/// `fraction` (0..1).
fn ring_rgba(
  size : Int32,
  fraction : Double,
  fg : UInt32,
  track : UInt32,
) -> Bytes {
  let s = size.max(16)
  let buf = FixedArray::make(s * s * 4, b'\x00')
  let cx = s.to_double() / 2.0
  let cy = s.to_double() / 2.0
  let outer_r = cx - 2.0
  let inner_r = outer_r - (s.to_double() * 0.16).max(3.0)
  let fg_r = ((fg >> 16) & 0xFFU).to_byte()
  let fg_g = ((fg >> 8) & 0xFFU).to_byte()
  let fg_b = (fg & 0xFFU).to_byte()
  let tr_r = ((track >> 16) & 0xFFU).to_byte()
  let tr_g = ((track >> 8) & 0xFFU).to_byte()
  let tr_b = (track & 0xFFU).to_byte()
  let target_angle = fraction.max(0.0).min(1.0) * 2.0 * @math.PI
  for y in 0..<s {
    for x in 0..<s {
      let dx = x.to_double() + 0.5 - cx
      let dy = y.to_double() + 0.5 - cy
      let dist = (dx * dx + dy * dy).sqrt()
      if dist >= inner_r && dist <= outer_r {
        let mut ang = @math.atan2(dy, dx) + @math.PI / 2.0
        if ang < 0.0 {
          ang += 2.0 * @math.PI
        }
        let off = (y * s + x) * 4
        let on = ang <= target_angle
        buf[off] = if on { fg_r } else { tr_r }
        buf[off + 1] = if on { fg_g } else { tr_g }
        buf[off + 2] = if on { fg_b } else { tr_b }
        buf[off + 3] = b'\xff'
      }
    }
  }
  Bytes::from_array(buf[:])
}

///|
/// Render the ring variant: the canvas, plus the label beside it when set.
fn render_progress_ring(c : BagCtx) -> KitNode {
  let size = c.num("size", default=40.0).to_int().max(16)
  let frac = prim_clamp_unit(c.num("value"))
  let pal = c.palette()
  let fg = ring_fill(pal, c.str("tone"))
  let rgba = ring_rgba(size, frac, fg, ring_track_tint(fg, pal.surface))
  let pct = (frac * 100.0).round().to_int()
  let mut ring = @Ui.ViewBuilder::make("ui:custom:canvas")
    .attr("data-slot", "progress-ring")
    .attr("role", "progressbar")
    .attr("aria-valuenow", pct.to_string())
    .prop_num("width", size.to_double())
    .prop_num("height", size.to_double())
    .prop_num("rgba_width", size.to_double())
    .prop_num("rgba_height", size.to_double())
    .prop_bytes("rgba", rgba)
  let label = c.str("label")
  if label.is_empty() {
    match c.testid() {
      Some(t) => ring = ring.attr("data-testid", t)
      None => ()
    }
    return ring.to_node()
  }
  let mut row = prim_styled_el(
    prim_tag_hstack,
    "progress-root",
    @skin.part_class(
      c.design,
      "progress.root",
      extra="flex-row items-center gap-2",
    ),
    role="progressbar",
    testid?=c.testid(),
  )
  if !c.extra_class().is_empty() {
    row = row.prop_str("class", c.extra_class())
  }
  row.children([
    ring.to_node(),
    prim_styled_text(
      "progress-label",
      @skin.part_class(c.design, "progress.label"),
      label,
    ),
  ])
}
