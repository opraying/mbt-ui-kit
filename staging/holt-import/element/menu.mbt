///|
/// `Menu` and `MenuItem`: a dropdown of actions its trigger opens
/// (`holt_base::Menu` / `MenuItem`, WAI-ARIA menu button), with no look of
/// their own. A rule between groups is a `Separator`.
///
/// The menu's root is the trigger (a button for screen readers, expanded
/// while open, a stop of the keyboard focus); its `trigger` slot is what it
/// shows, its children are the items, in a `menu` popup the host places
/// against the trigger (`Popup` overlay). A press, Return or Space toggles
/// it; Down / Up open it on the first / last item. The keyboard focus stays
/// on the trigger: Up / Down / Home / End move the highlight (`focus:` on
/// the item), Return or Space choose it, a letter moves to the next item
/// whose `label` starts with it, Escape and a press outside close it.
/// Pointer enter on an item moves the highlight and closes an open submenu;
/// pointer enter on a submenu opens it.
///
/// A `MenuItem` joins the nearest `Menu` / `Submenu` above it in the host
/// tree (its popup counts as inside it), in document order. Choosing it (a press, or
/// Return on the highlighted one) reports its `select` and closes the menu
/// (`open_change(false, "select")`) unless `closeOnSelect` is false. With
/// `checked` it is a checkable item (`menuitemcheckbox`, `checked:`); the
/// value stays the app's.

///|
pub(all) struct Menu {
  mark : Unit
}

///|
pub fn Menu::new() -> Menu {
  { mark: (), }
}

///|
pub fn Menu::component_spec() -> ComponentSpec {
  {
    name: "element::Menu",
    js_name: "Menu",
    props: [
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      ..overlay_place_props("bottom"),
      PropSpec::value("popup_class", optional=true, ty=StyleClass),
      PropSpec::value("backdrop_class", optional=true, ty=StyleClass),
      PropSpec::slot("trigger"),
      PropSpec::slot("children"),
    ],
    events: overlay_events(),
  }
}

///|
/// The highlighted member when it opens a submenu and is enabled.
fn menu_highlighted_submenu(group : Group) -> GroupMember? {
  match group.find_member(group.highlight.peek()) {
    Some(m) if m.opens_submenu && !(m.disabled)() => Some(m)
    _ => None
  }
}

///|
/// The keys of a menu (`list_trigger_keys`, plus the submenu arrows): the
/// forward arrow opens the highlighted submenu, the backward one closes the
/// open one, once per press; both follow the reading direction (`directed`:
/// in a right-to-left layout ArrowLeft opens). Typeahead stays the
/// trigger's `on_key_down`.
fn menu_keys(
  el : Element,
  group : Group,
  is_open : () -> Bool,
  open_by : ((String) -> Unit)?,
  close : () -> Unit,
) -> Element {
  list_trigger_keys(el, group, is_open, open_by, close)
  .on_key(
    "right",
    () => {
      match menu_highlighted_submenu(group) {
        Some(m) => (m.activate)()
        None => ()
      }
    },
    repeat=false,
    directed=true,
    active=() => is_open() && menu_highlighted_submenu(group) is Some(_),
  )
  .on_key(
    "left",
    () => ignore(group.open_sub.set("")),
    repeat=false,
    directed=true,
    active=() => is_open() && group.open_sub.peek().length() > 0,
  )
}

///|
/// Typeahead in an open menu: highlights the next item whose label starts
/// with `key`.
fn menu_typeahead(group : Group, is_open : () -> Bool, key : String) -> Bool {
  if !is_open() {
    return false
  }
  match typeahead(group, group.highlight.peek(), key) {
    Some(v) => {
      group.highlight_by_key(v)
      true
    }
    None => false
  }
}

///|
pub fn Menu::view(props : Props, cx : Scope) -> Element {
  let root_ref = ElementRef::new()
  let open = OpenState::new(
    cx,
    props.bool_opt("open"),
    props.bool("default_open"),
  )
  let disabled = props.bool("disabled")
  // In a toolbar the trigger is one of its items; the menu is not.
  let bar = cx.bar_roving()
  cx.leave_bar()
  let group = cx.groups.open_group(
    cx.graph,
    Menu,
    root=root_ref,
    value=() => None,
    default_value=[],
    multiple=() => false,
    disabled=() => disabled.get(),
  )
  let set_open = (next : Bool, reason : OpenChangeReason) => {
    if next && disabled.peek() {
      return
    }
    ignore(open.request_with(next, reason, ev => group.route(ev)))
  }
  group.is_open = () => open.get()
  group.choose = _ => set_open(false, Select)
  let opening : Ref[String] = { val: "", }
  let was_open : Ref[Bool] = { val: false, }
  ignore(
    cx.graph.render_effect(() => {
      let now = open.get()
      if now == was_open.val {
        return
      }
      was_open.val = now
      cx.graph.untrack(() => {
        let enabled = group.enabled_values()
        let start = if !now {
          ignore(group.open_sub.set(""))
          ""
        } else {
          match (opening.val, enabled) {
            ("ArrowUp", [.., last]) => last
            ("ArrowDown", [first, ..]) => first
            _ => ""
          }
        }
        opening.val = ""
        group.highlight_by_key(start)
      })
    }),
  )
  let (backdrop, layer, popup) = popup_parts(
    cx,
    role=@core.AX_ROLE_MENU,
    popup_class=props.style_id("popup_class"),
    backdrop_class=props.style_id("backdrop_class"),
    slot="children",
  )
  let root = Element::new(cx)
    .bind_ref(root_ref)
    .role(@core.AX_ROLE_BUTTON)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .disabled(() => disabled.get())
    .expanded(() => open.get())
    .on_press(() => {
      if open.peek() {
        let h = group.highlight.peek()
        match group.find_member(h) {
          Some(m) if h.length() > 0 && !(m.disabled)() => (m.activate)()
          _ => set_open(false, TriggerPress)
        }
      } else {
        set_open(true, TriggerPress)
      }
    })
    .on_key_down(key => menu_typeahead(group, () => open.peek(), key))
    .slot("trigger")
    .child(backdrop)
    .child(layer)
  ignore(
    menu_keys(
      root,
      group,
      () => open.peek(),
      Some(key => {
        opening.val = key
        set_open(true, TriggerPress)
      }),
      () => set_open(false, Cancel),
    ),
  )
  ignore(
    cx.overlay(
      Popup,
      layer~,
      popup~,
      backdrop~,
      anchor=root,
      open=() => open.get(),
      placement=text_or(props.text_prop("placement"), "bottom"),
      align=text_or(props.text_prop("align"), "start"),
      offset=number_or(props.number_prop("offset"), 4.0),
      margin=number_or(props.number_prop("margin"), 4.0),
      on_dismiss=reason => set_open(false, reason),
    ),
  )
  // A stop of the focus while enabled; in a toolbar, while its stop.
  cx.rove(root, bar, disabled=() => disabled.get())
  root
}

///|
pub fn Menu::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Menu::new())
}

///|
pub impl Component for Menu with fn spec() -> ComponentSpec {
  Menu::component_spec()
}

///|
pub impl Component for Menu with fn view(props : Props, cx : Scope) -> Element {
  Menu::view(props, cx)
}

///|
pub(all) struct MenuItem {
  mark : Unit
}

///|
pub fn MenuItem::new() -> MenuItem {
  { mark: (), }
}

///|
pub fn MenuItem::component_spec() -> ComponentSpec {
  {
    name: "element::MenuItem",
    js_name: "MenuItem",
    props: [
      PropSpec::value("label", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("checked", optional=true, ty=Bool),
      PropSpec::value("close_on_select", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("select", payload=Void)],
  }
}

///|
pub fn MenuItem::view(props : Props, cx : Scope) -> Element {
  let group = cx.use_group(Menu)
  let self_ref = ElementRef::new()
  // Unique in the book: the item keeps it in whichever menu it moves to.
  let key = cx.groups.fresh_key()
  let label_prop = props.string_prop("label")
  let label = () => {
    match label_prop.get() {
      Some(s) => s
      None => ""
    }
  }
  let checked = props.bool_opt("checked")
  let close_on_select = props.bool("close_on_select", default=true)
  let own_disabled = props.bool("disabled")
  let disabled = () => {
    own_disabled.get() ||
    (match group() {
      Some(g) => (g.disabled)()
      None => false
    })
  }
  // Chosen from the menu's keys: reported on this item's root.
  let activate = () => {
    match group() {
      Some(g) => {
        g.route_to(self_ref.id(), EmittedEvent::named("select"))
        if close_on_select.peek() {
          (g.choose)(key)
        }
      }
      None => ()
    }
  }
  cx.join_group(group, value=() => key, disabled~, label~, activate~)
  let ax_label = props.string_prop("accessibilityLabel")
  let row = Element::new(cx)
  reveal_in_group(cx, group, () => key, row)
  row
  .bind_ref(self_ref)
  .role_follows(() => {
    if checked.get() is Some(_) {
      @core.AX_ROLE_MENUITEM_CHECKBOX
    } else {
      @core.AX_ROLE_MENUITEM
    }
  })
  .accessibility_label(() => {
    match ax_label.get() {
      Some(s) => s
      None => label()
    }
  })
  .disabled(disabled)
  .checked(() => checked.get() == Some(true))
  .highlighted(() => {
    match group() {
      Some(g) => g.highlight.get() == key
      None => false
    }
  })
  .on_hover_in(() => {
    if disabled() {
      return
    }
    match group() {
      Some(g) => {
        ignore(g.highlight.set(key))
        if g.open_sub.peek().length() > 0 {
          ignore(g.open_sub.set(""))
        }
      }
      None => ()
    }
  })
  .on_press(() => {
    if disabled() {
      return
    }
    cx.emit_event(EmittedEvent::named("select"))
    match group() {
      Some(g) if close_on_select.peek() => (g.choose)(key)
      _ => ()
    }
  })
  .focusable(() => group() is None)
  .slot("children")
}

///|
/// Row `row` of member `value` scrolls into view when the keyboard
/// highlights it in the group `group()` names (`Group::reveal_row`),
/// following the item to another group.
fn reveal_in_group(
  cx : Scope,
  group : () -> Group?,
  value : () -> String,
  row : Element,
) -> Unit {
  ignore(
    cx.graph.render_effect(() => {
      match group() {
        Some(g) => cx.graph.untrack(() => g.reveal_row(cx.graph, value, row))
        None => ()
      }
    }),
  )
}

///|
pub fn MenuItem::register(reg : Registry) -> Result[Unit, String] {
  reg.register(MenuItem::new())
}

///|
pub impl Component for MenuItem with fn spec() -> ComponentSpec {
  MenuItem::component_spec()
}

///|
pub impl Component for MenuItem with fn view(props : Props, cx : Scope) -> Element {
  MenuItem::view(props, cx)
}

///|
/// `ContextMenu`: same items as `Menu`, opened by a secondary click on its
/// trigger (desktop) at the pointer. Popup overlay; no touch sheet yet.

///|
pub(all) struct ContextMenu {
  mark : Unit
}

///|
pub fn ContextMenu::new() -> ContextMenu {
  { mark: (), }
}

///|
pub fn ContextMenu::component_spec() -> ComponentSpec {
  {
    name: "element::ContextMenu",
    js_name: "ContextMenu",
    props: [
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      ..overlay_place_props("bottom"),
      PropSpec::value("popup_class", optional=true, ty=StyleClass),
      PropSpec::value("backdrop_class", optional=true, ty=StyleClass),
      PropSpec::slot("trigger"),
      PropSpec::slot("children"),
    ],
    events: overlay_events(),
  }
}

///|
pub fn ContextMenu::view(props : Props, cx : Scope) -> Element {
  let root_ref = ElementRef::new()
  let open = OpenState::new(
    cx,
    props.bool_opt("open"),
    props.bool("default_open"),
  )
  let disabled = props.bool("disabled")
  let point_x : Ref[Double] = { val: 0.0, }
  let point_y : Ref[Double] = { val: 0.0, }
  let group = cx.groups.open_group(
    cx.graph,
    Menu,
    root=root_ref,
    value=() => None,
    default_value=[],
    multiple=() => false,
    disabled=() => disabled.get(),
  )
  let set_open = (next : Bool, reason : OpenChangeReason) => {
    if next && disabled.peek() {
      return
    }
    ignore(open.request_with(next, reason, ev => group.route(ev)))
  }
  group.is_open = () => open.get()
  group.choose = _ => set_open(false, Select)
  let was_open : Ref[Bool] = { val: false, }
  ignore(
    cx.graph.render_effect(() => {
      let now = open.get()
      if now == was_open.val {
        return
      }
      was_open.val = now
      if !now {
        ignore(group.highlight.set(""))
        ignore(group.open_sub.set(""))
      }
    }),
  )
  let (backdrop, layer, popup) = popup_parts(
    cx,
    role=@core.AX_ROLE_MENU,
    popup_class=props.style_id("popup_class"),
    backdrop_class=props.style_id("backdrop_class"),
    slot="children",
  )
  let root = Element::new(cx)
    .bind_ref(root_ref)
    .role(@core.AX_ROLE_GROUP)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .disabled(() => disabled.get())
    .expanded(() => open.get())
    .focusable(() => false)
    .on_context_menu((x, y) => {
      if disabled.peek() {
        return
      }
      point_x.val = x
      point_y.val = y
      set_open(true, ContextMenu)
    })
    .on_key_down(key => menu_typeahead(group, () => open.peek(), key))
    .slot("trigger")
    .child(backdrop)
    .child(layer)
  // Touch screens: a finger held on the trigger opens it at the finger; desktops have the secondary button.
  if !cx.is_desktop() {
    ignore(
      root.on_long_press((x, y) => {
        if disabled.peek() {
          return
        }
        point_x.val = x
        point_y.val = y
        set_open(true, LongPress)
      }),
    )
  }
  ignore(
    menu_keys(root, group, () => open.peek(), None, () => {
      set_open(false, Cancel)
    }),
  )
  ignore(
    cx.overlay(
      Popup,
      layer~,
      popup~,
      backdrop~,
      point=() => (point_x.val, point_y.val),
      open=() => open.get(),
      placement=text_or(props.text_prop("placement"), "bottom"),
      align=text_or(props.text_prop("align"), "start"),
      offset=number_or(props.number_prop("offset"), 4.0),
      margin=number_or(props.number_prop("margin"), 4.0),
      on_dismiss=reason => set_open(false, reason),
    ),
  )
  root
}

///|
pub fn ContextMenu::register(reg : Registry) -> Result[Unit, String] {
  reg.register(ContextMenu::new())
}

///|
pub impl Component for ContextMenu with fn spec() -> ComponentSpec {
  ContextMenu::component_spec()
}

///|
pub impl Component for ContextMenu with fn view(props : Props, cx : Scope) -> Element {
  ContextMenu::view(props, cx)
}

///|
/// `Submenu`: a menu inside a `Menu` / `ContextMenu`. Pointer enter or
/// ArrowRight on the highlighted row opens a Popup to the right; a press
/// toggles it. A sibling item's pointer enter closes it. Escape / outside
/// dismiss closes it. No touch sheet yet.

///|
pub(all) struct Submenu {
  mark : Unit
}

///|
pub fn Submenu::new() -> Submenu {
  { mark: (), }
}

///|
pub fn Submenu::component_spec() -> ComponentSpec {
  {
    name: "element::Submenu",
    js_name: "Submenu",
    props: [
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("label", optional=true, ty=Text),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("offset", optional=true, ty=Number),
      PropSpec::value("popup_class", optional=true, ty=StyleClass),
      PropSpec::value("backdrop_class", optional=true, ty=StyleClass),
      PropSpec::slot("trigger"),
      PropSpec::slot("children"),
    ],
    events: overlay_lifecycle_events(),
  }
}

///|
pub fn Submenu::view(props : Props, cx : Scope) -> Element {
  // The menu above this one (looked up before this one's own group opens).
  let parent = cx.use_group(Menu)
  let root_ref = ElementRef::new()
  let key = cx.groups.fresh_key()
  let disabled_prop = props.bool("disabled")
  let disabled = () => {
    disabled_prop.get() ||
    (match parent() {
      Some(g) => (g.disabled)()
      None => false
    })
  }
  let label_prop = props.string_prop("label")
  let label = () => {
    match label_prop.get() {
      Some(s) => s
      None => ""
    }
  }
  // Nested group for this submenu's MenuItems.
  let sub = cx.groups.open_group(
    cx.graph,
    Menu,
    root=root_ref,
    value=() => None,
    default_value=[],
    multiple=() => false,
    disabled~,
  )
  let is_open = () => {
    match parent() {
      Some(g) => (g.is_open)() && g.open_sub.get() == key
      None => false
    }
  }
  sub.is_open = is_open
  sub.choose = _ => {
    match parent() {
      Some(g) => {
        ignore(g.open_sub.set(""))
        (g.choose)(key)
      }
      None => ()
    }
  }
  let set_open = (next : Bool) => {
    if next && disabled() {
      return
    }
    match parent() {
      Some(g) =>
        if next {
          ignore(g.open_sub.set(key))
        } else if g.open_sub.peek() == key {
          ignore(g.open_sub.set(""))
        }
      None => ()
    }
  }
  cx.join_group(
    parent,
    value=() => key,
    disabled~,
    label~,
    activate=() => set_open(true),
    opens_submenu=true,
  )
  // Parent menu closed → clear this submenu.
  ignore(
    cx.graph.render_effect(() => {
      match parent() {
        Some(g) =>
          if !(g.is_open)() && g.open_sub.get() == key {
            ignore(g.open_sub.set(""))
          }
        None => ()
      }
    }),
  )
  let (backdrop, layer, popup) = popup_parts(
    cx,
    role=@core.AX_ROLE_MENU,
    popup_class=props.style_id("popup_class"),
    backdrop_class=props.style_id("backdrop_class"),
    slot="children",
  )
  let ax_label = props.string_prop("accessibilityLabel")
  let root = Element::new(cx)
  reveal_in_group(cx, parent, () => key, root)
  ignore(
    root
    .bind_ref(root_ref)
    .role(@core.AX_ROLE_MENUITEM)
    .accessibility_label(() => {
      match ax_label.get() {
        Some(s) => s
        None => label()
      }
    })
    .disabled(disabled)
    .expanded(is_open)
    .highlighted(() => {
      match parent() {
        Some(g) => (g.is_open)() && g.highlight.get() == key
        None => false
      }
    })
    .on_hover_in(() => set_open(true))
    .on_press(() => {
      if disabled() {
        return
      }
      set_open(!is_open())
    })
    .slot("trigger")
    .child(backdrop)
    .child(layer),
  )
  ignore(
    cx.overlay(
      Popup,
      layer~,
      popup~,
      backdrop~,
      anchor=root,
      open=is_open,
      placement=() => "right",
      align=() => "start",
      offset=number_or(props.number_prop("offset"), 0.0),
      margin=() => 4.0,
      on_dismiss=_ => set_open(false),
    ),
  )
  root
}

///|
pub fn Submenu::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Submenu::new())
}

///|
pub impl Component for Submenu with fn spec() -> ComponentSpec {
  Submenu::component_spec()
}

///|
pub impl Component for Submenu with fn view(props : Props, cx : Scope) -> Element {
  Submenu::view(props, cx)
}
