///|
/// `Progress` ring variant (`variant="ring"`): a determinate circular
/// indicator drawn by `@UiKitAuthoring.ring_view`, the same on every host. Colours come from the active skin palette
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
/// Render the ring variant: the canvas, plus the label beside it when set.
fn render_progress_ring(c : BagCtx) -> KitNode {
  let size = c.num("size", default=40.0).to_int().max(16)
  let frac = prim_clamp_unit(c.num("value"))
  let pal = c.palette()
  let fg = ring_fill(pal, c.str("tone"))
  let pct = (frac * 100.0).round().to_int()
  // A thin line on a large ring, never under 2.5 points on a small one.
  let mut ring = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "progress-ring")
    .attr("role", "progressbar")
    .attr("aria-valuenow", pct.to_string())
    .prop_str("class", "shrink-0")
  let drawn : KitNode = @UiKitAuthoring.ring_view(
    size,
    frac,
    color=fg,
    track=ring_track_tint(fg, pal.surface),
    stroke=(2.5 * 24.0 / size.to_double()).max(2.4),
  )
  let label = c.str("label")
  if label.is_empty() {
    match c.testid() {
      Some(t) => ring = ring.attr("data-testid", t)
      None => ()
    }
    return ring.children([drawn])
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
    ring.children([drawn]),
    prim_styled_text(
      "progress-label",
      @skin.part_class(c.design, "progress.label"),
      label,
    ),
  ])
}
