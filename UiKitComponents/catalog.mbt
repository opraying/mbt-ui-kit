///|
/// The built-in component catalog as registry entries (§4, P4c): every
/// built-in core component is a `define_component` entry here (prop-bag
/// entries for the data-driven catalog, plus the typed pilots `Button`,
/// `Switch` and `Dialog` from `UiKitAuthoring`). Guest hosts dispatch to
/// these entries by name, so the guest and MoonBit-native paths share one
/// implementation. Layer-3 widget entries live in `UiKitWidgets`.

///|
type BagCtx = @UiKitAuthoring.BagCtx

///|
type KitNode = @Ui.ViewNode[@UiKitAuthoring.Silent, @Ui.NoEnv]

///|
/// The catalog spec named `name` (aborts on an unknown name: catalog
/// entries are declared against `@spec.all_component_specs()`).
pub fn catalog_spec(name : String) -> @spec.ComponentSpec {
  for s in @spec.all_component_specs() {
    if s.js_name == name {
      return s
    }
  }
  abort("UiKitComponents: no ComponentSpec named " + name)
}

///|
fn bag(
  name : String,
  render : (BagCtx) -> KitNode,
) -> @UiKitAuthoring.ComponentDef[@UiKitAuthoring.BagProps] {
  @UiKitAuthoring.define_bag_component(catalog_spec(name), render)
}

///|
fn json_menu_items(
  b : @spec.PropBag,
  key : String,
) -> (Array[@UiKit.MenuItemSpec], Map[String, String]) {
  let out : Array[@UiKit.MenuItemSpec] = []
  let subtitles : Map[String, String] = Map([])
  guard b.json(key) is Some(Array(arr)) else { return (out, subtitles) }
  for item in arr {
    match item {
      Object(obj) => {
        let id = match obj.get("id") {
          Some(String(s)) => s
          _ => ""
        }
        let label = match obj.get("label") {
          Some(String(s)) => s
          _ =>
            match obj.get("title") {
              Some(String(s)) => s
              _ => id
            }
        }
        let disabled = match obj.get("disabled") {
          Some(True) => true
          _ => false
        }
        let shortcut = match obj.get("shortcut") {
          Some(String(s)) => s
          _ => ""
        }
        match obj.get("subtitle") {
          Some(String(sub)) if !sub.is_empty() => subtitles.set(id, sub)
          _ => ()
        }
        out.push(@UiKit.MenuItemSpec::new(id, label, disabled~, shortcut~))
      }
      String(s) => out.push(@UiKit.MenuItemSpec::new(s, s))
      _ => ()
    }
  }
  (out, subtitles)
}

///|
fn json_table(
  b : @spec.PropBag,
) -> (Array[@UiKit.DataTableColumn], Array[@UiKit.DataTableRow]) {
  let cols : Array[@UiKit.DataTableColumn] = []
  let rows : Array[@UiKit.DataTableRow] = []
  match b.json("columns") {
    Some(Array(arr)) =>
      for c in arr {
        match c {
          Object(obj) => {
            let id = match obj.get("id") {
              Some(String(s)) => s
              _ => ""
            }
            let label = match obj.get("label") {
              Some(String(s)) => s
              _ => id
            }
            cols.push({ id, label, })
          }
          String(s) => cols.push({ id: s, label: s, })
          _ => ()
        }
      }
    _ => ()
  }
  match b.json("rows") {
    Some(Array(arr)) =>
      for r in arr {
        match r {
          Object(obj) => {
            let id = match obj.get("id") {
              Some(String(s)) => s
              _ => ""
            }
            let cells : Array[String] = []
            match obj.get("cells") {
              Some(Array(cs)) =>
                for cell in cs {
                  match cell {
                    String(s) => cells.push(s)
                    Number(n, ..) => cells.push(n.to_string())
                    True => cells.push("true")
                    False => cells.push("false")
                    _ => ()
                  }
                }
              _ => ()
            }
            rows.push({ id, cells, })
          }
          _ => ()
        }
      }
    _ => ()
  }
  (cols, rows)
}

///|
fn json_tree_rows(b : @spec.PropBag) -> Array[@UiKit.TreeViewRow] {
  let out : Array[@UiKit.TreeViewRow] = []
  guard b.json("rows") is Some(Array(arr)) else { return out }
  for r in arr {
    match r {
      Object(obj) => {
        let id = match obj.get("id") {
          Some(String(s)) => s
          _ => ""
        }
        let label = match obj.get("label") {
          Some(String(s)) => s
          _ => id
        }
        let depth = match obj.get("depth") {
          Some(Number(n, ..)) => n.to_int()
          _ => 0
        }
        let has_children = match obj.get("has_children") {
          Some(True) => true
          _ => false
        }
        let expanded = match obj.get("expanded") {
          Some(True) => true
          _ => false
        }
        out.push({ id, label, depth, has_children, expanded, })
      }
      _ => ()
    }
  }
  out
}

///|
fn suffix_testid(t : String?, suffix : String) -> String? {
  match t {
    Some(t) => Some(t + suffix)
    None => None
  }
}

///|
fn render_badge(c : BagCtx) -> KitNode {
  @UiKit.badge(
    c.str("label", default=c.str("text", default="Badge")),
    design=c.design,
    tone=c.str("tone", default="neutral"),
    dot=c.bool("dot"),
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_card(c : BagCtx) -> KitNode {
  @UiKit.card(
    [],
    design=c.design,
    title?=c.text_opt("title"),
    detail?=c.text_opt("detail"),
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_checkbox(c : BagCtx) -> KitNode {
  @UiKit.checkbox(
    checked=c.bool("checked"),
    label=c.str("label", default="Option"),
    design=c.design,
    disabled=c.bool("disabled"),
    on_toggle_cb=fn() {
      let next = !c.bool("checked")
      c.commit("checked", Bool(next), "change", [Bool(next)])
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_input(c : BagCtx) -> KitNode {
  @UiKit.input(
    value=c.str("value"),
    placeholder=c.str("placeholder"),
    input_type=c.str("input_type", default="text"),
    design=c.design,
    disabled=c.bool("disabled"),
    invalid=c.bool("invalid"),
    on_input=fn(val) {
      c.sync("value", Str(val))
      c.emit("input", [Str(val)])
      c.inert()
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_textarea(c : BagCtx) -> KitNode {
  @UiKit.textarea(
    value=c.str("value"),
    placeholder=c.str("placeholder"),
    design=c.design,
    disabled=c.bool("disabled"),
    on_input=fn(val) {
      c.sync("value", Str(val))
      c.emit("input", [Str(val)])
      c.inert()
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_slider(c : BagCtx) -> KitNode {
  @UiKit.slider(
    value=c.num("value", default=c.num("num_value")),
    min=c.num("min"),
    max=c.num("max", default=100.0),
    design=c.design,
    disabled=c.bool("disabled"),
    label=c.str("label"),
    on_change=fn(val) {
      c.sync("value", Num(val))
      c.emit("change", [Num(val)])
      c.inert()
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_progress(c : BagCtx) -> KitNode {
  @UiKit.progress(
    value=c.num("value"),
    indeterminate=c.bool("indeterminate"),
    label=c.str("label"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_radio_group(c : BagCtx) -> KitNode {
  let opts = @UiKitAuthoring.bag_pairs(c.props, "options")
  @UiKit.radio_group(
    opts[:],
    value=c.str("value"),
    design=c.design,
    disabled=c.bool("disabled"),
    on_change_cb=fn(val) { c.commit("value", Str(val), "change", [Str(val)]) },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_toggle_group(c : BagCtx) -> KitNode {
  let opts = @UiKitAuthoring.bag_pairs(c.props, "options")
  let selected_ids = @UiKitAuthoring.bag_str_array(c.props, "selected_ids")
  @UiKit.toggle_group(
    opts[:],
    active=c.str("active", default=c.str("value")),
    selected_ids=selected_ids[:],
    design=c.design,
    disabled=c.bool("disabled"),
    fill=c.bool("fill"),
    on_toggle_cb=fn(val) { c.commit("active", Str(val), "toggle", [Str(val)]) },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_callout(c : BagCtx) -> KitNode {
  @UiKit.callout(
    [],
    title=c.str("title"),
    tone=c.str("tone", default="neutral"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_separator(c : BagCtx) -> KitNode {
  @UiKit.separator(
    vertical=c.bool("vertical"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_avatar(c : BagCtx) -> KitNode {
  @UiKit.avatar(
    c.str("initials", default=c.str("label", default="?")),
    size=c.str("size", default="md"),
    tone=c.str("tone", default="accent"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_kbd(c : BagCtx) -> KitNode {
  @UiKit.kbd(
    c.str("text", default=c.str("label", default="⌘K")),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_skeleton(c : BagCtx) -> KitNode {
  @UiKit.skeleton(
    variant=c.str("variant", default="block"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_tabs(c : BagCtx) -> KitNode {
  let items = @UiKitAuthoring.bag_pairs(c.props, "items")
  let active = c.str(
    "active",
    default=if items.is_empty() { "" } else { items[0].0 },
  )
  @UiKit.tabs(
    items[:],
    active~,
    design=c.design,
    on_select_cb=fn(tab_id) {
      c.commit("active", Str(tab_id), "select", [Str(tab_id)])
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_accordion(c : BagCtx) -> KitNode {
  let raw_items = @UiKitAuthoring.bag_pairs(c.props, "items")
  let active = c.str("active")
  let open_ids = @UiKitAuthoring.bag_str_array(c.props, "open_ids")
  let items : Array[@UiKit.AccordionItem[@UiKitAuthoring.Silent, @Ui.NoEnv]] = []
  for pair in raw_items {
    let is_open = pair.0 == active || open_ids.contains(pair.0)
    items.push({
      id: pair.0,
      title: pair.1,
      open: is_open,
      body: @Ui.ViewNode::empty(),
    })
  }
  @UiKit.accordion(
    items[:],
    design=c.design,
    on_toggle_cb=fn(item_id) {
      let next = if c.str("active") == item_id { "" } else { item_id }
      c.commit("active", Str(next), "toggle", [Str(item_id)])
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_sheet(c : BagCtx) -> KitNode {
  @UiKit.sheet(
    [],
    open=c.bool("open"),
    side=c.str("side", default="right"),
    design=c.design,
    close_on_backdrop=c.bool("close_on_backdrop", default=true),
    on_dismiss_cb=fn() { c.commit("open", Bool(false), "dismiss", []) },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_popover(c : BagCtx) -> KitNode {
  @UiKit.popover(
    [],
    open=c.bool("open"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_tooltip(c : BagCtx) -> KitNode {
  @UiKit.tooltip(
    c.str("text", default=c.str("label")),
    open=c.bool("open", default=true),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_menu(c : BagCtx) -> KitNode {
  let (items, subtitles) = json_menu_items(c.props, "items")
  @UiKit.menu(
    items[:],
    open=c.bool("open", default=true),
    highlighted=c.str("highlighted"),
    subtitles~,
    design=c.design,
    on_select_cb=fn(item_id) { c.emit("select", [Str(item_id)]) },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_select(c : BagCtx) -> KitNode {
  let opts = @UiKitAuthoring.bag_pairs(c.props, "options")
  @UiKit.select(
    opts[:],
    value=c.str("value"),
    placeholder=c.str("placeholder", default="Select…"),
    open=c.bool("open"),
    highlighted=c.str("highlighted"),
    design=c.design,
    disabled=c.bool("disabled"),
    on_toggle_cb=fn() {
      let next = !c.bool("open")
      c.commit("open", Bool(next), "open_change", [Bool(next)])
    },
    on_select_cb=fn(val) {
      c.sync("value", Str(val))
      c.sync("open", Bool(false))
      c.emit("select", [Str(val)])
      c.refresh()
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_toast(c : BagCtx) -> KitNode {
  if !c.bool("open", default=true) {
    return @Ui.ViewNode::empty()
  }
  @UiKit.toast(
    title=c.str("title", default="Notification"),
    body=c.str("body"),
    design=c.design,
    on_dismiss_cb=fn() { c.commit("open", Bool(false), "dismiss", []) },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_breadcrumb(c : BagCtx) -> KitNode {
  let items = @UiKitAuthoring.bag_pairs(c.props, "items")
  @UiKit.breadcrumb(
    items[:],
    design=c.design,
    on_navigate_cb=fn(item_id) { c.emit("navigate", [Str(item_id)]) },
    separator_text=c.str("separator", default="/"),
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_pagination(c : BagCtx) -> KitNode {
  @UiKit.pagination(
    page=c.num("page", default=1.0).to_int(),
    total_pages=c.num("total_pages", default=1.0).to_int(),
    disabled=c.bool("disabled"),
    prev_label=c.str("prev_label", default="Prev"),
    next_label=c.str("next_label", default="Next"),
    design=c.design,
    on_page_cb=fn(p) {
      c.commit("page", Num(p.to_double()), "change", [Num(p.to_double())])
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_empty_state(c : BagCtx) -> KitNode {
  @UiKit.empty_state(
    title=c.str("title", default="Empty"),
    detail=c.str("detail"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_combobox(c : BagCtx) -> KitNode {
  let opts = @UiKitAuthoring.bag_pairs(c.props, "options")
  let query = c.str("query")
  let q = query.trim().to_owned().to_lower()
  let filtered : Array[(String, String)] = []
  for opt in opts {
    if q.is_empty() || opt.1.to_lower().contains(q) {
      filtered.push(opt)
    }
  }
  let rows : Array[KitNode] = [
    @UiKit.input(
      value=query,
      placeholder=c.str("placeholder", default="Search…"),
      input_type="search",
      design=c.design,
      on_input=fn(next_q) {
        c.sync("query", Str(next_q))
        c.emit("query", [Str(next_q)])
        c.inert()
      },
      extra_class=c.extra_class(),
      testid?=c.testid(),
    ),
  ]
  if c.bool("open") {
    rows.push(
      @UiKit.select_panel(
        filtered[:],
        value=c.str("selected", default=c.str("value")),
        panel_part_key="combobox.panel",
        design=c.design,
        on_select_cb=fn(val) {
          c.sync("selected", Str(val))
          c.sync("open", Bool(false))
          c.emit("select", [Str(val)])
          c.refresh()
        },
      ),
    )
  }
  @Ui.ViewBuilder::make("ui:vstack")
  .attr("class", "flex-col gap-1")
  .prop_str("class", "flex-col gap-1")
  .prop_str("chrome", "styled")
  .children(rows)
}

///|
fn render_command_palette(c : BagCtx) -> KitNode {
  if !c.bool("open") {
    return @Ui.ViewNode::empty()
  }
  let (items, subtitles) = json_menu_items(c.props, "commands")
  let query = c.str("query")
  let q = query.trim().to_owned().to_lower()
  let filtered : Array[@UiKit.MenuItemSpec] = []
  for cmd in items {
    if q.is_empty() || cmd.label.to_lower().contains(q) {
      filtered.push(cmd)
    }
  }
  let panel_cls = @UiKit.part_class(
    c.design,
    "command.panel",
    extra=c.extra_class(),
  )
  let list_cls = @UiKit.part_class(c.design, "command.list")
  let content : KitNode = @Ui.ViewBuilder::make("ui:vstack")
    .prop_str("chrome", "styled")
    .prop_str("class", panel_cls)
    .children([
      @UiKit.input(
        value=query,
        placeholder=c.str("placeholder", default="Type a command…"),
        input_type="search",
        design=c.design,
        on_input=fn(next_q) {
          c.sync("query", Str(next_q))
          c.emit("query", [Str(next_q)])
          c.inert()
        },
      ),
      @Ui.ViewBuilder::make("ui:vstack")
      .prop_str("chrome", "styled")
      .prop_str("class", list_cls)
      .children([
        @UiKit.menu(
          filtered[:],
          open=true,
          highlighted=c.str("highlighted"),
          subtitles~,
          design=c.design,
          on_select_cb=fn(cmd_id) {
            c.commit("open", Bool(false), "select", [Str(cmd_id)])
          },
        ),
      ]),
    ])
  @UiKit.dialog(
    [content],
    open=true,
    design=c.design,
    on_dismiss_cb=fn() { c.commit("open", Bool(false), "dismiss", []) },
    testid?=c.testid(),
  )
}

///|
fn render_data_table(c : BagCtx) -> KitNode {
  let (cols, rows) = json_table(c.props)
  @UiKit.data_table(
    cols[:],
    rows[:],
    selected_id=c.str("selected_id"),
    sort_column=c.str("sort_column"),
    sort_dir=c.str("sort_dir"),
    design=c.design,
    on_sort_cb=fn(col_id) { c.emit("sort", [Str(col_id)]) },
    on_select_row_cb=fn(row_id) {
      c.commit("selected_id", Str(row_id), "select", [Str(row_id)])
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_field(c : BagCtx) -> KitNode {
  @UiKit.field(
    @Ui.ViewNode::empty(),
    label=c.str("label"),
    hint=c.str("hint"),
    error=c.str("error"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_tree_view(c : BagCtx) -> KitNode {
  let rows = json_tree_rows(c.props)
  @UiKit.tree_view(
    rows[:],
    selected_id=c.str("selected_id"),
    design=c.design,
    on_toggle_cb=fn(row_id) { c.emit("toggle", [Str(row_id)]) },
    on_select_cb=fn(row_id) {
      c.commit("selected_id", Str(row_id), "select", [Str(row_id)])
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
/// `NavStack` header. Hosts resolve the effective header props (title,
/// subtitle, `header_hidden`, `can_back`) from the active screen into the
/// bag before rendering.
fn render_nav_stack(c : BagCtx) -> KitNode {
  if c.bool("header_hidden") {
    return @Ui.ViewNode::empty()
  }
  let testid = c.testid()
  @UiKit.nav_header_bar(
    title=c.str("title"),
    subtitle=c.str("subtitle"),
    back_label=c.str("back_label", default="Back"),
    can_back=c.bool("can_back"),
    large_title=c.bool("large_title"),
    design=c.design,
    on_back_cb=fn() { c.emit("back", []) },
    back_testid?=suffix_testid(testid, "-back"),
    testid?=suffix_testid(testid, "-header"),
  )
}

///|
fn render_nav_tabs(c : BagCtx) -> KitNode {
  let pairs = @UiKitAuthoring.bag_pairs(c.props, "items")
  let testid = c.testid()
  @UiKit.nav_tabs_bar(
    pairs[:],
    active=c.str("active"),
    placement=c.str("placement", default="top"),
    design=c.design,
    on_change_cb=fn(val) { c.commit("active", Str(val), "change", [Str(val)]) },
    item_testid_prefix?=testid,
    testid?=suffix_testid(testid, "-bar"),
  )
}

///|
/// Structural navigation containers render nothing themselves (their
/// children live in host slots).
fn render_nothing(_c : BagCtx) -> KitNode {
  @Ui.ViewNode::empty()
}

///|
/// The prop-bag catalog definitions, in catalog order.
pub fn catalog_bag_defs() -> Array[
  @UiKitAuthoring.ComponentDef[@UiKitAuthoring.BagProps],
] {
  [
    bag("Badge", render_badge),
    bag("Card", render_card),
    bag("Checkbox", render_checkbox),
    bag("Tabs", render_tabs),
    bag("Input", render_input),
    bag("TextArea", render_textarea),
    bag("Field", render_field),
    bag("Slider", render_slider),
    bag("Progress", render_progress),
    bag("Separator", render_separator),
    bag("Callout", render_callout),
    bag("Skeleton", render_skeleton),
    bag("Avatar", render_avatar),
    bag("Kbd", render_kbd),
    bag("RadioGroup", render_radio_group),
    bag("ToggleGroup", render_toggle_group),
    bag("Accordion", render_accordion),
    bag("Sheet", render_sheet),
    bag("Popover", render_popover),
    bag("Tooltip", render_tooltip),
    bag("Menu", render_menu),
    bag("Select", render_select),
    bag("Toast", render_toast),
    bag("Breadcrumb", render_breadcrumb),
    bag("Pagination", render_pagination),
    bag("EmptyState", render_empty_state),
    bag("Combobox", render_combobox),
    bag("CommandPalette", render_command_palette),
    bag("DataTable", render_data_table),
    bag("TreeView", render_tree_view),
    bag("NavStack", render_nav_stack),
    bag("NavScreen", render_nothing),
    bag("NavTabs", render_nav_tabs),
    bag("NavSplit", render_nothing),
  ]
}

///|
/// Add `defs` to `registry`, aborting on a registration error (catalog
/// definitions are static; a failure is a programming error).
pub fn add_all(
  registry : @UiKitAuthoring.ComponentRegistry,
  defs : Array[@UiKitAuthoring.ComponentDef[@UiKitAuthoring.BagProps]],
) -> Unit {
  for d in defs {
    match registry.add(d) {
      Ok(_) => ()
      Err(e) =>
        abort(
          "UiKitComponents: failed to register " +
          d.spec().js_name +
          ": " +
          @debug.to_string(e),
        )
    }
  }
}

///|
/// A registry with every core built-in: the typed pilots (`Button`,
/// `Switch`, `Dialog`) plus the prop-bag catalog entries.
pub fn catalog_registry() -> @UiKitAuthoring.ComponentRegistry {
  let registry = @UiKitAuthoring.builtin_registry()
  add_all(registry, catalog_bag_defs())
  registry
}

///|
/// A `KitEnv` over `catalog_registry()` for `skin`.
pub fn catalog_env(skin : @skin.Skin) -> @UiKitAuthoring.KitEnv {
  @UiKitAuthoring.KitEnv::new(
    skin,
    catalog_registry(),
    @spec.AgentRegistry::new(),
  )
}
