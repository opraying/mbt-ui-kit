///|
/// Production `LazyGrid` component built directly over `opraying/fabric@0.5.3`'s
/// Fenwick-backed `VirtualListState` + `GridGeometry` (shared `y` per row +
/// responsive column count/spacing + viewport-windowed row rendering).

///|
/// Configuration for `LazyGrid` layout geometry and virtualization overscan.
pub(all) struct LazyGridConfig {
  columns : Int32
  min_cell_width : Double
  col_spacing : Double
  row_spacing : Double
  cell_height : Double
  overscan : Double
  padding_start : Double
  padding_end : Double
}

///|
/// Construct a normalized `LazyGridConfig`.
pub fn LazyGridConfig::new(
  columns~ : Int32 = 3,
  min_cell_width~ : Double = 0.0,
  col_spacing~ : Double = 12.0,
  row_spacing~ : Double = 12.0,
  cell_height~ : Double = 96.0,
  overscan~ : Double = 120.0,
  padding_start~ : Double = 0.0,
  padding_end~ : Double = 0.0,
) -> LazyGridConfig {
  {
    columns: if columns < 1 {
      1
    } else {
      columns
    },
    min_cell_width: if min_cell_width > 0.0 {
      min_cell_width
    } else {
      0.0
    },
    col_spacing: if col_spacing > 0.0 {
      col_spacing
    } else {
      0.0
    },
    row_spacing: if row_spacing > 0.0 {
      row_spacing
    } else {
      0.0
    },
    cell_height: if cell_height > 1.0 {
      cell_height
    } else {
      96.0
    },
    overscan: if overscan > 0.0 {
      overscan
    } else {
      0.0
    },
    padding_start: if padding_start > 0.0 {
      padding_start
    } else {
      0.0
    },
    padding_end: if padding_end > 0.0 {
      padding_end
    } else {
      0.0
    },
  }
}

///|
/// Convert a `LazyGridConfig` into a Fabric `GridGeometry` for `container_width`.
pub fn LazyGridConfig::to_grid_geometry(
  self : LazyGridConfig,
  container_width : Double,
) -> @fabric.GridGeometry {
  let base = @fabric.GridGeometry::new(
    columns=self.columns,
    min_cell_width=self.min_cell_width,
    col_spacing=self.col_spacing,
    row_spacing=self.row_spacing,
    cell_height=self.cell_height,
  )
  let cols = base.resolve_columns(container_width)
  @fabric.GridGeometry::new(
    columns=cols,
    min_cell_width=self.min_cell_width,
    col_spacing=self.col_spacing,
    row_spacing=self.row_spacing,
    cell_height=self.cell_height,
  )
}

///|
/// Computed visible window slice for a `LazyGrid` at a given scroll offset.
pub(all) struct LazyGridWindow {
  first : Int32
  last : Int32
  columns : Int32
  cell_width : Double
  content_height : Double
  top_spacer : Double
  bottom_spacer : Double
  row_count : Int32
}

///|
/// Stateful `LazyGrid` controller backed by `@fabric.VirtualListState` + `@fabric.GridGeometry`.
pub struct LazyGridState {
  config : LazyGridConfig
  vlist : @fabric.VirtualListState
  mut container_width : Double
}

///|
/// Create a new `LazyGridState` wrapping a Fabric `VirtualListState` with `GridGeometry`.
pub fn LazyGridState::new(
  list_id~ : Int32 = 1,
  count~ : Int32 = 0,
  config~ : LazyGridConfig = LazyGridConfig::new(),
  container_width~ : Double = 600.0,
) -> LazyGridState {
  let w = if container_width > 0.0 { container_width } else { 0.0 }
  let geom = config.to_grid_geometry(w)
  let vlist = @fabric.VirtualListState::new(
    list_id,
    count=if count > 0 { count } else { 0 },
    estimated_size=config.cell_height,
    gap=config.row_spacing,
    padding_start=config.padding_start,
    padding_end=config.padding_end,
    grid=Some(geom),
  )
  { config, vlist, container_width: w, }
}

///|
/// Update the total item count in the backing `VirtualListState`.
pub fn LazyGridState::set_count(self : LazyGridState, count : Int32) -> Unit {
  self.vlist.set_count(count)
}

///|
/// Update the container width and re-resolve responsive column count via `GridGeometry`.
pub fn LazyGridState::set_container_width(
  self : LazyGridState,
  width : Double,
) -> Int32 {
  let w = if width > 0.0 { width } else { 0.0 }
  self.container_width = w
  let geom = self.config.to_grid_geometry(w)
  self.vlist.set_grid(Some(geom))
  geom.columns
}

///|
/// Return the currently resolved column count (`>= 1`).
pub fn LazyGridState::effective_columns(self : LazyGridState) -> Int32 {
  match self.vlist.grid {
    Some(g) => if g.columns < 1 { 1 } else { g.columns }
    None => 1
  }
}

///|
/// Align item index `i` to the first item in its grid row.
pub fn LazyGridState::grid_row_start(self : LazyGridState, i : Int32) -> Int32 {
  self.vlist.grid_row_start(i)
}

///|
/// Return the scroll-axis `y` offset for `index` (shared across all cells in the same row).
pub fn LazyGridState::item_offset(
  self : LazyGridState,
  index : Int32,
) -> Double {
  self.vlist.item_offset(index)
}

///|
/// Compute the 2D layout `Rect` for item `index` within `container_width`.
pub fn LazyGridState::item_rect(
  self : LazyGridState,
  index : Int32,
) -> @fabric.Rect {
  self.vlist.item_rect(index, self.container_width)
}

///|
/// Return total scrollable content height including row spacing and padding.
pub fn LazyGridState::content_height(self : LazyGridState) -> Double {
  self.vlist.content_len()
}

///|
/// Hit-test the item index at `(main_offset, cross_offset)` within `container_width`.
pub fn LazyGridState::hit_index_at(
  self : LazyGridState,
  main_offset : Double,
  cross_offset : Double,
) -> Int32? {
  self.vlist.hit_index_at(
    main_offset,
    cross_offset~,
    cross_extent=self.container_width,
  )
}

///|
/// Compute the viewport-windowed item range `[first, last]` and spacer heights
/// for `(scroll_offset, viewport_height)`.
pub fn LazyGridState::visible_window(
  self : LazyGridState,
  scroll_offset : Double,
  viewport_height : Double,
) -> LazyGridWindow? {
  if self.vlist.count <= 0 {
    return None
  }
  let vh = if viewport_height > 0.0 { viewport_height } else { 320.0 }
  let start = (scroll_offset - self.config.overscan).max(0.0)
  let end = scroll_offset + vh + self.config.overscan
  match self.vlist.items_in(start, end) {
    None => None
    Some((first, last)) => {
      let cols = self.effective_columns()
      let total_h = self.vlist.content_len()
      let first_y = self.vlist.item_offset(first)
      let last_row_start = self.vlist.grid_row_start(last)
      let last_y = self.vlist.item_offset(last_row_start)
      let last_h = self.config.cell_height
      let top_spacer = (first_y - self.config.padding_start).max(0.0)
      let rendered_bottom = last_y + last_h
      let bottom_spacer = (total_h - self.config.padding_end - rendered_bottom).max(
        0.0,
      )
      let avail = (self.container_width -
      self.config.col_spacing * (cols - 1).to_double()).max(0.0)
      let cell_width = if cols > 0 { avail / cols.to_double() } else { avail }
      let row_count = (last_row_start - first) / cols + 1
      Some({
        first,
        last,
        columns: cols,
        cell_width,
        content_height: total_h,
        top_spacer,
        bottom_spacer,
        row_count,
      })
    }
  }
}

///|
/// Viewport-windowed responsive `LazyGrid` component.
/// Renders only rows intersecting `[scroll_offset - overscan, scroll_offset + viewport_height + overscan]`
/// while preserving exact scrollable height via Fabric `VirtualListState` + `GridGeometry`.
pub fn[T] lazy_grid(
  items : () -> Array[T],
  render~ : (T, Int32) -> @view.ViewNode,
  config~ : LazyGridConfig = LazyGridConfig::new(),
  viewport_width~ : () -> Double = fn() { 600.0 },
  viewport_height~ : () -> Double = fn() { 320.0 },
  scroll_offset~ : @view.Signal[Double]? = None,
  state~ : LazyGridState? = None,
  class~ : String = "",
  id~ : String = "kit-lazy-grid",
) -> @view.ViewNode {
  let build_grid = fn(scroll_sig : @view.Signal[Double]) -> @view.ViewNode {
    let grid_state = match state {
      Some(st) => st
      None => LazyGridState::new(config~, container_width=viewport_width())
    }
    let inner = @view.dyn_view(
      fn() {
        let data = items()
        let vw = viewport_width()
        let vh = viewport_height()
        let sy = scroll_sig.get()
        grid_state.set_count(data.length())
        ignore(grid_state.set_container_width(vw))
        let children : Array[@view.ViewNode] = []
        if config.padding_start > 0.0 {
          children.push(@view.view(class="w-full").h(config.padding_start))
        }
        match grid_state.visible_window(sy, vh) {
          None => ()
          Some(win) => {
            if win.top_spacer > 0.0 {
              children.push(
                @view.view(id=id + "-top-spacer", class="w-full").h(
                  win.top_spacer,
                ),
              )
            }
            let cols = win.columns
            let mut row_start = win.first
            let mut row_idx = 0
            while row_start <= win.last {
              let row_cells : Array[@view.ViewNode] = []
              for c in 0..<cols {
                let idx = row_start + c
                if idx <= win.last && idx < data.length() {
                  row_cells.push(
                    @view.view(
                      id="\{id}-cell-\{idx}",
                      class="flex-1 min-w-0 overflow-hidden",
                      children=[render(data[idx], idx)],
                    ).h(config.cell_height),
                  )
                } else {
                  // Empty trailing slot keeps partial last row aligned with full rows.
                  row_cells.push(
                    @view.view(class="flex-1 min-w-0").h(config.cell_height),
                  )
                }
              }
              let row_node = @view.row(
                  id="\{id}-row-\{row_start}",
                  class="w-full items-stretch",
                  children=row_cells,
                )
                .h(config.cell_height)
                .with_prop(@core.PROP_GAP, config.col_spacing)
              let row_wrapped = if row_idx > 0 && config.row_spacing > 0.0 {
                row_node.with_prop(@core.PROP_MARGIN_T, config.row_spacing)
              } else {
                row_node
              }
              children.push(row_wrapped)
              row_start += cols
              row_idx += 1
            }
            if win.bottom_spacer > 0.0 {
              children.push(
                @view.view(id=id + "-bottom-spacer", class="w-full").h(
                  win.bottom_spacer,
                ),
              )
            }
          }
        }
        if config.padding_end > 0.0 {
          children.push(@view.view(class="w-full").h(config.padding_end))
        }
        @view.column(id=id + "-content", class="w-full", children~)
      },
      tag="lazy-grid",
    )
    let root_cls = if class == "" {
      "w-full rounded-[8] border border-border bg-surface"
    } else {
      "w-full \{class}"
    }
    @view.scroll_view(id~, class=root_cls, children=[inner])
    .h(viewport_height())
    .on_scroll(fn(_x, y) { scroll_sig.set(y) })
  }
  match scroll_offset {
    Some(s) => build_grid(s)
    None =>
      @view.scoped(tag="lazy_grid:" + id, fn() {
        build_grid(@view.create_signal(0.0))
      })
  }
}
