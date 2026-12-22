///|
fn people_specs() -> Array[@state.ColumnSpec] {
  [
    @state.ColumnSpec::new("name", "Name", width=100.0, pin=@state.Left),
    @state.ColumnSpec::new("team", "Team", width=100.0, filter=@state.ByChoice),
    @state.ColumnSpec::new("pay", "Pay", width=100.0, filter=@state.ByNumber),
    @state.ColumnSpec::new(
      "act",
      "",
      width=40.0,
      min_width=40.0,
      pin=@state.Right,
    ),
  ]
}

///|
fn people() -> Array[@state.DataTableRow] {
  [
    ("1", "Ada", "Core", "$1,200"),
    ("2", "Bo", "Web", "$900"),
    ("3", "Cy", "Core", ""),
    ("4", "Di", "Web", "$1,200"),
    ("5", "Ed", "Ops", "$15"),
  ].map(fn(p) { @state.DataTableRow::new(p.0, [p.1, p.2, p.3, ""]) })
}

///|
fn shown(state : @state.TableState) -> Array[String] {
  state.view(people_specs(), people()).rows.map(fn(r) { r.id })
}

///|
test "TableState: sort by one column, then another" {
  let s = @state.TableState::new()
  assert_eq(shown(s), ["1", "2", "3", "4", "5"])
  let s = s.toggle_sort("pay")
  // By value, equal ones in their order, the empty one last.
  assert_eq(shown(s), ["5", "2", "1", "4", "3"])
  let s = s.toggle_sort("pay")
  assert_eq(shown(s), ["1", "4", "2", "5", "3"])
  assert_eq(s.toggle_sort("pay").sort, [])
  let s = @state.TableState::new()
    .toggle_sort("team")
    .toggle_sort("name", add=true)
    .toggle_sort("name", add=true)
  assert_eq(shown(s), ["3", "1", "5", "4", "2"])
  assert_eq(s.toggle_sort("name").sort, [])
}

///|
test "TableState: filters, search and their counts" {
  let s = @state.TableState::new()
  let core = s.toggle_choice("team", "Core")
  assert_eq(shown(core), ["1", "3"])
  assert_eq(shown(core.toggle_choice("team", "Ops")), ["1", "3", "5"])
  assert_false(core.toggle_choice("team", "Core").is_filtered())
  let rich = s.filter_by("pay", Some(Between(Some(900.0), None)))
  assert_eq(shown(rich), ["1", "2", "4"])
  // Its own filter does not count, the others do.
  assert_eq(
    rich.toggle_choice("team", "Core").choices(people_specs(), people(), "team"),
    [("Core", 1), ("Ops", 0), ("Web", 2)],
  )
  assert_eq(shown(rich.search_for(" wEb ")), ["2", "4"])
  assert_eq(shown(rich.search_for("web").clear_filters()).length(), 5)
}

///|
test "TableState: pages" {
  let s = @state.TableState::new(page_size=2)
  let last = s.go_to(9).view(people_specs(), people())
  assert_eq((last.page, last.pages, last.total), (2, 3, 5))
  assert_eq(last.rows.map(fn(r) { r.id }), ["5"])
  // What changes the rows goes back to the first page.
  assert_eq(s.go_to(2).search_for("a").page, 0)
  assert_eq(s.go_to(2).toggle_sort("name").page, 0)
}

///|
test "TableState: hide, pin, move and resize columns" {
  let specs = people_specs()
  let keys = fn(s : @state.TableState) {
    s.columns(specs).map(fn(c) { c.spec.key })
  }
  let s = @state.TableState::new()
  assert_eq(keys(s), ["name", "team", "pay", "act"])
  assert_eq(keys(s.toggle_hidden("team")), ["name", "pay", "act"])
  assert_eq(keys(s.pin("pay", Left)), ["name", "pay", "team", "act"])
  assert_eq(keys(s.move_column(specs, "pay", "team")), [
    "name", "pay", "team", "act",
  ])
  // Not across zones.
  assert_eq(s.move_column(specs, "pay", "name"), s)
  // The two in the center share what is left.
  let cols = s.columns(specs)
  let widths = @state.column_widths(cols, 440.0)
  assert_eq(widths, [100.0, 150.0, 150.0, 40.0])
  let held = s.hold_widths(cols, widths, "team").set_width("team", Some(180.0))
  assert_eq(@state.column_widths(held.columns(specs), 440.0), [
    100.0, 180.0, 120.0, 40.0,
  ])
  // Not narrower than allowed.
  assert_eq(s.set_width("team", Some(3.0)).columns(specs)[1].width, 48.0)
}

///|
test "IdSelection: the box in the header" {
  let page = ["a", "b"]
  let s = @state.IdSelection::only("z").toggle_all(page)
  assert_eq(s.ids, ["z", "a", "b"])
  assert_eq(s.toggle_all(page).ids, ["z"])
  // Command on this page keeps what is chosen on another.
  assert_eq(s.pick(page, "a", toggle=true).ids, ["z", "b"])
}

///|
test "table cells sort alphabetically, numbers by value" {
  assert_true(@state.compare_cells("Core", "Pro") < 0)
  assert_true(@state.compare_cells("DataTable", "TreeView") < 0)
  assert_true(@state.compare_cells("9", "10") < 0)
  assert_true(@state.compare_cells("apple", "Banana") < 0)
  assert_eq(@state.compare_cells("x", "x"), 0)
}

///|
fn lines_of(state : @state.TableState) -> Array[String] {
  let view = state.view(people_specs(), people())
  view.lines.map(fn(line) {
    match line {
      GroupLine(value, ids, open) => "\{value} \{ids.length()} \{open}"
      RowLine(i) => view.rows[i].id
      DetailLine(i) => "detail " + view.rows[i].id
    }
  })
}

///|
test "TableState: groups, closed ones, and the direction of their column" {
  let s = @state.TableState::new().group_rows(Some("team"))
  assert_eq(lines_of(s), [
    "Core 2 true", "1", "3", "Ops 1 true", "5", "Web 2 true", "2", "4",
  ])
  let shut = s.toggle_group("Core")
  assert_eq(shown(shut), ["5", "2", "4"])
  assert_eq(shut.view(people_specs(), people()).total, 5)
  assert_eq(shut.toggle_group("Core"), s)
  // The groups follow their own column, the rows the others.
  let s = s.sort_by("name", Some(Desc)).toggle_sort("team", add=true)
  assert_eq(shown(s.toggle_sort("team", add=true)), ["4", "2", "5", "3", "1"])
  assert_eq(
    shown(s.group_rows(None).sort_by("team", None)),
    shown(@state.TableState::new()),
  )
}

///|
test "TableState: a page that starts within a group repeats its head" {
  let s = @state.TableState::new(page_size=4, group_by=Some("team"))
  assert_eq(lines_of(s), ["Core 2 true", "1", "3", "Ops 1 true"])
  assert_eq(lines_of(s.go_to(1)), ["Ops 1 true", "5", "Web 2 true", "2", "4"])
  assert_eq(s.view(people_specs(), people()).pages, 2)
}

///|
test "TableState: details follow their row" {
  let s = @state.TableState::new().toggle_expanded("2")
  assert_eq(lines_of(s), ["1", "2", "detail 2", "3", "4", "5"])
  assert_eq(s.toggle_expanded("2"), @state.TableState::new())
}

///|
test "TableState: rows as text, the visible columns in their order" {
  let s = @state.TableState::new(hidden=["act"]).sort_by("name", Some(Desc))
  let copy = fn(s : @state.TableState, ids : Array[String]) {
    s.copy_text(people_specs(), people(), ids)
  }
  assert_eq(copy(s, ["1", "2"]), "Bo\tWeb\t$900\nAda\tCore\t$1,200")
  // Chosen rows that a filter hides are still chosen.
  assert_eq(
    copy(s.search_for("bo"), ["1", "2"]),
    "Bo\tWeb\t$900\nAda\tCore\t$1,200",
  )
  assert_eq(copy(s, []), "")
  let odd = [@state.DataTableRow::new("x", ["a\"b", "c\td", "e", ""])]
  assert_eq(s.copy_text(people_specs(), odd, ["x"]), "\"a\"\"b\"\t\"c\td\"\te")
}
