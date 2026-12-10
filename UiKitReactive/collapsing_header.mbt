///|
/// Scroll-linked collapsing header (`holt/ui/components`).
/// Height interpolates from `expanded_height` -> `collapsed_height` as
/// `scroll_y` advances over `collapse_range`. Driven by a `@Reactive.Signal[Double]`.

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
pub fn[Msg, R] collapsing_header(
  title : String,
  scroll_y : @Reactive.Signal[Double],
  subtitle~ : String = "",
  expanded_height~ : Double = 96.0,
  collapsed_height~ : Double = 48.0,
  collapse_range~ : Double = 80.0,
  trailing~ : Array[@Ui.ViewNode[Msg, R]] = [],
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "kit-collapsing-header",
) -> @Ui.ViewNode[Msg, R] {
  let pal = resolve_kit_palette(palette)
  let _ = pal
  let title_row = comp_row(
    class="w-full items-center justify-between gap-2 px-3 shrink-0",
    children=[
      comp_text(title, class="text-base font-semibold text-foreground"),
      comp_row(class="items-center gap-1.5 shrink-0", children=trailing),
    ],
  )
  let body : Array[@Ui.ViewNode[Msg, R]] = [title_row]
  if subtitle != "" {
    body.push(
      reactive_show(
        fn() {
          collapsing_header_progress(scroll_y.get(), collapse_range~) < 0.85
        },
        fn() {
          comp_text(
            subtitle,
            class="px-3 text-[12px] text-muted-foreground leading-snug shrink-0",
          )
        },
        key=id + "-sub",
      ),
    )
  }
  body.push(
    comp_dyn_text(
      fn() {
        let h = collapsing_header_height(
          scroll_y.get(),
          expanded_height~,
          collapsed_height~,
          collapse_range~,
        )
        "\{h.round().to_int()} pt · scroll \{scroll_y.get().round().to_int()}"
      },
      class="px-3 pb-2 text-[11px] font-mono text-muted-foreground shrink-0",
    ),
  )
  comp_with_identity(@Ui.ViewBuilder::make("ui:vstack"), id, None, None)
  .prop_str(
    "class", "w-full overflow-hidden border-b border-border bg-elevated justify-end gap-1",
  )
  .dyn_attr("ui_prop:height", fn() {
    collapsing_header_height(
      scroll_y.get(),
      expanded_height~,
      collapsed_height~,
      collapse_range~,
    ).to_string()
  })
  .children(body)
}
