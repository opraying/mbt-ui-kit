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
/// `(id, label)` pairs of the item list under `key` (separators dropped),
/// for primitives that only render a label.
fn item_pairs(b : @spec.PropBag, key : String) -> Array[(String, String)] {
  b
  .items(key)
  .filter(fn(it) { !it.separator })
  .map(fn(it) { (it.id, it.label) })
}

///|
fn avatar_hex6(hex : UInt32) -> String {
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
/// Black or white, whichever reads better on a colour the app gave.
fn ink_on(rgb : UInt32) -> String {
  let r = (rgb >> 16) & 0xFFU
  let g = (rgb >> 8) & 0xFFU
  let b = rgb & 0xFFU
  if r * 299U + g * 587U + b * 114U < 150000U {
    "text-white"
  } else {
    "text-black"
  }
}

///|
fn ink_on_hex(hex : String) -> String {
  let body = hex.strip_prefix("#").unwrap_or(hex)
  try @string.parse_int(body, radix=16) catch {
    _ => "text-white"
  } noraise {
    rgb => ink_on(rgb.reinterpret_as_uint())
  }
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
  prim_badge(
    c.str("label", default=c.str("text", default="Badge")),
    design=c.design,
    tone=c.str("tone", default="neutral"),
    dot=c.bool("dot"),
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
/// `Input`: a bare field, or, with something beside the text, a box that
/// looks like the field and holds it with its neighbours.
fn render_input(c : BagCtx) -> KitNode {
  let kind = c.str("kind", default=c.str("input_type", default="text"))
  let search = kind == "search"
  let clearable = c.bool("clearable") || search
  let disabled = c.bool("disabled")
  let invalid = c.bool("invalid")
  let boxed = clearable || c.has_slot("leading") || c.has_slot("trailing")
  let value = c.state_str("value")
  let focused = c.flag_cell("focused")
  let put = fn(val : String, render : Bool) {
    c.set_state("value", Str(val), render~)
    c.emit("input", [Str(val)])
  }
  let clear = fn() {
    put("", true)
    c.emit("clear", [])
  }
  let field = prim_input(
    value~,
    placeholder=c.str("placeholder"),
    input_type=kind,
    design=c.design,
    disabled~,
    invalid~,
    on_input=fn(val) {
      // The cross comes and goes with the text.
      put(val, clearable && c.state_str("value").is_empty() != val.is_empty())
      c.inert()
    },
    wire=fn(b) {
      b
      .prop_bool("autofocus", c.bool("autofocus") || c.state_bool("grab"))
      .on_ex("focus", fn(_) {
        focused.val = true
        None
      })
      .on_ex("blur", fn(_) {
        focused.val = false
        if c.state_bool("grab") {
          c.set_state("grab", Bool(false))
        }
        None
      })
      .on_ex("keydown", fn(ev) {
        if !ev.is_composing() {
          c.emit("key_down", [Str(ev.key())])
          // One line has no use for these: they are for the list below it.
          if c.bool("lends_arrows") &&
            ev.key() is ("ArrowUp" | "ArrowDown" | "PageUp" | "PageDown") {
            ev.mark_default_prevented()
          }
        }
        match ev.key() {
          // Return that ends an input method's word is not one for the field.
          "Enter" if !ev.is_composing() =>
            c.emit("submit", [Str(c.state_str("value"))])
          // A search is given up first, what is around it after that.
          "Escape" if search && !c.state_str("value").is_empty() => {
            ev.stop_propagation()
            clear()
          }
          _ => ()
        }
        None
      })
    },
    part_key=if boxed { "input.inner" } else { "input.root" },
    accessibility_label=c.str("label"),
    extra_class=if boxed { "" } else { c.extra_class() },
    testid?=c.testid(),
  )
  if !boxed {
    return field
  }
  let kids : Array[KitNode] = []
  match c.slot("leading") {
    Some(node) => kids.push(node)
    None =>
      if search {
        kids.push(@UiKitAuthoring.glyph_view(Search, color=c.palette().muted))
      }
  }
  kids.push(field)
  if clearable && !disabled && !value.is_empty() {
    kids.push(
      @Ui.ViewBuilder::make("ui:pressable")
      .attr("role", "button")
      .attr("aria-label", "Clear")
      .attr("data-slot", "input-clear")
      .attr("data-testid", c.testid().unwrap_or("input") + "-clear")
      // Tab goes past it: Escape and the Delete key do the same.
      .prop_str("class", @skin.part_class(c.design, "input.clear"))
      .on_ex("click", fn(ev) {
        ev.stop_propagation()
        clear()
        c.set_state("grab", Bool(true))
        None
      })
      .children([
        @UiKitAuthoring.glyph_view(Cross, color=c.palette().muted, size=12),
      ]),
    )
  }
  match c.slot("trailing") {
    Some(node) => kids.push(node)
    None => ()
  }
  let mut box = @Ui.ViewBuilder::make("ui:hstack")
    .attr("data-slot", "input-group")
    .attr("data-testid", c.testid().unwrap_or("input") + "-box")
    .prop_str(
      "class",
      @skin.part_class(
        c.design,
        "input.group",
        extra=(if invalid {
            "border-destructive focus-within:border-destructive "
          } else {
            ""
          }) +
          (if disabled { "opacity-50 " } else { "" }) +
          c.extra_class(),
      ),
    )
  if !disabled {
    box = box.on_ex("click", fn(_) {
      // A press on the glyph or the edge is a press on the field.
      if !focused.val {
        c.set_state("grab", Bool(true))
      }
      None
    })
  }
  box.children(kids)
}

///|
/// `Slider` Styled realization: self-drawn from the skin's `slider.*` parts
/// (`@UiKitReactive.styled_slider`); measured geometry lives in per-instance cells.
fn render_slider(c : BagCtx) -> KitNode {
  let shown = c.state_num("value", default=c.num("num_value"))
  let design = c.design
  styled_slider(
    fn() { shown },
    geometry=SliderGeometry::of_cells(
      track_w=c.num_cell("slider.track_w"),
      thumb_w=c.num_cell("slider.thumb_w"),
      dragging=c.flag_cell("slider.dragging"),
    ),
    min=c.num("min"),
    max=c.num("max", default=100.0),
    step=c.num("step", default=1.0),
    disabled=c.bool("disabled"),
    root_class=@skin.part_class(design, "slider.root", extra=c.extra_class()),
    track_class=@skin.part_class(design, "slider.track"),
    range_class=@skin.part_class(design, "slider.range"),
    thumb_class=@skin.part_class(design, "slider.thumb"),
    accessibility_label=Some(c.str("label")),
    on_change=Some(fn(val) {
      c.set_state("value", Num(val))
      c.emit("change", [Num(val)])
    }),
    testid?=c.testid(),
  )
}

///|
/// `Progress` Styled realization: self-drawn track + indicator.
fn render_progress(c : BagCtx) -> KitNode {
  if c.str("variant") == "ring" {
    return render_progress_ring(c)
  }
  prim_progress_styled(
    value=c.num("value"),
    indeterminate=c.bool("indeterminate"),
    label=c.str("label"),
    tone=c.str("tone"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_callout(c : BagCtx) -> KitNode {
  let body = c.str("body", default=c.str("detail"))
  let kids : Array[KitNode] = if body.is_empty() {
    []
  } else {
    let body_cls = @skin.part_class(c.design, "callout.detail")
    [
      @Ui.ViewBuilder::make("ui:label")
      .attr("data-slot", "callout-detail")
      .prop_str("class", body_cls)
      .prop_str("text", body)
      .text_child(body),
    ]
  }
  prim_callout(
    kids[:],
    title=c.str("title"),
    tone=c.str("tone", default="neutral"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_separator(c : BagCtx) -> KitNode {
  prim_separator(
    vertical=c.bool("vertical"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_avatar(c : BagCtx) -> KitNode {
  let initials = c.str("initials", default=c.str("label", default="?"))
  let eff_initials = if initials.is_empty() { "?" } else { initials }
  match c.props.num_opt("bg") {
    Some(bg_num) => {
      let sz = match c.props.num_opt("size_px") {
        Some(px) => px.round().to_int().max(16)
        None => 36
      }
      let hex = avatar_hex6(bg_num.to_int().reinterpret_as_uint() & 0xFFFFFFU)
      let base_cls = "w-[\{sz}px] h-[\{sz}px] rounded-full items-center justify-center shrink-0 bg-[\{hex}]"
      let root_cls = if c.extra_class().is_empty() {
        base_cls
      } else {
        "\{base_cls} \{c.extra_class()}"
      }
      let mut b = @Ui.ViewBuilder::make("ui:hstack")
        .attr("data-slot", "avatar-root")
        .attr("role", "img")
        .prop_str("class", root_cls)
      match c.testid() {
        Some(tid) =>
          b = b.attr("id", tid).attr("data-testid", tid).prop_str("testid", tid)
        None => ()
      }
      b.children([
        @Ui.ViewBuilder::make("ui:label")
        .attr("data-slot", "avatar-initials")
        .prop_str(
          "class",
          "text-[12px] font-bold \{ink_on(bg_num.to_int().reinterpret_as_uint())}",
        )
        .prop_str("text", eff_initials)
        .text_child(eff_initials),
      ])
    }
    None => {
      let extra = match c.props.num_opt("size_px") {
        Some(px) => {
          let sz = px.round().to_int().max(16)
          if c.extra_class().is_empty() {
            "w-[\{sz}px] h-[\{sz}px] shrink-0"
          } else {
            "w-[\{sz}px] h-[\{sz}px] shrink-0 \{c.extra_class()}"
          }
        }
        None => c.extra_class()
      }
      prim_avatar(
        eff_initials,
        size=c.str("size", default="md"),
        tone=c.str("tone", default="accent"),
        design=c.design,
        extra_class=extra,
        testid?=c.testid(),
      )
    }
  }
}

///|
fn render_kbd(c : BagCtx) -> KitNode {
  prim_kbd(
    c.str("text", default=c.str("label", default="⌘K")),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_skeleton(c : BagCtx) -> KitNode {
  prim_skeleton(
    variant=c.str("variant", default="block"),
    design=c.design,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_tabs(c : BagCtx) -> KitNode {
  let items = c.props.items("items").filter(fn(it) { !it.separator })
  // No selection yet (or an empty initial): the first tab.
  let active = match c.state_str("active") {
    "" if !items.is_empty() => items[0].id
    a => a
  }
  prim_tabs(
    items[:],
    active~,
    design=c.design,
    on_select_cb=fn(tab_id) {
      c.commit("active", Str(tab_id), "change", [Str(tab_id)])
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_accordion(c : BagCtx) -> KitNode {
  let raw_items = c.props.items("items").filter(fn(it) { !it.separator })
  let active = c.state_str("active")
  let open_ids = @UiKitAuthoring.bag_str_array(c.props, "open_ids")
  let items : Array[BagAccordionItem[@UiKitAuthoring.Silent, @Ui.NoEnv]] = []
  for item in raw_items {
    let is_open = item.id == active || open_ids.contains(item.id)
    items.push({
      id: item.id,
      title: item.label,
      open: is_open,
      disabled: item.disabled,
      body: c.slot_or_empty("body-" + item.id),
    })
  }
  prim_accordion(
    items[:],
    mark_color=c.palette().muted,
    design=c.design,
    on_toggle_cb=fn(item_id) {
      let next = if c.state_str("active") == item_id { "" } else { item_id }
      c.commit("active", Str(next), "toggle", [Str(item_id)])
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_sheet(c : BagCtx) -> KitNode {
  let side = c.str("side", default="right")
  let dismiss = fn() { c.commit("open", Bool(false), "dismiss", []) }
  let body : Array[KitNode] = []
  let title = c.str("title")
  if !title.is_empty() {
    body.push(prim_overlay_header(c.design, title, c.testid(), dismiss))
  }
  match c.slot("default") {
    Some(node) => body.push(node)
    None => ()
  }
  let extra = c.extra_class()
  prim_sheet(
    body[:],
    open=c.state_bool("open"),
    side~,
    design=c.design,
    close_on_backdrop=c.bool("close_on_backdrop", default=true),
    on_dismiss_cb=dismiss,
    on_escape_cb=dismiss,
    extra_class=if extra.is_empty() {
      prim_sheet_panel_layout(side)
    } else {
      prim_sheet_panel_layout(side) + " " + extra
    },
    backdrop_extra_class=prim_sheet_backdrop_layout(side),
    panel_testid?=c.testid(),
    testid?=c.testid().map(fn(t) { t + "-backdrop" }),
  )
}

///|
/// The lit row of an open list, moved by the pointer and the keyboard alike.
/// `rows` are what can be picked, as (id, label); `start` is lit until either moves it.
fn menu_input(
  c : BagCtx,
  options : Array[(String, String)],
  start~ : String,
  pick~ : (String) -> Unit,
) -> (String, MenuInput) {
  let rows = options.map(fn(o) { o.0 })
  let cell = c.num_cell("menu.row", init=-1.0)
  let pointed = c.num_cell("menu.pointed")
  let current = fn() {
    match rows.get(cell.val.to_int()) {
      Some(id) => id
      None => if rows.contains(start) { start } else { "" }
    }
  }
  let light = fn(row : Int32) {
    if cell.val.to_int() != row {
      cell.val = row.to_double()
      c.invalidate()
    }
  }
  let input : MenuInput = {
    pointed: pointed.val > 0.0,
    hover: fn(id, inside) {
      pointed.val = if inside { 1.0 } else { 0.0 }
      let row = rows.search(id).unwrap_or(-1)
      if inside {
        light(row)
      } else if cell.val.to_int() == row {
        light(-1)
      }
    },
    key: fn(key, typed) {
      let id = current()
      let at = rows.search(id).unwrap_or(-1)
      if typed {
        let found = c
          .type_select()
          .find(key, at, rows.length(), fn(i) { options[i].1 })
        if found is Some(row) {
          pointed.val = 0.0
          light(row)
        }
        return true
      }
      c.type_select().reset()
      if key is ("Enter" | " ") {
        if !id.is_empty() {
          pick(id)
        }
        return !id.is_empty()
      }
      match @UiKitAuthoring.menu_step(key, at, rows.length()) {
        Some(row) => {
          pointed.val = 0.0
          light(row)
          true
        }
        None => false
      }
    },
  }
  (current(), input)
}

///|
/// Select options: `items` (the spec name), or the pre-item `options` key.
fn select_items(b : @spec.PropBag) -> Array[@spec.Item] {
  b.items(if b.has("items") { "items" } else { "options" })
}

///|
fn render_select(c : BagCtx) -> KitNode {
  let items = select_items(c.props)
  // What the keyboard and the letters can reach.
  let opts = items
    .filter(fn(it) { !it.separator && !it.disabled })
    .map(fn(it) { (it.id, it.label) })
  let open = c.state_bool("open")
  if !open {
    c.num_cell("menu.row", init=-1.0).val = -1.0
  }
  let set_open = fn(next : Bool) {
    c.type_select().reset()
    c.commit("open", Bool(next), "open_change", [Bool(next)])
  }
  let pick = fn(val : String) {
    c.set_state("open", Bool(false), render=false)
    c.commit("value", Str(val), "change", [Str(val)])
  }
  let wanted = c.str("highlighted")
  let (highlighted, list) = menu_input(
    c,
    opts,
    start=if wanted.is_empty() { c.state_str("value") } else { wanted },
    pick~,
  )
  let input : MenuInput = {
    ..list,
    key: fn(key, typed) {
      if c.state_bool("open") {
        (list.key)(key, typed)
      } else if typed {
        // Closed, letters change the value in place.
        let value = c.state_str("value")
        let at = opts.map(fn(o) { o.0 }).search(value).unwrap_or(-1)
        let found = c
          .type_select()
          .find(key, at, opts.length(), fn(i) { opts[i].1 })
        if found is Some(i) && i != at {
          pick(opts[i].0)
        }
        true
      } else if key is ("ArrowDown" | "ArrowUp") {
        set_open(true)
        true
      } else {
        false
      }
    },
  }
  prim_select(
    items[:],
    palette=c.palette(),
    value=c.state_str("value"),
    placeholder=c.str("placeholder", default="Select…"),
    open~,
    highlighted~,
    design=c.design,
    disabled=c.bool("disabled"),
    on_toggle_cb=fn() { set_open(!c.state_bool("open")) },
    on_select_cb=pick,
    on_close_cb=fn() { if c.state_bool("open") { set_open(false) } },
    input~,
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_toast(c : BagCtx) -> KitNode {
  if !c.state_bool("open", default=true) {
    return @Ui.ViewNode::empty()
  }
  let tone = c.str("tone")
  let tone_cls = if tone.is_empty() {
    ""
  } else {
    @skin.part_class(c.design, "tone.surface.\{tone}")
  }
  prim_toast(
    title=c.str("title", default="Notification"),
    body=c.str("body"),
    design=c.design,
    on_dismiss_cb=fn() { c.commit("open", Bool(false), "dismiss", []) },
    extra_class=[tone_cls, c.extra_class()].filter(s => !s.is_empty()).join(" "),
    testid?=c.testid(),
  )
}

///|
fn render_breadcrumb(c : BagCtx) -> KitNode {
  let crumbs = c.props.items("items").filter(fn(it) { !it.separator })
  let hrefs : Map[String, String] = Map([])
  for it in crumbs {
    if it.href != "" {
      hrefs[it.id] = it.href
    }
  }
  prim_breadcrumb(
    crumbs.map(fn(it) { (it.id, it.label) })[:],
    hrefs~,
    design=c.design,
    on_navigate_cb=fn(item_id) { c.emit("navigate", [Str(item_id)]) },
    separator_text=c.str("separator", default="/"),
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
fn render_empty_state(c : BagCtx) -> KitNode {
  let testid = c.testid()
  let action_label = c.str("action_label")
  let actions : Array[KitNode] = []
  if !action_label.is_empty() {
    actions.push(
      prim_button(
        action_label,
        design=c.design,
        variant="primary",
        size="sm",
        on_press_cb=fn() { c.emit("action", []) },
        testid?=suffix_testid(testid, "-action"),
      ),
    )
  }
  match c.slot("default") {
    Some(extra) => actions.push(extra)
    None => ()
  }
  let action : KitNode? = if actions.is_empty() {
    None
  } else {
    Some(
      @Ui.ViewBuilder::make("ui:hstack")
      .attr("data-slot", "empty-actions")
      .class_name("items-center justify-center gap-2 pt-2 flex-wrap")
      .prop_str("class", "items-center justify-center gap-2 pt-2 flex-wrap")
      .children(actions),
    )
  }
  prim_empty_state(
    title=c.str("title", default="Empty"),
    detail=c.str("detail"),
    icon?=c.slot("icon"),
    action?,
    design=c.design,
    extra_class=c.extra_class(),
    testid?,
    title_testid?=suffix_testid(testid, "-title"),
    detail_testid?=suffix_testid(testid, "-desc"),
  )
}

///|
fn render_field(c : BagCtx) -> KitNode {
  prim_field(
    c.slot_or_empty("default"),
    label=c.str("label"),
    hint=c.str("hint"),
    error=c.str("error"),
    design=c.design,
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
  prim_nav_header_bar(
    title=c.str("title"),
    subtitle=c.str("subtitle"),
    back_label=c.str("back_label", default="Back"),
    back_color=c.palette().label,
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
  let pairs = item_pairs(c.props, "items")
  let testid = c.testid()
  prim_nav_tabs_bar(
    pairs[:],
    active=c.state_str("active"),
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
fn render_chip(c : BagCtx) -> KitNode {
  let selected = c.state_bool("selected")
  let label = c.str("label", default=c.str("text", default="Chip"))
  let root_cls = if selected {
    @skin.part_class(
      c.design,
      "chip.root",
      extra="w-fit bg-primary hover:bg-primary active:bg-primary border-primary \{c.extra_class()}",
    )
  } else {
    @skin.part_class(c.design, "chip.root", extra="w-fit \{c.extra_class()}")
  }
  let lbl_cls = if selected {
    @skin.part_class(c.design, "chip.labelOn")
  } else {
    @skin.part_class(c.design, "chip.label")
  }
  let mut b = @Ui.ViewBuilder::make("ui:row_button")
    .attr("data-slot", "chip-root")
    .attr("role", "button")
    .attr("aria-pressed", if selected { "true" } else { "false" })
    .class_name(root_cls)
    .prop_str("class", root_cls)
    .prop_bool("selected", selected)
    .on_ex("click", fn(_) {
      let next = !c.state_bool("selected")
      c.set_state("selected", Bool(next), render=false)
      c.emit("press", [])
      c.emit("change", [Bool(next)])
      c.refresh()
      None
    })
  match c.testid() {
    Some(tid) =>
      b = b.attr("id", tid).attr("data-testid", tid).prop_str("testid", tid)
    None => ()
  }
  b.children([
    @Ui.ViewBuilder::make("ui:label")
    .attr("data-slot", "chip-label")
    .class_name(lbl_cls)
    .prop_str("class", lbl_cls)
    .prop_str("text", label)
    .text_child(label),
  ])
}

///|
fn render_spinner(c : BagCtx) -> KitNode {
  let label = c.str("label")
  let sz = c.num("size", default=24.0).to_int().max(12)
  let ring = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "spinner-ring")
    .prop_str("class", "shrink-0")
    .children([@UiKitAuthoring.ring_view(sz, 0.75, color=c.palette().label)])
  let ind_cls = @skin.part_class(
    c.design,
    "spinner.md",
    extra="w-[\{sz}px] h-[\{sz}px]",
  )
  let indicator = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "spinner-indicator")
    .class_name(ind_cls)
    .prop_str("class", ind_cls)
    .prop_num("width", sz.to_double())
    .prop_num("height", sz.to_double())
    .children([ring])
  let mut row = @Ui.ViewBuilder::make("ui:hstack")
    .attr("data-slot", "spinner-row")
    .attr("role", "status")
    .class_name(
      @skin.part_class(c.design, "spinner.row", extra=c.extra_class()),
    )
    .prop_str(
      "class",
      @skin.part_class(c.design, "spinner.row", extra=c.extra_class()),
    )
  match c.testid() {
    Some(tid) =>
      row = row.attr("id", tid).attr("data-testid", tid).prop_str("testid", tid)
    None => ()
  }
  let kids : Array[KitNode] = [indicator]
  if !label.is_empty() {
    kids.push(
      @Ui.ViewBuilder::make("ui:label")
      .class_name("text-[12px] text-muted-foreground")
      .prop_str("class", "text-[12px] text-muted-foreground")
      .prop_str("text", label)
      .text_child(label),
    )
  }
  row.children(kids)
}

///|
fn stat_tone_class(tone : String) -> String {
  match tone {
    "success" => "text-success"
    "warning" => "text-warning"
    "danger" => "text-danger"
    "info" => "text-info"
    "muted" => "text-muted-foreground"
    "accent" => "text-primary"
    _ => ""
  }
}

///|
fn render_stat_card(c : BagCtx) -> KitNode {
  let title = c.str("title")
  let value = c.str("value")
  let detail = c.str("detail")
  let tone = c.str("tone")
  let selected = c.bool("selected")
  let extra = if selected {
    @UiKitAuthoring.merge_cls(c.extra_class(), "ring-1 ring-primary")
  } else {
    c.extra_class()
  }
  let root_cls = @skin.part_class(c.design, "statcard.root", extra~)
  let mut root = @Ui.ViewBuilder::make(
      if c.bool("__interactive") {
        "ui:row_button"
      } else {
        "ui:vstack"
      },
    )
    .attr("data-slot", "statcard-root")
    .attr("role", "region")
    .attr("data-state", if selected { "selected" } else { "idle" })
    .class_name(root_cls)
    .prop_str("class", root_cls)
  if c.bool("__interactive") {
    root = root.on_ex("click", fn(_) {
      c.emit("press", [])
      None
    })
  }
  match c.testid() {
    Some(tid) =>
      root = root
        .attr("id", tid)
        .attr("data-testid", tid)
        .prop_str("testid", tid)
    None => ()
  }
  let val_cls = @skin.part_class(
    c.design,
    "statcard.value",
    extra=stat_tone_class(tone),
  )
  let kids : Array[KitNode] = [
    @Ui.ViewBuilder::make("ui:label")
    .attr("data-slot", "statcard-title")
    .class_name(@skin.part_class(c.design, "statcard.title"))
    .prop_str("class", @skin.part_class(c.design, "statcard.title"))
    .prop_str("text", title)
    .text_child(title),
    @Ui.ViewBuilder::make("ui:label")
    .attr("data-slot", "statcard-value")
    .class_name(val_cls)
    .prop_str("class", val_cls)
    .prop_str("text", value)
    .text_child(value),
  ]
  if !detail.is_empty() {
    kids.push(
      @Ui.ViewBuilder::make("ui:label")
      .attr("data-slot", "statcard-detail")
      .prop_str("class", "text-[12px] text-muted-foreground")
      .prop_str("text", detail)
      .text_child(detail),
    )
  }
  match c.slot("children") {
    Some(extra_node) => kids.push(extra_node)
    None => ()
  }
  root.children(kids)
}

///|
fn render_key_value_table(c : BagCtx) -> KitNode {
  let pairs = @UiKitAuthoring.bag_pairs(c.props, "rows")
  let rows : Array[KitNode] = []
  for i, r in pairs {
    // A line between the rows, none after the last.
    let row_cls = @skin.part_class(
      c.design,
      "kvtable.row",
      extra=if i + 1 < pairs.length() { "border-b" } else { "" },
    )
    rows.push(
      @Ui.ViewBuilder::make("ui:hstack")
      .attr("data-slot", "kvtable-row")
      .attr("role", "row")
      .class_name(row_cls)
      .prop_str("class", row_cls)
      .children([
        @Ui.ViewBuilder::make("ui:label")
        .prop_str("class", "shrink-0 text-[12px] text-muted-foreground")
        .prop_str("text", r.0)
        .text_child(r.0),
        @Ui.ViewBuilder::make("ui:label")
        .prop_str(
          "class", "min-w-0 text-[12px] text-foreground text-right tabular-nums break-words",
        )
        .prop_str("text", r.1)
        .text_child(r.1),
      ]),
    )
  }
  let mut root = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "kvtable-root")
    .attr("role", "table")
    .class_name(
      @skin.part_class(c.design, "kvtable.root", extra=c.extra_class()),
    )
    .prop_str(
      "class",
      @skin.part_class(c.design, "kvtable.root", extra=c.extra_class()),
    )
  match c.testid() {
    Some(tid) =>
      root = root
        .attr("id", tid)
        .attr("data-testid", tid)
        .prop_str("testid", tid)
    None => ()
  }
  root.children(rows)
}

///|
fn render_link_view(c : BagCtx) -> KitNode {
  let label = c.str("label")
  let kind = c.str("kind", default="inline")
  let disabled = c.bool("disabled")
  let current = c.bool("current")
  let suffix = if kind == "external" { " ↗" } else { "" }
  let text_cls = if disabled {
    "text-sm font-medium text-muted-foreground"
  } else if current {
    "text-sm font-semibold text-foreground"
  } else {
    @skin.part_class(c.design, "link.label")
  }
  let root_cls = @skin.part_class(
    c.design,
    "link.root",
    extra=if disabled {
      "opacity-60 \{c.extra_class()}"
    } else {
      "hover:opacity-80 active:opacity-60 \{c.extra_class()}"
    },
  )
  let href = c.str("href")
  // A real href (not a client route or in-page `#…` anchor) is a semantic
  // link: `<a>` on web, so open-in-new-tab / crawlers work; native hosts
  // fall back to a row button. Plain clicks still reach `on_press` only
  // (HostDom intercepts links that have a handler).
  let semantic = !disabled && kind != "route" && is_real_href(href)
  let mut b = if semantic {
    let l = @Ui.ViewBuilder::make(prim_tag_link).attr("href", href)
    if kind == "external" {
      l.attr("target", "_blank").attr("rel", "noopener noreferrer")
    } else {
      l
    }
  } else {
    @Ui.ViewBuilder::make("ui:row_button").attr("role", "link")
  }
  b = b
    .attr("data-slot", "link-root")
    .class_name(root_cls)
    .prop_str("class", root_cls)
    .prop_str("href", href)
  if current {
    b = b.attr("aria-current", "page")
  }
  match c.testid() {
    Some(tid) =>
      b = b.attr("id", tid).attr("data-testid", tid).prop_str("testid", tid)
    None => ()
  }
  if disabled {
    b = b.bool_attr("disabled", true).prop_bool("disabled", true)
  } else {
    b = b.on_ex("click", fn(_) {
      c.emit("press", [])
      None
    })
  }
  b.children([
    @Ui.ViewBuilder::make("ui:label")
    .attr("data-slot", "link-label")
    .class_name(text_cls)
    .prop_str("class", text_cls)
    .prop_str("text", label + suffix)
    .text_child(label + suffix),
  ])
}

///|
fn render_avatar_group(c : BagCtx) -> KitNode {
  // `(initials, colour)`: an item's `icon` carries its `#rrggbb` colour.
  let pairs = c.props
    .items("items")
    .filter(fn(it) { !it.separator })
    .map(fn(it) { (it.label, if it.icon == "" { it.label } else { it.icon }) })
  let max_visible = c.num("max_visible", default=3.0).to_int().max(1)
  let sz = c.num("size", default=32.0).to_int().max(20)
  let limit = if pairs.length() > max_visible {
    max_visible
  } else {
    pairs.length()
  }
  let overflow = pairs.length() - limit
  // Not so far that the next one lies over the letters.
  let overlap = "-ml-[\{(sz * 3 / 16).max(4)}px]"
  let nodes : Array[KitNode] = []
  let fallback_tones = ["indigo", "teal", "orange", "purple", "blue"]
  for i in 0..<limit {
    let color_or_label = pairs[i].1
    let mut extra = "w-[\{sz}px] h-[\{sz}px] border-2 border-canvas"
    if i > 0 {
      extra = extra + " " + overlap
    }
    let tone = if color_or_label.has_prefix("#") {
      extra = extra + " bg-[\{color_or_label}] \{ink_on_hex(color_or_label)}"
      "plain"
    } else {
      fallback_tones[i % fallback_tones.length()]
    }
    nodes.push(
      prim_avatar(pairs[i].0, tone~, design=c.design, extra_class=extra),
    )
  }
  if overflow > 0 {
    let ov_cls = @skin.part_class(
      c.design,
      "avatargroup.overflow",
      extra="w-[\{sz}px] h-[\{sz}px] " + overlap,
    )
    nodes.push(
      @Ui.ViewBuilder::make("ui:vstack")
      .attr("data-slot", "avatargroup-overflow")
      .class_name(ov_cls)
      .prop_str("class", ov_cls)
      .children([
        @Ui.ViewBuilder::make("ui:label")
        .prop_str("class", "text-[12px] font-bold text-foreground")
        .prop_str("text", "+\{overflow}")
        .text_child("+\{overflow}"),
      ]),
    )
  }
  let mut root = @Ui.ViewBuilder::make("ui:hstack")
    .attr("data-slot", "avatargroup-root")
    .attr("role", "group")
    .class_name(
      @skin.part_class(c.design, "avatargroup.root", extra=c.extra_class()),
    )
    .prop_str(
      "class",
      @skin.part_class(c.design, "avatargroup.root", extra=c.extra_class()),
    )
  match c.testid() {
    Some(tid) =>
      root = root
        .attr("id", tid)
        .attr("data-testid", tid)
        .prop_str("testid", tid)
    None => ()
  }
  root.children(nodes)
}

///|
/// Title / subtitle rows shared by both `GlassCard` realizations.
fn glass_card_body(c : BagCtx) -> Array[KitNode] {
  let body : Array[KitNode] = []
  match c.text_opt("title") {
    Some(t) =>
      body.push(
        @Ui.ViewBuilder::make("ui:label")
        .attr("data-slot", "glasscard-title")
        .class_name(@skin.part_class(c.design, "glasscard.title"))
        .prop_str("class", @skin.part_class(c.design, "glasscard.title"))
        .prop_str("text", t)
        .text_child(t),
      )
    None => ()
  }
  match c.text_opt("subtitle") {
    Some(sub) =>
      body.push(
        @Ui.ViewBuilder::make("ui:label")
        .prop_str("class", "text-[12px] text-muted-foreground")
        .prop_str("text", sub)
        .text_child(sub),
      )
    None => ()
  }
  body
}

///|
fn glass_card_root(
  c : BagCtx,
  tag : String,
  cls : String,
) -> @Ui.ViewBuilder[@UiKitAuthoring.Silent, @Ui.NoEnv] {
  let mut root = @Ui.ViewBuilder::make(tag)
    .attr("data-slot", "glasscard-root")
    .attr("role", "region")
    .class_name(cls)
    .prop_str("class", cls)
  match c.testid() {
    Some(tid) =>
      root = root
        .attr("id", tid)
        .attr("data-testid", tid)
        .prop_str("testid", tid)
    None => ()
  }
  root
}

///|
/// `GlassCard` Styled realization: the skin's `glasscard.*` surface.
fn render_glass_card(c : BagCtx) -> KitNode {
  glass_card_root(
    c,
    "ui:vstack",
    @skin.part_class(c.design, "glasscard.root", extra=c.extra_class()),
  ).children(glass_card_body(c))
}

///|
fn render_shortcut_sheet(c : BagCtx) -> KitNode {
  if !c.state_bool("open") {
    return @Ui.ViewNode::empty()
  }
  let title = c.str("title", default="Keyboard Shortcuts")
  let rows : Array[KitNode] = []
  for it in c.props.items("entries") {
    if it.separator {
      continue
    }
    let desc = it.label
    rows.push(
      @Ui.ViewBuilder::make("ui:hstack")
      .attr("data-slot", "shortcutsheet-row")
      .class_name(@skin.part_class(c.design, "shortcutsheet.row"))
      .prop_str("class", @skin.part_class(c.design, "shortcutsheet.row"))
      .children([
        @Ui.ViewBuilder::make("ui:label")
        .prop_str("class", "text-[12px] text-foreground")
        .prop_str("text", desc)
        .text_child(desc),
        prim_badge(it.shortcut, design=c.design, tone="info"),
      ]),
    )
  }
  let panel = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "shortcutsheet-panel")
    .class_name(@skin.part_class(c.design, "shortcutsheet.panel"))
    .prop_str("class", @skin.part_class(c.design, "shortcutsheet.panel"))
    .children([
      @Ui.ViewBuilder::make("ui:label")
      .prop_str("class", "text-base font-bold text-foreground")
      .prop_str("text", title)
      .text_child(title),
      @Ui.ViewBuilder::make("ui:vstack")
      .prop_str("class", "w-full gap-1")
      .children(rows),
    ])
  prim_dialog(
    [panel],
    open=true,
    design=c.design,
    on_dismiss_cb=fn() { c.commit("open", Bool(false), "dismiss", []) },
    testid?=c.testid(),
  )
}

///|
fn with_bag_testid(
  b : @Ui.ViewBuilder[@UiKitAuthoring.Silent, @Ui.NoEnv],
  c : BagCtx,
) -> @Ui.ViewBuilder[@UiKitAuthoring.Silent, @Ui.NoEnv] {
  match c.testid() {
    Some(tid) =>
      b.attr("id", tid).attr("data-testid", tid).prop_str("testid", tid)
    None => b
  }
}

///|
fn part_label(
  c : BagCtx,
  slot : String,
  part : String,
  text : String,
  extra~ : String = "",
) -> KitNode {
  let cls = @skin.part_class(c.design, part, extra~)
  @Ui.ViewBuilder::make("ui:label")
  .attr("data-slot", slot)
  .class_name(cls)
  .prop_str("class", cls)
  .prop_str("text", text)
  .text_child(text)
}

///|
fn part_box(
  c : BagCtx,
  tag : String,
  slot : String,
  part : String,
  children : Array[KitNode],
) -> KitNode {
  let cls = @skin.part_class(c.design, part)
  @Ui.ViewBuilder::make(tag)
  .attr("data-slot", slot)
  .class_name(cls)
  .prop_str("class", cls)
  .children(children)
}

///|
/// `Toolbar`: leading group, centered title / default slot, trailing group.
/// Top bars are a window-drag region on desktop hosts unless `drag=false`.
fn render_toolbar(c : BagCtx) -> KitNode {
  let bottom = c.str("placement", default="top") == "bottom"
  let drag = c.bool("drag", default=!bottom)
  let root_part = if bottom { "toolbar.bar.bottom" } else { "toolbar.bar" }
  let root_cls = @skin.part_class(c.design, root_part, extra=c.extra_class())
  let center : Array[KitNode] = []
  match c.text_opt("title") {
    Some(t) =>
      center.push(
        part_label(c, "toolbar-title", "toolbar.title", t, extra="truncate"),
      )
    None => ()
  }
  match c.slot("default") {
    Some(n) => center.push(n)
    None => ()
  }
  let mut b = @Ui.ViewBuilder::make("ui:hstack")
    .attr("data-slot", "toolbar-root")
    .attr("role", "toolbar")
    .class_name(root_cls)
    .prop_str("class", root_cls)
  if drag {
    b = b.prop_bool("__window_drag", true)
  }
  with_bag_testid(b, c).children([
    part_box(c, "ui:hstack", "toolbar-leading", "toolbar.leading", [
      c.slot_or_empty("leading"),
    ]),
    part_box(c, "ui:hstack", "toolbar-content", "toolbar.content", center),
    part_box(c, "ui:hstack", "toolbar-trailing", "toolbar.trailing", [
      c.slot_or_empty("trailing"),
    ]),
  ])
}

///|
/// `ListRow`: [leading] title/subtitle [detail] [trailing] [›]; emits `press`.
fn render_list_row(c : BagCtx) -> KitNode {
  let selected = c.bool("selected")
  let disabled = c.bool("disabled")
  let root_part = if c.bool("compact") {
    "listrow.root.compact"
  } else {
    "listrow.root"
  }
  // A row that nothing hears is not a button: no hover, no stop for Tab.
  let still = c.bool("__still")
  let styled = @skin.part_class(
    c.design,
    root_part,
    extra=if disabled {
      "opacity-40 \{c.extra_class()}".trim().to_owned()
    } else {
      c.extra_class()
    },
  )
  let root_cls = if still { without_states(styled) } else { styled }
  let text_col : Array[KitNode] = [
    part_label(c, "listrow-title", "listrow.title", c.str("title")),
  ]
  match c.text_opt("subtitle") {
    Some(s) =>
      text_col.push(part_label(c, "listrow-subtitle", "listrow.subtitle", s))
    None => ()
  }
  let kids : Array[KitNode] = []
  if c.has_slot("leading") {
    kids.push(c.slot_or_empty("leading"))
  }
  kids.push(part_box(c, "ui:vstack", "listrow-text", "listrow.text", text_col))
  match c.text_opt("detail") {
    Some(d) => kids.push(part_label(c, "listrow-detail", "listrow.detail", d))
    None => ()
  }
  if c.has_slot("trailing") {
    kids.push(c.slot_or_empty("trailing"))
  }
  if c.bool("chevron") {
    kids.push(
      part_box(c, "ui:vstack", "listrow-chevron", "listrow.chevron", [
        @UiKitAuthoring.glyph_view(
          ChevronRight,
          color=c.palette().muted,
          size=12,
        ),
      ]),
    )
  }
  let mut b = @Ui.ViewBuilder::make(
      if still {
        "ui:hstack"
      } else {
        "ui:row_button"
      },
    )
    .attr("data-slot", "listrow-root")
    .attr("role", if still { "listitem" } else { "button" })
    .class_name(root_cls)
    .prop_str("class", root_cls)
    .prop_bool("selected", selected)
  if selected {
    b = b.attr("data-state", "selected").attr("aria-selected", "true")
  }
  if disabled {
    b = b.bool_attr("disabled", true).prop_bool("disabled", true)
  } else if !still {
    b = b.on_ex("click", fn(_) {
      c.emit("press", [])
      None
    })
  }
  with_bag_testid(b, c).children(kids)
}

///|
/// A class list without what it does under the pointer or with the keyboard.
fn without_states(cls : String) -> String {
  cls
  .split(" ")
  .filter(fn(t) {
    !(t.contains("hover:") ||
    t.contains("active:") ||
    t.contains("focus-visible:"))
  })
  .to_array()
  .join(" ")
}

///|
/// `ListSection`: optional title, inset body (default slot), optional footer.
fn render_list_section(c : BagCtx) -> KitNode {
  let root_cls = @skin.part_class(
    c.design,
    "listsection.root",
    extra=c.extra_class(),
  )
  let kids : Array[KitNode] = []
  match c.text_opt("title") {
    Some(t) =>
      kids.push(part_label(c, "listsection-title", "listsection.title", t))
    None => ()
  }
  kids.push(
    part_box(c, "ui:vstack", "listsection-body", "listsection.body", [
      c.slot_or_empty("default"),
    ]),
  )
  match c.text_opt("footer") {
    Some(f) =>
      kids.push(part_label(c, "listsection-footer", "listsection.footer", f))
    None => ()
  }
  let b = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "listsection-root")
    .attr("role", "group")
    .class_name(root_cls)
    .prop_str("class", root_cls)
  with_bag_testid(b, c).children(kids)
}

///|
/// The prop-bag catalog definitions, in catalog order.
pub fn catalog_bag_defs() -> Array[
  @UiKitAuthoring.ComponentDef[@UiKitAuthoring.BagProps],
] {
  [
    bag("Badge", render_badge),
    bag("Chip", render_chip),
    bag("Spinner", render_spinner),
    bag("StatCard", render_stat_card),
    bag("KeyValueTable", render_key_value_table),
    bag("LinkView", render_link_view),
    bag("AvatarGroup", render_avatar_group),
    bag("GlassCard", render_glass_card),
    bag("ShortcutSheet", render_shortcut_sheet),
    bag("Tabs", render_tabs),
    bag("Input", render_input),
    bag("Field", render_field),
    bag("Slider", render_slider),
    bag("Progress", render_progress),
    bag("Separator", render_separator),
    bag("Callout", render_callout),
    bag("Skeleton", render_skeleton),
    bag("Avatar", render_avatar),
    bag("Kbd", render_kbd),
    bag("Toolbar", render_toolbar),
    bag("ListRow", render_list_row),
    bag("ListSection", render_list_section),
    bag("Meter", render_meter),
    bag("Rating", render_rating),
    bag("PageIndicator", render_page_indicator),
    bag("PullToRefresh", render_pull_to_refresh),
    bag("TokenInput", render_token_input),
    bag("Accordion", render_accordion),
    bag("Sheet", render_sheet),
    bag("Select", render_select),
    bag("Toast", render_toast),
    bag("Breadcrumb", render_breadcrumb),
    bag("EmptyState", render_empty_state),
    bag("NavStack", render_nav_stack),
    bag("NavScreen", render_nothing),
    bag("NavTabs", render_nav_tabs),
    bag("NavSplit", render_nothing),
    bag("LazyGrid", render_nothing),
    bag("LazyList", render_nothing),
    bag("ReorderableList", render_nothing),
    bag("TitleBar", render_nothing),
    bag("SplitView", render_nothing),
    bag("DockArea", render_nothing),
    bag("SidebarShell", render_nothing),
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
