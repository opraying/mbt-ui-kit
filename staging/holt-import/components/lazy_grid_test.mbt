///|
/// Unit tests for `LazyGrid` (`GridGeometry` + `VirtualListState` windowing).

///|
test "LazyGridState: shares row y, resolves responsive columns, and windows large grids" {
  let cfg = @components.LazyGridConfig::new(
    columns=2,
    min_cell_width=140.0,
    col_spacing=10.0,
    row_spacing=12.0,
    cell_height=80.0,
    overscan=80.0,
  )
  // 450px width: floor((450 + 10) / (140 + 10)) = floor(460 / 150) = 3 columns.
  let st = @components.LazyGridState::new(
    count=1000,
    config=cfg,
    container_width=450.0,
  )
  assert_eq(st.effective_columns(), 3)
  // Row 0 items [0, 1, 2] share y=0.0; Row 1 items [3, 4, 5] share y=92.0.
  assert_eq(st.item_offset(0), 0.0)
  assert_eq(st.item_offset(1), 0.0)
  assert_eq(st.item_offset(2), 0.0)
  assert_eq(st.item_offset(3), 92.0)
  assert_eq(st.item_offset(4), 92.0)
  assert_eq(st.item_offset(5), 92.0)

  // Window at scroll=0, viewport=260, overscan=80 -> [0, 340) covers rows 0..3 (12 items out of 1000).
  let win0 = st.visible_window(0.0, 260.0).unwrap()
  assert_eq(win0.first, 0)
  assert_eq(win0.last, 11)
  assert_eq(win0.columns, 3)
  assert_eq(win0.top_spacer, 0.0)
  assert_true(win0.bottom_spacer > 20000.0)
  assert_true(win0.last - win0.first + 1 <= 15)

  // Scroll deep into the 1000-item grid (scroll=9200 -> row 100):
  let win_mid = st.visible_window(9200.0, 260.0).unwrap()
  assert_eq(win_mid.first % 3, 0)
  assert_true(win_mid.first >= 294 && win_mid.first <= 300)
  assert_true(win_mid.last - win_mid.first + 1 <= 21)
  assert_true(win_mid.top_spacer > 8000.0)

  // Resize container to 610px -> floor((610 + 10) / 150) = 4 columns!
  assert_eq(st.set_container_width(610.0), 4)
  assert_eq(st.effective_columns(), 4)
  assert_eq(st.item_offset(3), 0.0)
  assert_eq(st.item_offset(4), 92.0)

  // Hit-testing at row 1, col 1 (x=170, y=100) returns index 5.
  assert_eq(st.hit_index_at(100.0, 170.0), Some(5))
}

///|
test "lazy_grid component mounts only windowed cells for 500 items" {
  let items : Array[Int32] = []
  for i in 0..<500 {
    items.push(i)
  }
  let scroll_sig = @view.create_signal(0.0)
  let cfg = @components.LazyGridConfig::new(
    columns=4,
    col_spacing=8.0,
    row_spacing=8.0,
    cell_height=60.0,
    overscan=60.0,
  )
  let node = @components.lazy_grid(
    fn() { items },
    render=fn(n, _idx) { @view.text("Item \{n}") },
    config=cfg,
    viewport_width=fn() { 440.0 },
    viewport_height=fn() { 200.0 },
    scroll_offset=Some(scroll_sig),
    id="test-lg",
  )
  let trace = KitTraceSink::new()
  let app = @view.mount_view_tree(trace.sink(), fn() { node })
  // Only ~4 rows * 4 cols = 16 cells should be mounted, far fewer than 500!
  let created = trace.next_id - 2
  assert_true(created > 10 && created < 120)
  app.unmount()
}
