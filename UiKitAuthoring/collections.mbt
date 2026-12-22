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
fn render_command_menu(
  design : @tw.DesignSystemSpec,
  items : Array[@behaviors.CommandItem],
  highlighted_id : String,
  on_select : (@behaviors.CommandItem) -> Unit,
  extra_class~ : String = "",
  item_extra_class~ : String = "",
  item_testid_prefix~ : String = "",
) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
  let root_cls = @skin.part_class(design, "menu.root", extra=extra_class)
  let item_cls = @skin.part_class(design, "menu.item", extra=item_extra_class)
  let lbl_cls = @skin.part_class(design, "menu.itemLabel")
  let sub_cls = @skin.part_class(design, "select.optionText")
  let nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
  for it in items {
    let is_hi = !highlighted_id.is_empty() && it.id == highlighted_id
    let item_cls = if is_hi {
      @skin.part_class(
        design,
        "menu.item",
        extra=item_extra_class + " bg-hover",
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
    }
    let title_col_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
      slot_el("ui:label", "menu-item-label", lbl_cls)
      .prop_str("text", it.title)
      .text_child(it.title),
    ]
    if !it.subtitle.is_empty() {
      title_col_kids.push(
        slot_el("ui:label", "menu-item-subtitle", "text-[11px] " + sub_cls)
        .prop_str("text", it.subtitle)
        .text_child(it.subtitle),
      )
    }
    let row_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
      comp_col(children=title_col_kids),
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
  options : Array[(String, String)]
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
    let filtered : Array[(String, String)] = []
    for opt in p.options {
      if q.is_empty() || opt.1.to_lower().contains(q) {
        filtered.push(opt)
      }
    }
    let ids = filtered.map(fn(o) { o.0 })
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
    let picked = match p.options.iter().find_first(fn(o) { o.0 == sel_val }) {
      Some(o) if !sel_val.is_empty() => o.1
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
      .prop_str(
        "class",
        @skin.part_class(design, "combobox.field", extra="self-start"),
      )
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
              class="text-[12px] p-2 text-muted-foreground",
            ),
          ],
        )
      } else {
        render_select_listbox(
          design,
          env.palette().accent,
          filtered,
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
        overlay_popover(popup_node, "\{combo_id}-overlay", fn() {
          bound(props_of().open, open_int).set(false)
        }),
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
    options: options
    .filter(fn(it) { !it.separator })
    .map(fn(it) { (it.id, it.label) }),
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
    let q = q_raw.trim().to_owned().to_lower()
    let filtered : Array[@behaviors.CommandItem] = []
    for cmd in p.commands {
      if q.is_empty() || cmd.title.to_lower().contains(q) {
        filtered.push(cmd)
      }
    }
    let cmd_id = if eff_id.is_empty() { "kit-command-palette" } else { eff_id }
    let ids = filtered.filter(fn(c) { !c.disabled }).map(fn(c) { c.id })
    let current = active_row(ids, active.get())
    let run = fn(it : @behaviors.CommandItem) {
      let cur_p = props_of()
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
        class="text-[12px] p-2 text-muted-foreground",
      )
    } else {
      let menu = render_command_menu(
        design,
        filtered,
        current,
        run,
        extra_class="w-full border-0 shadow-none p-0 bg-transparent",
        item_extra_class="w-full justify-between px-3 py-2",
        item_testid_prefix="\{cmd_id}-item-",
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
        @skin.part_class(design, "command.panel", extra="w-96"),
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
// DataTable
// =============================================================================

///|
pub(all) struct DataTableProps {
  columns : Array[(String, String)]
  rows : Array[@behaviors.DataTableRow]
  table_columns : @behaviors.TableColumns?
  rows_fn : (() -> Array[@behaviors.DataTableRow])?
  selected_id : @Ui.Bind[String]?
  initial_selected_id : String
  multiple : Bool
  selected_ids : @Ui.Bind[Array[String]]?
  initial_selected_ids : Array[String]
  on_selection_change : ((Array[String]) -> Unit)?
  sort_column : @Ui.Bind[String]?
  initial_sort_column : String
  sort_dir : @Ui.Bind[String]?
  initial_sort_dir : String
  row_height : Double?
  viewport_height : Double?
  on_sort : ((String) -> Unit)?
  on_sort_dir : ((String?, @behaviors.SortDir?) -> Unit)?
  on_select : ((String) -> Unit)?
  on_row_click : ((Int32, @behaviors.DataTableRow) -> Unit)?
  row_menu : ((String) -> Array[@spec.Item])?
  on_row_menu : ((String, String) -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let data_table_props_key : @Ui.SlotKey[DataTableProps] = @Ui.SlotKey::new()

///|
fn data_table_props_eq(a : DataTableProps, b : DataTableProps) -> Bool {
  match (a.rows_fn, b.rows_fn) {
    (Some(_), _) | (_, Some(_)) => return false
    (None, None) => ()
  }
  let tc_eq = match (a.table_columns, b.table_columns) {
    (Some(x), Some(y)) => physical_equal(x, y)
    (None, None) => true
    _ => false
  }
  tc_eq &&
  a.columns == b.columns &&
  a.rows == b.rows &&
  same_bind(a.selected_id, b.selected_id) &&
  a.initial_selected_id == b.initial_selected_id &&
  a.multiple == b.multiple &&
  same_bind(a.selected_ids, b.selected_ids) &&
  a.initial_selected_ids == b.initial_selected_ids &&
  same_bind(a.sort_column, b.sort_column) &&
  a.initial_sort_column == b.initial_sort_column &&
  same_bind(a.sort_dir, b.sort_dir) &&
  a.initial_sort_dir == b.initial_sort_dir &&
  a.row_height == b.row_height &&
  a.viewport_height == b.viewport_height &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
/// Order of two cell texts: numbers by value, everything else alphabetically
/// without regard to case (`String::compare` puts shorter strings first).
fn compare_cells(a : String, b : String) -> Int32 {
  let num = fn(s : String) -> Double? {
    Some(@string.parse_double(s.trim())) catch {
      _ => None
    }
  }
  match (num(a), num(b)) {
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
fn data_table_setup(
  _env : KitEnv,
  props_of : () -> DataTableProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, DataTableProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let rev = graph.signal(0)
  let init = props_of()
  let sel_int = graph.signal(init.initial_selected_id)
  let scol_int = graph.signal(init.initial_sort_column)
  let sdir_int = graph.signal(init.initial_sort_dir)
  let ids_int = graph.signal(init.initial_selected_ids)
  // Where the last click left the anchor and the lead; the ids it chose are
  // in `selected_id` or `selected_ids`, which the app may write too.
  let marks = Ref(@behaviors.IdSelection::empty())
  let chosen = fn(p : DataTableProps, track : Bool) -> Array[String] {
    if p.multiple {
      let ids = bound(p.selected_ids, ids_int)
      return if track { ids.get() } else { ids.peek() }
    }
    let one = bound(p.selected_id, sel_int)
    let id = if track { one.get() } else { one.peek() }
    if id.is_empty() {
      []
    } else {
      [id]
    }
  }
  let choose = fn(p : DataTableProps, next : @behaviors.IdSelection) {
    marks.val = next
    if p.multiple {
      bound(p.selected_ids, ids_int).set(next.ids)
    }
    // With several rows this is the one chosen last.
    let id = match next.lead {
      Some(id) if next.ids.contains(id) => id
      _ => next.ids.last().unwrap_or("")
    }
    bound(p.selected_id, sel_int).set(id)
    if p.on_select is Some(cb) && next.lead is Some(id) {
      cb(id)
    }
    if p.on_selection_change is Some(cb) {
      cb(next.ids)
    }
  }
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        Map([
          ("selected_id", Json::string(bound(p.selected_id, sel_int).peek())),
          (
            "selected_ids",
            Json::array(chosen(p, false).map(fn(id) { Json::string(id) })),
          ),
          ("sort_column", Json::string(bound(p.sort_column, scol_int).peek())),
          ("sort_dir", Json::string(bound(p.sort_dir, sdir_int).peek())),
        ])
      },
      invoke=fn(action, payload, _source) {
        let p = props_of()
        match action {
          "select" =>
            match payload {
              String(row_id) => {
                choose(p, @behaviors.IdSelection::only(row_id))
                Ok(Json::string(row_id))
              }
              _ => InvalidAction("select expects row id string")
            }
          _ => InvalidAction("unsupported DataTable action: " + action)
        }
      },
    ),
  )
  // The selection was moved with the keyboard: scroll to it.
  let by_key = Ref(false)
  let popup = MenuPopup::new()
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let tid = if eff_id.is_empty() { None } else { Some(eff_id) }
    let _ = rev.get()
    let (eff_cols, eff_rows, eff_sort_col, eff_sort_dir) : (
      Array[(String, String)],
      Array[@behaviors.DataTableRow],
      String,
      String,
    ) = match p.table_columns {
      Some(columns) => {
        let order = columns.display_order()
        let raw_rows = match p.rows_fn {
          Some(f) => f().copy()
          None => p.rows.copy()
        }
        match (columns.sort_key, columns.sort_dir) {
          (Some(sk), Some(sd)) => {
            let mut sort_col = -1
            for i in 0..<columns.specs.length() {
              if columns.specs[i].key == sk {
                sort_col = i
                break
              }
            }
            if sort_col >= 0 {
              raw_rows.sort_by(fn(a, b) {
                let sa = if sort_col < a.cells.length() {
                  a.cells[sort_col]
                } else {
                  ""
                }
                let sb = if sort_col < b.cells.length() {
                  b.cells[sort_col]
                } else {
                  ""
                }
                let cmp = compare_cells(sa, sb)
                match sd {
                  @behaviors.Asc => cmp
                  @behaviors.Desc => -cmp
                }
              })
            }
          }
          _ => ()
        }
        let kit_cols : Array[(String, String)] = []
        for def_i in order {
          let spec = columns.specs[def_i]
          kit_cols.push((spec.key, spec.label))
        }
        let kit_rows : Array[@behaviors.DataTableRow] = []
        for r_idx in 0..<raw_rows.length() {
          let row_data = raw_rows[r_idx]
          let reordered : Array[String] = []
          for disp in 0..<order.length() {
            let def_i = order[disp]
            reordered.push(
              if def_i < row_data.cells.length() {
                row_data.cells[def_i]
              } else {
                ""
              },
            )
          }
          kit_rows.push({ id: row_data.id, cells: reordered, })
        }
        let sort_col = columns.sort_key.unwrap_or("")
        let sort_dir = match columns.sort_dir {
          Some(@behaviors.Asc) => "asc"
          Some(@behaviors.Desc) => "desc"
          None => ""
        }
        (kit_cols, kit_rows, sort_col, sort_dir)
      }
      None => {
        let base_rows = match p.rows_fn {
          Some(f) => f()
          None => p.rows
        }
        (
          p.columns,
          base_rows,
          bound(p.sort_column, scol_int).get(),
          bound(p.sort_dir, sdir_int).get(),
        )
      }
    }
    let root_cls = @skin.part_class(design, "table.root", extra=p.extra_class)
    let header_cls = @skin.part_class(design, "table.header")
    let head_cell_cls = @skin.part_class(
      design,
      "table.headCell",
      extra="flex-row items-center justify-start gap-1 hover:text-foreground",
    )
    let row_cls = @skin.part_class(design, "table.row")
    let last_row_cls = @skin.part_class(design, "table.row", extra="border-b-0")
    let cell_cls = @skin.part_class(design, "table.cell")
    let col_prefix = if eff_id.is_empty() || p.table_columns is None {
      ""
    } else {
      "\{eff_id}-col-"
    }
    let row_prefix = if eff_id.is_empty() || p.table_columns is None {
      ""
    } else {
      "\{eff_id}-row-"
    }
    let head_cells : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for col in eff_cols {
      let (col_id, col_lbl) = col
      let col_tid = if col_prefix.is_empty() {
        None
      } else {
        Some(col_prefix + col_id)
      }
      let mut hc = slot_el(
        "ui:row_button",
        "table-head-cell",
        head_cell_cls,
        role="columnheader",
        testid?=col_tid,
        key=col_id,
      )
      hc = hc.on_ex("click", fn(_) {
        let cur_p = props_of()
        match cur_p.table_columns {
          Some(columns) =>
            for spec in columns.specs {
              if spec.key == col_id && spec.sortable {
                let (sk, sd) = columns.toggle_sort(col_id)
                ignore(rev.set(rev.peek() + 1))
                match cur_p.on_sort_dir {
                  Some(cb) => cb(sk, sd)
                  None => ()
                }
                break
              }
            }
          None => ()
        }
        match cur_p.on_sort {
          Some(cb) => cb(col_id)
          None => ()
        }
        None
      })
      let hc_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
        slot_el("ui:label", "table-head-label", "text-inherit")
        .prop_str("text", col_lbl)
        .text_child(col_lbl),
      ]
      if eff_sort_col == col_id && !eff_sort_dir.is_empty() {
        let asc = eff_sort_dir == "asc"
        hc = hc.attr("aria-sort", if asc { "ascending" } else { "descending" })
        hc_kids.push(
          glyph_view(
            if asc {
              ChevronUp
            } else {
              ChevronDown
            },
            color=env.palette().muted,
            size=12,
            stroke=2.5,
          ),
        )
      }
      head_cells.push(hc.children(hc_kids))
    }
    let header_node = slot_el(
      "ui:hstack",
      "table-header",
      header_cls,
      role="row",
    ).children(head_cells)
    let row_nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    let order = eff_rows.map(fn(r) { r.id })
    let cur_ids = chosen(p, true)
    let pick = fn(i : Int32, toggle : Bool, range : Bool) {
      let cur_p = props_of()
      let now = marks.val.set(chosen(cur_p, false))
      let row = eff_rows[i]
      choose(
        cur_p,
        now.pick(
          order,
          row.id,
          toggle=toggle && cur_p.multiple,
          range=range && cur_p.multiple,
        ),
      )
      if cur_p.on_row_click is Some(cb) {
        cb(i, row)
      }
    }
    let menu_for = popup.target()
    for r_idx in 0..<eff_rows.length() {
      let row = eff_rows[r_idx]
      let is_sel = cur_ids.contains(row.id)
      let row_tid = if row_prefix.is_empty() {
        None
      } else {
        Some(row_prefix + row.id)
      }
      let mut r = slot_el(
          "ui:row_button",
          "table-row",
          // The table's own border closes the last row.
          if r_idx == eff_rows.length() - 1 && p.viewport_height is None {
            last_row_cls
          } else {
            row_cls
          },
          role="row",
          state=if is_sel { "selected" } else { "idle" },
          testid?=row_tid,
          key=row.id,
        )
        .attr("aria-selected", if is_sel { "true" } else { "false" })
        .prop_bool("reveal", by_key.val && marks.val.lead == Some(row.id))
      match p.row_height {
        Some(rh) => r = r.prop_num("height", rh)
        None => ()
      }
      let r_i = r_idx
      r = r.on_ex("click", fn(ev) {
        by_key.val = false
        pick(r_i, ev.meta_key() || ev.ctrl_key(), ev.shift_key())
        None
      })
      if p.row_menu is Some(_) {
        r = popup.listen(r, row.id, before=fn() {
          guard props_of().row_menu is Some(f) && !f(row.id).is_empty() else {
            return false
          }
          by_key.val = false
          // The menu is for all chosen rows when opened on one of them.
          if !chosen(props_of(), false).contains(row.id) {
            pick(r_i, false, false)
          }
          true
        })
      }
      let cells : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      for c in row.cells {
        cells.push(
          slot_el("ui:label", "table-cell", cell_cls, role="cell")
          .prop_str("text", c)
          .text_child(c),
        )
      }
      row_nodes.push(r.children(cells))
      if menu_for == Some(row.id) && p.row_menu is Some(f) {
        row_nodes.push(
          popup.view(
            f(row.id),
            id=if eff_id.is_empty() {
              "kit-table-menu"
            } else {
              eff_id + "-menu"
            },
            on_select=fn(item) {
              if props_of().on_row_menu is Some(cb) {
                cb(row.id, item)
              }
            },
            design=Some(design),
            palette=Some(env.palette()),
          ),
        )
      }
    }
    let root_children : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [header_node]
    match p.viewport_height {
      Some(vh) =>
        root_children.push(
          slot_el("ui:scroll", "table-body", "w-full")
          .prop_num("height", vh)
          .children(row_nodes),
        )
      None =>
        for rn in row_nodes {
          root_children.push(rn)
        }
    }
    slot_el("ui:vstack", "table-root", root_cls, role="table", testid?=tid)
    .attr("aria-multiselectable", if p.multiple { "true" } else { "false" })
    .on_ex("keydown", fn(ev) {
      let cur_p = props_of()
      let now = marks.val.set(chosen(cur_p, false))
      if cur_p.multiple && ev.key() == "a" && (ev.meta_key() || ev.ctrl_key()) {
        ev.mark_default_prevented()
        by_key.val = false
        choose(cur_p, now.all(order))
        return None
      }
      let at = now.lead.bind(fn(id) { order.search(id) })
      if step_list(ev.key(), at, order.length()) is Some(i) {
        ev.mark_default_prevented()
        by_key.val = true
        pick(i, false, ev.shift_key())
      }
      None
    })
    .children(root_children)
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
/// Render a styled `DataTable` from either `@behaviors.TableColumns` + `rows_fn`
/// or static `(id, label)` `columns` + `rows`. `row_menu` gives the menu of a
/// row's secondary click, which selects the row too; `on_row_menu` gets the row
/// id and the item picked.
///
/// With `multiple`, Command (Control) and Shift choose several rows, by click or
/// arrow keys, and Command+A all: `selected_ids` has them in the order shown,
/// `selected_id` the one chosen last. Sorting keeps the chosen rows.
pub fn[Msg, R] data_table(
  columns~ : Array[(String, String)] = [],
  rows~ : Array[@behaviors.DataTableRow] = [],
  table_columns? : @behaviors.TableColumns,
  rows_fn? : () -> Array[@behaviors.DataTableRow],
  selected_id? : @Ui.Bind[String],
  initial_selected_id~ : String = "",
  multiple~ : Bool = false,
  selected_ids? : @Ui.Bind[Array[String]],
  initial_selected_ids~ : Array[String] = [],
  on_selection_change? : (Array[String]) -> Unit,
  sort_column? : @Ui.Bind[String],
  initial_sort_column~ : String = "",
  sort_dir? : @Ui.Bind[String],
  initial_sort_dir~ : String = "",
  row_height? : Double,
  viewport_height? : Double,
  on_sort? : (String) -> Unit,
  on_sort_dir? : (String?, @behaviors.SortDir?) -> Unit,
  on_select? : (String) -> Unit,
  on_row_click? : (Int32, @behaviors.DataTableRow) -> Unit,
  row_menu? : (String) -> Array[@spec.Item],
  on_row_menu? : (String, String) -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = testid
  let props : DataTableProps = {
    columns,
    rows,
    table_columns,
    rows_fn,
    selected_id,
    initial_selected_id,
    multiple,
    selected_ids,
    initial_selected_ids,
    on_selection_change,
    sort_column,
    initial_sort_column,
    sort_dir,
    initial_sort_dir,
    row_height,
    viewport_height,
    on_sort,
    on_sort_dir,
    on_select,
    on_row_click,
    row_menu,
    on_row_menu,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("DataTable", data_table_props_key, props, key?)
}

// =============================================================================
// TreeView
// =============================================================================

///|
pub(all) struct TreeViewProps {
  rows : Array[@behaviors.TreeViewRow]
  selected : @Ui.Bind[String?]?
  initial : String?
  row_testid_prefix : String
  on_toggle : ((String) -> Unit)?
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
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        let cur_sel = bound(p.selected, internal).peek().unwrap_or("")
        Map([
          ("selected_id", Json::string(cur_sel)),
          ("row_count", Json::number(p.rows.length().to_double())),
        ])
      },
      invoke=fn(action, payload, _source) {
        let p = props_of()
        match action {
          "select" =>
            match payload {
              String(row_id) => {
                bound(p.selected, internal).set(Some(row_id))
                match p.on_select {
                  Some(cb) => cb(row_id)
                  None => ()
                }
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
  // The selection was moved with the keyboard: scroll to it.
  let by_key = Ref(false)
  let popup = MenuPopup::new()
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let tid = if eff_id.is_empty() { None } else { Some(eff_id) }
    let cur_sel = bound(p.selected, internal).get().unwrap_or("")
    let root_cls = @skin.part_class(design, "tree.root", extra=p.extra_class)
    let row_cls = @skin.part_class(design, "tree.row")
    let lbl_cls = @skin.part_class(design, "tree.label")
    let chev_cls = @skin.part_class(
      design,
      "tree.chevron",
      extra="h-4 shrink-0 flex-row items-center justify-center",
    )
    let pick = fn(id : String) {
      let cur_p = props_of()
      bound(cur_p.selected, internal).set(Some(id))
      match cur_p.on_select {
        Some(cb) => cb(id)
        None => ()
      }
    }
    let on_key = fn(ev : @Ui.DomEventPayload) {
      by_key.val = true
      let cur_p = props_of()
      let rows = cur_p.rows.filter(fn(r) { !r.disabled })
      let ids = rows.map(fn(r) { r.id })
      let at = ids.search(bound(cur_p.selected, internal).peek().unwrap_or(""))
      match (ev.key(), at) {
        ("ArrowLeft" | "ArrowRight", Some(i)) => {
          ev.mark_default_prevented()
          match tree_side_key(rows, i, ev.key()) {
            Toggle(id) =>
              match cur_p.on_toggle {
                Some(cb) => cb(id)
                None => ()
              }
            Go(id) => pick(id)
            Stay => ()
          }
        }
        (key, _) =>
          if step_list(key, at, ids.length()) is Some(i) {
            ev.mark_default_prevented()
            pick(ids[i])
          }
      }
    }
    let menu_for = popup.target()
    let nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for row in p.rows {
      let is_dis = row.disabled
      let is_sel = !cur_sel.is_empty() && row.id == cur_sel
      let pad = row.depth * 14 + 8
      let row_pad_cls = "\{row_cls} pl-[\{pad}px]"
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
        .prop_bool("reveal", by_key.val && is_sel)
      let rid = row.id
      if !is_dis {
        r = r.on_ex("click", fn(_) {
          by_key.val = false
          pick(rid)
          None
        })
        if p.row_menu is Some(_) {
          r = popup.listen(r, rid, before=fn() {
            guard props_of().row_menu is Some(f) && !f(rid).is_empty() else {
              return false
            }
            by_key.val = false
            pick(rid)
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
        [
          glyph_view(
            if row.expanded {
              ChevronDown
            } else {
              ChevronRight
            },
            color=env.palette().muted,
            size=12,
            stroke=2.5,
          ),
        ]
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
      nodes.push(
        r.children([
          chev.children(mark),
          slot_el("ui:label", "tree-label", lbl_cls)
          .prop_str("text", row.label)
          .text_child(row.label),
        ]),
      )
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
    slot_el("ui:vstack", "tree-root", root_cls, role="tree", testid?=tid)
    .on_ex("keydown", fn(ev) {
      on_key(ev)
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
/// `row_menu` gives the menu of a row's secondary click, which selects the row
/// too; `on_row_menu` gets the row id and the item picked.
pub fn[Msg, R] tree_view(
  rows~ : Array[@behaviors.TreeViewRow] = [],
  selected? : @Ui.Bind[String?],
  initial~ : String? = None,
  row_testid_prefix~ : String = "",
  on_toggle? : (String) -> Unit,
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
    row_testid_prefix,
    on_toggle,
    on_select,
    row_menu,
    on_row_menu,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("TreeView", tree_view_props_key, props, key?)
}
