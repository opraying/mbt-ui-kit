// =============================================================================
// DataTable
// =============================================================================

///|
pub(all) struct DataTableProps {
  columns : Array[(String, String)]
  rows : Array[@behaviors.DataTableRow]
  table_columns : @behaviors.TableColumns?
  rows_fn : (() -> Array[@behaviors.DataTableRow])?
  state : @Ui.Bind[@behaviors.TableState]?
  initial_state : @behaviors.TableState?
  manual : Bool
  total_rows : Int32?
  selected_id : @Ui.Bind[String]?
  initial_selected_id : String
  multiple : Bool
  checkboxes : Bool
  selected_ids : @Ui.Bind[Array[String]]?
  initial_selected_ids : Array[String]
  on_selection_change : ((Array[String]) -> Unit)?
  sort_column : @Ui.Bind[String]?
  initial_sort_column : String
  sort_dir : @Ui.Bind[String]?
  initial_sort_dir : String
  row_height : Double?
  viewport_height : Double?
  scrolls : Bool
  on_sort : ((String) -> Unit)?
  on_sort_dir : ((String?, @behaviors.SortDir?) -> Unit)?
  on_select : ((String) -> Unit)?
  on_row_click : ((Int32, @behaviors.DataTableRow) -> Unit)?
  row_menu : ((String) -> Array[@spec.Item])?
  on_row_menu : ((String, String) -> Unit)?
  cell : ((@behaviors.DataTableRow, String) -> @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]?)?
  on_edit : ((String, String, String) -> Unit)?
  can_edit : ((String, String, String) -> Bool)?
  detail : ((@behaviors.DataTableRow) -> @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]?)?
  detail_height : Double?
  toolbar : Bool
  footer : Bool
  page_sizes : Array[Int32]
  loading : Bool
  empty_text : String
  extra_class : String
  id : String
  testid : String
}

///|
pub let data_table_props_key : @Ui.SlotKey[DataTableProps] = @Ui.SlotKey::new()

///|
fn data_table_props_eq(a : DataTableProps, b : DataTableProps) -> Bool {
  // What a closure draws may have changed with the app's state.
  if a.rows_fn is Some(_) ||
    b.rows_fn is Some(_) ||
    a.cell is Some(_) ||
    b.cell is Some(_) ||
    a.detail is Some(_) ||
    b.detail is Some(_) {
    return false
  }
  let tc_eq = match (a.table_columns, b.table_columns) {
    (Some(x), Some(y)) => physical_equal(x, y)
    (None, None) => true
    _ => false
  }
  tc_eq &&
  a.columns == b.columns &&
  a.rows == b.rows &&
  same_bind(a.state, b.state) &&
  a.manual == b.manual &&
  a.total_rows == b.total_rows &&
  same_bind(a.selected_id, b.selected_id) &&
  a.initial_selected_id == b.initial_selected_id &&
  a.multiple == b.multiple &&
  a.checkboxes == b.checkboxes &&
  same_bind(a.selected_ids, b.selected_ids) &&
  a.initial_selected_ids == b.initial_selected_ids &&
  same_bind(a.sort_column, b.sort_column) &&
  a.initial_sort_column == b.initial_sort_column &&
  same_bind(a.sort_dir, b.sort_dir) &&
  a.initial_sort_dir == b.initial_sort_dir &&
  a.row_height == b.row_height &&
  a.viewport_height == b.viewport_height &&
  a.scrolls == b.scrolls &&
  a.toolbar == b.toolbar &&
  a.footer == b.footer &&
  a.page_sizes == b.page_sizes &&
  a.loading == b.loading &&
  (a.on_edit is Some(_)) == (b.on_edit is Some(_)) &&
  a.empty_text == b.empty_text &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
/// Height of a row in a table that scrolls, unless given.
const TABLE_ROW_HEIGHT : Double = 36.0

///|
/// Width of the checkbox column (`table.checkCell`).
const TABLE_CHECK_WIDTH : Double = 40.0

///|
/// Width of the column that opens the details.
const TABLE_EXPAND_WIDTH : Double = 32.0

///|
/// Height of a detail in a table that scrolls, unless given.
const TABLE_DETAIL_HEIGHT : Double = 120.0

///|
/// The numbers of a `scroll`, `layout` or `pan_*` event.
fn event_numbers(raw : String) -> Array[Double] {
  let out : Array[Double] = []
  for part in raw.split(",") {
    out.push(@string.parse_double(part) catch { _ => 0.0 })
  }
  out
}

///|
fn align_class(align : @behaviors.ColumnAlign) -> String {
  match align {
    AlignStart => "justify-start"
    AlignCenter => "justify-center"
    AlignEnd => "justify-end"
  }
}

///|
fn many(p : DataTableProps) -> Bool {
  p.multiple || p.checkboxes
}

///|
fn data_table_setup(
  _env : KitEnv,
  props_of : () -> DataTableProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, DataTableProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let init = props_of()
  let sel_int = graph.signal(init.initial_selected_id)
  let scol_int = graph.signal(init.initial_sort_column)
  let sdir_int = graph.signal(init.initial_sort_dir)
  let ids_int = graph.signal(init.initial_selected_ids)
  let state_int = graph.signal(
    init.initial_state.unwrap_or(@behaviors.TableState::new()),
  )
  // Without a `TableColumns` or a state the app sorts by itself.
  let app_sorts = fn(p : DataTableProps) {
    p.table_columns is None && p.state is None && p.initial_state is None
  }
  // `TableColumns` keeps a sort of its own that the app may set. A new one
  // (made in a view) takes over what the user chose.
  let model : Ref[@behaviors.TableColumns?] = Ref(None)
  let current = fn(p : DataTableProps, track : Bool) -> @behaviors.TableState {
    let cell = bound(p.state, state_int)
    let state = if track { cell.get() } else { cell.peek() }
    guard p.table_columns is Some(columns) && p.state is None else {
      return state
    }
    let ours = match state.sort {
      [first, ..] => Some(first)
      [] => None
    }
    let theirs = match (columns.sort_key, columns.sort_dir) {
      (Some(k), Some(d)) => Some((k, d))
      _ => None
    }
    let known = model.val is Some(m) && physical_equal(m, columns)
    if ours == theirs {
      model.val = Some(columns)
      return state
    }
    if known || (model.val is None && theirs is Some(_)) {
      model.val = Some(columns)
      return match theirs {
        Some((k, d)) => { ..state, sort: [(k, d)], }
        None => { ..state, sort: [], }
      }
    }
    model.val = Some(columns)
    match ours {
      Some((k, d)) => columns.set_sort(Some(k), Some(d))
      None => columns.set_sort(None, None)
    }
    state
  }
  let update = fn(next : @behaviors.TableState) {
    let p = props_of()
    let sort = current(p, false).sort
    let first : (String?, @behaviors.SortDir?) = match next.sort {
      [(k, d), ..] => (Some(k), Some(d))
      [] => (None, None)
    }
    if p.table_columns is Some(columns) {
      columns.set_sort(first.0, first.1)
    }
    bound(p.state, state_int).set(next)
    if sort != next.sort && p.on_sort_dir is Some(cb) {
      cb(first.0, first.1)
    }
  }
  let change = fn(f : (@behaviors.TableState) -> @behaviors.TableState) {
    update(f(current(props_of(), false)))
  }
  let picker = RowPicker::new(
    one=fn() { props_of().selected_id.unwrap_or(@Ui.Bind::signal(sel_int)) },
    some=fn() { props_of().selected_ids.unwrap_or(@Ui.Bind::signal(ids_int)) },
    many=fn() { many(props_of()) },
    on_change=fn(now) {
      let p = props_of()
      if p.on_select is Some(cb) && now.lead is Some(id) {
        cb(id)
      }
      if p.on_selection_change is Some(cb) {
        cb(now.ids)
      }
    },
  )
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        let (sort_column, sort_dir) = if app_sorts(p) {
          (
            bound(p.sort_column, scol_int).peek(),
            bound(p.sort_dir, sdir_int).peek(),
          )
        } else {
          match current(p, false).sort {
            [(k, Asc), ..] => (k, "asc")
            [(k, Desc), ..] => (k, "desc")
            [] => ("", "")
          }
        }
        Map([
          ("selected_id", Json::string(bound(p.selected_id, sel_int).peek())),
          (
            "selected_ids",
            Json::array(picker.peek().ids.map(fn(id) { Json::string(id) })),
          ),
          ("sort_column", Json::string(sort_column)),
          ("sort_dir", Json::string(sort_dir)),
        ])
      },
      invoke=fn(action, payload, _source) {
        match action {
          "select" =>
            match payload {
              String(row_id) => {
                picker.choose(@behaviors.IdSelection::only(row_id))
                Ok(Json::string(row_id))
              }
              _ => InvalidAction("select expects row id string")
            }
          _ => InvalidAction("unsupported DataTable action: " + action)
        }
      },
    ),
  )
  let popup = MenuPopup::new()
  let column_popup = MenuPopup::new()
  let filter_open = graph.signal("")
  // Inner width of the table, once laid out.
  let room = graph.signal(0.0)
  let scroll_x = graph.signal(0.0)
  // Which lines of a table that scrolls are mounted.
  let window = RowWindow::new()
  // A column in hand: resized or moved. The width goes into the state when it is
  // let go; on the way only what is as wide as the column hears of it.
  let resize_from = Ref(0.0)
  let resizing = graph.signal("")
  let resized_to = graph.signal(0.0)
  let turned_wide = graph.signal(0)
  let moving = graph.signal("")
  let drop_on = graph.signal("")
  let thumb_from = Ref(0.0)
  // The head of a group the keyboard is on, instead of a row; and whether keys
  // brought it there.
  let at_head : @Reactive.Signal[String?] = graph.signal(None)
  let head_by_key = Ref(false)
  let leave_head = fn() { ignore(at_head.set(None)) }
  // The cell being edited (row id, column key), what is typed, and whether it was
  // refused.
  let editing : @Reactive.Signal[(String, String)?] = @Reactive.Graph::default_graph().signal(
    None,
  )
  let draft = @Reactive.Graph::default_graph().signal("")
  let refused = @Reactive.Graph::default_graph().signal(false)
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let muted = env.palette().muted
    let eff_id = eff_testid(p.id, p.testid)
    let base = if eff_id.is_empty() { "kit-table" } else { eff_id }
    let tag = fn(name : String) -> String? {
      if eff_id.is_empty() {
        None
      } else {
        Some("\{eff_id}-\{name}")
      }
    }
    let part = fn(name : String, extra : String) {
      @skin.part_class(design, "table." + name, extra~)
    }
    let state = current(p, true)
    let specs = match p.table_columns {
      Some(columns) => columns.specs
      None => p.columns.map(fn(c) { @behaviors.ColumnSpec::new(c.0, c.1) })
    }
    let raw_rows = match p.rows_fn {
      Some(f) => f()
      None => p.rows
    }
    let manual = p.manual || app_sorts(p)
    let view = if manual {
      let total = p.total_rows.unwrap_or(raw_rows.length())
      let pages = if state.page_size > 0 {
        ((total + state.page_size - 1) / state.page_size).max(1)
      } else {
        1
      }
      {
        ..state.view(specs, raw_rows, manual=true),
        total,
        pages,
        page: state.page.min(pages - 1).max(0),
      }
    } else {
      state.view(specs, raw_rows)
    }
    let rows = view.rows
    let order = rows.map(fn(r) { r.id })
    let detail_of = fn(row : @behaviors.DataTableRow) {
      p.detail.bind(fn(f) { f(row) })
    }
    let lines = view.lines.filter(fn(line) {
      match line {
        DetailLine(i) => detail_of(rows[i]) is Some(_)
        _ => true
      }
    })
    let columns = state.columns(specs)
    let zone = fn(pin : @behaviors.ColumnPin) {
      columns.filter(fn(c) { c.pin == pin })
    }
    let sum = fn(cols : Array[@behaviors.TableColumn]) {
      cols.fold(init=0.0, fn(acc, c) { acc + c.width })
    }
    let left = zone(Left)
    let center = zone(Center)
    let right = zone(Right)
    // The checkbox and what opens the detail.
    let lead_width = (if p.checkboxes { TABLE_CHECK_WIDTH } else { 0.0 }) +
      (if p.detail is Some(_) { TABLE_EXPAND_WIDTH } else { 0.0 })
    let center_width = sum(center)
    let in_hand = resizing.get()
    let held = columns.iter().find_first(fn(c) { c.spec.key == in_hand })
    let grown = fn(pin : @behaviors.ColumnPin) -> Double {
      match held {
        Some(c) if c.pin == pin => resized_to.get() - c.width
        _ => 0.0
      }
    }
    let sides = sum(left) + sum(right) + lead_width
    let center_room = fn() {
      (room.get() - sides - grown(Left) - grown(Right)).max(0.0)
    }
    // How far the center can go; nothing is known before the first layout.
    let max_x = fn() {
      if room.get() <= 0.0 {
        0.0
      } else {
        (center_width + grown(Center) - center_room()).max(0.0)
      }
    }
    let scroll_by = fn(dx : Double) {
      ignore(
        scroll_x.set((scroll_x.peek().min(max_x()) + dx).max(0.0).min(max_x())),
      )
    }
    // Drawn again when that turns, not for every width on the way.
    ignore((room.get(), turned_wide.get()))
    let is_wide = fn() { graph.untrack(fn() { max_x() > 0.0 }) }
    let wide = is_wide()
    let widths_now = fn() {
      @behaviors.column_widths(columns, (room.peek() - lead_width).max(0.0))
    }
    let on_wheel = fn(ev : @Ui.DomEventPayload) -> Silent? {
      if ev.delta_x().abs() > ev.delta_y().abs() && max_x() > 0.0 {
        ev.mark_default_prevented()
        scroll_by(ev.delta_x())
      }
      None
    }
    // One line of cells: checkbox and expander, left, the center behind its window, right.
    let line = fn(
      lead : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]],
      cell : (@behaviors.TableColumn) -> @Ui.ViewNode[Silent, @Ui.NoEnv],
    ) -> Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] {
      let kids = lead.copy()
      let side = fn(
        name : String,
        cols : Array[@behaviors.TableColumn],
        edge : String,
      ) {
        if !cols.is_empty() {
          kids.push(
            slot_el(
              "ui:hstack",
              name,
              "h-full shrink-0 flex-row items-center" +
              (if wide { edge } else { "" }),
              key=name,
            ).children(cols.map(cell)),
          )
        }
      }
      side("table-left", left, " border-r border-border")
      kids.push(
        slot_el(
          "ui:hstack",
          "table-center",
          "flex-1 min-w-0 h-full flex-row overflow-hidden",
          key="table-center",
        ).children([
          slot_el(
            "ui:hstack", "table-strip", "h-full shrink-0 min-w-full flex-row items-center",
          )
          .dyn_attr("ui_prop:width", fn() {
            (center_width + grown(Center)).to_string()
          })
          .dyn_attr("ui_prop:translate_x", fn() {
            (-scroll_x.get().min(max_x())).to_string()
          })
          .children(center.map(cell)),
        ]),
      )
      side("table-right", right, " border-l border-border")
      kids
    }
    let sized = fn(
      b : @Ui.ViewBuilder[Silent, @Ui.NoEnv],
      c : @behaviors.TableColumn,
      cls : String,
    ) {
      let grow = if c.grow > 0.0 { " grow-[\{c.grow}]" } else { "" }
      let cls = "\{cls} shrink-0\{grow}"
      let b = b.class_name(cls).prop_str("class", cls)
      if c.spec.key == in_hand {
        b.dyn_attr("ui_prop:width", fn() { resized_to.get().to_string() })
      } else {
        b.prop_num("width", c.width)
      }
    }
    let check_box = fn(
      on : Bool,
      some : Bool,
      label : String,
      id : String?,
      press : (Bool) -> Unit,
    ) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      let word = if on {
        "checked"
      } else if some {
        "indeterminate"
      } else {
        "unchecked"
      }
      let mark : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = if on || some {
        [
          glyph_view(
            if on {
              Check
            } else {
              Minus
            },
            color=env.palette().on_accent,
            size=12,
            stroke=3.5,
          ),
        ]
      } else {
        []
      }
      slot_el(
        "ui:row_button",
        "table-check",
        part("checkCell", ""),
        role="checkbox",
        state=word,
        testid?=id,
        key="table-check",
      )
      .attr("aria-label", label)
      .attr(
        "aria-checked",
        if on {
          "true"
        } else if some {
          "mixed"
        } else {
          "false"
        },
      )
      .on_ex("click", fn(ev) {
        ev.stop_propagation()
        press(ev.shift_key())
        None
      })
      .children([
        slot_el(
          "ui:hstack",
          "checkbox-indicator",
          @skin.part_class(design, "checkbox.indicator"),
          state=word,
          checked=on || some,
        ).children(mark),
      ])
    }
    let field = fn(
      id : String,
      value : String,
      placeholder : String,
      extra : String,
      focus : Bool,
      set : (String) -> Unit,
    ) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      slot_el(
        "ui:text_field",
        "input-root",
        @skin.part_class(design, "input.root", extra~),
        role="textbox",
        testid=id,
        key=id,
      )
      .prop_bool("autofocus", focus)
      .prop_str("value", value)
      .prop_str("placeholder", placeholder)
      .attr("placeholder", placeholder)
      .on_ex("input", fn(ev) {
        set(ev.value())
        None
      })
      // The arrows move the caret here, not the row.
      .on_ex("keydown", fn(ev) {
        if ev.key() != "Escape" {
          ev.stop_propagation()
        }
        None
      })
      .children([])
    }
    let lead = fn(
      check : @Ui.ViewNode[Silent, @Ui.NoEnv]?,
      expand : @Ui.ViewNode[Silent, @Ui.NoEnv]?,
    ) -> Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] {
      let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      if p.checkboxes && check is Some(node) {
        kids.push(node)
      }
      if p.detail is Some(_) {
        kids.push(
          match expand {
            Some(node) => node
            None =>
              comp_box(
                key="table-expand",
                class="shrink-0",
                width=Some(TABLE_EXPAND_WIDTH),
                height=Some(1.0),
              )
          },
        )
      }
      kids
    }
    // ---------------------------------------------------------------- header
    let filter_panel = fn(
      c : @behaviors.TableColumn,
    ) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      let key = c.spec.key
      let id = "\{base}-filter-\{key}"
      let now = state.filters.get(key)
      let body : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = match c.spec.filter {
        NoFilter => []
        ByText => {
          let text = if now is Some(Contains(t)) { t } else { "" }
          [
            field(id + "-text", text, "Contains…", "w-full h-8", true, fn(v) {
              change(fn(s) { s.filter_by(key, Some(Contains(v))) })
            }),
          ]
        }
        ByNumber => {
          let (from, to) = match now {
            Some(Between(a, b)) => (a, b)
            _ => (None, None)
          }
          let show = fn(n : Double?) {
            match n {
              Some(v) => v.to_string()
              None => ""
            }
          }
          let set = fn(low : Bool, text : String) {
            // Half a number ("-", "1.") waits for the rest.
            let n = @behaviors.cell_number(text)
            if n is None && !text.trim().is_empty() {
              return
            }
            change(fn(s) {
              let (a, b) = match s.filters.get(key) {
                Some(Between(a, b)) => (a, b)
                _ => (None, None)
              }
              s.filter_by(
                key,
                Some(if low { Between(n, b) } else { Between(a, n) }),
              )
            })
          }
          [
            comp_row(class="w-full items-center gap-2", children=[
              field(
                id + "-min",
                show(from),
                "Min",
                "flex-1 min-w-0 h-8",
                true,
                fn(v) { set(true, v) },
              ),
              text_el("–", class=part("note", "")),
              field(id + "-max", show(to), "Max", "flex-1 min-w-0 h-8", false, fn(
                v,
              ) {
                set(false, v)
              }),
            ]),
          ]
        }
        ByChoice => {
          let picked = if now is Some(OneOf(v)) { v } else { [] }
          let options = state
            .choices(specs, raw_rows, key)
            .map(fn(choice) {
              let (value, count) = choice
              let on = picked.contains(value)
              let label = if value.is_empty() { "(Empty)" } else { value }
              let mark : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = if on {
                [
                  glyph_view(
                    Check,
                    color=env.palette().on_accent,
                    size=12,
                    stroke=3.5,
                  ),
                ]
              } else {
                []
              }
              slot_el(
                "ui:row_button",
                "table-option",
                part("option", ""),
                role="menuitemcheckbox",
                state=if on { "checked" } else { "unchecked" },
                testid="\{id}-\{value}",
                key=value,
              )
              .attr("aria-checked", if on { "true" } else { "false" })
              .on_ex("click", fn(_) {
                change(fn(s) { s.toggle_choice(key, value) })
                None
              })
              .children([
                slot_el(
                  "ui:hstack",
                  "checkbox-indicator",
                  @skin.part_class(design, "checkbox.indicator"),
                  state=if on { "checked" } else { "unchecked" },
                  checked=on,
                ).children(mark),
                text_el(label, class=part("optionLabel", "")),
                text_el(
                  // The rows at hand are not all there are.
                  if manual {
                    ""
                  } else {
                    count.to_string()
                  },
                  class=part("note", ""),
                ),
              ])
            })
          if options.length() <= 8 {
            options
          } else {
            [
              @Ui.ViewBuilder::make("ui:scroll")
              .prop_str("class", "w-full h-64")
              .children(options),
            ]
          }
        }
      }
      if now is Some(_) {
        body.push(
          button(
            "Clear filter",
            variant="ghost",
            size="sm",
            on_press=fn(_) { change(fn(s) { s.filter_by(key, None) }) },
            class="w-full",
            testid=id + "-clear",
            key="clear",
          ),
        )
      }
      @Ui.ViewBuilder::make("ui:popover")
      .attr("id", id + "-overlay")
      .prop_str("testid", id + "-overlay")
      .prop_bool("open", true)
      .prop_str("placement", "bottom")
      .prop_str("align", "start")
      .prop_num("offset", 4.0)
      .on_ex("dismiss", fn(_) {
        if filter_open.peek() == key {
          ignore(filter_open.set(""))
        }
        None
      })
      .on_ex("keydown", fn(ev) {
        // It is drawn inside the header: its keys are not the table's.
        ev.stop_propagation()
        if ev.key() == "Escape" {
          ignore(filter_open.set(""))
        }
        None
      })
      .children([
        slot_el(
          "ui:vstack",
          "popover-panel",
          @skin.part_class(
            design,
            "popover.panel",
            extra="w-56 flex-col gap-1 p-2",
          ),
          role="dialog",
          testid=id,
        )
        .attr("aria-label", "Filter " + c.spec.label)
        .children(body),
      ])
    }
    let column_menu = fn(c : @behaviors.TableColumn) -> Array[@spec.Item] {
      let items : Array[@spec.Item] = []
      let gap = fn() {
        if !items.is_empty() {
          items.push(@spec.Item::separator())
        }
      }
      if c.spec.sortable && !app_sorts(p) {
        let dir = state.sort_of(c.spec.key)
        items.push(
          @spec.Item::new(
            "asc",
            label="Sort ascending",
            checked=dir == Some(Asc),
          ),
        )
        items.push(
          @spec.Item::new(
            "desc",
            label="Sort descending",
            checked=dir == Some(Desc),
          ),
        )
        if dir is Some(_) {
          items.push(@spec.Item::new("unsort", label="Clear sort"))
        }
      }
      if c.spec.groupable && !app_sorts(p) {
        gap()
        if state.group_by == Some(c.spec.key) {
          items.push(@spec.Item::new("open-groups", label="Open all groups"))
          items.push(@spec.Item::new("close-groups", label="Close all groups"))
          items.push(@spec.Item::new("ungroup", label="Ungroup"))
        } else {
          items.push(@spec.Item::new("group", label="Group by " + c.spec.label))
        }
      }
      gap()
      if c.pin != Left {
        items.push(@spec.Item::new("left", label="Pin left"))
      }
      if c.pin != Right {
        items.push(@spec.Item::new("right", label="Pin right"))
      }
      if c.pin != Center {
        items.push(@spec.Item::new("center", label="Unpin"))
      }
      if c.spec.resizable {
        gap()
        items.push(@spec.Item::new("fit", label="Fit to content"))
        if state.widths.contains(c.spec.key) {
          items.push(@spec.Item::new("reset", label="Reset width"))
        }
      }
      if c.spec.hideable && columns.length() > 1 {
        gap()
        items.push(@spec.Item::new("hide", label="Hide column"))
      }
      items
    }
    let fit = fn(c : @behaviors.TableColumn) {
      change(fn(s) {
        s
        .hold_widths(columns, widths_now(), c.spec.key)
        .set_width(c.spec.key, Some(@behaviors.fit_column_width(c, rows)))
      })
    }
    let column_action = fn(c : @behaviors.TableColumn, item : String) {
      let key = c.spec.key
      match item {
        "asc" => change(fn(s) { s.sort_by(key, Some(Asc)) })
        "desc" => change(fn(s) { s.sort_by(key, Some(Desc)) })
        "unsort" => change(fn(s) { s.sort_by(key, None) })
        "group" => change(fn(s) { s.group_rows(Some(key)) })
        "ungroup" => change(fn(s) { s.group_rows(None) })
        "open-groups" => change(fn(s) { { ..s, closed: [], } })
        "close-groups" =>
          change(fn(s) {
            {
              ..s,
              closed: s.choices(specs, raw_rows, key).map(fn(v) { v.0 }),
              page: 0,
            }
          })
        "left" => change(fn(s) { s.pin(key, Left) })
        "right" => change(fn(s) { s.pin(key, Right) })
        "center" => change(fn(s) { s.pin(key, Center) })
        "fit" => fit(c)
        "reset" => change(fn(s) { s.set_width(key, None) })
        "hide" => change(fn(s) { s.toggle_hidden(key) })
        _ => ()
      }
    }
    let menu_column = column_popup.target()
    let open_filter = filter_open.get()
    let (app_col, app_dir) = if app_sorts(p) {
      (bound(p.sort_column, scol_int).get(), bound(p.sort_dir, sdir_int).get())
    } else {
      ("", "")
    }
    let head_cell = fn(
      c : @behaviors.TableColumn,
    ) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      let key = c.spec.key
      let dir : @behaviors.SortDir? = if app_sorts(p) {
        match app_dir {
          "asc" if app_col == key => Some(Asc)
          "desc" if app_col == key => Some(Desc)
          _ => None
        }
      } else {
        state.sort_of(key)
      }
      let label_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
        slot_el("ui:label", "table-head-label", "min-w-0 truncate text-inherit")
        .prop_str("text", c.spec.label)
        .text_child(c.spec.label),
      ]
      if dir is Some(d) {
        label_kids.push(
          glyph_view(
            if d == Asc {
              ChevronUp
            } else {
              ChevronDown
            },
            color=muted,
            size=12,
            stroke=2.5,
          ),
        )
        if state.sort.length() > 1 &&
          state.sort.search_by(fn(e) { e.0 == key }) is Some(i) {
          label_kids.push(text_el((i + 1).to_string(), class=part("note", "")))
        }
      }
      // Moving it: the pointer is over the column whose span has its middle.
      let place = fn(dx : Double) -> String {
        let widths = widths_now()
        guard columns.search_by(fn(x) { x.spec.key == key }) is Some(at) else {
          return ""
        }
        let mut start = 0.0
        for i in 0..<at {
          start += widths[i]
        }
        let middle = start + widths[at] / 2.0 + dx
        let mut x = 0.0
        let mut target = ""
        for i, other in columns {
          if other.pin == c.pin && (target.is_empty() || middle >= x) {
            target = other.spec.key
          }
          x += widths[i]
        }
        target
      }
      let end_move = fn(drop : Bool) {
        let target = drop_on.peek()
        ignore(moving.set(""))
        ignore(drop_on.set(""))
        if drop && !target.is_empty() && target != key {
          change(fn(s) { s.move_column(specs, key, target) })
        }
      }
      let mut label = slot_el(
          "ui:row_button",
          "table-head-cell",
          part("headCell", align_class(c.spec.align)),
          role="columnheader",
          testid?=tag("col-" + key),
          key="label",
        )
        .on_ex("click", fn(ev) {
          let cur_p = props_of()
          if c.spec.sortable && !app_sorts(cur_p) {
            change(fn(s) { s.toggle_sort(key, add=ev.shift_key()) })
          }
          if cur_p.on_sort is Some(cb) {
            cb(key)
          }
          None
        })
        .prop_bool("pan_enabled", true)
        .prop_num("pan_threshold", 6.0)
        .prop_str("pan_axis", "horizontal")
        .on_ex("pan_start", fn(_) {
          ignore(drop_on.set(key))
          ignore(moving.set(key))
          None
        })
        .on_ex("pan_move", fn(ev) {
          if moving.peek() == key &&
            event_numbers(ev.value()) is [_, _, _, _, dx, ..] {
            ignore(drop_on.set(place(dx)))
          }
          None
        })
        .on_ex("pan_end", fn(_) {
          end_move(true)
          None
        })
        .on_ex("pan_cancel", fn(_) {
          end_move(false)
          None
        })
      if dir is Some(d) {
        label = label.attr(
          "aria-sort",
          if d == Asc {
            "ascending"
          } else {
            "descending"
          },
        )
      }
      let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
        label.children(label_kids),
      ]
      if c.spec.filter != NoFilter && !app_sorts(p) {
        let on = state.filters.contains(key)
        let filter_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
          slot_el(
            "ui:row_button",
            "table-filter",
            part("headButton", if on { "bg-selection" } else { "" }),
            state=if on { "active" } else { "idle" },
            testid?=tag("filter-button-" + key),
          )
          .attr("aria-label", "Filter " + c.spec.label)
          .attr("aria-haspopup", "dialog")
          .on_ex("click", fn(ev) {
            ev.stop_propagation()
            ignore(
              filter_open.set(if filter_open.peek() == key { "" } else { key }),
            )
            None
          })
          .children([
            glyph_view(
              Filter,
              color=if on { env.palette().accent } else { muted },
              size=12,
              stroke=2.5,
            ),
          ]),
        ]
        if open_filter == key {
          filter_kids.push(filter_panel(c))
        }
        kids.push(
          comp_col(class="shrink-0", key="filter", children=filter_kids),
        )
      }
      if c.spec.resizable && !app_sorts(p) {
        kids.push(
          slot_el(
            "ui:row_button",
            "table-resizer",
            part(
              "resizer",
              // Its right edge cannot move: take it by the left one.
              if c.pin == Right {
                "left-0 right-auto items-start"
              } else {
                ""
              },
            ),
            role="separator",
            testid?=tag("resize-" + key),
            key="resizer",
          )
          .attr("aria-label", "Resize " + c.spec.label)
          .attr("tabindex", "-1")
          .prop_bool("pan_enabled", true)
          .prop_num("pan_threshold", 1.0)
          .prop_str("pan_axis", "horizontal")
          .on_ex("click", fn(ev) {
            ev.stop_propagation()
            None
          })
          .on_ex("dblclick", fn(ev) {
            ev.stop_propagation()
            fit(c)
            None
          })
          .on_ex("pan_start", fn(ev) {
            ev.stop_propagation()
            let widths = widths_now()
            if columns.search_by(fn(x) { x.spec.key == key }) is Some(at) {
              resize_from.val = widths[at]
            }
            change(fn(s) { s.hold_widths(columns, widths, key) })
            ignore(resized_to.set(resize_from.val))
            ignore(resizing.set(key))
            None
          })
          .on_ex("pan_move", fn(ev) {
            ev.stop_propagation()
            if resizing.peek() == key &&
              event_numbers(ev.value()) is [_, _, _, _, dx, ..] {
              let by = if c.pin == Right { -dx } else { dx }
              let width = (resize_from.val + by)
                .max(c.spec.min_width)
                .min(c.spec.max_width)
              ignore(resized_to.set(width))
              if is_wide() != wide {
                ignore(turned_wide.update(fn(n) { n + 1 }))
              }
            }
            None
          })
          .on_ex("pan_end", fn(ev) {
            ev.stop_propagation()
            if resizing.peek() == key {
              change(fn(s) { s.set_width(key, Some(resized_to.peek())) })
              ignore(resizing.set(""))
            }
            None
          })
          .on_ex("pan_cancel", fn(ev) {
            ev.stop_propagation()
            ignore(resizing.set(""))
            None
          })
          .children([
            comp_box(
              class=if (
                  wide && c.pin == Left && key == left.last().unwrap().spec.key
                ) ||
                c.pin == Right {
                // The edge of the pinned columns is there.
                "w-px h-full group-hover:bg-primary"
              } else {
                "w-px h-full bg-border group-hover:bg-primary"
              },
            ),
          ]),
        )
      }
      if menu_column == Some(key) {
        kids.push(
          column_popup.view(
            column_menu(c),
            id=base + "-column-menu",
            on_select=fn(item) { column_action(c, item) },
            design=Some(design),
            palette=Some(env.palette()),
          ),
        )
      }
      let dropping = moving.get() != "" &&
        moving.get() != key &&
        drop_on.get() == key
      let cls = "relative h-full flex-row items-center" +
        (if dropping { " bg-selection" } else { "" }) +
        (if moving.get() == key { " opacity-60" } else { "" })
      let mut box = sized(
        slot_el(
          "ui:hstack",
          "table-head-box",
          cls,
          testid?=tag("head-" + key),
          key~,
        ),
        c,
        cls,
      )
      if !app_sorts(p) {
        box = column_popup.listen(box, key, before=fn() {
          !column_menu(c).is_empty()
        })
      }
      box.children(kids)
    }
    let ids = picker.ids()
    let is_on : Map[String, Bool] = Map([])
    for id in ids {
      is_on[id] = true
    }
    let on_page = order.filter(fn(id) { is_on.contains(id) }).length()
    let all_on = on_page > 0 && on_page == order.length()
    let header = slot_el(
        "ui:hstack",
        "table-header",
        part("header", ""),
        role="row",
        key="header",
      )
      .on_ex("wheel", on_wheel)
      .children(
        line(
          lead(
            Some(
              check_box(
                all_on,
                on_page > 0,
                "Select all rows",
                tag("check-all"),
                fn(_) { picker.toggle_all(order) },
              ),
            ),
            None,
          ),
          head_cell,
        ),
      )
    // ------------------------------------------------------------------ rows
    let scrolls = p.scrolls || p.viewport_height is Some(_)
    let row_height = match p.row_height {
      None if scrolls => Some(TABLE_ROW_HEIGHT)
      h => h
    }
    let detail_height = match p.detail_height {
      None if scrolls => Some(TABLE_DETAIL_HEIGHT)
      h => h
    }
    if scrolls {
      window.lines(
        lines.map(fn(line) {
          match line {
            DetailLine(_) => detail_height.unwrap_or(TABLE_DETAIL_HEIGHT)
            _ => row_height.unwrap_or(TABLE_ROW_HEIGHT)
          }
        }),
      )
      if p.viewport_height is Some(vh) {
        window.resized(vh)
      }
    }
    let clicked = fn(i : Int32) {
      if props_of().on_row_click is Some(cb) {
        cb(i, rows[i])
      }
    }
    let pick = fn(i : Int32, toggle : Bool, range : Bool) {
      leave_head()
      picker.click(order, rows[i].id, toggle~, range~)
      clicked(i)
    }
    // ------------------------------------------------------------ editing a cell
    let edit_columns = if p.on_edit is Some(_) {
      columns.filter(fn(c) { c.spec.editable })
    } else {
      []
    }
    let text_of = fn(
      row : @behaviors.DataTableRow,
      c : @behaviors.TableColumn,
    ) {
      row.cells.get(c.index).unwrap_or("")
    }
    let start_edit = fn(i : Int32, c : @behaviors.TableColumn) {
      ignore(draft.set(text_of(rows[i], c)))
      ignore(refused.set(false))
      ignore(editing.set(Some((rows[i].id, c.spec.key))))
      if picker.peek().lead != Some(rows[i].id) {
        picker.go(order, rows[i].id)
      }
      if scrolls && lines.search(RowLine(i)) is Some(at) {
        window.bring(at)
      }
      if c.pin == Center && max_x() > 0.0 {
        // Sideways into view.
        let widths = widths_now()
        let mut left = 0.0
        for at, other in columns {
          if other.spec.key == c.spec.key {
            let from = scroll_x.peek().min(max_x())
            let over = left + widths[at] - (from + center_room())
            if left < from {
              scroll_by(left - from)
            } else if over > 0.0 {
              scroll_by(over)
            }
            break
          }
          if other.pin == Center {
            left += widths[at]
          }
        }
      }
    }
    let stop_edit = fn() {
      ignore(editing.set(None))
      ignore(refused.set(false))
    }
    // Whether the edit is over: a text the app refuses stays.
    let commit_edit = fn(i : Int32, c : @behaviors.TableColumn) -> Bool {
      let (id, key, text) = (rows[i].id, c.spec.key, draft.peek())
      if text == text_of(rows[i], c) {
        stop_edit()
        return true
      }
      let cur_p = props_of()
      if cur_p.can_edit is Some(ok) && !ok(id, key, text) {
        ignore(refused.set(true))
        return false
      }
      stop_edit()
      if cur_p.on_edit is Some(cb) {
        cb(id, key, text)
      }
      true
    }
    // The next cell that can be edited, on the row below after the last one.
    let edit_next = fn(i : Int32, c : @behaviors.TableColumn, back : Bool) {
      guard edit_columns.search_by(fn(x) { x.spec.key == c.spec.key })
        is Some(at) &&
        order.search(rows[i].id) is Some(line) else {
        return
      }
      let n = edit_columns.length()
      let by = if back { -1 } else { 1 }
      for to = line * n + at + by
          to >= 0 && to < order.length() * n
          to = to + by {
        // Not in a group that is closed.
        if lines.contains(RowLine(to / n)) {
          start_edit(to / n, edit_columns[to % n])
          break
        }
      }
    }
    let edit_field = fn(i : Int32, c : @behaviors.TableColumn) {
      let own = Some((rows[i].id, c.spec.key))
      @Ui.reactive_dyn(key="edit-\{rows[i].id}-\{c.spec.key}", fn() {
        let bad = refused.get()
        slot_el(
          "ui:text_field",
          "table-cell-input",
          @skin.part_class(
            design,
            "input.root",
            extra="w-full h-7 px-2 text-xs" +
              (if bad { " border-destructive ring-destructive" } else { "" }),
          ),
          role="textbox",
          testid=base + "-edit",
          key="input",
        )
        .attr("aria-label", c.spec.label)
        .attr("aria-invalid", if bad { "true" } else { "false" })
        .prop_bool("autofocus", true)
        .prop_bool("edit_keys", true)
        .prop_str("value", draft.get())
        .on_ex("input", fn(ev) {
          ignore(draft.set(ev.value()))
          ignore(refused.set(false))
          None
        })
        .on_ex("click", fn(ev) {
          ev.stop_propagation()
          None
        })
        .on_ex("dblclick", fn(ev) {
          ev.stop_propagation()
          None
        })
        .on_ex("keydown", fn(ev) {
          ev.stop_propagation()
          match ev.key() {
            "Escape" => {
              ev.mark_default_prevented()
              stop_edit()
            }
            "Enter" => {
              ev.mark_default_prevented()
              ignore(commit_edit(i, c))
            }
            "Tab" => {
              ev.mark_default_prevented()
              if commit_edit(i, c) {
                edit_next(i, c, ev.shift_key())
              }
            }
            _ => ()
          }
          None
        })
        .on_ex("blur", fn(_) {
          // Left for something else, not for the next cell.
          if editing.peek() == own && !commit_edit(i, c) {
            stop_edit()
          }
          None
        })
        .children([])
      })
    }
    let row_cls = part("row", "")
    // The table's own border closes the last row.
    let last_row_cls = part("row", "border-b-0")
    let cell_cls = part("cell", "")
    let menu_for = popup.target()
    let group_label = match state.group_by {
      Some(key) =>
        match specs.search_by(fn(s) { s.key == key }) {
          Some(at) => specs[at].label
          None => key
        }
      None => ""
    }
    let group_view = fn(
      value : String,
      members : Array[String],
      open : Bool,
      is_last : Bool,
    ) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      let on = members.filter(fn(id) { is_on.contains(id) }).length()
      let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      if many(p) && p.checkboxes {
        kids.push(
          check_box(
            on == members.length(),
            on > 0,
            "Select group",
            tag("check-group-" + value),
            fn(_) { picker.toggle_all(members) },
          ),
        )
      }
      kids.push(
        comp_box(
          key="fold",
          class="w-8 h-full shrink-0 items-center justify-center",
          children=[fold_mark(open, color=muted)],
        ),
      )
      kids.push(text_el(group_label, class=part("note", "pl-3")))
      kids.push(
        text_el(
          if value.is_empty() {
            "(Empty)"
          } else {
            value
          },
          class=part("groupLabel", ""),
        ),
      )
      kids.push(text_el(members.length().to_string(), class=part("note", "")))
      let lit = at_head.get() == Some(value) && head_by_key.val
      let mut head = slot_el(
          "ui:row_button",
          "table-group",
          part(
            "groupRow",
            (if is_last { "border-b-0" } else { "" }) +
            (if lit { " ring-2 ring-inset ring-ring" } else { "" }),
          ),
          role="row",
          state=if open { "open" } else { "closed" },
          testid?=tag("group-" + value),
          key="group-" + value,
        )
        .attr("aria-expanded", if open { "true" } else { "false" })
        .prop_bool("reveal", lit)
      if row_height is Some(h) {
        head = head.prop_num("height", h)
      }
      head
      .on_ex("click", fn(_) {
        // The arrow keys go on from here.
        head_by_key.val = false
        ignore(at_head.set(Some(value)))
        change(fn(s) { s.toggle_group(value) })
        None
      })
      .children(kids)
    }
    let row_view = fn(
      i : Int32,
      is_last : Bool,
    ) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      let row = rows[i]
      let is_sel = is_on.contains(row.id)
      let mut r = slot_el(
          "ui:row_button",
          "table-row",
          if is_last {
            last_row_cls
          } else {
            row_cls
          },
          role="row",
          state=if is_sel { "selected" } else { "idle" },
          testid?=tag("row-" + row.id),
          key=row.id,
        )
        .attr("aria-selected", if is_sel { "true" } else { "false" })
        .prop_bool("reveal", picker.reveals(row.id))
      if row_height is Some(h) {
        r = r.prop_num("height", h)
      }
      r = r.on_ex("click", fn(ev) {
        pick(i, ev.meta_key() || ev.ctrl_key(), ev.shift_key())
        None
      })
      if p.row_menu is Some(_) {
        r = popup.listen(r, row.id, before=fn() {
          guard props_of().row_menu is Some(f) && !f(row.id).is_empty() else {
            return false
          }
          leave_head()
          picker.click_for_menu(order, row.id)
          true
        })
      }
      let has_detail = detail_of(row) is Some(_)
      let open = has_detail && state.expanded.contains(row.id)
      if has_detail {
        r = r.attr("aria-expanded", if open { "true" } else { "false" })
      }
      r.children(
        line(
          lead(
            Some(
              check_box(is_sel, false, "Select row", tag("check-" + row.id), fn(
                range,
              ) {
                pick(i, true, range)
              }),
            ),
            if has_detail {
              Some(
                slot_el(
                  "ui:row_button",
                  "table-expand",
                  part("checkCell", "w-8"),
                  state=if open { "open" } else { "closed" },
                  testid?=tag("expand-" + row.id),
                  key="table-expand",
                )
                .attr(
                  "aria-label",
                  if open {
                    "Hide details"
                  } else {
                    "Show details"
                  },
                )
                .on_ex("click", fn(ev) {
                  ev.stop_propagation()
                  change(fn(s) { s.toggle_expanded(row.id) })
                  None
                })
                .children([fold_mark(open, color=muted)]),
              )
            } else {
              None
            },
          ),
          fn(c) {
            let text = if c.index < row.cells.length() {
              row.cells[c.index]
            } else {
              ""
            }
            let own = match p.cell {
              Some(f) => f(row, c.spec.key)
              None => None
            }
            let edits = p.on_edit is Some(_) && c.spec.editable
            let here = edits && editing.get() == Some((row.id, c.spec.key))
            let cls = part(
              "cellBox",
              align_class(c.spec.align) + (if here { " px-1" } else { "" }),
            )
            let mut box = sized(
              slot_el(
                "ui:hstack",
                "table-cell",
                cls,
                role="cell",
                testid?=if edits {
                  tag("cell-\{row.id}-\{c.spec.key}")
                } else {
                  None
                },
                key=c.spec.key,
              ),
              c,
              cls,
            )
            if edits && !here {
              box = box.on_ex("dblclick", fn(_) {
                start_edit(i, c)
                None
              })
            }
            box.children([
              match own {
                _ if here => edit_field(i, c)
                Some(node) => content_slot(node)
                None =>
                  slot_el("ui:label", "table-cell-text", cell_cls)
                  .prop_str("text", text)
                  .text_child(text)
              },
            ])
          },
        ),
      )
    }
    let row_nodes = fn(first : Int32, last : Int32) {
      let out : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      for at in first..<last {
        let is_last = at == lines.length() - 1 && !scrolls
        let i = match lines[at] {
          GroupLine(value, members, open) => {
            out.push(group_view(value, members, open, is_last))
            continue
          }
          DetailLine(i) => {
            if detail_of(rows[i]) is Some(node) {
              let mut box = slot_el(
                "ui:vstack",
                "table-detail",
                part("detail", if is_last { "border-b-0" } else { "" }),
                testid?=tag("detail-" + rows[i].id),
                key="detail-" + rows[i].id,
              )
              if detail_height is Some(h) {
                box = box.prop_num("height", h)
              }
              out.push(box.children([content_slot(node)]))
            }
            continue
          }
          RowLine(i) => i
        }
        out.push(row_view(i, is_last))
        let id = rows[i].id
        if menu_for == Some(id) && p.row_menu is Some(f) {
          out.push(
            popup.view(
              f(id),
              id=base + "-menu",
              on_select=fn(item) {
                if props_of().on_row_menu is Some(cb) {
                  cb(id, item)
                }
              },
              design=Some(design),
              palette=Some(env.palette()),
            ),
          )
        }
      }
      out
    }
    let filtered = state.is_filtered()
    let nothing : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = if !rows.is_empty() {
      []
    } else if p.loading {
      Array::makei(5, fn(i) {
        slot_el(
          "ui:hstack",
          "table-loading",
          part("row", "px-3 hover:bg-card"),
          key="loading-\{i}",
        ).children([comp_box(class=@skin.part_class(design, "skeleton.text"))])
      })
    } else {
      let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
        text_el(
          if filtered {
            "No rows match."
          } else {
            p.empty_text
          },
          class=part("note", ""),
        ),
      ]
      if filtered {
        kids.push(
          button(
            "Clear filters",
            variant="outline",
            size="sm",
            on_press=fn(_) { change(fn(s) { s.clear_filters() }) },
            testid=base + "-empty-clear",
          ),
        )
      }
      [
        slot_el(
          "ui:vstack",
          "table-empty",
          part("empty", ""),
          testid?=tag("empty"),
          key="empty",
        ).children(kids),
      ]
    }
    let fade = if p.loading && !rows.is_empty() { " opacity-50" } else { "" }
    let body : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = match scrolls {
      true => {
        let gap = fn(name : String, height : Double) {
          comp_box(key=name, class="w-full shrink-0", height=Some(height))
        }
        let mut view_port = slot_el(
            "ui:scroll",
            "table-body",
            "w-full" +
            (if p.viewport_height is None { " flex-1 min-h-0" } else { "" }) +
            fade,
            testid?=tag("body"),
            // Another page begins at its top.
            key="body-\{view.page}",
          )
          .prop_bool("vertical", true)
          .on_ex("scroll", fn(ev) {
            if event_numbers(ev.value()) is [_, y, ..] {
              picker.scrolled()
              head_by_key.val = false
              window.scrolled(y)
            }
            None
          })
        view_port = match p.viewport_height {
          Some(h) => view_port.prop_num("height", h)
          None =>
            view_port.on_ex("layout", fn(ev) {
              if event_numbers(ev.value()) is [_, _, _, h, ..] {
                window.resized(h)
              }
              None
            })
        }
        [
          view_port.children([
            slot_el("ui:vstack", "table-rows", "w-full flex-col")
            .on_ex("wheel", on_wheel)
            .children([
              @Ui.reactive_dyn(key="rows", fn() {
                let (first, last) = window.range()
                let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
                if first > 0 {
                  kids.push(gap("above", window.above()))
                }
                kids.append(row_nodes(first, last))
                if last < lines.length() {
                  kids.push(gap("below", window.below()))
                }
                kids.append(nothing)
                comp_col(class="w-full", children=kids)
              }),
            ]),
          ]),
        ]
      }
      false =>
        [
          slot_el(
            "ui:vstack",
            "table-body",
            "w-full flex-col" + fade,
            key="body",
          )
          .on_ex("wheel", on_wheel)
          .children([..row_nodes(0, lines.length()), ..nothing]),
        ]
    }
    // ------------------------------------------------------------- scrollbar
    if wide {
      let thumb = fn() {
        let track = center_room()
        (track * track / (center_width + grown(Center))).max(32.0).min(track)
      }
      let per = fn() {
        let free = center_room() - thumb()
        if free > 0.0 {
          max_x() / free
        } else {
          0.0
        }
      }
      body.push(
        comp_row(
          key="scrollbar",
          class="w-full h-2.5 shrink-0 items-center bg-panel border-t border-border",
          children=[
            @Ui.ViewBuilder::make("ui:vstack")
            .prop_str("class", "shrink-0")
            .prop_num("height", 1.0)
            .dyn_attr("ui_prop:width", fn() {
              (sum(left) + lead_width + grown(Left)).to_string()
            })
            .to_node(),
            slot_el(
              "ui:row_button",
              "table-scrollbar",
              part("scrollbar", ""),
              role="scrollbar",
              testid?=tag("scrollbar"),
            )
            .attr("tabindex", "-1")
            .dyn_attr("ui_prop:width", fn() { thumb().to_string() })
            .prop_bool("pan_enabled", true)
            .prop_num("pan_threshold", 0.0)
            .prop_str("pan_axis", "horizontal")
            .on_ex("pan_start", fn(_) {
              thumb_from.val = scroll_x.peek().min(max_x())
              None
            })
            .on_ex("pan_move", fn(ev) {
              if event_numbers(ev.value()) is [_, _, _, _, dx, ..] {
                ignore(
                  scroll_x.set(
                    (thumb_from.val + dx * per()).max(0.0).min(max_x()),
                  ),
                )
              }
              None
            })
            .dyn_attr("ui_prop:translate_x", fn() {
              let per = per()
              if per > 0.0 {
                (scroll_x.get().min(max_x()) / per).to_string()
              } else {
                "0"
              }
            })
            .children([]),
          ],
        ),
      )
    }
    // Up and Down stop at the heads of groups too; there Left closes the group and
    // Right opens it, and Left on a row goes to its head. Whether it used the key.
    let group_key = fn(key : String) -> Bool {
      let stops : Array[Int32] = []
      let mut here : Int32? = None
      let mut own_head : Int32? = None
      let lead = picker.peek().lead
      let head = at_head.peek()
      let mut last_head = 0
      for at, line in lines {
        match line {
          GroupLine(value, _, _) => {
            last_head = stops.length()
            if head == Some(value) {
              here = Some(last_head)
            }
          }
          RowLine(i) =>
            if head is None && lead == Some(rows[i].id) {
              here = Some(stops.length())
              own_head = Some(last_head)
            }
          DetailLine(_) => continue
        }
        stops.push(at)
      }
      let to = match (key, here.map(fn(n) { lines[stops[n]] })) {
        ("ArrowLeft" | "ArrowRight", Some(GroupLine(value, _, open))) =>
          if open == (key == "ArrowLeft") {
            change(fn(s) { s.toggle_group(value) })
            return true
          } else if open {
            here.map(fn(n) { n + 1 })
          } else {
            return true
          }
        ("ArrowLeft", Some(RowLine(i))) if scroll_x.peek().min(max_x()) <= 0.0 &&
          !(state.expanded.contains(rows[i].id) && detail_of(rows[i]) is Some(_)) =>
          own_head
        ("ArrowUp" | "ArrowDown" | "Home" | "End", _) =>
          step_list(key, here, stops.length())
        _ => return false
      }
      guard to is Some(n) && stops.get(n) is Some(at) else { return true }
      if scrolls {
        window.bring(at)
      }
      match lines[at] {
        GroupLine(value, _, _) => {
          picker.scrolled()
          head_by_key.val = true
          ignore(at_head.set(Some(value)))
        }
        RowLine(i) | DetailLine(i) => {
          leave_head()
          picker.go(order, rows[i].id)
          clicked(i)
        }
      }
      true
    }
    let bars = p.toolbar || p.footer || state.page_size > 0
    let table = slot_el(
        "ui:vstack",
        "table-root",
        part(
          "root",
          if !bars {
            p.extra_class
          } else if p.scrolls && p.viewport_height is None {
            "flex-1 min-h-0"
          } else {
            ""
          },
        ),
        role="table",
        testid?=if eff_id.is_empty() { None } else { Some(eff_id) },
        key="table",
      )
      .attr("aria-multiselectable", if many(p) { "true" } else { "false" })
      .prop_bool("type_select", true)
      .attr("aria-busy", if p.loading { "true" } else { "false" })
      .on_ex("layout", fn(ev) {
        if event_numbers(ev.value()) is [_, _, w, ..] && w > 0.0 {
          // Without the border on both sides.
          ignore(room.set((w - 2.0).max(0.0)))
        }
        None
      })
      .on_ex("keydown", fn(ev) {
        let now = picker.peek()
        let plain = !ev.shift_key() &&
          !ev.meta_key() &&
          !ev.ctrl_key() &&
          !ev.alt_key()
        if plain && state.group_by is Some(_) && group_key(ev.key()) {
          ev.mark_default_prevented()
          return None
        }
        if plain && ev.key() == "Enter" {
          if at_head.peek() is Some(value) {
            ev.mark_default_prevented()
            change(fn(s) { s.toggle_group(value) })
          } else if edit_columns is [first, ..] &&
            now.lead is Some(id) &&
            order.search(id) is Some(i) {
            ev.mark_default_prevented()
            start_edit(i, first)
          }
          return None
        }
        leave_head()
        // Right opens the detail of the row, Left closes it.
        if ev.key() is ("ArrowLeft" | "ArrowRight") &&
          now.lead is Some(id) &&
          order.search(id) is Some(i) &&
          detail_of(rows[i]) is Some(_) &&
          state.expanded.contains(id) == (ev.key() == "ArrowLeft") {
          ev.mark_default_prevented()
          change(fn(s) { s.toggle_expanded(id) })
          return None
        }
        if ev.key() is ("ArrowLeft" | "ArrowRight") && max_x() > 0.0 {
          ev.mark_default_prevented()
          scroll_by(if ev.key() == "ArrowLeft" { -60.0 } else { 60.0 })
          return None
        }
        let page = match scrolls {
          true => window.page(row_height.unwrap_or(TABLE_ROW_HEIGHT))
          false => 10
        }
        let label = fn(i : Int32) {
          match columns {
            [first, ..] => rows[i].cells.get(first.index).unwrap_or("")
            [] => ""
          }
        }
        let went = picker.key(order, ev, page~, label~, show=fn(i) {
          // Not mounted yet: bring the window there, the reveal scrolls.
          if scrolls && lines.search(RowLine(i)) is Some(at) {
            window.bring(at)
          }
        })
        if went is Some(i) {
          clicked(i)
        }
        None
      })
      .on_ex("copy", fn(ev) {
        let ids = picker.peek().ids
        if !ids.is_empty() {
          ev.set_clipboard_text(state.copy_text(specs, raw_rows, ids, manual~))
        }
        None
      })
      .children([header, ..body])
    if !bars {
      return table
    }
    // ----------------------------------------------------- toolbar and footer
    let menu_button = fn(
      name : String,
      label : String,
      items : Array[@spec.Item],
      on_item : (String) -> Unit,
    ) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
        button(
          label,
          variant="outline",
          size="sm",
          on_press=fn(_) { popup.open("#" + name) },
          testid="\{base}-\{name}",
          key="button",
        ),
      ]
      if menu_for == Some("#" + name) {
        kids.push(
          popup.view(
            items,
            id="\{base}-\{name}-menu",
            on_select=on_item,
            design=Some(design),
            palette=Some(env.palette()),
          ),
        )
      }
      comp_col(key=name, class="shrink-0", children=kids)
    }
    let frame : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    if p.toolbar {
      let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
        field(base + "-search", state.search, "Search…", "w-56 h-8", false, fn(
          v,
        ) {
          change(fn(s) { s.search_for(v) })
        }),
      ]
      if filtered {
        kids.push(
          button(
            "Reset",
            variant="ghost",
            size="sm",
            on_press=fn(_) { change(fn(s) { s.clear_filters() }) },
            testid=base + "-reset",
            key="reset",
          ),
        )
      }
      kids.push(comp_box(key="space", class="flex-1"))
      let choices : Array[@spec.Item] = []
      for s in specs {
        if s.hideable && !s.label.is_empty() {
          let on = !state.hidden.contains(s.key)
          choices.push(
            @spec.Item::new(
              s.key,
              label=s.label,
              checked=on,
              // The last one stays.
              disabled=on && columns.length() <= 1,
            ),
          )
        }
      }
      kids.push(
        menu_button("columns", "Columns", choices, fn(key) {
          change(fn(s) { s.toggle_hidden(key) })
        }),
      )
      frame.push(
        slot_el(
          "ui:hstack",
          "table-toolbar",
          part("toolbar", ""),
          key="toolbar",
        ).children(kids),
      )
    }
    frame.push(table)
    if p.footer || state.page_size > 0 {
      let note = if many(p) {
        "\{ids.length()} of \{view.total} selected"
      } else if view.total == 1 {
        "1 row"
      } else {
        "\{view.total} rows"
      }
      let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
        slot_el(
          "ui:label",
          "table-note",
          part("note", "flex-1"),
          testid=base + "-note",
          key="note",
        )
        .prop_str("text", note)
        .text_child(note),
      ]
      if state.page_size > 0 {
        if p.page_sizes.length() > 1 {
          kids.push(
            menu_button(
              "page-size",
              "\{state.page_size} per page",
              p.page_sizes.map(fn(n) {
                @spec.Item::new(
                  n.to_string(),
                  label=n.to_string(),
                  checked=n == state.page_size,
                )
              }),
              fn(id) {
                if @behaviors.cell_number(id) is Some(n) {
                  change(fn(s) { s.set_page_size(n.to_int()) })
                }
              },
            ),
          )
        }
        kids.push(
          pagination(
            page=@Ui.Bind::of(view.page + 1, fn(n) {
              window.scrolled(0.0)
              change(fn(s) { s.go_to(n - 1) })
            }),
            total_pages=view.pages,
            testid=base + "-pages",
            key="pages",
          ),
        )
      }
      frame.push(
        slot_el("ui:hstack", "table-footer", part("footer", ""), key="footer").children(
          kids,
        ),
      )
    }
    slot_el(
      "ui:vstack",
      "table-frame",
      ("w-full flex-col gap-2 " + p.extra_class).trim().to_owned(),
      testid?=tag("frame"),
    ).children(frame)
  }
}

///|
pub fn data_table_def() -> ComponentDef[DataTableProps] {
  define_component_with_key(
    @spec.data_table_spec(),
    data_table_setup,
    data_table_props_key,
    props_eq=data_table_props_eq,
  )
}

///|
/// A table of text cells, or of what `cell` draws for a row and a column key.
///
/// `table_columns` describes the columns (`@behaviors.ColumnSpec`: width, pin,
/// grow, alignment, filter). The table then sorts, filters, searches and pages by
/// itself; what the user did is one value, `state`, kept inside unless bound.
/// Click a header to sort, with Shift by several columns; drag it to move the
/// column and its edge to resize it (double click: fit); its secondary click has
/// the rest. With `manual` the rows come sorted, filtered and paged from the app,
/// `total_rows` being how many there are on all pages. Plain `(id, label)`
/// `columns` only draw the rows given, sorted by the app.
///
/// `multiple`: Command (Control) and Shift choose several rows, by click or arrow
/// keys, and Command+A all; `checkboxes` adds a column for it. `selected_ids` has
/// them, `selected_id` the one chosen last. Sorting and paging keep them.
/// `row_menu` gives the menu of a row's secondary click, which selects the row
/// too; `on_row_menu` gets the row id and the item picked.
///
/// With `on_edit` the cells of columns that are `editable` can be changed: a
/// double click opens one, Return the first one of the row chosen. Return keeps
/// what was typed, Escape does not, Tab goes on to the next cell. It gets the row
/// id, the column key and the text; `can_edit` may refuse that, the field stays
/// open then.
///
/// `detail` draws what a row opens to; a row it gives nothing for has none. Its
/// arrow opens it, or the Right key. The column menu groups the rows by a column
/// that is `groupable`. Copy (Command+C) puts the chosen rows on the clipboard as
/// tab-separated text, which spreadsheets take.
///
/// `scrolls`: the rows scroll under the header, in what `class` gives the table or,
/// with a `viewport_height`, that high. Only those in view are mounted, all
/// `row_height` high and details `detail_height`.
///
/// While `loading` the rows there are stay, faded; without any, grey lines stand
/// for them. `toolbar` adds search, reset and the choice of columns, `footer` the counts, `page_size` the pages (without a state
/// of your own, which has it too).
pub fn[Msg, R] data_table(
  columns~ : Array[(String, String)] = [],
  rows~ : Array[@behaviors.DataTableRow] = [],
  table_columns? : @behaviors.TableColumns,
  rows_fn? : () -> Array[@behaviors.DataTableRow],
  state? : @Ui.Bind[@behaviors.TableState],
  initial_state? : @behaviors.TableState,
  page_size~ : Int32 = 0,
  manual~ : Bool = false,
  total_rows? : Int32,
  selected_id? : @Ui.Bind[String],
  initial_selected_id~ : String = "",
  multiple~ : Bool = false,
  checkboxes~ : Bool = false,
  selected_ids? : @Ui.Bind[Array[String]],
  initial_selected_ids~ : Array[String] = [],
  on_selection_change? : (Array[String]) -> Unit,
  sort_column? : @Ui.Bind[String],
  initial_sort_column~ : String = "",
  sort_dir? : @Ui.Bind[String],
  initial_sort_dir~ : String = "",
  row_height? : Double,
  viewport_height? : Double,
  scrolls~ : Bool = false,
  on_sort? : (String) -> Unit,
  on_sort_dir? : (String?, @behaviors.SortDir?) -> Unit,
  on_select? : (String) -> Unit,
  on_row_click? : (Int32, @behaviors.DataTableRow) -> Unit,
  row_menu? : (String) -> Array[@spec.Item],
  on_row_menu? : (String, String) -> Unit,
  cell? : (@behaviors.DataTableRow, String) -> @Ui.ViewNode[Msg, R]?,
  on_edit? : (String, String, String) -> Unit,
  can_edit? : (String, String, String) -> Bool,
  detail? : (@behaviors.DataTableRow) -> @Ui.ViewNode[Msg, R]?,
  detail_height? : Double,
  toolbar~ : Bool = false,
  footer~ : Bool = false,
  page_sizes~ : Array[Int32] = [10, 20, 50],
  loading~ : Bool = false,
  empty_text~ : String = "No rows.",
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = testid
  let packed_cell : ((@behaviors.DataTableRow, String) -> @Ui.ViewNode[
    @Ui.Dyn,
    @Ui.NoEnv,
  ]?)? = match cell {
    Some(f) =>
      Some(fn(row, key) { f(row, key).map(fn(node) { pack_content(node) }) })
    None => None
  }
  let packed_detail : ((@behaviors.DataTableRow) -> @Ui.ViewNode[
    @Ui.Dyn,
    @Ui.NoEnv,
  ]?)? = match detail {
    Some(f) => Some(fn(row) { f(row).map(fn(node) { pack_content(node) }) })
    None => None
  }
  let props : DataTableProps = {
    columns,
    rows,
    table_columns,
    rows_fn,
    state,
    initial_state: match (initial_state, page_size) {
      (None, n) if n > 0 => Some(@behaviors.TableState::new(page_size=n))
      _ => initial_state
    },
    manual,
    total_rows,
    selected_id,
    initial_selected_id,
    multiple,
    checkboxes,
    selected_ids,
    initial_selected_ids,
    on_selection_change,
    sort_column,
    initial_sort_column,
    sort_dir,
    initial_sort_dir,
    row_height,
    viewport_height,
    scrolls,
    on_sort,
    on_sort_dir,
    on_select,
    on_row_click,
    row_menu,
    on_row_menu,
    cell: packed_cell,
    on_edit,
    can_edit,
    detail: packed_detail,
    detail_height,
    toolbar,
    footer,
    page_sizes,
    loading,
    empty_text,
    extra_class: class,
    id,
    testid,
  }
  mount_registered(
    "DataTable",
    data_table_props_key,
    props,
    key?,
    on_emit=content_on_emit(),
  )
}
