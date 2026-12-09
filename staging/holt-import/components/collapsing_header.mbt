///|
/// Scroll-linked collapsing header (`holt/components`).
/// Height interpolates from `expanded_height` → `collapsed_height` as
/// `scroll_y` advances over `collapse_range`. Driven by a real scroll
/// offset signal (e.g. `@view.scroll(...).on_scroll`) — not a sticky-only bar.

///|
/// Progress in `[0, 1]` for how far the header has collapsed.
pub fn collapsing_header_progress(
  scroll_y : Double,
  collapse_range~ : Double = 80.0,
) -> Double {
  if collapse_range <= 1.0 {
    if scroll_y <= 0.0 {
      0.0
    } else {
      1.0
    }
  } else {
    (scroll_y / collapse_range).max(0.0).min(1.0)
  }
}

///|
/// Interpolated header height for the given scroll offset.
pub fn collapsing_header_height(
  scroll_y : Double,
  expanded_height~ : Double = 96.0,
  collapsed_height~ : Double = 48.0,
  collapse_range~ : Double = 80.0,
) -> Double {
  let t = collapsing_header_progress(scroll_y, collapse_range~)
  let lo = collapsed_height.min(expanded_height)
  let hi = collapsed_height.max(expanded_height)
  hi + (lo - hi) * t
}

///|
/// Header whose height shrinks as `scroll_y` increases. Pair with a scroll
/// viewport that writes into the same signal via `on_scroll`.
pub fn collapsing_header(
  title : String,
  scroll_y : @view.Signal[Double],
  subtitle~ : String = "",
  expanded_height~ : Double = 96.0,
  collapsed_height~ : Double = 48.0,
  collapse_range~ : Double = 80.0,
  trailing~ : Array[@view.ViewNode] = [],
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-collapsing-header",
) -> @view.ViewNode {
  let pal = resolve_kit_palette(palette)
  let title_row = @view.row(
    class="w-full items-center justify-between gap-2 px-3 shrink-0",
    children=[
      @view.text(title, class="text-base font-semibold text-label"),
      @view.row(class="items-center gap-1.5 shrink-0", children=trailing),
    ],
  )
  let body : Array[@view.ViewNode] = [title_row]
  if subtitle != "" {
    body.push(
      @view.show(
        fn() {
          collapsing_header_progress(scroll_y.get(), collapse_range~) < 0.85
        },
        fn() {
          @view.text(
            subtitle,
            class="px-3 text-[12] text-muted leading-snug shrink-0",
          )
        },
      ).stable_dyn("collapsing-header-sub"),
    )
  }
  body.push(
    @view.text_dyn(
      fn() {
        let h = collapsing_header_height(
          scroll_y.get(),
          expanded_height~,
          collapsed_height~,
          collapse_range~,
        )
        "\{h.round().to_int()} pt · scroll \{scroll_y.get().round().to_int()}"
      },
      class="px-3 pb-2 text-[11] font-mono text-muted shrink-0",
    ),
  )
  @view.column(
    id~,
    class="w-full overflow-hidden border-b border-line bg-elevated justify-end gap-1",
    children=body,
  )
  .dyn_prop(@core.PROP_HEIGHT, fn() {
    collapsing_header_height(
      scroll_y.get(),
      expanded_height~,
      collapsed_height~,
      collapse_range~,
    )
  })
  .dyn_str_prop("motionScrubProgress", fn() {
    collapsing_header_progress(scroll_y.get(), collapse_range~).to_string()
  })
  .bg(pal.raised)
}
