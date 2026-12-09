///|
/// `Table` and its parts: a static table of the app's own rows and cells
/// with a table's semantics for screen readers and no look of its own. For many rows, sorting
/// selection and resizing, `DataTable` is the table; these parts lay out a
/// few rows the app writes as children. Roots are never focus stops.

///|
pub(all) struct TableProps {
  /// What screen readers call the table. A `TableCaption` is content the
  /// app shows, not the table's name.
  accessibility_label : Prop[String?]
}

///|
pub(all) struct Table {
  mark : Unit
}

///|
pub fn Table::new() -> Table {
  { mark: (), }
}

///|
pub fn Table::component_spec() -> ComponentSpec {
  {
    name: "element::Table",
    js_name: "Table",
    props: [
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [],
  }
}

///|
pub fn Table::view(props : TableProps, cx : Scope) -> Element {
  Element::new(cx)
  .role(@core.AX_ROLE_TABLE)
  .optional_accessibility_label(props.accessibility_label)
  .focusable(() => false)
  .slot("children")
}

///|
pub fn Table::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Table::new())
}

///|
pub impl Component for Table with fn spec() -> ComponentSpec {
  Table::component_spec()
}

///|
pub impl Component for Table with fn view(props : Props, cx : Scope) -> Element {
  Table::view(
    { accessibility_label: props.string_prop("accessibilityLabel"), },
    cx,
  )
}

///|
/// The header group of a `Table`: the rows of column headers.

///|
pub(all) struct TableHeader {
  mark : Unit
}

///|
pub fn TableHeader::new() -> TableHeader {
  { mark: (), }
}

///|
pub fn TableHeader::component_spec() -> ComponentSpec {
  {
    name: "element::TableHeader",
    js_name: "TableHeader",
    props: [PropSpec::slot("children")],
    events: [],
  }
}

///|
pub fn TableHeader::view(cx : Scope) -> Element {
  Element::new(cx)
  .role(@core.AX_ROLE_ROW_GROUP)
  .focusable(() => false)
  .slot("children")
}

///|
pub fn TableHeader::register(reg : Registry) -> Result[Unit, String] {
  reg.register(TableHeader::new())
}

///|
pub impl Component for TableHeader with fn spec() -> ComponentSpec {
  TableHeader::component_spec()
}

///|
pub impl Component for TableHeader with fn view(props : Props, cx : Scope) -> Element {
  let _ = props
  TableHeader::view(cx)
}

///|
/// The body group of a `Table`: its rows of data.

///|
pub(all) struct TableBody {
  mark : Unit
}

///|
pub fn TableBody::new() -> TableBody {
  { mark: (), }
}

///|
pub fn TableBody::component_spec() -> ComponentSpec {
  {
    name: "element::TableBody",
    js_name: "TableBody",
    props: [PropSpec::slot("children")],
    events: [],
  }
}

///|
pub fn TableBody::view(cx : Scope) -> Element {
  Element::new(cx)
  .role(@core.AX_ROLE_ROW_GROUP)
  .focusable(() => false)
  .slot("children")
}

///|
pub fn TableBody::register(reg : Registry) -> Result[Unit, String] {
  reg.register(TableBody::new())
}

///|
pub impl Component for TableBody with fn spec() -> ComponentSpec {
  TableBody::component_spec()
}

///|
pub impl Component for TableBody with fn view(props : Props, cx : Scope) -> Element {
  let _ = props
  TableBody::view(cx)
}

///|
/// The footer group of a `Table`: totals, a summary row.

///|
pub(all) struct TableFooter {
  mark : Unit
}

///|
pub fn TableFooter::new() -> TableFooter {
  { mark: (), }
}

///|
pub fn TableFooter::component_spec() -> ComponentSpec {
  {
    name: "element::TableFooter",
    js_name: "TableFooter",
    props: [PropSpec::slot("children")],
    events: [],
  }
}

///|
pub fn TableFooter::view(cx : Scope) -> Element {
  Element::new(cx)
  .role(@core.AX_ROLE_ROW_GROUP)
  .focusable(() => false)
  .slot("children")
}

///|
pub fn TableFooter::register(reg : Registry) -> Result[Unit, String] {
  reg.register(TableFooter::new())
}

///|
pub impl Component for TableFooter with fn spec() -> ComponentSpec {
  TableFooter::component_spec()
}

///|
pub impl Component for TableFooter with fn view(props : Props, cx : Scope) -> Element {
  let _ = props
  TableFooter::view(cx)
}

///|
/// A row of a `Table`: its cells side by side.

///|
pub(all) struct TableRow {
  mark : Unit
}

///|
pub fn TableRow::new() -> TableRow {
  { mark: (), }
}

///|
pub fn TableRow::component_spec() -> ComponentSpec {
  {
    name: "element::TableRow",
    js_name: "TableRow",
    props: [PropSpec::slot("children")],
    events: [],
  }
}

///|
pub fn TableRow::view(cx : Scope) -> Element {
  Element::new(cx)
  .role(@core.AX_ROLE_ROW)
  .focusable(() => false)
  .slot("children")
}

///|
pub fn TableRow::register(reg : Registry) -> Result[Unit, String] {
  reg.register(TableRow::new())
}

///|
pub impl Component for TableRow with fn spec() -> ComponentSpec {
  TableRow::component_spec()
}

///|
pub impl Component for TableRow with fn view(props : Props, cx : Scope) -> Element {
  let _ = props
  TableRow::view(cx)
}

///|
/// A column's header cell, in a `TableHeader`'s row.

///|
pub(all) struct TableHead {
  mark : Unit
}

///|
pub fn TableHead::new() -> TableHead {
  { mark: (), }
}

///|
pub fn TableHead::component_spec() -> ComponentSpec {
  {
    name: "element::TableHead",
    js_name: "TableHead",
    props: [PropSpec::slot("children")],
    events: [],
  }
}

///|
pub fn TableHead::view(cx : Scope) -> Element {
  Element::new(cx)
  .role(@core.AX_ROLE_COLUMN_HEADER)
  .focusable(() => false)
  .slot("children")
}

///|
pub fn TableHead::register(reg : Registry) -> Result[Unit, String] {
  reg.register(TableHead::new())
}

///|
pub impl Component for TableHead with fn spec() -> ComponentSpec {
  TableHead::component_spec()
}

///|
pub impl Component for TableHead with fn view(props : Props, cx : Scope) -> Element {
  let _ = props
  TableHead::view(cx)
}

///|
/// A cell of a `TableRow`.

///|
pub(all) struct TableCell {
  mark : Unit
}

///|
pub fn TableCell::new() -> TableCell {
  { mark: (), }
}

///|
pub fn TableCell::component_spec() -> ComponentSpec {
  {
    name: "element::TableCell",
    js_name: "TableCell",
    props: [PropSpec::slot("children")],
    events: [],
  }
}

///|
pub fn TableCell::view(cx : Scope) -> Element {
  Element::new(cx)
  .role(@core.AX_ROLE_CELL)
  .focusable(() => false)
  .slot("children")
}

///|
pub fn TableCell::register(reg : Registry) -> Result[Unit, String] {
  reg.register(TableCell::new())
}

///|
pub impl Component for TableCell with fn spec() -> ComponentSpec {
  TableCell::component_spec()
}

///|
pub impl Component for TableCell with fn view(props : Props, cx : Scope) -> Element {
  let _ = props
  TableCell::view(cx)
}

///|
/// The caption of a `Table`: content the app shows about it (a title, a
/// note under it).

///|
pub(all) struct TableCaption {
  mark : Unit
}

///|
pub fn TableCaption::new() -> TableCaption {
  { mark: (), }
}

///|
pub fn TableCaption::component_spec() -> ComponentSpec {
  {
    name: "element::TableCaption",
    js_name: "TableCaption",
    props: [PropSpec::slot("children")],
    events: [],
  }
}

///|
pub fn TableCaption::view(cx : Scope) -> Element {
  Element::new(cx)
  .role(@core.AX_ROLE_NONE)
  .focusable(() => false)
  .slot("children")
}

///|
pub fn TableCaption::register(reg : Registry) -> Result[Unit, String] {
  reg.register(TableCaption::new())
}

///|
pub impl Component for TableCaption with fn spec() -> ComponentSpec {
  TableCaption::component_spec()
}

///|
pub impl Component for TableCaption with fn view(props : Props, cx : Scope) -> Element {
  let _ = props
  TableCaption::view(cx)
}
