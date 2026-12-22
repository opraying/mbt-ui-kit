///|
/// Collection, command, and data-presentation typed registry entries (Phase B):
/// `Combobox`, `CommandPalette`, `DataTable`, and `TreeView`.

// =============================================================================
// Shared Select / Menu list builders inside UiKitAuthoring
// =============================================================================

///|
fn render_select_listbox(
  design : @tw.DesignSystemSpec,
  check_color : UInt32,
  options : Array[(String, String)],
  value~ : String = "",
  selected_values~ : Array[String] = [],
  highlighted~ : String = "",
  disabled_values~ : Array[String] = [],
  show_check~ : Bool = false,
  panel_part_key~ : String = "select.panel",
  on_select~ : (String) -> Unit,
  extra_class~ : String = "",
  option_extra_class~ : String = "",
  option_testid_prefix~ : String = "",
  testid? : String,
) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
  let panel_cls = @skin.part_class(design, panel_part_key, extra=extra_class)
  let opt_cls = @skin.part_class(
    design,
    "select.option",
    extra=option_extra_class,
  )
  let opt_text_cls = @skin.part_class(design, "select.optionText")
  let opt_sel_cls = @skin.part_class(design, "select.optionTextSelected")
  let nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
  for opt in options {
    let (opt_id, opt_lbl) = opt
    let is_dis = disabled_values.contains(opt_id)
    let is_sel = (!value.is_empty() && opt_id == value) ||
      selected_values.contains(opt_id)
    let is_hi = !highlighted.is_empty() && opt_id == highlighted
    let state = if is_dis {
      "disabled"
    } else if is_sel {
      "selected"
    } else if is_hi {
      "highlighted"
    } else {
      "idle"
    }
    let opt_tid = if option_testid_prefix.is_empty() {
      None
    } else {
      Some(option_testid_prefix + opt_id)
    }
    let mut row = slot_el(
      "ui:row_button",
      "select-option",
      opt_cls,
      role="option",
      state~,
      disabled=is_dis,
      testid?=opt_tid,
      key=opt_id,
    ).attr("aria-selected", if is_sel { "true" } else { "false" })
    row = row.prop_bool("reveal", is_hi)
    if is_hi {
      row = row
        .attr("data-highlighted", "true")
        .prop_str(
          "class",
          @skin.part_class(
            design,
            "select.option",
            extra=option_extra_class + " bg-hover",
          ),
        )
    }
    if !is_dis {
      let picked = opt_id
      row = row.on_ex("click", fn(_) {
        on_select(picked)
        None
      })
    }
    let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
      slot_el(
        "ui:label",
        "select-option-label",
        if is_sel {
          opt_sel_cls
        } else {
          opt_text_cls
        },
      )
      .prop_str("text", opt_lbl)
      .text_child(opt_lbl),
    ]
    if show_check && is_sel {
      kids.push(glyph_view(Check, color=check_color, stroke=2.5))
    }
    nodes.push(row.children(kids))
  }
  slot_el("ui:vstack", "select-panel", panel_cls, role="listbox", testid?).children(
    menu_rows(nodes),
  )
}

///|
/// The row the keyboard acts on: `wanted` while it is still listed, else the
/// first one.
fn active_row(ids : Array[String], wanted : String) -> String {
  if ids.contains(wanted) {
    wanted
  } else {
    ids.get(0).unwrap_or("")
  }
}

///|
/// The row `step` away from `current`, wrapping at both ends.
fn move_row(ids : Array[String], current : String, step : Int32) -> String {
  let n = ids.length()
  if n == 0 {
    return ""
  }
  let at = ids.search(current).unwrap_or(0)
  ids[(at + step + n) % n]
}

///|
/// Where `key` moves the selection of a list of `n` rows from row `at` (`None` =
/// nothing selected). `None` when the key does nothing. Lists stop at their
/// ends, unlike the menus above.
pub fn step_list(key : String, at : Int32?, n : Int32) -> Int32? {
  if n == 0 {
    return None
  }
  let next = match (key, at) {
    ("ArrowDown", None) | ("Home", _) => 0
    ("ArrowUp", None) | ("End", _) => n - 1
    ("ArrowDown", Some(i)) => (i + 1).min(n - 1)
    ("ArrowUp", Some(i)) => (i - 1).max(0)
    _ => return None
  }
  if at == Some(next) {
    None
  } else {
    Some(next)
  }
}

///|
/// Where `key` moves the highlight of an open menu or option list with `n`
/// rows from row `at` (negative = none yet). Wraps at both ends. `None` when
/// the key does not move it.
pub fn menu_step(key : String, at : Int32, n : Int32) -> Int32? {
  if n == 0 {
    return None
  }
  match key {
    "ArrowDown" => Some(if at < 0 { 0 } else { (at + 1) % n })
    "ArrowUp" => Some(if at < 0 { n - 1 } else { (at + n - 1) % n })
    "Home" => Some(0)
    "End" => Some(n - 1)
    _ => None
  }
}

///|
/// Extra classes for a row of an open menu or option list. One row is lit at a
/// time: once there is a highlight, neither the pointer resting on another row
/// nor the current value (its check mark stays) lights a second one.
pub fn menu_row_class(highlighted : Bool, any : Bool) -> String {
  if highlighted {
    " bg-hover hover:bg-hover selected:bg-hover selected:hover:bg-hover"
  } else if any {
    " hover:bg-transparent selected:bg-transparent selected:hover:bg-transparent"
  } else {
    ""
  }
}

///|
/// The rows of a popup list. Up to eight the list is as tall as its rows, above
/// that they scroll.
pub fn[Msg, R] menu_rows(
  rows : Array[@Ui.ViewNode[Msg, R]],
) -> Array[@Ui.ViewNode[Msg, R]] {
  if rows.length() <= COMMAND_ROWS_UNSCROLLED {
    return rows
  }
  [
    @Ui.ViewBuilder::make("ui:scroll")
    .prop_str("class", "w-full max-h-72")
    .children([
      @Ui.ViewBuilder::make("ui:vstack")
      .prop_str("class", "w-full flex-col gap-0.5")
      .children(rows),
    ]),
  ]
}

///|
/// What Left / Right do on a tree row (WAI-ARIA tree pattern).
priv enum TreeMove {
  Toggle(String)
  Go(String)
  Stay
}

///|
fn tree_side_key(
  rows : Array[@behaviors.TreeViewRow],
  at : Int32,
  key : String,
) -> TreeMove {
  let row = rows[at]
  if key == "ArrowRight" {
    if row.has_children && !row.expanded {
      return Toggle(row.id)
    }
    if row.has_children &&
      rows.get(at + 1) is Some(child) &&
      child.depth > row.depth {
      return Go(child.id)
    }
    return Stay
  }
  if row.has_children && row.expanded {
    return Toggle(row.id)
  }
  for i = at - 1; i >= 0; i = i - 1 {
    if rows[i].depth < row.depth {
      return Go(rows[i].id)
    }
  }
  Stay
}

///|
/// The commands of a group together, groups in the order they first come.
fn by_group(
  items : Array[@behaviors.CommandItem],
) -> Array[@behaviors.CommandItem] {
  let groups : Map[String, Array[@behaviors.CommandItem]] = Map([])
  for it in items {
    match groups.get(it.group) {
      Some(rows) => rows.push(it)
      None => groups[it.group] = [it]
    }
  }
  let out : Array[@behaviors.CommandItem] = []
  for _, rows in groups {
    out.append(rows)
  }
  out
}

///|
fn render_command_menu(
  design : @tw.DesignSystemSpec,
  items : Array[@behaviors.CommandItem],
  highlighted_id : String,
  on_select : (@behaviors.CommandItem) -> Unit,
  extra_class~ : String = "",
  item_extra_class~ : String = "",
  item_testid_prefix~ : String = "",
  headings~ : Bool = false,
  on_point? : (String) -> Unit,
) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
  let root_cls = @skin.part_class(design, "menu.root", extra=extra_class)
  let item_cls = @skin.part_class(design, "menu.item", extra=item_extra_class)
  let lbl_cls = @skin.part_class(design, "command.label")
  let sub_cls = @skin.part_class(design, "menu.itemShortcut")
  let nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
  let mut group = ""
  for it in items {
    if headings && it.group != group {
      group = it.group
      if !group.is_empty() {
        nodes.push(
          slot_el(
            "ui:label",
            "menu-heading",
            @skin.part_class(design, "command.heading"),
            key="heading-" + group,
          )
          .prop_str("text", group)
          .text_child(group),
        )
      }
    }
    let is_hi = !highlighted_id.is_empty() && it.id == highlighted_id
    let item_cls = if is_hi {
      @skin.part_class(
        design,
        "menu.item",
        extra=item_extra_class + " bg-hover",
      )
    } else if on_point is Some(_) {
      // The pointer moves the highlight; no second one under it.
      @skin.part_class(
        design,
        "menu.item",
        extra=item_extra_class + " hover:bg-transparent",
      )
    } else {
      item_cls
    }
    let state = if it.disabled {
      "disabled"
    } else if is_hi {
      "highlighted"
    } else {
      "idle"
    }
    let item_tid = if item_testid_prefix.is_empty() {
      None
    } else {
      Some(item_testid_prefix + it.id)
    }
    let mut row = slot_el(
      "ui:row_button",
      "menu-item",
      item_cls,
      role="menuitem",
      state~,
      disabled=it.disabled,
      testid?=item_tid,
      key=it.id,
    ).prop_bool("reveal", is_hi)
    if !it.disabled {
      let chosen = it
      row = row.on_ex("click", fn(_) {
        on_select(chosen)
        None
      })
      // One highlight for the pointer and the arrow keys.
      match on_point {
        Some(point) if !is_hi =>
          row = row
            .prop_bool("hover_enabled", true)
            .on_ex("hover", fn(ev) {
              if ev.checked() {
                point(chosen.id)
              }
              None
            })
        _ => ()
      }
    }
    let title_col_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
      slot_el("ui:label", "menu-item-label", lbl_cls)
      .prop_str("text", it.title)
      .text_child(it.title),
    ]
    if !it.subtitle.is_empty() {
      title_col_kids.push(
        slot_el("ui:label", "menu-item-subtitle", sub_cls)
        .prop_str("text", it.subtitle)
        .text_child(it.subtitle),
      )
    }
    let row_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
      match item_icon(it.icon) {
        Some(icon) =>
          comp_row(class="items-center gap-2.5", children=[
            icon,
            comp_col(children=title_col_kids),
          ])
        None => comp_col(children=title_col_kids)
      },
    ]
    if !it.shortcut.is_empty() {
      row_kids.push(
        slot_el(
          "ui:label",
          "menu-item-shortcut",
          @skin.part_class(design, "menu.itemShortcut"),
        )
        .prop_str("text", @behaviors.display_shortcut(it.shortcut))
        .text_child(@behaviors.display_shortcut(it.shortcut)),
      )
    }
    nodes.push(row.children(row_kids))
  }
  slot_el("ui:vstack", "menu-root", root_cls, role="menu", state="open").children(
    nodes,
  )
}

// =============================================================================
// Combobox
// =============================================================================

///|
pub(all) struct ComboboxProps {
  options : Array[@spec.Item]
  query : @Ui.Bind[String]?
  initial_query : String
  placeholder : String
  open : @Ui.Bind[Bool]?
  initial_open : Bool
  selected : @Ui.Bind[String]?
  initial : String
  on_query : ((String) -> Unit)?
  on_select : ((String) -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let combobox_props_key : @Ui.SlotKey[ComboboxProps] = @Ui.SlotKey::new()

///|
fn combobox_props_eq(a : ComboboxProps, b : ComboboxProps) -> Bool {
  a.options == b.options &&
  same_bind(a.query, b.query) &&
  a.initial_query == b.initial_query &&
  a.placeholder == b.placeholder &&
  same_bind(a.open, b.open) &&
  a.initial_open == b.initial_open &&
  same_bind(a.selected, b.selected) &&
  a.initial == b.initial &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn combobox_setup(
  _env : KitEnv,
  props_of : () -> ComboboxProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, ComboboxProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let init = props_of()
  let query_int = graph.signal(init.initial_query)
  let open_int = graph.signal(init.initial_open)
  let sel_int = graph.signal(init.initial)
  let active = graph.signal("")
  // Opened with the chevron: the keyboard goes to the input, as when it is
  // opened by typing.
  let grab = graph.signal(false)
  let cur_query = fn() -> String { bound(props_of().query, query_int).peek() }
  let cur_open = fn() -> Bool { bound(props_of().open, open_int).peek() }
  let cur_sel = fn() -> String { bound(props_of().selected, sel_int).peek() }
  registrar.register(
    AgentHooks::new(
      state=fn() {
        Map([
          ("query", Json::string(cur_query())),
          ("open", Json::boolean(cur_open())),
          ("selected", Json::string(cur_sel())),
        ])
      },
      invoke=fn(action, payload, _source) {
        let p = props_of()
        match action {
          "set_value" =>
            match payload {
              String(q) => {
                bound(p.query, query_int).set(q)
                bound(p.open, open_int).set(true)
                match p.on_query {
                  Some(cb) => cb(q)
                  None => ()
                }
                Ok(Json::string(q))
              }
              _ => InvalidAction("set_value expects string query")
            }
          "clear" => {
            bound(p.query, query_int).set("")
            match p.on_query {
              Some(cb) => cb("")
              None => ()
            }
            Ok(Json::string(""))
          }
          "select" =>
            match payload {
              String(val) => {
                bound(p.selected, sel_int).set(val)
                bound(p.open, open_int).set(false)
                match p.on_select {
                  Some(cb) => cb(val)
                  None => ()
                }
                Ok(Json::string(val))
              }
              _ => InvalidAction("select expects string option value")
            }
          "open" => {
            bound(p.open, open_int).set(true)
            Ok(Json::null())
          }
          "close" => {
            bound(p.open, open_int).set(false)
            Ok(Json::null())
          }
          _ => InvalidAction("unsupported Combobox action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let combo_id = if eff_id.is_empty() { "kit-combobox" } else { eff_id }
    let q_val = bound(p.query, query_int).get()
    let is_open = bound(p.open, open_int).get()
    let sel_val = bound(p.selected, sel_int).get()
    let q = q_val.trim().to_owned().to_lower()
    let filtered : Array[@spec.Item] = []
    for opt in p.options {
      if q.is_empty() || opt.label.to_lower().contains(q) {
        filtered.push(opt)
      }
    }
    // The keyboard passes over what cannot be picked.
    let ids = filtered.filter(fn(o) { !o.disabled }).map(fn(o) { o.id })
    let wanted = active.get()
    let current = active_row(
      ids,
      if wanted.is_empty() {
        sel_val
      } else {
        wanted
      },
    )
    let choose = fn(val : String) {
      let cur_p = props_of()
      bound(cur_p.selected, sel_int).set(val)
      bound(cur_p.query, query_int).set("")
      bound(cur_p.open, open_int).set(false)
      match cur_p.on_select {
        Some(cb) => cb(val)
        None => ()
      }
    }
    // Closed, the field reads as the picked option; opened, it is a filter.
    let picked = match p.options.iter().find_first(fn(o) { o.id == sel_val }) {
      Some(o) if !sel_val.is_empty() => o.label
      _ => ""
    }
    let shown = if q_val.is_empty() && !is_open { picked } else { q_val }
    // Opened, the picked option stays readable behind the empty filter.
    let hint = if is_open && !picked.is_empty() {
      picked
    } else {
      p.placeholder
    }
    let open_from_press = fn(focus : Bool) {
      let sig = bound(props_of().open, open_int)
      if !sig.peek() {
        ignore(grab.set(focus))
        sig.set(true)
      }
    }
    let inp = slot_el(
        "ui:text_field",
        "input-root",
        @skin.part_class(
          design,
          "input.root",
          extra="flex-1 min-w-0 h-[24px] px-0 border-0 bg-transparent shadow-none text-sm text-foreground",
        ),
        role="textbox",
        testid="\{combo_id}-input",
      )
      .attr("type", "search")
      .prop_bool("autofocus", grab.get() && is_open)
      .attr("value", shown)
      .prop_str("value", shown)
      .prop_str("placeholder", hint)
      .attr("placeholder", hint)
      .on_ex("click", fn(ev) {
        ev.stop_propagation()
        open_from_press(false)
        None
      })
      .on_ex("input", fn(ev) {
        let cur_p = props_of()
        let raw = ev.value()
        // Typing after the picked option starts a new search.
        let v = if !is_open &&
          !picked.is_empty() &&
          q_val.is_empty() &&
          raw.has_prefix(picked) {
          raw[picked.length():].to_owned()
        } else {
          raw
        }
        bound(cur_p.query, query_int).set(v)
        bound(cur_p.open, open_int).set(true)
        ignore(active.set(""))
        match cur_p.on_query {
          Some(cb) => cb(v)
          None => ()
        }
        None
      })
      .on_ex("keydown", fn(ev) {
        match ev.key() {
          "ArrowDown" | "ArrowUp" if !is_open =>
            bound(props_of().open, open_int).set(true)
          "Tab" if is_open => bound(props_of().open, open_int).set(false)
          "ArrowDown" => ignore(active.set(move_row(ids, current, 1)))
          "ArrowUp" => ignore(active.set(move_row(ids, current, -1)))
          "Enter" if is_open && !current.is_empty() => {
            // Picks the option; a dialog around it must not submit as well.
            ev.stop_propagation()
            choose(current)
          }
          _ => ()
        }
        None
      })
      .to_node()
    let toggle_btn = with_identity(
        @Ui.ViewBuilder::make("ui:pressable"),
        "\{combo_id}-toggle",
      )
      .attr("role", "button")
      // The input is the one Tab stop; its arrow keys open the list too.
      .prop_str(
        "class", "p-0.5 -mr-0.5 rounded-[4px] hover:bg-hover tabindex-[-1]",
      )
      .on_ex("click", fn(ev) {
        ev.stop_propagation()
        let cur_p = props_of()
        let next = !bound(cur_p.open, open_int).peek()
        ignore(grab.set(next))
        bound(cur_p.open, open_int).set(next)
        None
      })
      .children([glyph_view(ChevronDown, color=env.palette().muted)])
    let trigger_row = with_identity(
        @Ui.ViewBuilder::make("ui:hstack"),
        "\{combo_id}-box",
      )
      .prop_str("class", @skin.part_class(design, "combobox.field"))
      .on_ex("click", fn(_) {
        open_from_press(true)
        None
      })
      .children([inp, toggle_btn])
    let children : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [trigger_row]
    if is_open {
      let popup_node = if filtered.is_empty() {
        comp_col(
          id="\{combo_id}-popup",
          class=@skin.part_class(design, "combobox.panel", extra="max-h-56"),
          children=[
            text_el(
              "No matches.",
              class="text-sm px-2.5 py-2 text-muted-foreground",
            ),
          ],
        )
      } else {
        render_select_listbox(
          design,
          env.palette().accent,
          filtered.map(fn(o) { (o.id, o.label) }),
          disabled_values=filtered
            .filter(fn(o) { o.disabled })
            .map(fn(o) { o.id }),
          value=sel_val,
          highlighted=current,
          show_check=true,
          panel_part_key="combobox.panel",
          on_select=choose,
          extra_class="max-h-80",
          option_extra_class="justify-between px-2.5",
          option_testid_prefix="\{combo_id}-opt-",
          testid="\{combo_id}-popup",
        )
      }
      children.push(
        overlay_popover(
          popup_node,
          "\{combo_id}-overlay",
          fn() { bound(props_of().open, open_int).set(false) },
          grow_to_anchor=true,
        ),
      )
    }
    comp_col(children~)
  }
}

///|
pub fn combobox_def() -> ComponentDef[ComboboxProps] {
  define_component_with_key(
    @spec.combobox_spec(),
    combobox_setup,
    combobox_props_key,
    props_eq=combobox_props_eq,
    cache_view=true,
  )
}

///|
/// Render a filterable `Combobox` with internal state and optional `Bind[T]` props.
pub fn[Msg, R] combobox(
  options~ : Array[@spec.Item] = [],
  query? : @Ui.Bind[String],
  initial_query~ : String = "",
  placeholder~ : String = "Search…",
  open? : @Ui.Bind[Bool],
  initial_open~ : Bool = false,
  selected? : @Ui.Bind[String],
  initial~ : String = "",
  on_query? : (String) -> Unit,
  on_select? : (String) -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = testid
  let props : ComboboxProps = {
    options: options.filter(fn(it) { !it.separator }),
    query,
    initial_query,
    placeholder,
    open,
    initial_open,
    selected,
    initial,
    on_query,
    on_select,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("Combobox", combobox_props_key, props, key?)
}

// =============================================================================
// CommandPalette
// =============================================================================

///|
pub(all) struct CommandPaletteProps {
  open : @Ui.Bind[Bool]?
  initial : Bool
  commands : Array[@behaviors.CommandItem]
  query : @Ui.Bind[String]?
  initial_query : String
  placeholder : String
  highlighted : String
  on_query : ((String) -> Unit)?
  on_select : ((String) -> Unit)?
  on_execute : ((@behaviors.CommandItem) -> Unit)?
  on_dismiss : (() -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let command_palette_props_key : @Ui.SlotKey[CommandPaletteProps] = @Ui.SlotKey::new()

///|
fn command_palette_props_eq(
  a : CommandPaletteProps,
  b : CommandPaletteProps,
) -> Bool {
  let same_cmds = if a.commands.length() != b.commands.length() {
    false
  } else {
    let mut ok = true
    for i in 0..<a.commands.length() {
      if a.commands[i].id != b.commands[i].id ||
        a.commands[i].title != b.commands[i].title ||
        a.commands[i].disabled != b.commands[i].disabled {
        ok = false
        break
      }
    }
    ok
  }
  same_bind(a.open, b.open) &&
  a.initial == b.initial &&
  same_cmds &&
  same_bind(a.query, b.query) &&
  a.initial_query == b.initial_query &&
  a.placeholder == b.placeholder &&
  a.highlighted == b.highlighted &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
/// Up to this many commands the list is as tall as its rows, above it scrolls.
const COMMAND_ROWS_UNSCROLLED : Int32 = 8

///|
/// A palette hangs from the upper part of the window, so it does not move as
/// the list under the input grows and shrinks.
let command_backdrop_layout : String = "fixed inset-0 z-50 w-full h-full flex-row items-start justify-center px-6 pt-28 starting:opacity-0 transition-opacity duration-150"

///|
fn command_palette_setup(
  _env : KitEnv,
  props_of : () -> CommandPaletteProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, CommandPaletteProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let init = props_of()
  let query_int = graph.signal(init.initial_query)
  let internal = graph.signal(init.initial)
  let active = graph.signal(init.highlighted)
  // What was run here before ranks higher in a search.
  let recent : Array[String] = []
  let current_open = fn() -> Bool { bound(props_of().open, internal).peek() }
  let current_query = fn() -> String {
    bound(props_of().query, query_int).peek()
  }
  registrar.register(
    AgentHooks::new(
      state=fn() {
        Map([
          ("open", Json::boolean(current_open())),
          ("query", Json::string(current_query())),
        ])
      },
      invoke=fn(action, payload, _source) {
        let p = props_of()
        match action {
          "open" => {
            bound(p.open, internal).set(true)
            Ok(Json::null())
          }
          "close" | "dismiss" => {
            bound(p.open, internal).set(false)
            match p.on_dismiss {
              Some(cb) => cb()
              None => ()
            }
            Ok(Json::null())
          }
          "set_value" =>
            match payload {
              String(q) => {
                bound(p.query, query_int).set(q)
                match p.on_query {
                  Some(cb) => cb(q)
                  None => ()
                }
                Ok(Json::string(q))
              }
              _ => InvalidAction("set_value expects string query")
            }
          _ => InvalidAction("unsupported CommandPalette action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let is_open = bound(p.open, internal).get()
    if !is_open {
      return @Ui.ViewNode::empty()
    }
    let q_raw = bound(p.query, query_int).get()
    let palette = @behaviors.CommandPaletteState::new(p.commands)
    palette.recent_ids.append(recent)
    palette.set_query(q_raw)
    let searching = !q_raw.trim().is_empty()
    let found = palette.filter_commands().map(fn(s) { s.item })
    // Best match first while searching, group by group otherwise.
    let filtered = if searching { found } else { by_group(found) }
    let cmd_id = if eff_id.is_empty() { "kit-command-palette" } else { eff_id }
    let ids = filtered.filter(fn(c) { !c.disabled }).map(fn(c) { c.id })
    let current = active_row(ids, active.get())
    let run = fn(it : @behaviors.CommandItem) {
      let cur_p = props_of()
      recent.retain(fn(id) { id != it.id })
      recent.insert(0, it.id)
      bound(cur_p.open, internal).set(false)
      match cur_p.on_execute {
        Some(cb) => cb(it)
        None => ()
      }
      match cur_p.on_select {
        Some(cb) => cb(it.id)
        None => ()
      }
    }
    let list_node : @Ui.ViewNode[Silent, @Ui.NoEnv] = if filtered.is_empty() {
      text_el(
        "No matching commands.",
        class="text-sm px-2.5 py-3 text-muted-foreground",
      )
    } else {
      let menu = render_command_menu(
        design,
        filtered,
        current,
        run,
        extra_class="w-full border-0 shadow-none p-0 bg-transparent",
        item_extra_class="w-full justify-between h-9 px-2.5",
        item_testid_prefix="\{cmd_id}-item-",
        headings=!searching,
        on_point=fn(id) { ignore(active.set(id)) },
      )
      if filtered.length() <= COMMAND_ROWS_UNSCROLLED {
        // As tall as its rows; a scroll view always takes its full height.
        menu
      } else {
        @Ui.ViewBuilder::make("ui:scroll")
        .prop_str(
          "class",
          @skin.part_class(
            design,
            "command.list",
            extra="w-full max-h-72 gap-1",
          ),
        )
        .children([menu])
      }
    }
    let sep_cls = @skin.part_class(design, "separator.root", extra="shrink-0")
    let inp = slot_el(
        "ui:text_field",
        "input-root",
        @skin.part_class(
          design,
          "input.root",
          extra="w-full h-9 px-2 text-sm border-0 bg-transparent shadow-none focus:shadow-none focus:border-transparent",
        ),
        role="textbox",
        testid="\{cmd_id}-input",
      )
      .attr("type", "search")
      .prop_bool("autofocus", true)
      .prop_str("value", q_raw)
      .prop_str("placeholder", p.placeholder)
      .attr("placeholder", p.placeholder)
      .on_ex("input", fn(ev) {
        let cur_p = props_of()
        let v = ev.value()
        bound(cur_p.query, query_int).set(v)
        ignore(active.set(""))
        match cur_p.on_query {
          Some(cb) => cb(v)
          None => ()
        }
        None
      })
      .on_ex("keydown", fn(ev) {
        match ev.key() {
          "ArrowDown" => ignore(active.set(move_row(ids, current, 1)))
          "ArrowUp" => ignore(active.set(move_row(ids, current, -1)))
          "Enter" =>
            if filtered.search_by(fn(c) { c.id == current }) is Some(i) {
              run(filtered[i])
            }
          _ => ()
        }
        None
      })
      .to_node()
    let dismiss_fn = fn() {
      let cur_p = props_of()
      bound(cur_p.open, internal).set(false)
      match cur_p.on_dismiss {
        Some(cb) => cb()
        None => ()
      }
    }
    let state_panel = with_identity(@Ui.ViewBuilder::make("ui:vstack"), cmd_id)
      .attr("role", "dialog")
      .attr("aria-modal", "true")
      .prop_str(
        "class",
        @skin.part_class(design, "command.panel", extra="w-[520px]"),
      )
      .on_ex("click", fn(ev) {
        ev.stop_propagation()
        None
      })
      .on_ex("keydown", fn(ev) {
        if ev.key() == "Escape" {
          dismiss_fn()
        }
        None
      })
      .children([
        inp,
        slot_el("ui:vstack", "separator-root", sep_cls, role="separator").to_node(),
        list_node,
      ])
    slot_el(
      "ui:row_button",
      "dialog-backdrop",
      @skin.part_class(design, "dialog.backdrop", extra=command_backdrop_layout),
      state="open",
    )
    .attr("data-open", "true")
    .on_ex("click", fn(_) {
      dismiss_fn()
      None
    })
    .children([state_panel])
  }
}

///|
pub fn command_palette_def() -> ComponentDef[CommandPaletteProps] {
  define_component_with_key(
    @spec.command_palette_spec(),
    command_palette_setup,
    command_palette_props_key,
    props_eq=command_palette_props_eq,
    cache_view=true,
  )
}

///|
/// Render a `CommandPalette` overlay with internal state and `Bind[T]` props.
pub fn[Msg, R] command_palette(
  open? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  commands~ : Array[@behaviors.CommandItem] = [],
  query? : @Ui.Bind[String],
  initial_query~ : String = "",
  placeholder~ : String = "Type a command…",
  highlighted~ : String = "",
  on_query? : (String) -> Unit,
  on_select? : (String) -> Unit,
  on_execute? : (@behaviors.CommandItem) -> Unit,
  on_dismiss? : () -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = testid
  let props : CommandPaletteProps = {
    open,
    initial,
    commands,
    query,
    initial_query,
    placeholder,
    highlighted,
    on_query,
    on_select,
    on_execute,
    on_dismiss,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("CommandPalette", command_palette_props_key, props, key?)
}

// =============================================================================
// TreeView
// =============================================================================

///|
/// The rows of a tree that scrolls, unless `row_height` says otherwise.
const TREE_ROW_HEIGHT : Double = 28.0

///|
pub(all) struct TreeViewProps {
  rows : Array[@behaviors.TreeViewRow]
  selected : @Ui.Bind[String?]?
  initial : String?
  multiple : Bool
  selected_ids : @Ui.Bind[Array[String]]?
  initial_selected_ids : Array[String]
  on_selection_change : ((Array[String]) -> Unit)?
  scrolls : Bool
  viewport_height : Double?
  row_height : Double?
  row_testid_prefix : String
  on_toggle : ((String) -> Unit)?
  on_move : ((Array[String], String, @behaviors.TreeDrop) -> Unit)?
  can_drop : ((Array[String], String, @behaviors.TreeDrop) -> Bool)?
  on_select : ((String) -> Unit)?
  row_menu : ((String) -> Array[@spec.Item])?
  on_row_menu : ((String, String) -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let tree_view_props_key : @Ui.SlotKey[TreeViewProps] = @Ui.SlotKey::new()

///|
fn tree_view_props_eq(a : TreeViewProps, b : TreeViewProps) -> Bool {
  a.rows == b.rows &&
  a.initial == b.initial &&
  same_bind(a.selected, b.selected) &&
  a.multiple == b.multiple &&
  same_bind(a.selected_ids, b.selected_ids) &&
  a.initial_selected_ids == b.initial_selected_ids &&
  a.scrolls == b.scrolls &&
  a.viewport_height == b.viewport_height &&
  a.row_height == b.row_height &&
  (a.on_move is Some(_)) == (b.on_move is Some(_)) &&
  a.row_testid_prefix == b.row_testid_prefix &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn tree_view_setup(
  _env : KitEnv,
  props_of : () -> TreeViewProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, TreeViewProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal : @Reactive.Signal[String?] = @Reactive.Graph::default_graph().signal(
    props_of().initial,
  )
  let internal_ids = @Reactive.Graph::default_graph().signal(
    props_of().initial_selected_ids,
  )
  let picker = RowPicker::new(
    one=fn() {
      let one = bound(props_of().selected, internal)
      @Ui.Bind::of(one.get().unwrap_or(""), fn(id) {
        one.set(if id.is_empty() { None } else { Some(id) })
      })
    },
    some=fn() {
      props_of().selected_ids.unwrap_or(@Ui.Bind::signal(internal_ids))
    },
    many=fn() { props_of().multiple },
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
        let cur_sel = bound(p.selected, internal).peek().unwrap_or("")
        Map([
          ("selected_id", Json::string(cur_sel)),
          (
            "selected_ids",
            Json::array(picker.peek().ids.map(fn(id) { Json::string(id) })),
          ),
          ("row_count", Json::number(p.rows.length().to_double())),
        ])
      },
      invoke=fn(action, payload, _source) {
        let p = props_of()
        match action {
          "select" =>
            match payload {
              String(row_id) => {
                picker.choose(@behaviors.IdSelection::only(row_id))
                Ok(Json::string(row_id))
              }
              _ => InvalidAction("select expects row id string")
            }
          "toggle" =>
            match payload {
              String(row_id) => {
                let mut was_exp = false
                for r in p.rows {
                  if r.id == row_id {
                    was_exp = r.expanded
                    break
                  }
                }
                match p.on_toggle {
                  Some(cb) => cb(row_id)
                  None => ()
                }
                Ok(Json::string((!was_exp).to_string()))
              }
              _ => InvalidAction("toggle expects row id string")
            }
          _ => InvalidAction("unsupported TreeView action: " + action)
        }
      },
    ),
  )
  let popup = MenuPopup::new()
  // Which rows of a tree that scrolls are mounted.
  let window = RowWindow::new()
  let drag = RowDrag::new()
  // How high all rows of a tree that does not scroll are.
  let height = Ref(0.0)
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let tid = if eff_id.is_empty() { None } else { Some(eff_id) }
    let chosen : Map[String, Bool] = Map([])
    for id in picker.ids() {
      chosen[id] = true
    }
    // The rows that can be chosen, as shown.
    let order = p.rows.filter(fn(r) { !r.disabled }).map(fn(r) { r.id })
    let scrolls = p.scrolls || p.viewport_height is Some(_)
    let row_height = p.row_height.unwrap_or(TREE_ROW_HEIGHT)
    if scrolls {
      window.equal(p.rows.length(), row_height)
      if p.viewport_height is Some(h) {
        window.resized(h)
      }
    }
    // Rows that are not mounted yet; the row's reveal does the scrolling.
    let bring = fn(id : String) {
      if scrolls && p.rows.search_by(fn(r) { r.id == id }) is Some(i) {
        window.bring(i)
      }
    }
    if picker.follow() is Some(id) {
      bring(id)
    }
    let root_cls = @skin.part_class(design, "tree.root", extra=p.extra_class)
    let row_cls = @skin.part_class(design, "tree.row")
    let lbl_cls = @skin.part_class(design, "tree.label")
    let chev_cls = @skin.part_class(
      design,
      "tree.chevron",
      extra="h-4 shrink-0 flex-row items-center justify-center",
    )
    let pitch = fn() {
      if scrolls {
        row_height
      } else {
        (height.val / props_of().rows.length().to_double()).max(1.0)
      }
    }
    let place_at = fn(ids : Array[String], y : Double) {
      let cur_p = props_of()
      match @behaviors.tree_drop_at(cur_p.rows, ids, y / pitch()) {
        Some((to, drop)) if cur_p.can_drop is Some(ok) && !ok(ids, to, drop) =>
          None
        place => place
      }
    }
    let move_to = fn(ids : Array[String], to : String, drop) {
      if props_of().on_move is Some(cb) {
        cb(ids, to, drop)
      }
    }
    // What moves with the chosen rows: they, in the order shown.
    let chosen_now = fn() {
      order.filter(fn(id) { picker.peek().ids.contains(id) })
    }
    let on_key = fn(ev : @Ui.DomEventPayload) {
      if props_of().on_move is Some(_) &&
        drag.key(ev, props_of().rows, chosen_now, fn(ids, to, drop) {
          if !(props_of().can_drop is Some(ok) && !ok(ids, to, drop)) {
            move_to(ids, to, drop)
          }
        }) {
        return
      }
      let cur_p = props_of()
      let rows = cur_p.rows.filter(fn(r) { !r.disabled })
      if ev.key() is ("ArrowLeft" | "ArrowRight") &&
        picker.peek().lead is Some(lead) &&
        order.search(lead) is Some(i) {
        ev.mark_default_prevented()
        match tree_side_key(rows, i, ev.key()) {
          Toggle(id) =>
            match cur_p.on_toggle {
              Some(cb) => cb(id)
              None => ()
            }
          Go(id) => {
            bring(id)
            picker.go(order, id)
          }
          Stay => ()
        }
        return
      }
      ignore(
        picker.key(
          order,
          ev,
          page=if scrolls { window.page(row_height) } else { 10 },
          label=fn(i) { rows[i].label },
          show=fn(i) { bring(order[i]) },
        ),
      )
    }
    let on_copy = fn(ev : @Ui.DomEventPayload) {
      let ids : Map[String, Bool] = Map([])
      for id in picker.peek().ids {
        ids[id] = true
      }
      let labels = props_of().rows
        .filter(fn(r) { ids.contains(r.id) })
        .map(fn(r) { r.label })
      if !labels.is_empty() {
        ev.set_clipboard_text(labels.join("\n"))
      }
    }
    let menu_for = popup.target()
    let row_nodes = fn(
      first : Int32,
      last : Int32,
      parked : Bool,
    ) -> Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] {
      let nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      for i in first..<last {
        let row = p.rows[i]
        let is_dis = row.disabled
        let is_sel = chosen.contains(row.id)
        let pad = row.depth * 14 + 8
        // The row in hand stays mounted wherever the tree scrolls.
        let parked = parked && drag.in_hand() == row.id
        let row_pad_cls = "\{row_cls} pl-[\{pad}px]" +
          (if p.on_move is Some(_) {
            drag.row_class(row.id, parked~)
          } else {
            ""
          })
        let row_tid = if p.row_testid_prefix.is_empty() {
          None
        } else {
          Some(p.row_testid_prefix + row.id)
        }
        let state = if is_dis {
          "disabled"
        } else if is_sel {
          "selected"
        } else {
          "idle"
        }
        let mut r = slot_el(
            "ui:row_button",
            "tree-row",
            row_pad_cls,
            role="treeitem",
            state~,
            disabled=is_dis,
            testid?=row_tid,
            key=row.id,
          )
          .attr("aria-expanded", if row.expanded { "true" } else { "false" })
          .attr("aria-selected", if is_sel { "true" } else { "false" })
          .prop_bool("reveal", picker.reveals(row.id))
        if scrolls {
          r = r.prop_num("height", if parked { 0.0 } else { row_height })
        }
        let rid = row.id
        if !is_dis {
          r = r.on_ex("click", fn(ev) {
            picker.click(
              order,
              rid,
              toggle=ev.meta_key() || ev.ctrl_key(),
              range=ev.shift_key(),
            )
            None
          })
          if p.on_move is Some(_) {
            r = drag.listen(
              r,
              rid,
              take=fn() {
                // A row that is not chosen goes alone, and is chosen.
                if !picker.peek().ids.contains(rid) {
                  picker.click(order, rid)
                }
                let at = props_of().rows
                  .search_by(fn(r) { r.id == rid })
                  .unwrap_or(0)
                (chosen_now(), at.to_double() * pitch())
              },
              at=place_at,
              on_drop=move_to,
              on_rest=fn(to, drop) {
                let cur_p = props_of()
                if drop is Inside &&
                  cur_p.rows
                  .iter()
                  .any(fn(r) { r.id == to && !r.expanded && !r.disabled }) &&
                  cur_p.on_toggle is Some(cb) {
                  cb(to)
                }
              },
            )
          }
          if p.row_menu is Some(_) {
            r = popup.listen(r, rid, before=fn() {
              guard props_of().row_menu is Some(f) && !f(rid).is_empty() else {
                return false
              }
              picker.click_for_menu(order, rid)
              true
            })
          }
        }
        let mut chev = slot_el(
          "ui:row_button",
          "tree-chevron",
          chev_cls,
          disabled=is_dis,
        )
        // Leaves keep the column, so labels of one level line up.
        let mark : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = if row.has_children {
          [fold_mark(row.expanded, color=env.palette().muted)]
        } else {
          []
        }
        if row.has_children && !is_dis {
          chev = chev.on_ex("click", fn(_) {
            match props_of().on_toggle {
              Some(cb) => cb(rid)
              None => ()
            }
            None
          })
        }
        let inner = [
          chev.children(mark),
          slot_el("ui:label", "tree-label", lbl_cls)
          .prop_str("text", row.label)
          .text_child(row.label),
        ]
        if drag.drop_line(row.id, left=pad + 8) is Some(line) {
          inner.push(line)
        }
        nodes.push(r.children(inner))
        if menu_for == Some(rid) && p.row_menu is Some(f) {
          nodes.push(
            popup.view(
              f(rid),
              id=if eff_id.is_empty() {
                "kit-tree-menu"
              } else {
                eff_id + "-menu"
              },
              on_select=fn(item) {
                if props_of().on_row_menu is Some(cb) {
                  cb(rid, item)
                }
              },
              design=Some(design),
              palette=Some(env.palette()),
            ),
          )
        }
      }
      nodes
    }
    let nodes = if scrolls {
      let gap = fn(name : String, height : Double) {
        comp_box(key=name, class="w-full shrink-0", height=Some(height))
      }
      let mut body = slot_el(
          "ui:scroll",
          "tree-body",
          "w-full" +
          (if p.viewport_height is None { " flex-1 min-h-0" } else { "" }),
          testid?=tid.map(fn(t) { t + "-body" }),
          key="body",
        )
        .prop_bool("vertical", true)
        .on_ex("scroll", fn(ev) {
          if event_numbers(ev.value()) is [_, y, ..] {
            picker.scrolled()
            window.scrolled(y)
          }
          None
        })
      body = match p.viewport_height {
        Some(h) => body.prop_num("height", h)
        None =>
          body.on_ex("layout", fn(ev) {
            if event_numbers(ev.value()) is [_, _, _, h, ..] {
              window.resized(h)
            }
            None
          })
      }
      [
        body.children([
          @Ui.reactive_dyn(key="rows", fn() {
            let (first, last) = window.range()
            let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
            if first > 0 {
              kids.push(gap("above", window.above()))
            }
            let in_hand = drag.in_hand()
            let at = if in_hand == "" {
              first
            } else {
              p.rows.search_by(fn(r) { r.id == in_hand }).unwrap_or(first)
            }
            if at < first {
              kids.append(row_nodes(at, at + 1, true))
            }
            kids.append(row_nodes(first, last, false))
            if at >= last && at < p.rows.length() {
              kids.append(row_nodes(at, at + 1, true))
            }
            if last < p.rows.length() {
              kids.push(gap("below", window.below()))
            }
            comp_col(class="w-full", children=kids)
          }),
        ]),
      ]
    } else {
      row_nodes(0, p.rows.length(), false)
    }
    slot_el("ui:vstack", "tree-root", root_cls, role="tree", testid?=tid)
    .attr("aria-multiselectable", if p.multiple { "true" } else { "false" })
    .prop_bool("type_select", true)
    .on_ex("layout", fn(ev) {
      if event_numbers(ev.value()) is [_, _, _, h, ..] {
        height.val = h
      }
      None
    })
    .on_ex("keydown", fn(ev) {
      on_key(ev)
      None
    })
    .on_ex("copy", fn(ev) {
      on_copy(ev)
      None
    })
    .children(nodes)
  }
}

///|
pub fn tree_view_def() -> ComponentDef[TreeViewProps] {
  define_component_with_key(
    @spec.tree_view_spec(),
    tree_view_setup,
    tree_view_props_key,
    props_eq=tree_view_props_eq,
    cache_view=true,
  )
}

///|
/// Render a styled `TreeView` from flat `@behaviors.TreeViewRow` items.
/// `multiple`: Command (Control) and Shift choose several rows, by click or arrow
/// keys, and Command+A all; `selected_ids` has them, `selected` the one chosen
/// last. Copy (Command+C) takes their labels.
/// `scrolls`: the rows scroll inside the tree, which fills what `class` gives it,
/// or with a `viewport_height` is that high. Only the rows in view are mounted,
/// all `row_height` high: for trees of many thousand rows.
/// With `on_move` rows can be dragged, all chosen ones together: it gets their
/// ids, the row they were dropped at and whether before, inside or after it
/// (`@behaviors.move_tree_items` does that to a tree of items). `can_drop` may
/// refuse a place. Near an edge the tree scrolls on, over a closed folder it
/// opens after a moment, and Escape puts them back. Option (Alt) with Up or Down
/// moves them among the rows of their folder.
/// `row_menu` gives the menu of a row's secondary click, which selects the row
/// too; `on_row_menu` gets the row id and the item picked.
pub fn[Msg, R] tree_view(
  rows~ : Array[@behaviors.TreeViewRow] = [],
  selected? : @Ui.Bind[String?],
  initial~ : String? = None,
  multiple~ : Bool = false,
  selected_ids? : @Ui.Bind[Array[String]],
  initial_selected_ids~ : Array[String] = [],
  on_selection_change? : (Array[String]) -> Unit,
  scrolls~ : Bool = false,
  viewport_height? : Double,
  row_height? : Double,
  row_testid_prefix~ : String = "",
  on_toggle? : (String) -> Unit,
  on_move? : (Array[String], String, @behaviors.TreeDrop) -> Unit,
  can_drop? : (Array[String], String, @behaviors.TreeDrop) -> Bool,
  on_select? : (String) -> Unit,
  row_menu? : (String) -> Array[@spec.Item],
  on_row_menu? : (String, String) -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = testid
  let props : TreeViewProps = {
    rows,
    selected,
    initial,
    multiple,
    selected_ids,
    initial_selected_ids,
    on_selection_change,
    scrolls,
    viewport_height,
    row_height,
    row_testid_prefix,
    on_toggle,
    on_move,
    can_drop,
    on_select,
    row_menu,
    on_row_menu,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("TreeView", tree_view_props_key, props, key?)
}
