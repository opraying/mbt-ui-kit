///|
/// Twelve people; the state is the test's.
fn full_table(
  state : @Ui.Signal[@behaviors.TableState],
  ids : @Ui.Signal[Array[String]],
  height? : Double,
  count~ : Int32 = 12,
  details~ : Bool = false,
) -> @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] {
  let columns = @behaviors.TableColumns::new([
    @behaviors.ColumnSpec::new("name", "Name", pin=Left, filter=ByText),
    @behaviors.ColumnSpec::new("team", "Team", filter=ByChoice),
    @behaviors.ColumnSpec::new("pay", "Pay", filter=ByNumber, align=AlignEnd),
  ])
  let rows = Array::makei(count, fn(i) {
    @behaviors.DataTableRow::new("r\{i}", [
      "Person \{i}",
      if i % 3 == 0 {
        "Core"
      } else {
        "Web"
      },
      "\{i * 100}",
    ])
  })
  @Ui.UiComp::make(
    "Table",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.data_table(
        table_columns=columns,
        rows~,
        state=@Ui.Bind::signal(state),
        selected_ids=@Ui.Bind::signal(ids),
        checkboxes=true,
        toolbar=true,
        viewport_height?=height,
        cell=fn(row, key) {
          if key == "team" && row.id == "r0" {
            Some(
              @Ui.ViewBuilder::make("ui:label")
              .prop_str("text", "custom team")
              .text_child("custom team"),
            )
          } else {
            None
          }
        },
        detail?=if !details {
          None
        } else {
          Some(fn(row : @behaviors.DataTableRow) {
            if row.id == "r2" {
              None
            } else {
              Some(
                @Ui.ViewBuilder::make("ui:label")
                .prop_str("text", "about " + row.id)
                .text_child("about " + row.id),
              )
            }
          })
        },
        testid="t",
      )
    },
  )
}

///|
async test "data_table: checkboxes, pages, filters and search" {
  let state = @Ui.owned_signal(@behaviors.TableState::new(page_size=5))
  let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal([])
  let root = @UiTesting.mount_test_root(full_table(state, ids), ())
  root.settle()
  let at = fn(id : String) { @UiTesting.Locator::test_id("t-" + id) }
  let click = async fn(id : String) {
    root.fire(at(id), "click")
    root.settle()
  }
  assert_true(root.html().contains("0 of 12 selected"))
  assert_true(root.html().contains("custom team"))
  // A box adds its row without choosing it alone; the row is not clicked too.
  click("check-r1")
  click("check-r3")
  assert_eq(ids.peek(), ["r1", "r3"])
  assert_true(root.html().contains("aria-checked=\"mixed\""))
  click("check-all")
  assert_eq(ids.peek().length(), 5)
  assert_false(root.html().contains("aria-checked=\"mixed\""))
  // The next page has rows of its own.
  root.fire(@UiTesting.Locator::test_id("t-pages-next"), "click")
  root.settle()
  assert_eq(state.peek().page, 1)
  assert_true(root.html().contains("t-row-r5"))
  click("check-all")
  assert_eq(ids.peek().length(), 10)
  click("check-all")
  assert_eq(ids.peek(), ["r0", "r1", "r2", "r3", "r4"])
  // The filter of a column: its values with their counts.
  assert_false(root.html().contains("t-filter-team"))
  click("filter-button-team")
  assert_true(root.html().contains("t-filter-team-Core"))
  click("filter-team-Core")
  assert_eq(state.peek().filters.get("team"), Some(OneOf(["Core"])))
  assert_eq(state.peek().page, 0)
  assert_true(root.html().contains("5 of 4 selected"))
  root.fire_value(at("search"), "input", "person 9")
  root.settle()
  assert_true(root.html().contains("t-row-r9"))
  assert_false(root.html().contains("t-row-r6"))
  root.fire_value(at("search"), "input", "nobody")
  root.settle()
  assert_true(root.html().contains("No rows match."))
  click("empty-clear")
  assert_false(state.peek().is_filtered())
  assert_true(root.html().contains("t-row-r4"))
  root.dispose()
}

///|
async test "data_table: sort by two columns, column menu, moving and resizing" {
  let state = @Ui.owned_signal(@behaviors.TableState::new())
  let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal([])
  let root = @UiTesting.mount_test_root(full_table(state, ids), ())
  root.settle()
  let at = fn(id : String) { @UiTesting.Locator::test_id("t-" + id) }
  let fire = async fn(id : String, event : String, value : String) {
    root.fire_value(at(id), event, value)
    root.settle()
  }
  fire("col-team", "click", "")
  root.fire_payload(
    at("col-pay"),
    "click",
    @Ui.DomEventPayload::make(shift_key=true),
  )
  root.settle()
  assert_eq(state.peek().sort, [("team", Asc), ("pay", Asc)])
  // 600 px: 40 for the boxes, 140 for the name, the others share 418.
  root.fire_value(@UiTesting.Locator::test_id("t"), "layout", "0,0,600,300")
  root.settle()
  fire("resize-team", "pan_start", "0,0,0,0,0,0")
  fire("resize-team", "pan_move", "0,0,0,0,31,0")
  // On the way the cells follow; the state learns of it at the end.
  assert_eq(state.peek().widths.get("team"), Some(209.0))
  assert_eq(root.html().split("ui_prop:width=\"240\"").count(), 14)
  fire("resize-team", "pan_end", "0,0,0,0,31,0")
  assert_eq(state.peek().widths.get("team"), Some(240.0))
  // Given up, it is as wide as before.
  fire("resize-team", "pan_start", "0,0,0,0,0,0")
  fire("resize-team", "pan_move", "0,0,0,0,90,0")
  fire("resize-team", "pan_cancel", "0,0,0,0,90,0")
  assert_eq(state.peek().widths.get("team"), Some(240.0))
  // Team is dropped on Pay; the click that sorts is not part of it.
  fire("col-team", "pan_start", "0,0,0,0,0,0")
  fire("col-team", "pan_move", "0,0,0,0,220,0")
  fire("col-team", "pan_end", "0,0,0,0,220,0")
  assert_eq(state.peek().order, ["name", "pay", "team"])
  // Not into the pinned ones.
  fire("col-team", "pan_start", "0,0,0,0,0,0")
  fire("col-team", "pan_move", "0,0,0,0,-900,0")
  fire("col-team", "pan_end", "0,0,0,0,-900,0")
  assert_eq(state.peek().order, ["name", "team", "pay"])
  fire("resize-pay", "dblclick", "")
  assert_true(state.peek().widths.contains("pay"))
  fire("head-pay", "contextmenu", "5,6")
  assert_true(root.html().contains("Pin left"))
  root.dispose()
}

///|
async test "data_table: only the rows in view are mounted" {
  let state = @Ui.owned_signal(@behaviors.TableState::new())
  let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal([])
  let root = @UiTesting.mount_test_root(
    full_table(state, ids, height=360.0, count=5000),
    (),
  )
  root.settle()
  let mounted = fn() {
    root.html().split("data-slot=\"table-row\"").count() - 1
  }
  assert_true(mounted() < 40)
  assert_false(root.html().contains("t-row-r2500"))
  root.fire_value(@UiTesting.Locator::test_id("t-body"), "scroll", "0,90000")
  root.settle()
  assert_true(root.html().contains("t-row-r2500"))
  assert_true(mounted() < 40)
  // To the last row with the keyboard.
  root.fire_payload(
    @UiTesting.Locator::test_id("t"),
    "keydown",
    @Ui.DomEventPayload::make(key="End"),
  )
  root.settle()
  assert_eq(ids.peek(), ["r4999"])
  assert_true(root.html().contains("t-row-r4999"))
  root.dispose()
}

///|
async test "data_table: groups and details" {
  let state = @Ui.owned_signal(
    @behaviors.TableState::new(group_by=Some("team")),
  )
  let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal([])
  let root = @UiTesting.mount_test_root(
    full_table(state, ids, details=true),
    (),
  )
  root.settle()
  let click = async fn(id : String) {
    root.fire(@UiTesting.Locator::test_id("t-" + id), "click")
    root.settle()
  }
  assert_true(root.html().contains("t-group-Core"))
  // The box of a group chooses its rows without closing it.
  click("check-group-Core")
  assert_eq(ids.peek(), ["r0", "r3", "r6", "r9"])
  assert_true(root.html().contains("t-row-r0"))
  click("group-Core")
  assert_eq(state.peek().closed, ["Core"])
  assert_false(root.html().contains("t-row-r0"))
  assert_true(root.html().contains("t-row-r1"))
  // A row without a detail has no arrow.
  assert_false(root.html().contains("t-expand-r2\""))
  assert_false(root.html().contains("about r1"))
  click("expand-r1")
  assert_eq(state.peek().expanded, ["r1"])
  assert_true(root.html().contains("about r1"))
  // Opening it does not choose the row.
  assert_eq(ids.peek().length(), 4)
  click("expand-r1")
  assert_false(root.html().contains("t-detail-r1"))
  root.dispose()
}

///|
async test "data_table: Copy takes the chosen rows, Right opens a detail" {
  let state = @Ui.owned_signal(
    @behaviors.TableState::new(expanded=["r1"], hidden=["team"]),
  )
  let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal(["r3", "r1"])
  let root = @UiTesting.mount_test_root(
    full_table(state, ids, height=200.0, count=500, details=true),
    (),
  )
  root.settle()
  let table = @UiTesting.Locator::test_id("t")
  let ev = @Ui.DomEventPayload::make()
  root.fire_payload(table, "copy", ev)
  assert_eq(ev.copied_text(), Some("Person 1\t100\nPerson 3\t300"))
  assert_true(ev.is_default_prevented())
  assert_true(root.html().contains("t-detail-r1"))
  // Right opens the detail of the row chosen last, Left closes it.
  root.fire(@UiTesting.Locator::test_id("t-row-r0"), "click")
  root.settle()
  root.press_key(table, "ArrowRight")
  root.settle()
  assert_eq(state.peek().expanded, ["r1", "r0"])
  root.press_key(table, "ArrowLeft")
  root.settle()
  assert_eq(state.peek().expanded, ["r1"])
  // The rows are found below an open detail too.
  root.press_key(table, "End")
  root.settle()
  assert_true(root.html().contains("t-row-r499"))
  root.dispose()
}

///|
async test "data_table: the arrows stop at group heads, Left closes, Right opens" {
  let state = @Ui.owned_signal(
    @behaviors.TableState::new(group_by=Some("team")),
  )
  let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal([])
  let root = @UiTesting.mount_test_root(
    full_table(state, ids, height=200.0, count=600),
    (),
  )
  root.settle()
  let press = async fn(key : String) {
    root.press_key(@UiTesting.Locator::test_id("t"), key)
    root.settle()
  }
  // The head of Core, its first row, back, and shut.
  press("ArrowDown")
  assert_eq(ids.peek(), [])
  press("ArrowDown")
  assert_eq(ids.peek(), ["r0"])
  press("ArrowDown")
  assert_eq(ids.peek(), ["r3"])
  press("ArrowLeft")
  press("ArrowRight")
  assert_eq(ids.peek(), ["r0"])
  press("ArrowUp")
  press("ArrowLeft")
  assert_eq(state.peek().closed, ["Core"])
  // Shut, Left has nothing to do; Down goes to the next head.
  press("ArrowLeft")
  press("ArrowDown")
  press("ArrowLeft")
  assert_eq(state.peek().closed, ["Core", "Web"])
  press("ArrowRight")
  assert_eq(state.peek().closed, ["Core"])
  press("End")
  assert_eq(ids.peek(), ["r599"])
  assert_true(root.html().contains("t-row-r599"))
  // Far up to the head of its group.
  press("ArrowLeft")
  assert_true(root.html().contains("t-group-Web"))
  assert_false(root.html().contains("t-row-r599"))
  press("ArrowRight")
  assert_eq(ids.peek(), ["r1"])
  // Shift goes on choosing rows only.
  root.fire_payload(
    @UiTesting.Locator::test_id("t"),
    "keydown",
    @Ui.DomEventPayload::make(key="ArrowDown", shift_key=true),
  )
  root.settle()
  assert_eq(ids.peek(), ["r1", "r2"])
  root.dispose()
}

///|
async test "data_table: rows that come from the app page by page" {
  let state = @Ui.owned_signal(@behaviors.TableState::new(page_size=20))
  let loading = @Ui.owned_signal(true)
  let ids : @Ui.Signal[Array[String]] = @Ui.owned_signal([])
  let columns = @behaviors.TableColumns::new([
    @behaviors.ColumnSpec::new("name", "Name"),
    @behaviors.ColumnSpec::new("team", "Team", filter=ByChoice, choices=[
      "Web", "Core",
    ]),
  ])
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Manual",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.reactive_dyn(key="t", fn() {
        let now = state.get()
        let first = now.page * 20
        let rows = if loading.get() && now.page == 0 {
          []
        } else {
          Array::makei(20, fn(i) {
            @behaviors.DataTableRow::new("r\{first + i}", [
              "Person \{first + i}",
              "Core",
            ])
          })
        }
        @UiKitComponents.data_table(
          table_columns=columns,
          rows~,
          manual=true,
          total_rows=95,
          state=@Ui.Bind::signal(state),
          selected_ids=@Ui.Bind::signal(ids),
          checkboxes=true,
          scrolls=true,
          loading=loading.get(),
          testid="t",
        )
      })
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let click = async fn(id : String) {
    root.fire(@UiTesting.Locator::test_id("t-" + id), "click")
    root.settle()
  }
  // Nothing yet: grey lines, not "No rows".
  assert_true(root.html().contains("table-loading"))
  assert_false(root.html().contains("t-empty"))
  ignore(loading.set(false))
  root.settle()
  assert_false(root.html().contains("table-loading"))
  assert_true(root.html().contains("0 of 95 selected"))
  root.fire_value(
    @UiTesting.Locator::test_id("t-body"),
    "layout",
    "0,0,400,180",
  )
  root.settle()
  assert_true(root.html().contains("t-row-r0\""))
  assert_false(root.html().contains("t-row-r19\""))
  click("check-r2")
  // The rows are as the app gives them; what was chosen stays.
  root.fire(@UiTesting.Locator::test_id("t-pages-next"), "click")
  root.settle()
  assert_eq(state.peek().page, 1)
  assert_true(root.html().contains("t-row-r20\""))
  assert_true(root.html().contains("1 of 95 selected"))
  // Loading again keeps the rows, faded.
  assert_false(root.html().contains("opacity-50"))
  ignore(loading.set(true))
  root.settle()
  assert_true(root.html().contains("t-row-r20\""))
  assert_true(root.html().contains("opacity-50"))
  assert_true(root.html().contains("aria-busy=\"true\""))
  // The filter offers what the spec says, not what this page has.
  assert_eq(
    state.peek().choices(columns.specs, [], "team").map(fn(c) { c.0 }),
    ["Web", "Core"],
  )
  // The arrow keys go on in the new page.
  root.press_key(@UiTesting.Locator::test_id("t"), "Home")
  root.settle()
  assert_eq(ids.peek(), ["r20"])
  root.dispose()
}

///|
async test "table: editing cells" {
  let edits : Array[(String, String, String)] = []
  let rows = @Ui.owned_signal([
    @behaviors.DataTableRow::new("1", ["Ada", "Core", "10"]),
    @behaviors.DataTableRow::new("2", ["Bo", "Web", "20"]),
  ])
  let chosen = @Ui.owned_signal("")
  let columns = @behaviors.TableColumns::new([
    @behaviors.ColumnSpec::new("name", "Name", editable=true),
    @behaviors.ColumnSpec::new("team", "Team"),
    @behaviors.ColumnSpec::new("pay", "Pay", editable=true),
  ])
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Edit",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitComponents.data_table(
        table_columns=columns,
        rows_fn=fn() { rows.get() },
        selected_id=@Ui.Bind::signal(chosen),
        on_edit=fn(id, key, text) { edits.push((id, key, text)) },
        can_edit=fn(_, _, text) { text != "" },
        testid="e",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  let input = @UiTesting.Locator::test_id("e-edit")
  let open = fn() { root.html().contains("\"e-edit\"") }
  let type_in = async fn(text : String) {
    root.fire_value(input, "input", text)
    root.settle()
  }
  let press = async fn(key : String) {
    root.press_key(input, key)
    root.settle()
  }
  root.fire(@UiTesting.Locator::test_id("e-cell-1-name"), "dblclick")
  root.settle()
  assert_true(open())
  // Refused: it stays open, until the text is another.
  type_in("")
  press("Enter")
  assert_true(open())
  assert_true(root.html().contains("aria-invalid=\"true\""))
  type_in("Eve")
  assert_false(root.html().contains("aria-invalid=\"true\""))
  // Tab keeps it and goes to the next cell, over the one that is not editable.
  press("Tab")
  assert_eq(edits, [("1", "name", "Eve")])
  assert_true(root.html().contains("aria-label=\"Pay\""))
  // Nothing typed: nothing to tell. On to the next row.
  press("Tab")
  assert_eq(edits.length(), 1)
  assert_eq(chosen.peek(), "2")
  type_in("Zed")
  press("Escape")
  assert_false(open())
  assert_eq(edits.length(), 1)
  // Return on the chosen row.
  root.press_key(@UiTesting.Locator::test_id("e"), "Enter")
  root.settle()
  assert_true(open())
  type_in("Cy")
  root.fire(input, "blur")
  root.settle()
  assert_false(open())
  assert_eq(edits.last(), Some(("2", "name", "Cy")))
  root.dispose()
}
