///|
/// Virtualized rows: the row window, the offsets math, a scroll part building only the rows near its
/// viewport, and the shared listbox paging and revealing through it.

///|
test "a window stays while it covers the rows in view" {
  let w = @element.RowWindow::new()
  // Scrolling down: a viewport and a half ahead, half behind.
  assert_eq(w.rows(100, 140, 1000), (80, 200))
  assert_eq(w.rows(110, 150, 1000), (80, 200))
  assert_eq(w.rows(100, 140, 1000), (80, 200))
  // Within half a viewport of its end it moves on.
  assert_eq(w.rows(141, 181, 1000), (121, 241))
  // Scrolling up: the reach goes up.
  assert_eq(w.rows(100, 140, 1000), (40, 160))
  assert_eq(w.rows(0, 40, 1000), (0, 60))
}

///|
test "a following window moves with each row" {
  let w = @element.RowWindow::following(4)
  assert_eq(w.rows(100, 140, 1000), (96, 144))
  assert_eq(w.rows(101, 141, 1000), (97, 145))
  assert_eq(w.rows(0, 40, 1000), (0, 44))
  assert_eq(w.rows(980, 1000, 1000), (976, 1000))
}

///|
test "a window follows the rows there are" {
  let w = @element.RowWindow::new()
  assert_eq(w.rows(980, 1000, 1000), (970, 1000))
  assert_eq(w.rows(980, 990, 990), (972, 990))
  assert_eq(w.rows(0, 0, 0), (0, 0))
  // A smaller viewport makes a smaller window.
  let w = @element.RowWindow::new()
  assert_eq(w.rows(0, 200, 1000), (0, 500))
  assert_eq(w.rows(0, 10, 1000), (0, 26))
}

///|
test "row offsets: rows in view, rows wholly in view, the offset revealing a row" {
  let offs = @element.row_offsets([10.0, 20.0, 30.0, 40.0])
  assert_eq(offs, [0.0, 10.0, 30.0, 60.0, 100.0])
  assert_eq(@element.rows_overlapping(offs, 0.0, 10.0), (0, 1))
  assert_eq(@element.rows_overlapping(offs, 15.0, 61.0), (1, 4))
  assert_eq(@element.rows_overlapping(offs, 100.0, 120.0), (4, 4))
  assert_eq(@element.rows_within(offs, 5.0, 60.0), (1, 3))
  assert_eq(@element.rows_within(offs, 0.0, 100.0), (0, 4))
  // Above: to its top; below: its bottom to the viewport's end; shown: none.
  assert_eq(@element.row_reveal_offset(offs, 0, 5.0, 40.0), Some(0.0))
  assert_eq(@element.row_reveal_offset(offs, 3, 0.0, 50.0), Some(50.0))
  assert_eq(@element.row_reveal_offset(offs, 1, 10.0, 20.0), None)
  // Longer than the viewport: its top.
  assert_eq(@element.row_reveal_offset(offs, 3, 0.0, 30.0), Some(60.0))
  assert_eq(@element.row_reveal_offset(offs, 9, 0.0, 30.0), None)
}

///|
/// A scroll part showing rows `0..<n` (20 points estimated each), mounted.
fn vr_list(
  n : Int32,
  ops : Array[@element.TreeOp],
  recycle~ : Bool = false,
  horizontal~ : Bool = false,
) -> (
  @reactive.Graph,
  @element.Element,
  @element.Element,
  @element.VirtualRows,
  @reactive.Signal[Array[Int32]],
) {
  let g = @reactive.Graph::new()
  let cx = @element.Scope::new(graph=g)
  let items = g.signal(Array::makei(n, i => i))
  let list = @element.Element::scroll(cx)
  let rows = list.virtual_rows(
    cx,
    () => items.get(),
    key=i => "r\{i}",
    kind?=if recycle { Some(_ => "row") } else { None },
    horizontal~,
    row=(item, index) => {
      @element.Element::new(cx)
      .role(@core.AX_ROLE_OPTION)
      .accessibility_label(() => "Row \{item()}")
      .text(() => "\{item()}@\{index()}")
    },
    estimated=20.0,
  )
  let root = @element.Element::new(cx).child(list)
  sw_mount(root, ops)
  (g, root, list, rows, items)
}

///|
fn vr_texts(list : @element.Element) -> Array[String] {
  list.parts().filter(p => p.role != 0).map(p => p.text)
}

///|
fn vr_spacers(list : @element.Element) -> (Double?, Double?) {
  let parts = list.parts()
  (
    parts[0].layout_value(@core.PROP_HEIGHT),
    parts[parts.length() - 1].layout_value(@core.PROP_HEIGHT),
  )
}

///|
fn vr_state(offset : Double, viewport : Double) -> @element.ScrollState {
  @element.ScrollState::new(
    offset_y=offset,
    viewport_height=viewport,
    content_height=20000.0,
  )
}

///|
test "a scroll part builds only the rows near its viewport, spacers for the rest" {
  let ops = []
  let (g, root, list, rows, items) = vr_list(1000, ops)
  // Before the part says what it shows: the first rows.
  assert_eq(rows.span(), (0, 16))
  let texts = vr_texts(list)
  assert_eq(texts.length(), 16)
  assert_eq(texts[0], "0@0")
  assert_eq(vr_spacers(list), (Some(0.0), Some(984.0 * 20.0)))
  assert_eq(rows.page(), @element.VIRTUAL_ROWS_PAGE)
  assert_true(ops.contains(WatchScroll(id=list.id, target=list.id)))
  // Scrolled to row 100 with ten rows in view: the window jumps there, rows
  // that left are deleted.
  let first = list.parts()[1].id
  ops.clear()
  assert_true(root.deliver_scroll_at(g, list.id, vr_state(2000.0, 200.0)))
  assert_eq(rows.span(), (92, 126))
  let texts = vr_texts(list)
  assert_eq(texts.length(), 34)
  assert_eq(texts[0], "92@92")
  assert_eq(vr_spacers(list), (Some(92.0 * 20.0), Some(874.0 * 20.0)))
  assert_true(ops.contains(Delete(id=first)))
  assert_eq(rows.page(), 10)
  assert_eq(rows.in_view(), Some((100, 110)))
  // A little scroll keeps the window: no op.
  ops.clear()
  assert_true(root.deliver_scroll_at(g, list.id, vr_state(2040.0, 200.0)))
  assert_eq(rows.span(), (92, 126))
  assert_false(ops.iter().any(op => op is (Create(..) | Delete(..))))
  // A row inserted at the start: kept rows see their new index.
  ignore(items.set([-1, ..Array::makei(1000, i => i)]))
  assert_eq(vr_texts(list)[0], "91@92")
}

///|
test "revealing a row that is not built scrolls to it, builds it, then reveals it" {
  let ops = []
  let (g, root, list, rows, _) = vr_list(1000, ops)
  assert_true(root.deliver_scroll_at(g, list.id, vr_state(2000.0, 200.0)))
  assert_false(rows.is_built(900))
  ops.clear()
  rows.reveal(900)
  // Below the view: its bottom to the viewport's end, built at once.
  assert_true(
    ops.contains(ScrollTo(id=list.id, x=None, y=Some(17820.0), animated=false)),
  )
  assert_true(rows.is_built(900))
  assert_false(rows.is_built(100))
  let el = rows.row_element(900).unwrap()
  assert_false(ops.contains(Reveal(id=el.id)))
  // Laid out: it reveals itself from the host's frames.
  ops.clear()
  assert_true(
    root.deliver_layout_at(
      g,
      el.id,
      @element.LayoutFrame::new(x=0.0, y=0.0, width=200.0, height=20.0),
    ),
  )
  assert_eq(ops, [Reveal(id=el.id)])
  // A row built and laid out reveals itself at once.
  ops.clear()
  rows.reveal(900)
  assert_eq(ops, [Reveal(id=el.id)])
  // A row above the first in view laid out taller: the scroll follows, so
  // what shows stays.
  let above = rows.row_element(885).unwrap()
  ops.clear()
  ignore(
    root.deliver_layout_at(
      g,
      above.id,
      @element.LayoutFrame::new(x=0.0, y=0.0, width=200.0, height=30.0),
    ),
  )
  assert_true(
    ops.contains(ScrollTo(id=list.id, x=None, y=Some(17830.0), animated=false)),
  )
  assert_eq(rows.offset_of(900), 18010.0)
}

///|
/// Command 92 with `n` items `Item 0`, ….
fn vr_command(n : Int32) -> @element.ComponentSurface raise {
  let s = @element.ComponentSurface::empty()
  match @element.Command::register(s.registry) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.create(92, "Command") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let items = Json::array(
    Array::makei(n, i => { "id": Json::string("i\{i}"), "label": "Item \{i}" }),
  )
  match s.set_prop(92, "items", Some(@element.Json(items))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  s
}

///|
test "a long command builds the rows near its view; pages are the rows in view" {
  let s = vr_command(200)
  let search = cmd_search(s)
  let list = cmd_list_part(s)
  assert_eq(cmd_rows(s).length(), 16)
  assert_eq(cmd_rows(s)[0], "*Item 0")
  // Before the list says what shows, a page is ten rows.
  assert_eq(s.key(search.id, "PageDown"), (true, [cmd_highlight("i10")]))
  // Five rows of 32 points in view: a page is five.
  ignore(
    s.deliver_scrolls([
      (
        list.id,
        @element.ScrollState::new(viewport_height=160.0, content_height=6400.0),
      ),
    ]),
  )
  assert_eq(s.key(search.id, "PageDown"), (true, [cmd_highlight("i15")]))
  // Up from the first goes around to the last row, not built: the list
  // scrolls to it by its offset and builds it.
  assert_eq(
    s.call_method(92, "highlight", [Some(String("i0"))]),
    Ok(Some(Bool(true))),
  )
  ignore(s.take_ops())
  assert_eq(s.key(search.id, "ArrowUp"), (true, [cmd_highlight("i199")]))
  let ops = s.take_ops()
  assert_true(
    ops.contains(
      ScrollTo(id=list.id, x=None, y=Some(200.0 * 32.0 - 160.0), animated=false),
    ),
  )
  let rows = cmd_rows(s)
  assert_eq(rows[rows.length() - 1], "*Item 199")
  assert_false(rows.contains("Item 0"))
}

///|
test "rows leaving the window keep the app's render, which shows the rows coming in" {
  let s = vr_command(200)
  ignore(s.set_prop(92, "render_item", Some(Bool(true))))
  let list = cmd_list_part(s)
  ignore(s.take_ops())
  let first = render_reqs(s.take_routed_events())
  assert_eq(first.length(), 16)
  assert_true(first.iter().all(r => r.1 == "__render"))
  ignore(
    s.deliver_scrolls([
      (
        list.id,
        @element.ScrollState::new(
          offset_y=3200.0,
          viewport_height=160.0,
          content_height=6400.0,
        ),
      ),
    ]),
  )
  let ops = s.take_ops()
  let events = s.take_routed_events()
  let moved = render_reqs(events)
  // The sixteen rows built show rows of the new window: their renders stay
  // and get the new items; the window's other rows are built.
  assert_false(moved.iter().any(r => r.1 == "__unrender"))
  assert_false(ops.iter().any(op => op is Delete(..)))
  assert_eq(
    render_field(render_value(events, "item:0"), "id"),
    Some(Json::string("i92")),
  )
  let rows = cmd_rows(s)
  assert_eq(rows[0], "")
  assert_false(rows.contains("Item 0"))
}

///|
/// The ops a list of 1000 rows sends for a scroll from row 100 to row 300.
fn vr_scroll_ops(
  recycle : Bool,
) -> (Array[@element.TreeOp], @element.Element, @element.VirtualRows) raise {
  let ops = []
  let (g, root, list, rows, _) = vr_list(1000, ops, recycle~)
  assert_true(root.deliver_scroll_at(g, list.id, vr_state(2000.0, 200.0)))
  ops.clear()
  assert_true(root.deliver_scroll_at(g, list.id, vr_state(6000.0, 200.0)))
  (ops.copy(), list, rows)
}

///|
test "recycled rows show the rows coming into the window: no deletes or creates" {
  let (plain, plain_list, plain_rows) = vr_scroll_ops(false)
  let (ops, list, rows) = vr_scroll_ops(true)
  // Both show rows 292..<326, each as the item and the index it is now.
  assert_eq(plain_rows.span(), (292, 326))
  assert_eq(rows.span(), (292, 326))
  let texts = vr_texts(list)
  assert_eq(texts, vr_texts(plain_list))
  assert_eq(texts.length(), 34)
  assert_eq(texts[0], "292@292")
  assert_eq(texts[33], "325@325")
  assert_eq(list.parts()[1].ax_label, "Row 292")
  // Disposed and built: a delete and a create with the row's attributes.
  let count = (ops : Array[@element.TreeOp], f : (@element.TreeOp) -> Bool) => {
    ops.filter(f).length()
  }
  assert_eq(count(plain, op => op is Delete(..)), 34)
  assert_eq(count(plain, op => op is Create(..)), 34)
  // Recycled: each row moves and takes the new item's text and label.
  assert_eq(count(ops, op => op is (Delete(..) | Create(..))), 0)
  assert_eq(count(ops, op => op is SetText(..)), 34)
  assert_eq(count(ops, op => op is WatchLayout(on=true, ..)), 34)
  assert_true(ops.length() < plain.length())
  // Sixteen rows were built first, eighteen more for the first scroll;
  // the first scroll took the sixteen, the second all 34.
  assert_eq(plain_rows.stats(), (16 + 34 + 34, 0))
  assert_eq(rows.stats(), (34, 50))
}

///|
test "a recycled row is measured as the row it shows now" {
  let ops = []
  let (g, root, list, rows, items) = vr_list(1000, ops, recycle=true)
  assert_true(root.deliver_scroll_at(g, list.id, vr_state(2000.0, 200.0)))
  assert_true(root.deliver_scroll_at(g, list.id, vr_state(6000.0, 200.0)))
  let el = rows.row_element(310).unwrap()
  ops.clear()
  ignore(
    root.deliver_layout_at(
      g,
      el.id,
      @element.LayoutFrame::new(x=0.0, y=0.0, width=200.0, height=50.0),
    ),
  )
  assert_eq(rows.offset_of(311) - rows.offset_of(310), 50.0)
  // Not the row it showed before.
  assert_eq(rows.offset_of(1) - rows.offset_of(0), 20.0)
  // The items change under it: a kept key keeps its row and index.
  ignore(items.set([-1, ..Array::makei(1000, i => i)]))
  assert_true(physical_equal(rows.row_element(311).unwrap(), el))
  assert_eq(el.text, "310@311")
}

///|
test "a horizontal list builds the columns near its viewport along x" {
  let ops = []
  let (g, root, list, rows, _) = vr_list(1000, ops, horizontal=true)
  assert_true(
    ops
    .iter()
    .any(op => op is SetScrollConfig(config~, ..) && config.horizontal),
  )
  let x = (offset : Double) => {
    @element.ScrollState::new(
      offset_x=offset,
      viewport_width=200.0,
      content_width=20000.0,
      viewport_height=40.0,
      content_height=40.0,
    )
  }
  assert_true(root.deliver_scroll_at(g, list.id, x(2000.0)))
  assert_eq(rows.span(), (92, 126))
  assert_eq(rows.in_view(), Some((100, 110)))
  let parts = list.parts()
  assert_eq(parts[0].layout_value(@core.PROP_WIDTH), Some(92.0 * 20.0))
  assert_eq(parts[0].layout_value(@core.PROP_HEIGHT), Some(0.0))
  assert_eq(
    parts[parts.length() - 1].layout_value(@core.PROP_WIDTH),
    Some(874.0 * 20.0),
  )
  // Revealing a column not built scrolls along x.
  ops.clear()
  rows.reveal(900)
  assert_true(
    ops.contains(ScrollTo(id=list.id, x=Some(17820.0), y=None, animated=false)),
  )
  // Columns are measured by their width.
  let el = rows.row_element(900).unwrap()
  ignore(
    root.deliver_layout_at(
      g,
      el.id,
      @element.LayoutFrame::new(x=0.0, y=0.0, width=40.0, height=10.0),
    ),
  )
  assert_eq(rows.offset_of(901) - rows.offset_of(900), 40.0)
}
