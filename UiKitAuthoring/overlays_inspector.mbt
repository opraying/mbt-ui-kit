///|
/// HoverCard, MenuBar, and ObjectInspector typed registry entries (P6a batch 3).

///|
pub(all) struct HoverCardProps {
  open : @Ui.Bind[Bool]?
  initial : Bool
  trigger : @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]
  title : String
  description : String
  placement : @behaviors.OverlaySide
  on_open_change : ((Bool, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let hover_card_props_key : @Ui.SlotKey[HoverCardProps] = @Ui.SlotKey::new()

///|
fn hover_card_props_eq(a : HoverCardProps, b : HoverCardProps) -> Bool {
  same_bind(a.open, b.open) &&
  a.initial == b.initial &&
  a.title == b.title &&
  a.description == b.description &&
  a.placement == b.placement &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn hover_card_set_open(
  props_of : () -> HoverCardProps,
  internal : @Reactive.Signal[Bool],
  next : Bool,
  source : @spec.ActionSource,
) -> Bool {
  let p = props_of()
  let sig = bound(p.open, internal)
  if sig.peek() == next {
    return next
  }
  ignore(sig.set(next))
  match p.on_open_change {
    Some(cb) => cb(next, source)
    None => ()
  }
  next
}

///|
fn hover_card_setup(
  _env : KitEnv,
  props_of : () -> HoverCardProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, HoverCardProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let internal = graph.signal(props_of().initial)
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        Map([
          ("open", Json::boolean(bound(p.open, internal).peek())),
          ("title", Json::string(p.title)),
        ])
      },
      invoke=fn(action, _payload, source) {
        match action {
          "open" =>
            Ok(
              Json::boolean(
                hover_card_set_open(props_of, internal, true, source),
              ),
            )
          "close" =>
            Ok(
              Json::boolean(
                hover_card_set_open(props_of, internal, false, source),
              ),
            )
          _ => InvalidAction("unsupported HoverCard action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let is_open = bound(p.open, internal).get()
    let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
      hover_trigger(content_slot(p.trigger), eff_id + "-trigger-wrap", fn(
        next,
      ) {
        ignore(
          hover_card_set_open(
            props_of,
            internal,
            next,
            @spec.ActionSource::User,
          ),
        )
      }),
    ]
    if is_open {
      let panel = slot_el(
        "ui:vstack",
        "hovercard-panel",
        @skin.part_class(design, "hovercard.panel"),
        role="dialog",
        state="open",
        testid=eff_id,
      ).children([
        text_el(p.title, class="text-[12px] font-bold text-foreground"),
        slot_el(
          "ui:paragraph", "hovercard-description", "w-full text-[12px] leading-snug text-muted-foreground",
        )
        .prop_str("text", p.description)
        .text_child(p.description),
      ])
      kids.push(
        overlay_popover(
          panel,
          eff_id + "-popover",
          fn() {
            ignore(
              hover_card_set_open(
                props_of,
                internal,
                false,
                @spec.ActionSource::User,
              ),
            )
          },
          placement=p.placement,
          hint=true,
        ),
      )
    }
    comp_col(children=kids)
  }
}

///|
pub fn hover_card_def() -> ComponentDef[HoverCardProps] {
  define_component_with_key(
    @spec.hover_card_spec(),
    hover_card_setup,
    hover_card_props_key,
    props_eq=hover_card_props_eq,
  )
}

///|
pub fn[Msg, R] hover_card(
  open? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  trigger~ : @Ui.ViewNode[Msg, R],
  title~ : String = "",
  description~ : String = "",
  placement~ : @behaviors.OverlaySide = Bottom,
  on_open_change? : (Bool, @spec.ActionSource) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-hover-card" } else { testid }
  let props : HoverCardProps = {
    open,
    initial,
    trigger: pack_content(trigger),
    title,
    description,
    placement,
    on_open_change,
    id,
    testid,
  }
  mount_registered(
    "HoverCard",
    hover_card_props_key,
    props,
    key?,
    on_emit=content_on_emit(),
  )
}

///|
pub(all) struct MenuBarProps {
  menus : Array[@behaviors.MenubarMenu]
  active_menu : @Ui.Bind[String]?
  initial : String
  on_select : ((String, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let menu_bar_props_key : @Ui.SlotKey[MenuBarProps] = @Ui.SlotKey::new()

///|
fn menu_bar_props_eq(a : MenuBarProps, b : MenuBarProps) -> Bool {
  same_bind(a.active_menu, b.active_menu) &&
  a.initial == b.initial &&
  a.menus.length() == b.menus.length() &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
/// Menubar entries for `items`. Selection is reported by id through
/// `menu_bar(on_select=...)`, so entries carry no per-item callback.
fn menu_entries_of_items(
  items : Array[@spec.Item],
) -> Array[@behaviors.MenuEntry] {
  items.map(fn(it) {
    if it.separator {
      @behaviors.MenuEntry::Separator
    } else if !it.children.is_empty() {
      @behaviors.MenuEntry::Submenu(
        id=it.id,
        label=it.label,
        items=menu_entries_of_items(it.children),
      )
    } else {
      @behaviors.menu_item(
        it.id,
        it.label,
        shortcut=it.shortcut,
        checked=it.checked,
        disabled=it.disabled,
      )
    }
  })
}

///|
fn find_menubar_action(
  entries : Array[@behaviors.MenuEntry],
  target_id : String,
) -> (Bool, () -> Unit)? {
  for entry in entries {
    match entry {
      Action(id~, disabled~, on_select~, ..) =>
        if id == target_id {
          return Some((disabled, on_select))
        }
      Submenu(items~, ..) =>
        match find_menubar_action(items, target_id) {
          Some(found) => return Some(found)
          None => ()
        }
      Separator => ()
    }
  }
  None
}

///|
fn menubar_select_item(
  props_of : () -> MenuBarProps,
  internal : @Reactive.Signal[String],
  item_id : String,
  source : @spec.ActionSource,
) -> Result[String, String] {
  let p = props_of()
  for m in p.menus {
    match find_menubar_action(m.items, item_id) {
      Some((disabled, cb)) => {
        if disabled {
          return Err("MenuBar item is disabled: " + item_id)
        }
        ignore(bound(p.active_menu, internal).set(""))
        cb()
        match p.on_select {
          Some(on_sel) => on_sel(item_id, source)
          None => ()
        }
        return Ok(item_id)
      }
      None => ()
    }
  }
  Err("unknown MenuBar item: " + item_id)
}

///|
fn render_menubar_entries(
  design : @tw.DesignSystemSpec,
  entries : Array[@behaviors.MenuEntry],
  close_menu : () -> Unit,
  on_item : (String) -> Unit,
  prefix : String,
  row : @Reactive.Signal[Int32],
  on_side : (Int32) -> Unit,
) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
  let ids = entries.filter_map(fn(e) {
    if e is Action(id~, disabled=false, ..) {
      Some(id)
    } else {
      None
    }
  })
  let lit = ids.get(row.get()).unwrap_or("")
  let rows : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
  for entry in entries {
    match entry {
      Separator => rows.push(comp_col(class="w-full h-px bg-border my-0.5"))
      Action(id~, label~, shortcut~, checked~, disabled~, ..) => {
        let mut btn = with_identity(
            @Ui.ViewBuilder::make("ui:row_button"),
            "\{prefix}-\{id}",
          )
          .attr("role", "menuitem")
          .prop_str(
            "class",
            @skin.part_class(
              design,
              "menu.item",
              extra="px-2.5" + menu_row_class(id == lit, lit != ""),
            ),
          )
        if id == lit {
          btn = btn.attr("data-highlighted", "true")
        }
        if disabled {
          btn = btn.bool_attr("disabled", true).prop_bool("disabled", true)
        } else {
          btn = btn.on_ex("click", fn(_) {
            close_menu()
            on_item(id)
            None
          })
          let at = ids.search(id).unwrap_or(-1)
          btn = btn
            .prop_bool("hover_enabled", true)
            .on_ex("hover", fn(ev) {
              if ev.checked() {
                ignore(row.set(at))
              } else if row.peek() == at {
                ignore(row.set(-1))
              }
              None
            })
        }
        let left = comp_row(class="items-center gap-2", children=[
          text_el(
            if checked {
              "✓ " + label
            } else {
              label
            },
            class=@skin.part_class(design, "menu.itemLabel"),
          ),
        ])
        let row_children : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [left]
        if !shortcut.is_empty() {
          row_children.push(
            text_el(
              @behaviors.display_shortcut(shortcut),
              class=@skin.part_class(design, "menu.itemShortcut"),
            ),
          )
        }
        rows.push(btn.children(row_children))
      }
      Submenu(id~, label~, items~) => {
        ignore(items)
        rows.push(
          with_identity(
            @Ui.ViewBuilder::make("ui:row_button"),
            "\{prefix}-\{id}",
          )
          .attr("role", "menuitem")
          .prop_str(
            "class",
            @skin.part_class(design, "menu.item", extra="px-2.5"),
          )
          .children([
            text_el(
              label + " ›",
              class=@skin.part_class(design, "menu.itemLabel"),
            ),
          ]),
        )
      }
    }
  }
  slot_el(
    "ui:vstack",
    "menu-panel",
    @skin.part_class(design, "menu.panel", extra="min-w-44"),
    role="menu",
    testid=prefix + "-list",
  )
  .on_ex("keydown", fn(ev) {
    let key = ev.key()
    let used = match key {
      "ArrowLeft" => {
        on_side(-1)
        true
      }
      "ArrowRight" => {
        on_side(1)
        true
      }
      "Enter" | " " =>
        match ids.get(row.peek()) {
          Some(id) => {
            close_menu()
            on_item(id)
            true
          }
          None => false
        }
      _ =>
        match menu_step(key, row.peek(), ids.length()) {
          Some(next) => {
            ignore(row.set(next))
            true
          }
          None => false
        }
    }
    if used {
      ev.mark_default_prevented()
      ev.stop_propagation()
    }
    None
  })
  .children(rows)
}

///|
fn menu_bar_setup(
  _env : KitEnv,
  props_of : () -> MenuBarProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, MenuBarProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let internal = graph.signal(props_of().initial)
  let row : @Reactive.Signal[Int32] = graph.signal(-1)
  // The title last under the pointer. A host reports `hover` again when a menu
  // window opens or closes there; that must not undo Left / Right.
  let under = Ref("")
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        let cur = bound(p.active_menu, internal).peek()
        Map([
          ("active_menu", Json::string(cur)),
          ("menus", Json::array(p.menus.map(fn(m) { Json::string(m.id) }))),
        ])
      },
      invoke=fn(action, payload, source) {
        let p = props_of()
        let sig = bound(p.active_menu, internal)
        match action {
          "open_menu" =>
            match payload {
              String(mid) =>
                if !p.menus.any(fn(m) { m.id == mid }) {
                  InvalidAction("unknown menu id for MenuBar: " + mid)
                } else {
                  ignore(sig.set(mid))
                  Ok(Json::string(mid))
                }
              _ => InvalidAction("open_menu expects a string payload")
            }
          "close" => {
            ignore(sig.set(""))
            Ok(Json::boolean(true))
          }
          "select" =>
            match payload {
              String(item_id) =>
                match menubar_select_item(props_of, internal, item_id, source) {
                  Ok(s) => Ok(Json::string(s))
                  Err(msg) => InvalidAction(msg)
                }
              _ => InvalidAction("select expects a string item id payload")
            }
          _ => InvalidAction("unsupported MenuBar action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let sig = bound(p.active_menu, internal)
    let active = sig.get()
    let show = fn(mid : String) {
      ignore(row.set(-1))
      ignore(sig.set(mid))
    }
    let nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for menu in p.menus {
      let mid = menu.id
      let is_open = active == mid
      // While a menu is open only its title is lit, wherever the pointer rests.
      let item_cls = @skin.part_class(
        design,
        "menubar.item",
        extra=if is_open {
          "bg-selection hover:bg-selection"
        } else if active != "" {
          "hover:bg-transparent"
        } else {
          ""
        },
      )
      let trigger = slot_el(
          "ui:row_button",
          "menubar-item",
          item_cls,
          role="menuitem",
          state=if is_open { "open" } else { "closed" },
          testid="\{eff_id}-\{mid}",
        )
        .on_ex("click", fn(_) {
          show(if sig.peek() == mid { "" } else { mid })
          None
        })
        // With one menu open, the pointer opens its neighbours on the way.
        .prop_bool("hover_enabled", true)
        .on_ex("hover", fn(ev) {
          if ev.checked() && under.val != mid {
            under.val = mid
            if !(sig.peek() is "") && sig.peek() != mid {
              show(mid)
            }
          }
          None
        })
        .children([
          text_el(menu.label, class="text-[12px] font-semibold text-foreground"),
        ])
      let col_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [trigger]
      if is_open {
        let panel = render_menubar_entries(
          design,
          menu.items,
          fn() { show("") },
          fn(item_id) {
            ignore(
              menubar_select_item(
                props_of,
                internal,
                item_id,
                @spec.ActionSource::User,
              ),
            )
          },
          "\{eff_id}-\{mid}",
          row,
          fn(step) {
            let ids = p.menus.map(fn(m) { m.id })
            show(move_row(ids, mid, step))
          },
        )
        col_kids.push(
          overlay_popover(panel, "\{eff_id}-\{mid}", fn() { show("") }),
        )
      }
      nodes.push(comp_col(children=col_kids))
    }
    slot_el(
      "ui:hstack",
      "menubar-root",
      @skin.part_class(design, "menubar.root"),
      role="menubar",
      testid=eff_id,
    ).children(nodes)
  }
}

///|
pub fn menu_bar_def() -> ComponentDef[MenuBarProps] {
  define_component_with_key(
    @spec.menu_bar_spec(),
    menu_bar_setup,
    menu_bar_props_key,
    props_eq=menu_bar_props_eq,
    cache_view=true,
  )
}

///|
pub fn[Msg, R] menu_bar(
  menus~ : Array[@spec.Item] = [],
  active_menu? : @Ui.Bind[String],
  initial~ : String = "",
  on_select? : (String, @spec.ActionSource) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-menubar" } else { testid }
  let props : MenuBarProps = {
    menus: menus.map(fn(m) {
      @behaviors.MenubarMenu::new(
        m.id,
        m.label,
        menu_entries_of_items(m.children),
      )
    }),
    active_menu,
    initial,
    on_select,
    id,
    testid,
  }
  mount_registered("MenuBar", menu_bar_props_key, props, key?)
}

///|
fn hex6_inspector(hex : UInt32) -> String {
  let rgb = hex & 0xFFFFFFU
  let chars = "0123456789abcdef".to_array()
  let sb = StringBuilder()
  sb.write_char('#')
  for shift = 20; shift >= 0; shift = shift - 4 {
    let nib = ((rgb >> shift) & 0xFU).reinterpret_as_int()
    sb.write_char(chars[nib])
  }
  sb.to_string()
}

///|
pub(all) struct ObjectInspectorProps {
  value : @behaviors.ObjectValue
  expanded : @Ui.Bind[Array[String]]?
  initial : Array[String]
  query : String
  limit : Int32
  hide_root : Bool
  on_copy_path : ((String, @spec.ActionSource) -> Unit)?
  on_load_lazy : ((String, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let object_inspector_props_key : @Ui.SlotKey[ObjectInspectorProps] = @Ui.SlotKey::new()

///|
fn object_pairs_eq(
  xs : Array[(String, @behaviors.ObjectValue)],
  ys : Array[(String, @behaviors.ObjectValue)],
) -> Bool {
  if xs.length() != ys.length() {
    return false
  }
  for i in 0..<xs.length() {
    if xs[i].0 != ys[i].0 || !object_value_eq(xs[i].1, ys[i].1) {
      return false
    }
  }
  true
}

///|
fn object_value_eq(
  a : @behaviors.ObjectValue,
  b : @behaviors.ObjectValue,
) -> Bool {
  if physical_equal(a, b) {
    return true
  }
  match (a, b) {
    (VStr(x), VStr(y)) => x == y
    (VNum(x), VNum(y)) => x == y
    (VBool(x), VBool(y)) => x == y
    (VNull, VNull) => true
    (VArr(xs), VArr(ys)) => {
      if xs.length() != ys.length() {
        return false
      }
      for i in 0..<xs.length() {
        if !object_value_eq(xs[i], ys[i]) {
          return false
        }
      }
      true
    }
    (VObj(xs), VObj(ys)) => object_pairs_eq(xs, ys)
    (
      VLazy(id=id_a, kind=k_a, preview=p_a, children=c_a),
      VLazy(id=id_b, kind=k_b, preview=p_b, children=c_b),
    ) => {
      if id_a != id_b || k_a != k_b || p_a != p_b {
        return false
      }
      match (c_a, c_b) {
        (Some(xs), Some(ys)) => object_pairs_eq(xs, ys)
        (None, None) => true
        _ => false
      }
    }
    _ => false
  }
}

///|
fn object_inspector_props_eq(
  a : ObjectInspectorProps,
  b : ObjectInspectorProps,
) -> Bool {
  same_bind(a.expanded, b.expanded) &&
  a.initial == b.initial &&
  object_value_eq(a.value, b.value) &&
  a.query == b.query &&
  a.limit == b.limit &&
  a.hide_root == b.hide_root &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn inspector_set_path(
  props_of : () -> ObjectInspectorProps,
  internal : @Reactive.Signal[Array[String]],
  path : String,
  expand_mode : Int32, // 0=toggle, 1=expand, -1=collapse
) -> Bool {
  let sig = bound(props_of().expanded, internal)
  let next = sig.peek().copy()
  let was = next.contains(path)
  let want = if expand_mode == 0 { !was } else { expand_mode > 0 }
  if want && !was {
    next.push(path)
  } else if !want && was {
    next.retain(fn(x) { x != path })
  }
  ignore(sig.set(next))
  want
}

///|
fn object_inspector_setup(
  _env : KitEnv,
  props_of : () -> ObjectInspectorProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, ObjectInspectorProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let internal : @Reactive.Signal[Array[String]] = graph.signal(
    props_of().initial.copy(),
  )
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        let exp = bound(p.expanded, internal).peek()
        Map([
          ("query", Json::string(p.query)),
          ("expanded_ids", Json::array(exp.map(Json::string))),
        ])
      },
      invoke=fn(action, payload, _source) {
        let target : String? = match payload {
          String(s) => Some(s)
          _ => None
        }
        match (action, target) {
          ("toggle", Some(path)) =>
            Ok(Json::boolean(inspector_set_path(props_of, internal, path, 0)))
          ("expand", Some(path)) =>
            Ok(Json::boolean(inspector_set_path(props_of, internal, path, 1)))
          ("collapse", Some(path)) =>
            Ok(Json::boolean(inspector_set_path(props_of, internal, path, -1)))
          ("toggle" | "expand" | "collapse", None) =>
            InvalidAction("\{action} expects a string path payload")
          _ => InvalidAction("unsupported ObjectInspector action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let pal = env.palette()
    let eff_id = eff_testid(p.id, p.testid)
    let sig = bound(p.expanded, internal)
    let exp_map : Map[String, Bool] = Map([])
    for path in sig.get() {
      exp_map.set(path, true)
    }
    let rows = @behaviors.object_rows(
      p.value,
      exp_map,
      limit=p.limit,
      hide_root=p.hide_root,
      query=p.query,
    )
    let surface_bg = "bg-[\{hex6_inspector(pal.surface)}]"
    let muted_fg = "text-[\{hex6_inspector(pal.muted)}]"
    let accent_fg = "text-[\{hex6_inspector(pal.accent)}]"
    let panel_bg = "bg-[\{hex6_inspector(pal.panel)}]"
    let row_nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for r in rows {
      let indent = (r.depth * 14).to_double()
      let chevron = if r.expandable {
        if r.expanded {
          "⌄ "
        } else {
          "› "
        }
      } else {
        "  "
      }
      let val_color = if r.is_circular {
        pal.danger
      } else if r.loading || r.more_count > 0 {
        pal.muted
      } else {
        code_tone_color(@behaviors.value_kind_tone(r.kind), pal)
      }
      let rpath = r.path
      let copy_btn : @Ui.ViewNode[Silent, @Ui.NoEnv] = if !r.loading &&
        r.more_count == 0 {
        slot_el(
          "ui:row_button",
          "inspector-copy",
          @skin.part_class(
            design,
            "button.root.outline.sm",
            extra="h-6 px-2 text-[11px]",
          ),
          role="button",
          testid="\{eff_id}-copy-\{rpath}",
        )
        .on_ex("click", fn(_) {
          match props_of().on_copy_path {
            Some(cb) =>
              cb(@behaviors.copy_object_path(r), @spec.ActionSource::User)
            None => ()
          }
          None
        })
        .children([
          slot_el(
            "ui:label",
            "button-label",
            @skin.part_class(design, "button.label.outline.sm"),
          )
          .prop_str("text", "Copy")
          .text_child("Copy"),
        ])
      } else {
        @Ui.ViewNode::empty()
      }
      let mut trigger = @Ui.ViewBuilder::make("ui:row_button").prop_str(
        "class", "flex-1 flex-row items-center gap-1",
      )
      if !r.expandable {
        trigger = trigger
          .bool_attr("disabled", true)
          .prop_bool("disabled", true)
      } else {
        trigger = trigger.on_ex("click", fn(_) {
          ignore(inspector_set_path(props_of, internal, rpath, 0))
          if r.loading {
            match props_of().on_load_lazy {
              Some(cb) => cb(rpath, @spec.ActionSource::User)
              None => ()
            }
          }
          None
        })
      }
      let row_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
        @Ui.ViewBuilder::make("ui:vstack").prop_num("width", indent).to_node(),
        text_el(chevron, class="text-[13px] leading-none font-mono \{muted_fg}"),
      ]
      if !r.key.is_empty() {
        row_kids.push(
          text_el(
            r.key + ": ",
            class="text-[12px] font-mono font-bold \{accent_fg}",
          ),
        )
      }
      row_kids.push(
        text_el(
          r.preview,
          class="text-[12px] font-mono truncate text-[\{hex6_inspector(val_color)}]",
        ),
      )
      row_nodes.push(
        slot_el(
          "ui:hstack",
          "inspector-row",
          @skin.part_class(design, "inspector.row", extra=surface_bg),
          role="treeitem",
          testid="\{eff_id}-row-\{rpath}",
        ).children([trigger.children(row_kids), copy_btn]),
      )
    }
    let need_scroll = row_nodes.length() > 8
    let root_tag = if need_scroll { "ui:scroll" } else { "ui:vstack" }
    let root_extra = if need_scroll { "\{panel_bg} max-h-72" } else { panel_bg }
    slot_el(
      root_tag,
      "inspector-root",
      @skin.part_class(design, "inspector.root", extra=root_extra),
      role="tree",
      testid=eff_id,
    ).children([comp_col(class="w-full gap-0.5", children=row_nodes)])
  }
}

///|
pub fn object_inspector_def() -> ComponentDef[ObjectInspectorProps] {
  define_component_with_key(
    @spec.object_inspector_spec(),
    object_inspector_setup,
    object_inspector_props_key,
    props_eq=object_inspector_props_eq,
    cache_view=true,
  )
}

///|
pub fn[Msg, R] object_inspector(
  value : @behaviors.ObjectValue,
  expanded? : @Ui.Bind[Array[String]],
  initial~ : Array[String] = ["$"],
  query~ : String = "",
  limit~ : Int32 = 200,
  hide_root~ : Bool = false,
  on_copy_path? : (String, @spec.ActionSource) -> Unit,
  on_load_lazy? : (String, @spec.ActionSource) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-object-inspector" } else { testid }
  let props : ObjectInspectorProps = {
    value,
    expanded,
    initial,
    query,
    limit,
    hide_root,
    on_copy_path,
    on_load_lazy,
    id,
    testid,
  }
  mount_registered("ObjectInspector", object_inspector_props_key, props, key?)
}
