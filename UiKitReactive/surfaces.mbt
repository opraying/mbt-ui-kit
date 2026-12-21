///|
/// Portable layout surfaces, progress indicators, and markdown rendering
/// (`holt/ui/components`) styled via semantic tokens & `DesignSystemSpec`.

///|
pub fn[Msg, R] divider(id~ : String = "") -> @Ui.ViewNode[Msg, R] {
  let tid = if id.is_empty() { None } else { Some(id) }
  @UiKit.separator(
    design=@UiKitSkinCore.default_design(),
    extra_class="shrink-0",
    testid?=tid,
  )
}

///|
/// Progress track colour: the fill tinted ~22% over the surface (the
/// shadcn `primary/20` / M3 tinted-track convention). Using `pal.border`
/// made strong-outline skins (8bit: black / yellow) read as a filled bar.
fn progress_track_tint(fill : UInt32, surface : UInt32) -> UInt32 {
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
fn render_ring_rgba(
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
        if ang <= target_angle {
          buf[off] = fg_r
          buf[off + 1] = fg_g
          buf[off + 2] = fg_b
          buf[off + 3] = b'\xff'
        } else {
          buf[off] = tr_r
          buf[off + 1] = tr_g
          buf[off + 2] = tr_b
          buf[off + 3] = b'\xff'
        }
      }
    }
  }
  Bytes::from_array(buf[:])
}

///|
pub fn[Msg, R] progress_ring(
  value : () -> Double,
  max~ : Double = 100.0,
  size~ : Int32 = 40,
  palette~ : @UiKitSkinCore.SemanticPalette? = None,
  id~ : String = "kit-progress-ring",
) -> @Ui.ViewNode[Msg, R] {
  let pal = resolve_palette(palette)
  reactive_dyn(key="ring-" + id, fn() {
    let denom = if max > 0.0 { max } else { 100.0 }
    let frac = (value() / denom).max(0.0).min(1.0)
    let rgba = render_ring_rgba(
      size,
      frac,
      pal.accent,
      progress_track_tint(pal.accent, pal.surface),
    )
    comp_canvas(size, size, rgba=Some((size, size, rgba)), id~)
  })
}
