///|
/// Viewport-windowed responsive `LazyGrid` component backed by
/// `@behaviors.LazyGridState` + `@behaviors.LazyGridConfig`.

///|
pub using @behaviors {
  type LazyGridConfig,
  type LazyGridState,
  type LazyGridWindow,
}

///|
/// Viewport-windowed responsive `LazyGrid` component. `scroll_offset` works both
/// ways: it follows the scroll, and writing it scrolls the grid.
pub fn[T, Msg, R] lazy_grid(
  items : () -> Array[T],
  render~ : (T, Int32) -> @Ui.ViewNode[Msg, R],
  config~ : @behaviors.LazyGridConfig = @behaviors.LazyGridConfig::new(),
  viewport_width~ : () -> Double = fn() { 600.0 },
  viewport_height~ : () -> Double = fn() { 320.0 },
  scroll_offset? : @Ui.Bind[Double],
  initial_scroll_offset~ : Double = 0.0,
  state~ : @behaviors.LazyGridState? = None,
  class~ : String = "",
  testid~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-lazy-grid" } else { testid }
  let grid_state = match state {
    Some(st) => st
    None =>
      @behaviors.LazyGridState::new(config~, container_width=viewport_width())
  }
  // Another geometry is another grid: nothing of the old rows fits.
  let region = "\{id}:\{config.columns}:\{config.cell_height}:\{config.col_spacing}:\{config.row_spacing}"
  let build_grid = fn(
    get_sy : () -> Double,
    set_sy : (Double) -> Unit,
  ) -> @Ui.ViewNode[Msg, R] {
    let inner = @Ui.reactive_dyn(key="lazy-grid-" + region, fn() {
      let data = items()
      let vw = viewport_width()
      let vh = viewport_height()
      let sy = get_sy()
      grid_state.set_count(data.length())
      ignore(grid_state.set_container_width(vw))
      let children : Array[@Ui.ViewNode[Msg, R]] = []
      if config.padding_start > 0.0 {
        children.push(
          @UiKitAuthoring.comp_box(
            class="w-full",
            height=Some(config.padding_start),
          ),
        )
      }
      match grid_state.visible_window(sy, vh) {
        None => ()
        Some(win) => {
          if win.top_spacer > 0.0 {
            children.push(
              @UiKitAuthoring.comp_box(
                id=id + "-top-spacer",
                class="w-full",
                height=Some(win.top_spacer),
              ),
            )
          }
          let cols = win.columns
          let mut row_start = win.first
          let mut row_idx = 0
          while row_start <= win.last {
            let row_cells : Array[@Ui.ViewNode[Msg, R]] = []
            for c in 0..<cols {
              let idx = row_start + c
              if idx <= win.last && idx < data.length() {
                row_cells.push(
                  @UiKitAuthoring.comp_box(
                    id="\{id}-cell-\{idx}",
                    class="flex-1 min-w-0 overflow-hidden",
                    height=Some(config.cell_height),
                    children=[render(data[idx], idx)],
                  ),
                )
              } else {
                row_cells.push(
                  @UiKitAuthoring.comp_box(
                    class="flex-1 min-w-0",
                    height=Some(config.cell_height),
                  ),
                )
              }
            }
            let gap_i = config.col_spacing.round().to_int()
            let mt_i = if row_idx > 0 && config.row_spacing > 0.0 {
              config.row_spacing.round().to_int()
            } else {
              0
            }
            let row_cls = if mt_i > 0 {
              "w-full items-stretch gap-[\{gap_i}px] mt-[\{mt_i}px]"
            } else {
              "w-full items-stretch gap-[\{gap_i}px]"
            }
            children.push(
              @UiKitAuthoring.comp_row(
                id="\{id}-row-\{row_start}",
                class=row_cls,
                height=Some(config.cell_height),
                children=row_cells,
              ),
            )
            row_start += cols
            row_idx += 1
          }
          if win.bottom_spacer > 0.0 {
            children.push(
              @UiKitAuthoring.comp_box(
                id=id + "-bottom-spacer",
                class="w-full",
                height=Some(win.bottom_spacer),
              ),
            )
          }
        }
      }
      if config.padding_end > 0.0 {
        children.push(
          @UiKitAuthoring.comp_box(
            class="w-full",
            height=Some(config.padding_end),
          ),
        )
      }
      @UiKitAuthoring.comp_col(id=id + "-content", class="w-full", children~)
    })
    let root_cls = if class == "" {
      "w-full rounded-[8px] border border-border bg-card"
    } else {
      "w-full \{class}"
    }
    @UiKitAuthoring.comp_scroll(
      id~,
      class=root_cls,
      height=Some(viewport_height()),
      on_scroll=Some(fn(_x, y) { set_sy(y) }),
      offset_y=get_sy,
      children=[inner],
    )
  }
  match scroll_offset {
    Some(b) => build_grid(fn() { b.get() }, fn(y) { b.set(y) })
    None =>
      @Ui.reactive_scoped(key="lazy_grid:" + region, fn() {
        let s = @Ui.owned_signal(initial_scroll_offset)
        build_grid(fn() { s.get() }, fn(y) { ignore(s.set(y)) })
      })
  }
}
