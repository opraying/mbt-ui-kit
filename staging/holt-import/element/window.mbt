///|
/// Virtualized rows: a scroll part builds only the rows
/// near its viewport. `RowWindow` picks the rows to build from the rows
/// view, keeping them while the viewport stays well inside; a spacer before
/// one after the built rows stand for the rows not built, so the scroll
/// range stays the whole list's. Row sizes are measured (`on_layout`) as rows
/// are built, an estimate standing for the others. `VirtualRows::reveal`
/// scrolls to a row that is not built by its computed offset, builds it
/// reveals it exactly once it is laid out.

///|
/// Rows kept built past the viewport's edges, at least: the window moves
/// when the viewport comes closer to its edge than this or half a viewport.
const ROW_WINDOW_MARGIN : Int32 = 4

///|
/// Rows built ahead of the viewport, in the way it scrolls, when the window
/// moves, at least (a viewport and a half, else); behind it, half that.
const ROW_WINDOW_AHEAD : Int32 = 16

///|
/// The rows a page moves by before the list knows the rows in view.
pub const VIRTUAL_ROWS_PAGE : Int32 = 10

///|
/// The window of rows built last, which the next one keeps when it can.
pub struct RowWindow {
  priv mut start : Int32
  priv mut end : Int32
  /// The first row in view when the window was made.
  priv mut first : Int32
  priv margin : Int32
  priv ahead : Int32
  /// Follows the viewport row by row instead of jumping ahead.
  priv follow : Bool
}

///|
/// A window keeping `margin` rows built past the viewport's edges and
/// building `ahead` ahead of it when it moves, at least.
pub fn RowWindow::new(
  margin~ : Int32 = ROW_WINDOW_MARGIN,
  ahead~ : Int32 = ROW_WINDOW_AHEAD,
) -> RowWindow {
  { start: 0, end: 0, first: 0, margin, ahead, follow: false, }
}

///|
/// A window of the rows in view and `margin` past each edge, moved with
/// every row the viewport crosses.
pub fn RowWindow::following(margin : Int32) -> RowWindow {
  { start: 0, end: 0, first: 0, margin, ahead: 0, follow: true, }
}

///|
/// The rows `[start, end)` to build with rows `[first, last)` of `count` in
/// view: the previous window while it covers them with half a viewport to
/// spare, else the rows in view and a viewport and a half more ahead (the
/// way they scrolled), half a viewport behind.
pub fn RowWindow::rows(
  self : RowWindow,
  first : Int32,
  last : Int32,
  count : Int32,
) -> (Int32, Int32) {
  let sub = (a : Int32, b : Int32) => if a > b { a - b } else { 0 }
  let min = (a : Int32, b : Int32) => if a < b { a } else { b }
  let max = (a : Int32, b : Int32) => if a > b { a } else { b }
  if self.follow {
    return (min(sub(first, self.margin), count), min(last + self.margin, count))
  }
  let page = sub(last, first)
  let margin = max(page / 2, self.margin)
  let need_start = sub(first, margin)
  let need_end = min(last + margin, count)
  // Kept while it covers what is needed, within the rows there are, and is
  // not much more (the viewport grew smaller).
  let fits = self.start <= need_start &&
    need_end <= self.end &&
    self.end <= count
  if fits && self.end - self.start <= page * 4 + self.ahead * 3 {
    return (self.start, self.end)
  }
  let ahead = max(page * 3 / 2, self.ahead)
  let behind = max(page / 2, self.ahead / 2)
  let (before, after) = if first < self.first {
    (ahead, behind)
  } else {
    (behind, ahead)
  }
  let start = min(sub(first, before), count)
  let end = min(last + after, count)
  self.start = start
  self.end = end
  self.first = first
  (start, end)
}

///|
/// The start of every row and the end of the last (`n + 1` offsets) of rows
/// of `sizes`.
pub fn row_offsets(sizes : Array[Double]) -> Array[Double] {
  let out = Array::make(sizes.length() + 1, 0.0)
  for i, s in sizes {
    out[i + 1] = out[i] + s
  }
  out
}

///|
/// The first row (of `offsets`) that ends after `at`; the row count when
/// none does.
fn rows_ending_after(offsets : Array[Double], at : Double) -> Int32 {
  let n = offsets.length() - 1
  let mut lo = 0
  let mut hi = n
  while lo < hi {
    let mid = (lo + hi) / 2
    if offsets[mid + 1] > at {
      hi = mid
    } else {
      lo = mid + 1
    }
  }
  lo
}

///|
/// The rows `[first, last)` that show any of `[from, to)`.
pub fn rows_overlapping(
  offsets : Array[Double],
  from : Double,
  to : Double,
) -> (Int32, Int32) {
  let n = offsets.length() - 1
  if n <= 0 || to <= from {
    return (0, 0)
  }
  let first = rows_ending_after(offsets, from)
  let mut last = first
  while last < n && offsets[last] < to {
    last += 1
  }
  (first, last)
}

///|
/// The rows `[first, last)` wholly inside `[from, to)` (half a point given
/// for rounding).
pub fn rows_within(
  offsets : Array[Double],
  from : Double,
  to : Double,
) -> (Int32, Int32) {
  let n = offsets.length() - 1
  let mut first = rows_ending_after(offsets, from)
  if first < n && offsets[first] < from - 0.5 {
    first += 1
  }
  let mut last = first
  while last < n && offsets[last + 1] <= to + 0.5 {
    last += 1
  }
  (first, last)
}

///|
/// The offset that brings row `row` wholly into a viewport `viewport` long
/// now at `offset`, at its nearer edge; `None` when it shows wholly already.
pub fn row_reveal_offset(
  offsets : Array[Double],
  row : Int32,
  offset : Double,
  viewport : Double,
) -> Double? {
  if row < 0 || row + 1 >= offsets.length() {
    return None
  }
  let top = offsets[row]
  let bottom = offsets[row + 1]
  if top < offset - 0.5 {
    Some(top)
  } else if bottom > offset + viewport + 0.5 {
    Some(if bottom - viewport < top { bottom - viewport } else { top })
  } else {
    None
  }
}

///|
/// The rows a scroll part builds of a longer list (`Element::virtual_rows`):
/// its window, the rows' sizes and offsets, and what reveals a row.
pub struct VirtualRows {
  priv cx : Scope
  priv part : Element
  /// The rows stack along x (a horizontal list), else along y.
  priv horizontal : Bool
  /// What the scroll part shows, as it last said (or a scroll asked since).
  priv state : @reactive.Signal[ScrollState?]
  /// Each row's size along the axis, by key, as last laid out.
  priv measured : Map[String, Double]
  /// Bumped when `measured` changes.
  priv version : @reactive.Signal[Int32]
  /// The size of a row not measured yet: the given one, else the first
  /// measured.
  priv mut estimated : Double
  priv learns : Bool
  priv keys : @reactive.Memo[Array[String]]
  priv offsets : @reactive.Memo[Array[Double]]
  /// The rows built, `[start, end)`.
  priv span : @reactive.Memo[(Int32, Int32)]
  /// The built rows, by key.
  priv built : Map[String, Element]
  /// The key of a row to reveal once it is built and laid out.
  priv mut pending : String?
  /// Rows built so far, and rows that showed another key instead of being
  /// built (`kind`).
  priv mut made : Int32
  priv mut reused : Int32
}

///|
/// The scroll offset along x or y.
fn scroll_offset_along(s : ScrollState, horizontal : Bool) -> Double {
  if horizontal {
    s.offset_x
  } else {
    s.offset_y
  }
}

///|
/// The viewport's length along x or y.
fn scroll_viewport_along(s : ScrollState, horizontal : Bool) -> Double {
  if horizontal {
    s.viewport_width
  } else {
    s.viewport_height
  }
}

///|
/// The scroll offset along the rows' axis.
fn VirtualRows::offset_in(self : VirtualRows, s : ScrollState) -> Double {
  scroll_offset_along(s, self.horizontal)
}

///|
/// The viewport's length along the rows' axis.
fn VirtualRows::viewport_in(self : VirtualRows, s : ScrollState) -> Double {
  scroll_viewport_along(s, self.horizontal)
}

///|
/// The content's length along the rows' axis.
fn VirtualRows::content_in(self : VirtualRows, s : ScrollState) -> Double {
  if self.horizontal {
    s.content_width
  } else {
    s.content_height
  }
}

///|
/// `s` scrolled to `at` along the rows' axis.
fn VirtualRows::with_offset(
  self : VirtualRows,
  s : ScrollState,
  at : Double,
) -> ScrollState {
  if self.horizontal {
    { ..s, offset_x: at, }
  } else {
    { ..s, offset_y: at, }
  }
}

///|
/// The rows built now, `[start, end)` (tracked).
pub fn VirtualRows::span(self : VirtualRows) -> (Int32, Int32) {
  self.span.get()
}

///|
/// How many rows there are (tracked).
pub fn VirtualRows::count(self : VirtualRows) -> Int32 {
  self.keys.get().length()
}

///|
/// How many rows were built, and how many times a row leaving the window
/// showed a row coming into it instead (`kind`), since the list was made.
pub fn VirtualRows::stats(self : VirtualRows) -> (Int32, Int32) {
  (self.made, self.reused)
}

///|
/// The offset of row `row` from the first row's start, from the sizes
/// measured and the estimate (untracked).
pub fn VirtualRows::offset_of(self : VirtualRows, row : Int32) -> Double {
  let offs = self.cx.graph.untrack(() => self.offsets.get())
  if row <= 0 {
    0.0
  } else if row >= offs.length() {
    offs[offs.length() - 1]
  } else {
    offs[row]
  }
}

///|
/// The size the rows take, all together (tracked).
pub fn VirtualRows::total(self : VirtualRows) -> Double {
  let offs = self.offsets.get()
  offs[offs.length() - 1]
}

///|
/// Whether row `row` is built now (untracked).
pub fn VirtualRows::is_built(self : VirtualRows, row : Int32) -> Bool {
  let keys = self.cx.graph.untrack(() => self.keys.get())
  match keys.get(row) {
    Some(k) => self.built.contains(k)
    None => false
  }
}

///|
/// The built element of row `row`, if built (untracked).
pub fn VirtualRows::row_element(self : VirtualRows, row : Int32) -> Element? {
  let keys = self.cx.graph.untrack(() => self.keys.get())
  match keys.get(row) {
    Some(k) => self.built.get(k)
    None => None
  }
}

///|
/// The rows `[first, last)` wholly in view, once the scroll part said what
/// it shows (untracked).
pub fn VirtualRows::in_view(self : VirtualRows) -> (Int32, Int32)? {
  let g = self.cx.graph
  match g.untrack(() => self.state.get()) {
    Some(s) if self.viewport_in(s) > 0.0 => {
      let offs = g.untrack(() => self.offsets.get())
      let at = self.offset_in(s)
      Some(rows_within(offs, at, at + self.viewport_in(s)))
    }
    _ => None
  }
}

///|
/// How many rows a page is: the rows wholly in view (at least one), or
/// `VIRTUAL_ROWS_PAGE` before the scroll part said what it shows.
pub fn VirtualRows::page(self : VirtualRows) -> Int32 {
  match self.in_view() {
    Some((first, last)) => if last - first > 1 { last - first } else { 1 }
    None => VIRTUAL_ROWS_PAGE
  }
}

///|
/// Scrolls the part to `at` along the rows' axis (kept within the rows) and
/// takes it as the offset at once, so the rows there are built in the same
/// batch.
fn VirtualRows::scroll_by_offset(
  self : VirtualRows,
  s : ScrollState,
  at : Double,
) -> Unit {
  let total = self.cx.graph.untrack(() => self.total())
  let content = self.content_in(s)
  let content = if content > total { content } else { total }
  let top = content - self.viewport_in(s)
  let at = if at > top { top } else { at }
  let at = if at < 0.0 { 0.0 } else { at }
  if at == self.offset_in(s) {
    return
  }
  if self.horizontal {
    self.part.scroll_to(x=at)
  } else {
    self.part.scroll_to(y=at)
  }
  ignore(self.state.set(Some(self.with_offset(s, at))))
}

///|
/// Brings row `row` wholly into view at its nearer edge. A row built and
/// laid out reveals itself (`Element::reveal`, from the host's frames);
/// another is scrolled to by its computed offset, which builds it, and
/// reveals itself once laid out. Before the scroll part said what it shows,
/// a built row reveals itself at once and again once laid out.
pub fn VirtualRows::reveal(self : VirtualRows, row : Int32) -> Unit {
  let g = self.cx.graph
  let keys = g.untrack(() => self.keys.get())
  guard keys.get(row) is Some(k) else { return }
  let state = g.untrack(() => self.state.get())
  match self.built.get(k) {
    Some(el) if el.id > 0 && self.measured.contains(k) => {
      self.pending = None
      el.reveal()
      return
    }
    Some(el) if el.id > 0 && state is None => el.reveal()
    _ => ()
  }
  self.pending = Some(k)
  self.scroll_toward(row)
}

///|
/// Scrolls toward row `row` by its computed offset when it does not show.
fn VirtualRows::scroll_toward(self : VirtualRows, row : Int32) -> Unit {
  let g = self.cx.graph
  match g.untrack(() => self.state.get()) {
    Some(s) if self.viewport_in(s) > 0.0 => {
      let offs = g.untrack(() => self.offsets.get())
      match
        row_reveal_offset(offs, row, self.offset_in(s), self.viewport_in(s)) {
        Some(at) => self.scroll_by_offset(s, at)
        None => ()
      }
    }
    _ => ()
  }
}

///|
/// Row `key` was laid out `size` long: recorded, the first row in view kept
/// where it shows (the scroll moves by what the rows above it changed), and
/// revealed when it waits for that.
fn VirtualRows::measure(
  self : VirtualRows,
  key : String,
  size : Double,
  el : Element,
) -> Unit {
  let g = self.cx.graph
  if self.measured.get(key) != Some(size) && size > 0.0 {
    let state = g.untrack(() => self.state.get())
    let before = g.untrack(() => self.offsets.get())
    let anchor = match state {
      Some(s) if self.offset_in(s) > 0.0 =>
        Some((s, rows_ending_after(before, self.offset_in(s))))
      _ => None
    }
    let was = match anchor {
      Some((_, f)) if f < before.length() => before[f]
      _ => 0.0
    }
    self.measured[key] = size
    if self.learns && self.measured.length() == 1 {
      self.estimated = size
    }
    ignore(self.version.update(v => v + 1))
    match anchor {
      Some((s, f)) => {
        let after = g.untrack(() => self.offsets.get())
        if f < after.length() {
          let delta = after[f] - was
          if delta != 0.0 {
            self.scroll_by_offset(s, self.offset_in(s) + delta)
          }
        }
      }
      None => ()
    }
  }
  if self.pending == Some(key) {
    self.pending = None
    el.reveal()
  }
}

///|
/// A built row of `Element::virtual_rows`: the key it shows now, its kind,
/// and the signals its accessors read.
priv struct VirtualRow[T] {
  key : Ref[String]
  kind : String
  el : Element
  owner : @reactive.Owner
  item : @reactive.Signal[T]
  index : @reactive.Signal[Int32]
}

///|
/// This scroll part shows the rows of `items` (one per distinct `key`, as
/// `Region::each`) but builds only those near its viewport: the rows `window` picks around the rows in view
/// the part's scroll offset and viewport (`on_scroll`) and the rows' sizes
/// each measured once built (`on_layout`; `estimated` stands for a row not
/// measured yet, else the first row measured). A spacer before and one after
/// the built rows keep the scroll range the whole list's. `row` gets the
/// item and its index among all the items, both tracked; a kept key keeps
/// its row.
/// Without `kind` a row that leaves the window is disposed (its renders
/// unrendered with it) and built again when it comes back. With `kind`
/// a row leaving the window shows a row of the same
/// kind coming into it in the same change instead: its item and index
/// accessors turn to the new row's, so only the bindings that read them run
/// again and its host view moves (one `Insert`) instead of a `Delete` and a
/// new view's `Create` and attributes; a row must then read everything that
/// differs between rows through the accessors (nothing captured from the
/// first item). Rows left over are disposed, entering rows with no row to
/// take are built.
/// `horizontal` stacks the rows along x (the scroll part should scroll
/// along x: `scroll_options(horizontal=true)`, set here when the part has no
/// scroll options); sizes are widths then. The part's `on_scroll` and the
/// rows' `on_layout` are taken.
pub fn[T : Eq] Element::virtual_rows(
  self : Element,
  cx : Scope,
  items : () -> Array[T],
  key~ : (T) -> String,
  row~ : (() -> T, () -> Int32) -> Element,
  estimated? : Double,
  window? : RowWindow,
  kind? : (T) -> String,
  horizontal~ : Bool = false,
) -> VirtualRows {
  let g = cx.graph
  let window = match window {
    Some(w) => w
    None => RowWindow::new()
  }
  let state : @reactive.Signal[ScrollState?] = g.signal(None)
  let version = g.signal(0)
  let measured : Map[String, Double] = Map([])
  let keys = g.memo(() => items().map(key))
  let rows : Ref[VirtualRows?] = Ref(None)
  let offsets = g.memo(() => {
    ignore(version.get())
    let est = match rows.val {
      Some(r) => r.estimated
      None => estimated.unwrap_or(32.0)
    }
    row_offsets(keys.get().map(k => measured.get(k).unwrap_or(est)))
  })
  let span = g.memo(() => {
    let offs = offsets.get()
    let n = offs.length() - 1
    match state.get() {
      Some(s) if scroll_viewport_along(s, horizontal) > 0.0 => {
        let at = scroll_offset_along(s, horizontal)
        let (first, last) = rows_overlapping(
          offs,
          at,
          at + scroll_viewport_along(s, horizontal),
        )
        window.rows(first, last, n)
      }
      // Before the part says what it shows: the first rows.
      _ => {
        let ahead = if window.ahead > window.margin {
          window.ahead
        } else {
          window.margin
        }
        (0, if n < ahead { n } else { ahead })
      }
    }
  })
  let vr : VirtualRows = {
    cx,
    part: self,
    horizontal,
    state,
    measured,
    version,
    estimated: estimated.unwrap_or(32.0),
    learns: estimated is None,
    keys,
    offsets,
    span,
    built: Map([]),
    pending: None,
    made: 0,
    reused: 0,
  }
  rows.val = Some(vr)
  let spacer = (len : () -> Double) => {
    let el = Element::new(cx)
      .focusable(() => false)
      .accessibility_hidden(() => true)
    // A fixed cross size: the host does not make it shrink to the viewport
    // (an auto size would, `ui_layout` turning its `flex-shrink` on).
    if horizontal {
      el
      .layout(@core.PROP_HEIGHT, 0.0)
      .layout(@core.PROP_SHRINK, 0.0)
      .layout_follows(@core.PROP_WIDTH, () => Some(len()))
    } else {
      el
      .layout(@core.PROP_WIDTH, 0.0)
      .layout(@core.PROP_SHRINK, 0.0)
      .layout_follows(@core.PROP_HEIGHT, () => Some(len()))
    }
  }
  let before = spacer(() => offsets.get()[span.get().0])
  let after = spacer(() => {
    let offs = offsets.get()
    offs[offs.length() - 1] - offs[span.get().1]
  })
  // The rows stack along the axis (under the app's class).
  let stacked = if horizontal {
    if self.kind == Scroll && self.scroll_ext_of().config is None {
      ignore(self.scroll_options(horizontal=true))
    }
    self.flex_row()
  } else {
    self.flex_col()
  }
  let region = stacked.child(before).region()
  ignore(self.child(after))
  ignore(
    self.on_scroll(s => {
      ignore(state.set(Some(s)))
      // A row to reveal that the scroll did not bring: toward it again.
      match vr.pending {
        Some(k) if !vr.built.contains(k) =>
          match g.untrack(() => keys.get()).search(k) {
            Some(i) => vr.scroll_toward(i)
            None => vr.pending = None
          }
        _ => ()
      }
    }),
  )
  let base = match g.current_owner() {
    Some(o) => Some(o)
    None => cx.owner
  }
  let live : Map[String, VirtualRow[T]] = Map([])
  let unbuild = (r : VirtualRow[T]) => {
    match vr.built.get(r.key.val) {
      Some(e) if physical_equal(e, r.el) => vr.built.remove(r.key.val)
      _ => ()
    }
  }
  let build = (it : T, idx : Int32, k : String, kd : String) => {
    let make = () => {
      g.root(() => {
        let item = g.signal(it)
        let index = g.signal(idx)
        let el = row(() => item.get(), () => index.get())
        (item, index, el)
      })
    }
    let (owner, (item, index, el)) = match base {
      Some(o) => g.run_with_owner(o, make)
      None => make()
    }
    let r : VirtualRow[T] = { key: Ref(k), kind: kd, el, owner, item, index, }
    ignore(
      el.on_layout(f => {
        vr.measure(r.key.val, if horizontal { f.width } else { f.height }, el)
      }),
    )
    vr.made += 1
    r
  }
  g.on_cleanup(() => {
    for _, r in live {
      r.owner.dispose()
    }
    live.clear()
  })
  ignore(
    g.render_effect(() => {
      let list = items()
      let (start, end) = span.get()
      g.untrack(() => {
        let end = if end > list.length() { list.length() } else { end }
        let seen : Map[String, Bool] = Map([])
        // The window's rows: a kept row, or (item, index, key) to show.
        let slots : Array[Result[VirtualRow[T], (T, Int32, String)]] = []
        for i = start; i < end; i = i + 1 {
          let it = list[i]
          let k = key(it)
          if seen.contains(k) {
            continue
          }
          seen[k] = true
          match live.get(k) {
            Some(r) => {
              ignore(r.item.set(it))
              ignore(r.index.set(i))
              slots.push(Ok(r))
            }
            None => slots.push(Err((it, i, k)))
          }
        }
        // Rows whose key left the window, by kind, to show entering rows.
        let free : Map[String, Array[VirtualRow[T]]] = Map([])
        let gone : Array[VirtualRow[T]] = []
        for k, r in live {
          if !seen.contains(k) {
            if kind is Some(_) {
              match free.get(r.kind) {
                Some(a) => a.push(r)
                None => free[r.kind] = [r]
              }
            } else {
              gone.push(r)
            }
          }
        }
        // Taken in order: the first row that left shows the first entering.
        for _, a in free {
          a.rev_in_place()
        }
        let next : Array[VirtualRow[T]] = []
        for slot in slots {
          match slot {
            Ok(r) => next.push(r)
            Err((it, i, k)) => {
              let kd = match kind {
                Some(f) => f(it)
                None => ""
              }
              match free.get(kd) {
                Some(a) if a.length() > 0 => {
                  let r = a.unsafe_pop()
                  unbuild(r)
                  r.key.val = k
                  vr.built[k] = r.el
                  vr.reused += 1
                  ignore(r.item.set(it))
                  ignore(r.index.set(i))
                  // Laid out again before it counts as measured: the host
                  // reports its frame even when it did not change.
                  if r.el.id > 0 && r.el.on_layout is Some(_) {
                    r.el.send(WatchLayout(id=r.el.id, on=true))
                  }
                  next.push(r)
                }
                _ => {
                  let r = build(it, i, k, kd)
                  vr.built[k] = r.el
                  next.push(r)
                }
              }
            }
          }
        }
        for _, a in free {
          for r in a {
            gone.push(r)
          }
        }
        for r in gone {
          unbuild(r)
          r.owner.dispose()
        }
        live.clear()
        for r in next {
          live[r.key.val] = r
        }
        region.reconcile(next.map(r => r.el))
      })
    }),
  )
  vr
}
