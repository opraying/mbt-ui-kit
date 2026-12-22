///|
/// What the user did to a table: sorting, filters, hidden, pinned, moved and
/// resized columns, the page. A plain value, by column key: keep it to bring
/// the table back as it was left. Everything here is pure, so a table drawn by
/// other components can use it as well.

///|
#derive(Eq, Debug)
pub(all) enum ColumnFilter {
  Contains(String)
  OneOf(Array[String])
  /// From, to; both included, either may be open.
  Between(Double?, Double?)
}

///|
/// A filter that lets everything pass.
pub fn ColumnFilter::is_empty(self : ColumnFilter) -> Bool {
  match self {
    Contains(text) => text.trim().is_empty()
    OneOf(values) => values.is_empty()
    Between(from, to) => from is None && to is None
  }
}

///|
#derive(Eq, Debug)
pub(all) struct TableState {
  /// First by the first, equal rows by the next.
  sort : Array[(String, SortDir)]
  filters : Map[String, ColumnFilter]
  /// Rows with this text in any cell.
  search : String
  hidden : Array[String]
  /// Column keys as moved by the user; others follow in their own order.
  order : Array[String]
  widths : Map[String, Double]
  pins : Map[String, ColumnPin]
  page : Int32
  /// 0: everything on one page.
  page_size : Int32
  /// The column whose equal cells make a group.
  group_by : String?
  /// Groups shown without their rows, by the value of the column.
  closed : Array[String]
  /// Rows shown with their detail.
  expanded : Array[String]
}

///|
pub fn TableState::new(
  sort~ : Array[(String, SortDir)] = [],
  filters~ : Map[String, ColumnFilter] = Map([]),
  search~ : String = "",
  hidden~ : Array[String] = [],
  order~ : Array[String] = [],
  widths~ : Map[String, Double] = Map([]),
  pins~ : Map[String, ColumnPin] = Map([]),
  page~ : Int32 = 0,
  page_size~ : Int32 = 0,
  group_by~ : String? = None,
  closed~ : Array[String] = [],
  expanded~ : Array[String] = [],
) -> TableState {
  {
    sort,
    filters,
    search,
    hidden,
    order,
    widths,
    pins,
    page,
    page_size,
    group_by,
    closed,
    expanded,
  }
}

///|
fn[V] map_with(
  map : Map[String, V],
  key : String,
  value : V?,
) -> Map[String, V] {
  let next : Map[String, V] = Map([])
  for k, v in map {
    if k != key {
      next[k] = v
    }
  }
  if value is Some(v) {
    next[key] = v
  }
  next
}

///|
pub fn TableState::sort_of(self : TableState, key : String) -> SortDir? {
  for entry in self.sort {
    if entry.0 == key {
      return Some(entry.1)
    }
  }
  None
}

///|
/// Sort by this column alone, or not at all.
pub fn TableState::sort_by(
  self : TableState,
  key : String,
  dir : SortDir?,
) -> TableState {
  let sort = match dir {
    Some(d) => [(key, d)]
    None => []
  }
  { ..self, sort, page: 0, }
}

///|
/// A click on a header: ascending, descending, unsorted. `add` (Shift) keeps
/// the other columns and sorts equal rows by this one.
pub fn TableState::toggle_sort(
  self : TableState,
  key : String,
  add~ : Bool = false,
) -> TableState {
  let next = match self.sort_of(key) {
    None => Some(Asc)
    Some(Asc) => Some(Desc)
    Some(Desc) => None
  }
  if !add {
    return self.sort_by(key, next)
  }
  let sort : Array[(String, SortDir)] = []
  let mut found = false
  for entry in self.sort {
    if entry.0 != key {
      sort.push(entry)
    } else {
      found = true
      if next is Some(d) {
        sort.push((key, d))
      }
    }
  }
  if !found && next is Some(d) {
    sort.push((key, d))
  }
  { ..self, sort, page: 0, }
}

///|
pub fn TableState::filter_by(
  self : TableState,
  key : String,
  filter : ColumnFilter?,
) -> TableState {
  let keep = match filter {
    Some(f) if !f.is_empty() => filter
    _ => None
  }
  { ..self, filters: map_with(self.filters, key, keep), page: 0, }
}

///|
/// Add `value` to the values a column may have, or take it out.
pub fn TableState::toggle_choice(
  self : TableState,
  key : String,
  value : String,
) -> TableState {
  let now = match self.filters.get(key) {
    Some(OneOf(values)) => values
    _ => []
  }
  let next = if now.contains(value) {
    now.filter(fn(v) { v != value })
  } else {
    [..now, value]
  }
  self.filter_by(key, Some(OneOf(next)))
}

///|
pub fn TableState::search_for(self : TableState, text : String) -> TableState {
  { ..self, search: text, page: 0, }
}

///|
pub fn TableState::is_filtered(self : TableState) -> Bool {
  !self.filters.is_empty() || !self.search.trim().is_empty()
}

///|
pub fn TableState::clear_filters(self : TableState) -> TableState {
  { ..self, filters: Map([]), search: "", page: 0, }
}

///|
pub fn TableState::toggle_hidden(self : TableState, key : String) -> TableState {
  let hidden = if self.hidden.contains(key) {
    self.hidden.filter(fn(k) { k != key })
  } else {
    [..self.hidden, key]
  }
  { ..self, hidden, }
}

///|
pub fn TableState::pin(
  self : TableState,
  key : String,
  pin : ColumnPin,
) -> TableState {
  { ..self, pins: map_with(self.pins, key, Some(pin)), }
}

///|
/// The width the user dragged, or none to go back to the column's own.
pub fn TableState::set_width(
  self : TableState,
  key : String,
  width : Double?,
) -> TableState {
  { ..self, widths: map_with(self.widths, key, width), }
}

///|
pub fn TableState::go_to(self : TableState, page : Int32) -> TableState {
  { ..self, page: page.max(0), }
}

///|
pub fn TableState::set_page_size(self : TableState, size : Int32) -> TableState {
  { ..self, page_size: size.max(0), page: 0, }
}

///|
fn toggled(items : Array[String], item : String) -> Array[String] {
  if items.contains(item) {
    items.filter(fn(x) { x != item })
  } else {
    [..items, item]
  }
}

///|
/// Put rows with the same cell in this column together, all of them open.
pub fn TableState::group_rows(self : TableState, key : String?) -> TableState {
  { ..self, group_by: key, closed: [], page: 0, }
}

///|
/// Close a group, or open it again.
pub fn TableState::toggle_group(
  self : TableState,
  value : String,
) -> TableState {
  { ..self, closed: toggled(self.closed, value), }
}

///|
/// Show the detail of a row, or put it away.
pub fn TableState::toggle_expanded(
  self : TableState,
  id : String,
) -> TableState {
  { ..self, expanded: toggled(self.expanded, id), }
}

///|
/// A column as shown now.
#derive(Eq, Debug)
pub(all) struct TableColumn {
  spec : ColumnSpec
  /// Its cell in a row.
  index : Int32
  pin : ColumnPin
  /// Its width before the free space is shared out.
  width : Double
  /// Its share of the free space; 0 keeps the width.
  grow : Double
}

///|
/// Every column in the order of the user, hidden ones too: left, center, right.
fn TableState::arrange(
  self : TableState,
  specs : ArrayView[ColumnSpec],
) -> Array[TableColumn] {
  let at : Array[Int32] = []
  for key in self.order {
    if specs.search_by(fn(s) { s.key == key }) is Some(i) && !at.contains(i) {
      at.push(i)
    }
  }
  for i in 0..<specs.length() {
    if !at.contains(i) {
      at.push(i)
    }
  }
  let out : Array[TableColumn] = []
  for zone in [ColumnPin::Left, ColumnPin::Center, ColumnPin::Right] {
    for i in at {
      let spec = specs[i]
      let pin = self.pins.get(spec.key).unwrap_or(spec.pin)
      if pin != zone {
        continue
      }
      let dragged = self.widths.get(spec.key)
      out.push({
        spec,
        index: i,
        pin,
        width: clamp_col_width(spec, dragged.unwrap_or(spec.width)),
        grow: if dragged is Some(_) || pin != Center {
          0.0
        } else {
          spec.grow
        },
      })
    }
  }
  out
}

///|
/// The visible columns: left, center, right. When no column asks to grow,
/// those the user did not resize share the free space.
pub fn TableState::columns(
  self : TableState,
  specs : ArrayView[ColumnSpec],
) -> Array[TableColumn] {
  let shown = self
    .arrange(specs)
    .filter(fn(c) { !self.hidden.contains(c.spec.key) })
  if shown.iter().any(fn(c) { c.grow > 0.0 }) {
    return shown
  }
  shown.map(fn(c) {
    if c.pin == Center && !self.widths.contains(c.spec.key) {
      { ..c, grow: 1.0, }
    } else {
      c
    }
  })
}

///|
/// Put `key` where `target` is. Columns stay in their zone.
pub fn TableState::move_column(
  self : TableState,
  specs : ArrayView[ColumnSpec],
  key : String,
  target : String,
) -> TableState {
  let all = self.arrange(specs)
  guard all.search_by(fn(c) { c.spec.key == key }) is Some(from) &&
    all.search_by(fn(c) { c.spec.key == target }) is Some(to) &&
    from != to &&
    all[from].pin == all[to].pin else {
    return self
  }
  let order = all.map(fn(c) { c.spec.key })
  ignore(order.remove(from))
  order.insert(to, key)
  { ..self, order, }
}

///|
/// The widths columns have when `room` is there for all of them.
pub fn column_widths(
  columns : ArrayView[TableColumn],
  room : Double,
) -> Array[Double] {
  let mut sum = 0.0
  let mut grow = 0.0
  for c in columns {
    sum += c.width
    grow += c.grow
  }
  let free = (room - sum).max(0.0)
  columns.map(fn(c) {
    if grow > 0.0 {
      c.width + free * c.grow / grow
    } else {
      c.width
    }
  })
}

///|
/// Take `key` in hand to resize it: it and what is left of it stop growing and
/// keep the widths they have, so that its edge follows the pointer.
pub fn TableState::hold_widths(
  self : TableState,
  columns : ArrayView[TableColumn],
  widths : ArrayView[Double],
  key : String,
) -> TableState {
  let mut state = self
  guard columns.search_by(fn(c) { c.spec.key == key }) is Some(at) else {
    return self
  }
  for i in 0..<=at {
    if columns[i].pin == columns[at].pin {
      state = state.set_width(columns[i].spec.key, Some(widths[i]))
    }
  }
  state
}

///|
/// The number in a cell: `"1,200"`, `"$9.50"`, `"64%"`, `"-3"`.
pub fn cell_number(text : String) -> Double? {
  let buf = StringBuilder()
  for c in text.trim() {
    match c {
      ',' | ' ' | '$' | '€' | '£' | '¥' | '%' => ()
      _ => buf.write_char(c)
    }
  }
  let raw = buf.to_string()
  if raw.is_empty() {
    return None
  }
  Some(@string.parse_double(raw)) catch {
    _ => None
  }
}

///|
/// Order of two cells: numbers by value, everything else alphabetically
/// without regard to case (`String::compare` puts shorter strings first).
/// Empty cells come last.
pub fn compare_cells(a : String, b : String) -> Int32 {
  match (a.is_empty(), b.is_empty()) {
    (true, true) => return 0
    (true, false) => return 1
    (false, true) => return -1
    _ => ()
  }
  match (cell_number(a), cell_number(b)) {
    (Some(x), Some(y)) => x.compare(y)
    _ => {
      let ci = a.to_lower().lexical_compare(b.to_lower())
      if ci != 0 {
        ci
      } else {
        a.lexical_compare(b)
      }
    }
  }
}

///|
fn cell_at(row : DataTableRow, index : Int32) -> String {
  if index < row.cells.length() {
    row.cells[index]
  } else {
    ""
  }
}

///|
/// The filters as cell tests; `skip` leaves out the one of that column.
fn TableState::tests(
  self : TableState,
  specs : ArrayView[ColumnSpec],
  skip~ : String = "",
) -> (DataTableRow) -> Bool {
  let checks : Array[(Int32, (String) -> Bool)] = []
  for key, filter in self.filters {
    if key == skip {
      continue
    }
    guard specs.search_by(fn(s) { s.key == key }) is Some(i) else { continue }
    let pass : (String) -> Bool = match filter {
      Contains(text) => {
        let needle = text.trim().to_owned().to_lower()
        fn(cell) { cell.to_lower().contains(needle) }
      }
      OneOf(values) => fn(cell) { values.contains(cell) }
      Between(from, to) =>
        fn(cell) {
          match cell_number(cell) {
            Some(n) =>
              !(from is Some(lo) && n < lo) && !(to is Some(hi) && n > hi)
            None => false
          }
        }
    }
    checks.push((i, pass))
  }
  let needle = self.search.trim().to_owned().to_lower()
  fn(row) {
    checks.iter().all(fn(c) { (c.1)(cell_at(row, c.0)) }) &&
    (
      needle.is_empty() ||
      row.cells.iter().any(fn(cell) { cell.to_lower().contains(needle) })
    )
  }
}

///|
/// The values of a column with how many rows have them, for its filter: the
/// `choices` of its spec in their order, or else what is in the rows. The other
/// filters count, its own does not.
pub fn TableState::choices(
  self : TableState,
  specs : ArrayView[ColumnSpec],
  rows : ArrayView[DataTableRow],
  key : String,
) -> Array[(String, Int32)] {
  guard specs.search_by(fn(s) { s.key == key }) is Some(at) else { return [] }
  let pass = self.tests(specs, skip=key)
  let given = specs[at].choices
  let counts : Map[String, Int32] = Map([])
  for value in given {
    counts[value] = 0
  }
  for row in rows {
    let cell = cell_at(row, at)
    if !given.is_empty() && !counts.contains(cell) {
      continue
    }
    let n = counts.get(cell).unwrap_or(0)
    counts[cell] = if pass(row) { n + 1 } else { n }
  }
  let out = counts.to_array()
  if !given.is_empty() {
    return out
  }
  out.sort_by(fn(a, b) { compare_cells(a.0, b.0) })
  out
}

///|
/// What a table shows from top to bottom.
#derive(Eq, Debug)
pub(all) enum TableLine {
  /// The head of a group: its value, the ids of all its rows, whether it is open.
  GroupLine(String, Array[String], Bool)
  /// A row, by its place in `TableView::rows`.
  RowLine(Int32)
  /// The detail of the row above.
  DetailLine(Int32)
}

///|
/// The rows to show.
#derive(Eq, Debug)
pub(all) struct TableView {
  /// Of this page, without those in closed groups.
  rows : Array[DataTableRow]
  /// The same with group heads and details in between.
  lines : Array[TableLine]
  /// How many passed the filters, on all pages.
  total : Int32
  page : Int32
  pages : Int32
}

///|
/// The rows that pass the filters, sorted. Rows that are equal keep their order.
fn TableState::arranged(
  self : TableState,
  specs : ArrayView[ColumnSpec],
  rows : Array[DataTableRow],
) -> Array[DataTableRow] {
  let kept = if self.is_filtered() {
    let pass = self.tests(specs)
    rows.filter(pass)
  } else {
    rows
  }
  let by : Array[(Int32, Bool)] = []
  let rule = fn(key : String, dir : SortDir?) {
    if specs.search_by(fn(s) { s.key == key }) is Some(i) {
      by.push((i, dir == Some(Desc)))
    }
  }
  // Groups come first, in the direction their column is sorted by.
  if self.group_by is Some(key) {
    rule(key, self.sort_of(key))
  }
  for entry in self.sort {
    if self.group_by != Some(entry.0) {
      rule(entry.0, Some(entry.1))
    }
  }
  if by.is_empty() {
    return kept
  }
  let marked = kept.mapi(fn(i, row) { (i, row) })
  marked.sort_by(fn(a, b) {
    for rule in by {
      let x = cell_at(a.1, rule.0)
      let y = cell_at(b.1, rule.0)
      let c = compare_cells(x, y)
      if c != 0 {
        // Empty cells stay at the end either way.
        return if rule.1 && !x.is_empty() && !y.is_empty() { -c } else { c }
      }
    }
    a.0.compare(b.0)
  })
  marked.map(fn(m) { m.1 })
}

///|
/// Filter, sort, group and cut out the page. The heads of groups count as lines
/// of a page, the rows of closed ones do not; a page that starts within a group
/// repeats its head. `manual`: the rows come sorted, filtered and paged from the
/// app, and those of a group one after the other.
pub fn TableState::view(
  self : TableState,
  specs : ArrayView[ColumnSpec],
  rows : Array[DataTableRow],
  manual~ : Bool = false,
) -> TableView {
  let sorted = if manual { rows } else { self.arranged(specs, rows) }
  let total = sorted.length()
  // Rows by their place in `sorted`, group heads as (value, ids, open).
  let heads : Array[(String, Array[String], Bool)] = []
  let items : Array[(Int32, Int32)] = []
  let column = self.group_by.bind(fn(key) {
    specs.search_by(fn(s) { s.key == key })
  })
  match column {
    None =>
      for i in 0..<total {
        items.push((-1, i))
      }
    Some(at) =>
      for i, row in sorted {
        let value = cell_at(row, at)
        if !(heads.last() is Some(head) && head.0 == value) {
          items.push((heads.length(), -1))
          heads.push((value, [], !self.closed.contains(value)))
        }
        let head = heads[heads.length() - 1]
        head.1.push(row.id)
        if head.2 {
          items.push((heads.length() - 1, i))
        }
      }
  }
  let count = items.length()
  let (page, pages, from, to) = if manual || self.page_size <= 0 {
    (0, 1, 0, count)
  } else {
    let pages = ((count + self.page_size - 1) / self.page_size).max(1)
    let page = self.page.min(pages - 1).max(0)
    let from = page * self.page_size
    (page, pages, from, (from + self.page_size).min(count))
  }
  let shown : Array[DataTableRow] = []
  let lines : Array[TableLine] = []
  let head_line = fn(g : Int32) {
    let (value, ids, open) = heads[g]
    lines.push(GroupLine(value, ids, open))
  }
  if from < to && items[from] is (g, i) && g >= 0 && i >= 0 {
    head_line(g)
  }
  for at in from..<to {
    let (g, i) = items[at]
    if i < 0 {
      head_line(g)
      continue
    }
    lines.push(RowLine(shown.length()))
    if !self.expanded.is_empty() && self.expanded.contains(sorted[i].id) {
      lines.push(DetailLine(shown.length()))
    }
    shown.push(sorted[i])
  }
  { rows: shown, lines, total, page, pages, }
}

///|
/// These rows as text for a spreadsheet: a line for each, tabs between the
/// visible columns. In the order of the table; those it does not show follow.
pub fn TableState::copy_text(
  self : TableState,
  specs : ArrayView[ColumnSpec],
  rows : Array[DataTableRow],
  ids : ArrayView[String],
  manual~ : Bool = false,
) -> String {
  let wanted : Map[String, Bool] = Map([])
  for id in ids {
    wanted[id] = true
  }
  let columns = self.columns(specs)
  let buf = StringBuilder()
  let write = fn(from : Array[DataTableRow]) {
    for row in from {
      guard wanted.contains(row.id) else { continue }
      wanted.remove(row.id)
      if !buf.is_empty() {
        buf.write_char('\n')
      }
      for i, c in columns {
        if i > 0 {
          buf.write_char('\t')
        }
        buf.write_string(copied_cell(cell_at(row, c.index)))
      }
    }
  }
  write(if manual { rows } else { self.arranged(specs, rows) })
  write(rows)
  buf.to_string()
}

///|
/// Quoted, as spreadsheets do it, when it would break the line.
fn copied_cell(text : String) -> String {
  if !text.iter().any(fn(c) { c is ('\t' | '\n' | '\r' | '"') }) {
    return text
  }
  "\"" + text.replace_all(old="\"", new="\"\"") + "\""
}

///|
/// About how wide `text` is at the 12 px of a table cell. Cells are never
/// measured: most of them are not on screen.
fn text_width(text : String) -> Double {
  let mut w = 0.0
  for c in text {
    w += match c {
      'i'
      | 'j'
      | 'l'
      | 't'
      | 'f'
      | 'r'
      | 'I'
      | ' '
      | '.'
      | ','
      | ':'
      | '\''
      | '|' => 4.0
      'm' | 'w' | 'M' | 'W' | '@' | '%' => 10.5
      'A'..<='Z' | '0'..<='9' => 7.9
      _ => if c.to_int() >= 0x2E80 { 12.0 } else { 6.8 }
    }
  }
  w
}

///|
/// The width that shows the header and every cell of a column.
pub fn fit_column_width(
  column : TableColumn,
  rows : ArrayView[DataTableRow],
) -> Double {
  let button = if column.spec.filter == NoFilter { 0.0 } else { 28.0 }
  let mut w = text_width(column.spec.label) * 1.06 + 17.0 + button
  for row in rows {
    w = w.max(text_width(cell_at(row, column.index)))
  }
  clamp_col_width(column.spec, (w + 26.0).ceil())
}
