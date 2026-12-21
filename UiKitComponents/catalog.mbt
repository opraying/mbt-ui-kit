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
/// A bag entry with both realizations (Styled self-drawn + System native).
fn bag_dual(
  name : String,
  styled : (BagCtx) -> KitNode,
  system : (BagCtx) -> KitNode,
) -> @UiKitAuthoring.ComponentDef[@UiKitAuthoring.BagProps] {
  @UiKitAuthoring.define_bag_component(catalog_spec(name), styled, system~)
}

///|
/// Classes that put a native widget in system chrome and tint it with the
/// skin primary (Fabric resolves `accent-*` into the native tint color).
let system_chrome_class : String = "appearance-auto accent-primary"

///|
fn json_menu_items(
  b : @spec.PropBag,
  key : String,
) -> (Array[BagMenuItem], Map[String, String]) {
  let out : Array[BagMenuItem] = []
  let subtitles : Map[String, String] = Map([])
  for it in b.items(key) {
    if it.separator {
      out.push(BagMenuItem::new("", "", separator=true))
      continue
    }
    if it.detail != "" {
      subtitles.set(it.id, it.detail)
    }
    out.push(
      BagMenuItem::new(
        it.id,
        if it.checked {
          "✓ " + it.label
        } else {
          it.label
        },
        disabled=it.disabled,
        shortcut=it.shortcut,
      ),
    )
  }
  (out, subtitles)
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
fn render_input(c : BagCtx) -> KitNode {
  prim_input(
    value=c.str("value"),
    placeholder=c.str("placeholder"),
    input_type=c.str("kind", default=c.str("input_type", default="text")),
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
/// `Input` System realization: the native text field (`ui:text_field`;
/// `kind="search"` → `ui:search_field`, `kind="password"` → secure entry) in
/// system chrome, tinted with the skin primary; same `input` channel.
fn render_input_system(c : BagCtx) -> KitNode {
  let kind = c.str("kind", default=c.str("input_type", default="text"))
  let tag = if kind == "search" {
    "ui:search_field"
  } else {
    prim_tag_text_field
  }
  let disabled = c.bool("disabled")
  let invalid = c.bool("invalid")
  let value = c.str("value")
  let placeholder = c.str("placeholder")
  let mut b = prim_styled_el(
      tag,
      "input-root",
      (system_chrome_class + " " + c.extra_class()).trim().to_owned(),
      role="textbox",
      state=if disabled {
        "disabled"
      } else if invalid {
        "invalid"
      } else {
        "idle"
      },
      disabled~,
      testid?=c.testid(),
    )
    .attr("type", kind)
    .attr("value", value)
    .prop_str("value", value)
  if kind == "password" {
    b = b.prop_bool("__secure", true)
  }
  if invalid {
    b = b.attr("aria-invalid", "true")
  }
  if !placeholder.is_empty() {
    b = b.attr("placeholder", placeholder).prop_str("placeholder", placeholder)
  }
  if !disabled {
    b = b.on_input(fn(val) {
      c.sync("value", Str(val))
      c.emit("input", [Str(val)])
      c.inert()
    })
  }
  b.to_node()
}

///|
/// `Slider` Styled realization: self-drawn from the skin's `slider.*` parts
/// (`@UiKitReactive.styled_slider`); measured geometry lives in per-instance cells.
fn render_slider(c : BagCtx) -> KitNode {
  let shown = c.state_num("value", default=c.num("num_value"))
  let design = c.design
  @UiKitReactive.styled_slider(
    fn() { shown },
    geometry=@UiKitReactive.SliderGeometry::of_cells(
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
/// `Slider` System realization: the native slider widget (`ui:slider` →
/// NSSlider / UISlider / …) in system chrome, tinted with the skin primary.
fn render_slider_system(c : BagCtx) -> KitNode {
  prim_slider(
    value=c.state_num("value", default=c.num("num_value")),
    min=c.num("min"),
    max=c.num("max", default=100.0),
    design=c.design,
    disabled=c.bool("disabled"),
    label=c.str("label"),
    on_change=fn(val) {
      // The native widget already shows the value it reports.
      c.set_state("value", Num(val), render=false)
      c.emit("change", [Num(val)])
      c.inert()
    },
    extra_class=(system_chrome_class + " " + c.extra_class()).trim().to_owned(),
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
/// `Progress` System realization: the native progress widget in system
/// chrome, tinted with the skin primary.
fn render_progress_system(c : BagCtx) -> KitNode {
  if c.str("variant") == "ring" {
    return render_progress_ring(c)
  }
  prim_progress(
    value=c.num("value"),
    indeterminate=c.bool("indeterminate"),
    label=c.str("label"),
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
        .prop_str("class", "text-[12px] font-bold text-primary-foreground")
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
  let items = item_pairs(c.props, "items")
  // No selection yet (or an empty initial): the first tab.
  let active = match c.state_str("active") {
    "" if !items.is_empty() => items[0].0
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
  let raw_items = item_pairs(c.props, "items")
  let active = c.state_str("active")
  let open_ids = @UiKitAuthoring.bag_str_array(c.props, "open_ids")
  let items : Array[BagAccordionItem[@UiKitAuthoring.Silent, @Ui.NoEnv]] = []
  for pair in raw_items {
    let is_open = pair.0 == active || open_ids.contains(pair.0)
    items.push({
      id: pair.0,
      title: pair.1,
      open: is_open,
      body: @Ui.ViewNode::empty(),
    })
  }
  prim_accordion(
    items[:],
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
fn render_menu(c : BagCtx) -> KitNode {
  let (items, subtitles) = json_menu_items(c.props, "items")
  prim_menu(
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
/// Select options: `items` (the spec name), or the pre-item `options` key.
fn select_items(b : @spec.PropBag) -> Array[(String, String)] {
  item_pairs(b, if b.has("items") { "items" } else { "options" })
}

///|
fn render_select(c : BagCtx) -> KitNode {
  let opts = select_items(c.props)
  prim_select(
    opts[:],
    value=c.state_str("value"),
    placeholder=c.str("placeholder", default="Select…"),
    open=c.state_bool("open"),
    highlighted=c.str("highlighted"),
    design=c.design,
    disabled=c.bool("disabled"),
    on_toggle_cb=fn() {
      let next = !c.state_bool("open")
      c.commit("open", Bool(next), "open_change", [Bool(next)])
    },
    on_select_cb=fn(val) {
      c.set_state("open", Bool(false), render=false)
      c.commit("value", Str(val), "change", [Str(val)])
    },
    extra_class=c.extra_class(),
    testid?=c.testid(),
  )
}

///|
/// `(id, label)` options in the host `items` wire format (`[["id","label"],…]`).
fn native_items_json(items : Array[(String, String)]) -> String {
  Json::array(
    items.map(fn(p) { Json::array([Json::string(p.0), Json::string(p.1)]) }),
  ).stringify()
}

///|
/// `Select` System realization: the native pop-up menu button
/// (`ui:menu_button`: NSButton + NSMenu / PopupMenu / GtkMenuButton …) titled
/// with the selected label; the native menu owns open/close and reports the
/// chosen value on `select`, synced like the Styled list.
fn render_select_system(c : BagCtx) -> KitNode {
  let opts = select_items(c.props)
  let value = c.str("value")
  let mut title = c.str("placeholder", default="Select…")
  for o in opts {
    if o.0 == value {
      title = o.1
    }
  }
  let disabled = c.bool("disabled")
  let mut b = prim_styled_el(
      "ui:menu_button",
      "select-trigger",
      (system_chrome_class + " " + c.extra_class()).trim().to_owned(),
      role="combobox",
      state=if disabled { "disabled" } else { "idle" },
      disabled~,
      testid?=c.testid(),
    )
    .attr("aria-label", title)
    .prop_str("title", title)
    .prop_str("items", native_items_json(opts))
  if !disabled {
    b = b.on_with("select", fn(p) {
      let v = p.value()
      if v == "" || !opts.iter().any(fn(o) { o.0 == v }) {
        return None
      }
      c.sync("value", Str(v))
      c.sync("open", Bool(false))
      c.emit("change", [Str(v)])
      c.refresh()
      Some(c.inert())
    })
  }
  b.text_child(title)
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
  let selected = c.bool("selected")
  let label = c.str("label", default=c.str("text", default="Chip"))
  let root_cls = if selected {
    @skin.part_class(
      c.design,
      "chip.root",
      extra="self-start bg-primary border-primary \{c.extra_class()}",
    )
  } else {
    @skin.part_class(
      c.design,
      "chip.root",
      extra="self-start \{c.extra_class()}",
    )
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
      let next = !c.bool("selected")
      c.sync("selected", Bool(next))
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
  let px = sz.max(16)
  let pal = c.palette()
  let fg = pal.label
  let rgba = ring_rgba(px, 0.72, fg, ring_track_tint(fg, pal.surface))
  let ring = @Ui.ViewBuilder::make("ui:custom:canvas")
    .attr("data-slot", "spinner-ring")
    .prop_num("width", sz.to_double())
    .prop_num("height", sz.to_double())
    .prop_num("rgba_width", px.to_double())
    .prop_num("rgba_height", px.to_double())
    .prop_bytes("rgba", rgba)
    .to_node()
  let indicator = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "spinner-indicator")
    .class_name(@skin.part_class(c.design, "spinner.md"))
    .prop_str("class", @skin.part_class(c.design, "spinner.md"))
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
fn render_stat_card(c : BagCtx) -> KitNode {
  let title = c.str("title")
  let value = c.str("value")
  let mut root = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "statcard-root")
    .attr("role", "region")
    .class_name(
      @skin.part_class(c.design, "statcard.root", extra=c.extra_class()),
    )
    .prop_str(
      "class",
      @skin.part_class(c.design, "statcard.root", extra=c.extra_class()),
    )
  match c.testid() {
    Some(tid) =>
      root = root
        .attr("id", tid)
        .attr("data-testid", tid)
        .prop_str("testid", tid)
    None => ()
  }
  root.children([
    @Ui.ViewBuilder::make("ui:label")
    .attr("data-slot", "statcard-title")
    .class_name(@skin.part_class(c.design, "statcard.title"))
    .prop_str("class", @skin.part_class(c.design, "statcard.title"))
    .prop_str("text", title)
    .text_child(title),
    @Ui.ViewBuilder::make("ui:label")
    .attr("data-slot", "statcard-value")
    .class_name(@skin.part_class(c.design, "statcard.value"))
    .prop_str("class", @skin.part_class(c.design, "statcard.value"))
    .prop_str("text", value)
    .text_child(value),
  ])
}

///|
fn render_key_value_table(c : BagCtx) -> KitNode {
  let pairs = @UiKitAuthoring.bag_pairs(c.props, "rows")
  let row_cls = @skin.part_class(c.design, "kvtable.row")
  let rows : Array[KitNode] = []
  for r in pairs {
    rows.push(
      @Ui.ViewBuilder::make("ui:hstack")
      .attr("data-slot", "kvtable-row")
      .attr("role", "row")
      .class_name(row_cls)
      .prop_str("class", row_cls)
      .children([
        @Ui.ViewBuilder::make("ui:label")
        .prop_str("class", "text-[12px] text-muted-foreground font-semibold")
        .prop_str("text", r.0)
        .text_child(r.0),
        @Ui.ViewBuilder::make("ui:label")
        .prop_str("class", "text-[12px] text-foreground font-mono")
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
  let suffix = match kind {
    "external" => " ↗"
    "route" => " ›"
    _ => ""
  }
  let text_cls = if disabled {
    "text-[12px] text-muted-foreground opacity-40"
  } else if current {
    "text-[12px] font-bold text-foreground"
  } else {
    @skin.part_class(c.design, "link.label")
  }
  let root_cls = @skin.part_class(
    c.design,
    "link.root",
    extra=if disabled {
      "opacity-40 \{c.extra_class()}"
    } else {
      c.extra_class()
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
  let nodes : Array[KitNode] = []
  let fallback_tones = ["indigo", "teal", "orange", "purple", "blue"]
  for i in 0..<limit {
    let color_or_label = pairs[i].1
    let mut extra = "w-[\{sz}px] h-[\{sz}px] border-2 border-canvas"
    if i > 0 {
      extra = extra + " -ml-2"
    }
    let tone = if color_or_label.has_prefix("#") {
      extra = extra + " bg-[\{color_or_label}]"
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
      extra="w-[\{sz}px] h-[\{sz}px]",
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
/// `GlassCard` System realization: the platform material
/// (`ui:custom:glass_view`: NSGlassEffectView / NSVisualEffectView /
/// UIVisualEffectView; translucent fallback elsewhere) holding the same rows.
fn render_glass_card_system(c : BagCtx) -> KitNode {
  glass_card_root(
    c,
    "ui:custom:glass_view",
    (system_chrome_class + " p-4 gap-3 rounded-2xl " + c.extra_class())
    .trim()
    .to_owned(),
  )
  .prop_str("material", c.str("material", default="regular"))
  .children(glass_card_body(c))
}

///|
fn render_shortcut_sheet(c : BagCtx) -> KitNode {
  if !c.bool("open") {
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
  let root_cls = @skin.part_class(
    c.design,
    root_part,
    extra=if disabled {
      "opacity-40 \{c.extra_class()}".trim().to_owned()
    } else {
      c.extra_class()
    },
  )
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
    kids.push(part_label(c, "listrow-chevron", "listrow.chevron", "›"))
  }
  let mut b = @Ui.ViewBuilder::make("ui:row_button")
    .attr("data-slot", "listrow-root")
    .attr("role", "button")
    .class_name(root_cls)
    .prop_str("class", root_cls)
    .prop_bool("selected", selected)
  if selected {
    b = b.attr("data-state", "selected").attr("aria-selected", "true")
  }
  if disabled {
    b = b.bool_attr("disabled", true).prop_bool("disabled", true)
  } else {
    b = b.on_ex("click", fn(_) {
      c.emit("press", [])
      None
    })
  }
  with_bag_testid(b, c).children(kids)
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
    bag_dual("GlassCard", render_glass_card, render_glass_card_system),
    bag("ShortcutSheet", render_shortcut_sheet),
    bag("Tabs", render_tabs),
    bag_dual("Input", render_input, render_input_system),
    bag("Field", render_field),
    bag_dual("Slider", render_slider, render_slider_system),
    bag_dual("Progress", render_progress, render_progress_system),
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
    bag("Menu", render_menu),
    bag_dual("Select", render_select, render_select_system),
    bag("Toast", render_toast),
    bag("Breadcrumb", render_breadcrumb),
    bag("EmptyState", render_empty_state),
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
