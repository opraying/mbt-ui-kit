///|
/// Tier 3 Navigation, Data & Workbench Components (`breadcrumb`, `pagination`,
/// `empty_state`, `combobox`, `command_palette`, `data_table`, `tree_view`,
/// `split_view`, `sidebar_shell`) — 100% semantic Tailwind tokens.

///|
/// Breadcrumb trail (`items`: `(id, label)` pairs; last item renders as current page).
pub fn[Msg, R] breadcrumb(
  items : ArrayView[(String, String)],
  design~ : @tw.DesignSystemSpec = @recipes.active_design_system(),
  on_navigate? : (String) -> Msg,
  on_navigate_cb? : (String) -> Unit,
  separator_text~ : String = "/",
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let row_cls = part_class(design, "breadcrumb.row", extra=extra_class)
  let sep_cls = part_class(design, "breadcrumb.sep")
  let cur_cls = part_class(design, "breadcrumb.item.current")
  let idle_cls = part_class(design, "breadcrumb.item.idle")
  let cur_lbl = part_class(design, "breadcrumb.label.current")
  let idle_lbl = part_class(design, "breadcrumb.label.idle")
  let nodes : Array[@ui.ViewNode[Msg, R]] = []
  let last = items.length() - 1
  for i = 0; i < items.length(); i = i + 1 {
    let (id, label) = items[i]
    if i > 0 {
      nodes.push(styled_text("breadcrumb-sep", sep_cls, separator_text))
    }
    if i == last {
      nodes.push(
        styled_el(tag_hstack, "breadcrumb-current", cur_cls, key=id)
        .attr("aria-current", "page")
        .children([styled_text("breadcrumb-label", cur_lbl, label)]),
      )
    } else {
      let btn = with_mapped_click(
        styled_el(
          tag_row_button,
          "breadcrumb-item",
          idle_cls,
          role="link",
          key=id,
        ),
        false,
        id,
        on_navigate,
        on_navigate_cb,
      )
      nodes.push(
        btn.children([styled_text("breadcrumb-label", idle_lbl, label)]),
      )
    }
  }
  styled_el(
    tag_hstack,
    "breadcrumb-row",
    row_cls,
    role="navigation",
    testid?,
    key?,
  )
  .attr("aria-label", "Breadcrumb")
  .children(nodes)
}

///|
fn pagination_window(
  page : Int32,
  total_pages : Int32,
  visible_pages : Int32,
) -> Array[Int32] {
  if total_pages <= 0 {
    return []
  }
  let vis = if visible_pages < 5 { 5 } else { visible_pages }
  let cur = if page < 1 {
    1
  } else if page > total_pages {
    total_pages
  } else {
    page
  }
  if total_pages <= vis {
    let out : Array[Int32] = []
    for p = 1; p <= total_pages; p = p + 1 {
      out.push(p)
    }
    return out
  }
  let side = (vis - 3) / 2
  let start = if cur <= side + 1 {
    2
  } else if cur > total_pages - side - 1 {
    total_pages - side - 1
  } else {
    cur - side
  }
  let end = if cur >= total_pages - side {
    total_pages - 1
  } else if cur <= side + 1 {
    side + 2
  } else {
    cur + side
  }
  let out : Array[Int32] = [1]
  if start > 2 {
    out.push(-1)
  }
  for p = start; p <= end; p = p + 1 {
    out.push(p)
  }
  if end < total_pages - 1 {
    out.push(-1)
  }
  out.push(total_pages)
  out
}

///|
/// Page switcher (`page` is 1-based, `total_pages >= 1`) with Prev/Next and ellipsis gaps.
pub fn[Msg, R] pagination(
  page~ : Int32,
  total_pages~ : Int32,
  visible_pages~ : Int32 = 5,
  disabled~ : Bool = false,
  prev_label~ : String = "Prev",
  next_label~ : String = "Next",
  design~ : @tw.DesignSystemSpec = @recipes.active_design_system(),
  on_page? : (Int32) -> Msg,
  on_page_cb? : (Int32) -> Unit,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let row_cls = part_class(design, "pagination.row", extra=extra_class)
  let gap_cls = part_class(
    design,
    "pagination.gap",
    extra="min-w-[20px] h-(--control-h-sm)",
  )
  let gap_lbl_cls = part_class(design, "pagination.gapLabel")
  let total = if total_pages < 1 { 1 } else { total_pages }
  let cur = if page < 1 { 1 } else if page > total { total } else { page }
  let prefix = match testid {
    Some(t) if !t.is_empty() => t
    _ => "pagination"
  }
  let make_btn = fn(
    btn_id : String,
    lbl : String,
    selected : Bool,
    is_dis : Bool,
    target_p : Int32,
    btn_key : String,
  ) -> @ui.ViewNode[Msg, R] {
    let root_extra = if selected {
      "bg-primary"
    } else if is_dis {
      "opacity-40"
    } else {
      ""
    }
    let lbl_extra = if selected {
      "font-bold text-primary-foreground"
    } else if is_dis {
      "text-muted-foreground"
    } else {
      ""
    }
    let item_cls = part_class(design, "pagination.root", extra=root_extra)
    let lbl_cls = part_class(design, "pagination.label", extra=lbl_extra)
    let b = with_mapped_click(
      styled_el(
        tag_row_button,
        "pagination-item",
        item_cls,
        role="button",
        state=if is_dis {
          "disabled"
        } else if selected {
          "selected"
        } else {
          "idle"
        },
        disabled=is_dis,
        testid=btn_id,
        key=btn_key,
      ).attr("aria-current", if selected { "page" } else { "false" }),
      is_dis,
      target_p,
      on_page,
      on_page_cb,
    )
    b.children([styled_text("pagination-label", lbl_cls, lbl)])
  }
  let nodes : Array[@ui.ViewNode[Msg, R]] = [
    make_btn(
      "\{prefix}-prev",
      prev_label,
      false,
      disabled || cur <= 1,
      cur - 1,
      "prev",
    ),
  ]
  for tok in pagination_window(cur, total, visible_pages) {
    if tok < 0 {
      nodes.push(
        styled_el(tag_hstack, "pagination-gap", gap_cls).children([
          styled_text("pagination-gap-label", gap_lbl_cls, "…"),
        ]),
      )
    } else {
      nodes.push(
        make_btn(
          "\{prefix}-page-\{tok}",
          tok.to_string(),
          tok == cur,
          disabled,
          tok,
          "p-\{tok}",
        ),
      )
    }
  }
  nodes.push(
    make_btn(
      "\{prefix}-next",
      next_label,
      false,
      disabled || cur >= total,
      cur + 1,
      "next",
    ),
  )
  styled_el(
    tag_hstack,
    "pagination-row",
    row_cls,
    role="navigation",
    testid?,
    key?,
  )
  .attr("aria-label", "Pagination")
  .children(nodes)
}

///|
/// Empty state card with title, optional detail, and optional action slot.
pub fn[Msg, R] empty_state(
  title~ : String,
  detail~ : String = "",
  action? : @ui.ViewNode[Msg, R],
  design~ : @tw.DesignSystemSpec = @recipes.active_design_system(),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "empty.root", extra=extra_class)
  let title_cls = part_class(design, "empty.title")
  let detail_cls = part_class(design, "empty.detail")
  let items : Array[@ui.ViewNode[Msg, R]] = [
    styled_text("empty-title", title_cls, title),
  ]
  if !detail.is_empty() {
    items.push(styled_text("empty-detail", detail_cls, detail))
  }
  match action {
    Some(a) => items.push(a)
    None => ()
  }
  styled_el(tag_vstack, "empty-root", root_cls, role="status", key?).children(
    items,
  )
}

///|
/// Filterable Combobox combining `input` + `select` dropdown panel.
pub fn[Msg, R] combobox(
  options : ArrayView[(String, String)],
  query~ : String = "",
  selected~ : String = "",
  open~ : Bool = false,
  placeholder~ : String = "Search…",
  design~ : @tw.DesignSystemSpec = @recipes.active_design_system(),
  on_query? : (String) -> Msg,
  on_select? : (String) -> Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let children : Array[@ui.ViewNode[Msg, R]] = [
    input(
      value=query,
      placeholder~,
      input_type="search",
      design~,
      on_input?=on_query,
      extra_class~,
    ),
  ]
  if open {
    let q = query.trim().to_owned().to_lower()
    let panel_cls = part_class(design, "select.panel")
    let opt_cls = part_class(design, "select.option")
    let opt_lbl = part_class(design, "select.optionText")
    let opt_sel = part_class(design, "select.optionTextSelected")
    let rows : Array[@ui.ViewNode[Msg, R]] = []
    for opt in options {
      let (id, lbl) = opt
      if q.is_empty() || lbl.to_lower().contains(q) {
        let is_sel = id == selected
        let mut r = styled_el(
          tag_row_button,
          "combobox-option",
          opt_cls,
          role="option",
          state=if is_sel { "selected" } else { "idle" },
          key=id,
        ).attr("aria-selected", if is_sel { "true" } else { "false" })
        match on_select {
          Some(f) => r = r.on_click(f(id))
          None => ()
        }
        rows.push(
          r.children([
            styled_text(
              "combobox-option-text",
              if is_sel {
                opt_sel
              } else {
                opt_lbl
              },
              lbl,
            ),
          ]),
        )
      }
    }
    children.push(
      styled_el(
        tag_vstack,
        "combobox-panel",
        panel_cls,
        role="listbox",
        state="open",
      ).children(rows),
    )
  }
  styled_el(tag_vstack, "combobox-root", "relative flex-col gap-1", key?).children(
    children,
  )
}

///|
/// Command Palette modal combining search input + filtered command actions.
pub fn[Msg, R] command_palette(
  commands : ArrayView[MenuItemSpec],
  open~ : Bool,
  query~ : String = "",
  highlighted~ : String = "",
  placeholder~ : String = "Type a command…",
  design~ : @tw.DesignSystemSpec = @recipes.active_design_system(),
  on_query? : (String) -> Msg,
  on_select? : (String) -> Msg,
  on_dismiss? : Msg,
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  if !open {
    return @ui.ViewNode::empty()
  }
  let q = query.trim().to_owned().to_lower()
  let filtered : Array[MenuItemSpec] = []
  for cmd in commands {
    if q.is_empty() || cmd.label.to_lower().contains(q) {
      filtered.push(cmd)
    }
  }
  let panel_cls = part_class(design, "command.panel")
  let list_cls = part_class(design, "command.list")
  let content = styled_el(tag_vstack, "command-panel", panel_cls).children([
    input(
      value=query,
      placeholder~,
      input_type="search",
      design~,
      on_input?=on_query,
    ),
    styled_el(tag_vstack, "command-list", list_cls).children([
      menu(filtered, open=true, highlighted~, design~, on_select?),
    ]),
  ])
  dialog([content], open=true, design~, on_dismiss?, key?)
}

///|
/// DataTable column & row types.
pub(all) struct DataTableColumn {
  id : String
  label : String
}

///|
pub(all) struct DataTableRow {
  id : String
  cells : Array[String]
}

///|
/// Portable DataTable with clickable header sort and selectable rows.
pub fn[Msg, R] data_table(
  columns : ArrayView[DataTableColumn],
  rows : ArrayView[DataTableRow],
  selected_id~ : String = "",
  design~ : @tw.DesignSystemSpec = @recipes.active_design_system(),
  on_sort? : (String) -> Msg,
  on_select_row? : (String) -> Msg,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "table.root", extra=extra_class)
  let header_cls = part_class(design, "table.header")
  let head_cell_cls = part_class(design, "table.headCell")
  let row_cls = part_class(design, "table.row")
  let cell_cls = part_class(design, "table.cell")

  let head_cells : Array[@ui.ViewNode[Msg, R]] = []
  for col in columns {
    let mut hc = styled_el(
      tag_row_button,
      "table-head-cell",
      head_cell_cls,
      role="columnheader",
      key=col.id,
    )
    match on_sort {
      Some(f) => hc = hc.on_click(f(col.id))
      None => ()
    }
    head_cells.push(
      hc.children([styled_text("table-head-label", "text-inherit", col.label)]),
    )
  }
  let body_nodes : Array[@ui.ViewNode[Msg, R]] = [
    styled_el(tag_hstack, "table-header", header_cls, role="row").children(
      head_cells,
    ),
  ]
  for row in rows {
    let is_sel = !selected_id.is_empty() && row.id == selected_id
    let mut r = styled_el(
      tag_row_button,
      "table-row",
      row_cls,
      role="row",
      state=if is_sel { "selected" } else { "idle" },
      key=row.id,
    ).attr("aria-selected", if is_sel { "true" } else { "false" })
    match on_select_row {
      Some(f) => r = r.on_click(f(row.id))
      None => ()
    }
    let cells : Array[@ui.ViewNode[Msg, R]] = []
    for c in row.cells {
      cells.push(styled_text("table-cell", cell_cls, c, role="cell"))
    }
    body_nodes.push(r.children(cells))
  }
  styled_el(tag_vstack, "table-root", root_cls, role="table", testid?, key?).children(
    body_nodes,
  )
}

///|
/// Flat rendered TreeView row descriptor (directly compatible with `UiKitBehaviors::TreeFlat`).
pub(all) struct TreeViewRow {
  id : String
  label : String
  depth : Int32
  has_children : Bool
  expanded : Bool
}

///|
/// Portable TreeView with depth indentation, expand chevrons, and selection.
pub fn[Msg, R] tree_view(
  rows : ArrayView[TreeViewRow],
  selected_id~ : String = "",
  design~ : @tw.DesignSystemSpec = @recipes.active_design_system(),
  on_toggle? : (String) -> Msg,
  on_select? : (String) -> Msg,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "tree.root", extra=extra_class)
  let row_cls = part_class(design, "tree.row")
  let lbl_cls = part_class(design, "tree.label")
  let chev_cls = part_class(design, "tree.chevron")
  let nodes : Array[@ui.ViewNode[Msg, R]] = []
  for row in rows {
    let is_sel = !selected_id.is_empty() && row.id == selected_id
    let pad = row.depth * 14 + 8
    let row_pad_cls = "\{row_cls} pl-[\{pad}px]"
    let mut r = styled_el(
      tag_row_button,
      "tree-row",
      row_pad_cls,
      role="treeitem",
      state=if is_sel { "selected" } else { "idle" },
      key=row.id,
    ).attr("aria-expanded", if row.expanded { "true" } else { "false" })
    match on_select {
      Some(f) => r = r.on_click(f(row.id))
      None => ()
    }
    let glyph = if !row.has_children {
      " "
    } else if row.expanded {
      "▾"
    } else {
      "▸"
    }
    let mut chev = styled_el(tag_row_button, "tree-chevron", chev_cls)
    if row.has_children {
      match on_toggle {
        Some(f) => chev = chev.on_click(f(row.id))
        None => ()
      }
    }
    nodes.push(
      r.children([
        chev.children([styled_text("tree-chevron-glyph", chev_cls, glyph)]),
        styled_text("tree-label", lbl_cls, row.label),
      ]),
    )
  }
  styled_el(tag_vstack, "tree-root", root_cls, role="tree", testid?, key?).children(
    nodes,
  )
}

///|
/// Two-pane SplitView with draggable divider handle.
pub fn[Msg, R] split_view(
  leading : @ui.ViewNode[Msg, R],
  trailing : @ui.ViewNode[Msg, R],
  design~ : @tw.DesignSystemSpec = @recipes.active_design_system(),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "split.root", extra=extra_class)
  let pane_cls = part_class(design, "split.pane")
  let div_cls = part_class(design, "split.divider")
  styled_el(tag_hstack, "split-root", root_cls, key?).children([
    styled_el(tag_vstack, "split-pane-leading", pane_cls).children([leading]),
    styled_el(tag_divider, "split-divider", div_cls, role="separator").to_node(),
    styled_el(tag_vstack, "split-pane-trailing", pane_cls).children([trailing]),
  ])
}

///|
/// Sidebar section descriptor (`title`, `items`: `(id, label)` pairs).
pub(all) struct SidebarNavSection {
  title : String
  items : Array[(String, String)]
}

///|
/// Application shell with navigation sidebar rail and main content pane.
pub fn[Msg, R] sidebar_shell(
  sections : ArrayView[SidebarNavSection],
  main : @ui.ViewNode[Msg, R],
  active_id~ : String = "",
  design~ : @tw.DesignSystemSpec = @recipes.active_design_system(),
  on_select? : (String) -> Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let shell_cls = part_class(design, "sidebar.shell", extra=extra_class)
  let rail_cls = part_class(design, "sidebar.rail")
  let sec_cls = part_class(design, "sidebar.sectionTitle")
  let item_cls = part_class(design, "sidebar.item")
  let main_cls = part_class(design, "sidebar.main")
  let rail_nodes : Array[@ui.ViewNode[Msg, R]] = []
  for sec in sections {
    if !sec.title.is_empty() {
      rail_nodes.push(styled_text("sidebar-section-title", sec_cls, sec.title))
    }
    for item in sec.items {
      let (id, label) = item
      let selected = id == active_id
      let mut btn = styled_el(
        tag_row_button,
        "sidebar-item",
        item_cls,
        role="button",
        state=if selected { "selected" } else { "idle" },
        key=id,
      )
      match on_select {
        Some(f) => btn = btn.on_click(f(id))
        None => ()
      }
      rail_nodes.push(
        btn.children([styled_text("sidebar-item-label", "text-inherit", label)]),
      )
    }
  }
  styled_el(tag_hstack, "sidebar-shell", shell_cls, key?).children([
    styled_el(tag_scroll, "sidebar-rail", rail_cls, role="navigation")
    .prop_bool("vertical", true)
    .children(rail_nodes),
    styled_el(tag_scroll, "sidebar-main", main_cls, role="main")
    .prop_bool("vertical", true)
    .children([main]),
  ])
}
