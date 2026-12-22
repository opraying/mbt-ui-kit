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
  a.menus
  .iter()
  .zip(b.menus.iter())
  .all(fn(m) {
    m.0.id == m.1.id &&
    m.0.label == m.1.label &&
    same_menu_entries(m.0.items, m.1.items)
  }) &&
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
      if it.label.is_empty() {
        @behaviors.MenuEntry::Separator
      } else {
        @behaviors.MenuEntry::Heading(label=it.label)
      }
    } else if !it.children.is_empty() {
      @behaviors.MenuEntry::Submenu(
        id=it.id,
        label=it.label,
        icon=it.icon,
        items=menu_entries_of_items(it.children),
        disabled=it.disabled,
      )
    } else {
      @behaviors.menu_item(
        it.id,
        it.label,
        detail=it.detail,
        shortcut=it.shortcut,
        icon=it.icon,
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
      Submenu(items~, disabled=off, ..) =>
        match find_menubar_action(items, target_id) {
          Some((disabled, on_select)) =>
            return Some((off || disabled, on_select))
          None => ()
        }
      Separator | Heading(..) => ()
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
  let path : @Reactive.Signal[Array[Int32]] = graph.signal([])
  let row_under = Ref("")
  let typed = TypeSelect::new()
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
      ignore(path.set([]))
      row_under.val = ""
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
        .on_ex("keydown", fn(ev) {
          // From a title reached with Tab.
          if sig.peek() == "" && ev.key() is ("ArrowDown" | "ArrowUp") {
            show(mid)
            let n = menu.items.filter_map(menu_entry_id).length()
            if n > 0 {
              ignore(
                path.set([if ev.key() == "ArrowDown" { 0 } else { n - 1 }]),
              )
            }
          }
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
        let open_menu : OpenMenu = {
          design: Some(design),
          palette: env.palette(),
          items: menu.items,
          prefix: "\{eff_id}-\{mid}",
          path,
          under: row_under,
          typed,
          close: fn() { show("") },
          on_item: fn(item_id) {
            ignore(
              menubar_select_item(
                props_of,
                internal,
                item_id,
                @spec.ActionSource::User,
              ),
            )
          },
          on_side: fn(step) {
            let ids = p.menus.map(fn(m) { m.id })
            show(move_row(ids, mid, step))
          },
        }
        let panel = open_menu.render(menu.items, 0, open_menu.prefix)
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
  // The row the arrow keys start from.
  let cursor = graph.signal("")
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
    let at = cursor.get()
    let copies = p.on_copy_path is Some(_)
    let copy = fn(r : @behaviors.ObjectRow) {
      if props_of().on_copy_path is Some(cb) {
        cb(@behaviors.copy_object_path(r), @spec.ActionSource::User)
      }
    }
    let toggle = fn(r : @behaviors.ObjectRow) {
      ignore(inspector_set_path(props_of, internal, r.path, 0))
      if r.loading && props_of().on_load_lazy is Some(cb) {
        cb(r.path, @spec.ActionSource::User)
      }
    }
    let row_nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for r in rows {
      let val_color = if r.is_circular {
        pal.danger
      } else if r.loading || r.more_count > 0 {
        pal.muted
      } else {
        code_tone_color(@behaviors.value_kind_tone(r.kind), pal)
      }
      let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
        @Ui.ViewBuilder::make("ui:vstack")
        .prop_str("class", "shrink-0")
        .prop_num("width", (r.depth * 14).to_double())
        .to_node(),
        comp_box(
          class="w-4 shrink-0 items-center justify-center",
          children=if r.expandable {
            [fold_mark(r.expanded, color=pal.muted)]
          } else {
            []
          },
        ),
      ]
      if !r.key.is_empty() {
        kids.push(
          text_el(r.key + ":", class=@skin.part_class(design, "inspector.key")),
        )
      }
      kids.push(
        text_el(
          r.preview,
          class=@skin.part_class(
            design,
            "inspector.value",
            extra="text-[\{hex6_inspector(val_color)}]",
          ),
        ),
      )
      if copies && !r.loading && r.more_count == 0 {
        kids.push(
          slot_el(
            "ui:row_button",
            "inspector-copy",
            @skin.part_class(design, "inspector.copy"),
            role="button",
            testid="\{eff_id}-copy-\{r.path}",
          )
          .attr("aria-label", "Copy path")
          .attr("tabindex", "-1")
          .on_ex("click", fn(ev) {
            ev.stop_propagation()
            copy(r)
            None
          })
          .children([text_el("Copy path", class="text-[11px] font-medium")]),
        )
      }
      let mut row = slot_el(
          "ui:row_button",
          "inspector-row",
          @skin.part_class(
            design,
            if at == r.path {
              "inspector.rowCurrent"
            } else {
              "inspector.row"
            },
          ),
          role="treeitem",
          testid="\{eff_id}-row-\{r.path}",
          key=r.path,
        )
        .attr("aria-level", (r.depth + 1).to_string())
        .attr("aria-selected", (at == r.path).to_string())
        .on_ex("click", fn(_) {
          ignore(cursor.set(r.path))
          if r.expandable {
            toggle(r)
          }
          None
        })
      if r.expandable {
        row = row.attr("aria-expanded", r.expanded.to_string())
      }
      row_nodes.push(row.children(kids))
    }
    let need_scroll = row_nodes.length() > 8
    slot_el(
      if need_scroll {
        "ui:scroll"
      } else {
        "ui:vstack"
      },
      "inspector-root",
      @skin.part_class(
        design,
        "inspector.root",
        extra=if need_scroll { "max-h-72" } else { "" },
      ),
      role="tree",
      testid=eff_id,
    )
    .on_ex("keydown", fn(ev) {
      if rows.is_empty() {
        return None
      }
      let i = rows.search_by(fn(r) { r.path == at })
      let go = fn(to : Int32) {
        ignore(cursor.set(rows[to.max(0).min(rows.length() - 1)].path))
      }
      match (ev.key(), i) {
        ("ArrowDown", None) | ("Home", _) => go(0)
        ("ArrowDown", Some(i)) => go(i + 1)
        ("ArrowUp", Some(i)) => go(i - 1)
        ("ArrowUp", None) | ("End", _) => go(rows.length() - 1)
        ("ArrowRight", Some(i)) if rows[i].expandable =>
          if rows[i].expanded {
            go(i + 1)
          } else {
            toggle(rows[i])
          }
        ("ArrowLeft", Some(i)) =>
          if rows[i].expandable && rows[i].expanded {
            toggle(rows[i])
          } else {
            // Up to what it belongs to.
            for j = i - 1; j >= 0; j = j - 1 {
              if rows[j].depth < rows[i].depth {
                go(j)
                break
              }
            }
          }
        ("Enter" | " ", Some(i)) if rows[i].expandable => toggle(rows[i])
        ("c", Some(i)) if ev.meta_key() || ev.ctrl_key() => copy(rows[i])
        _ => return None
      }
      ev.mark_default_prevented()
      None
    })
    .children([comp_col(class="w-full", children=row_nodes)])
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
