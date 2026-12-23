///|
/// Private semantic primitive renderers backing `UiKitComponents/catalog.mbt`
/// so `UiKitComponents` has zero dependency on frozen `opraying/ui-kit/UiKit`.

///|
let prim_tag_vstack : String = "ui:vstack"

///|
let prim_tag_hstack : String = "ui:hstack"

///|
let prim_tag_row_button : String = "ui:row_button"

///|
/// `NativeKind::Link`: `<a>` on web; native hosts fall back to a row button.
let prim_tag_link : String = "ui:link"

///|
/// A navigable URL rather than an in-app target: non-empty and not a
/// `#…` fragment (in-page anchor / hash route), which the app handles.
fn is_real_href(href : String) -> Bool {
  href != "" && !href.has_prefix("#")
}

///|
let prim_tag_label : String = "ui:label"

///|
let prim_tag_text_field : String = "ui:text_field"

///|
let prim_tag_divider : String = "ui:divider"

///|
fn[Msg, R] prim_styled_el(
  tag : String,
  slot : String,
  cls : String,
  role~ : String = "",
  state~ : String = "",
  disabled~ : Bool = false,
  checked~ : Bool = false,
  testid? : String,
  key? : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(tag)
    .attr("data-slot", slot)
    .class_name(cls)
    .prop_str("class", cls)
    .prop_str("chrome", "styled")
  if !role.is_empty() {
    b = b.attr("role", role)
  }
  if !state.is_empty() {
    b = b.attr("data-state", state).prop_str("data_state", state)
  }
  if disabled {
    b = b.bool_attr("disabled", true).prop_bool("disabled", true)
  }
  if checked {
    b = b.prop_bool("checked", true)
  }
  match testid {
    Some(id) if !id.is_empty() =>
      b = b.attr("id", id).attr("data-testid", id).prop_str("testid", id)
    _ => ()
  }
  match key {
    Some(k) => b = b.key(k)
    None => ()
  }
  b
}

///|
fn[Msg, R] prim_with_click(
  b : @Ui.ViewBuilder[Msg, R],
  disabled : Bool,
  on_msg : Msg?,
  on_cb : (() -> Unit)?,
) -> @Ui.ViewBuilder[Msg, R] {
  if disabled {
    return b
  }
  let mut out = b
  match on_msg {
    Some(msg) => out = out.on_click(msg)
    None => ()
  }
  match on_cb {
    Some(cb) =>
      out = out.on_ex("click", fn(_) {
        cb()
        None
      })
    None => ()
  }
  out
}

///|
fn[Msg, R, T] prim_with_mapped_click(
  b : @Ui.ViewBuilder[Msg, R],
  disabled : Bool,
  val : T,
  on_msg : ((T) -> Msg)?,
  on_cb : ((T) -> Unit)?,
) -> @Ui.ViewBuilder[Msg, R] {
  if disabled {
    return b
  }
  let mut out = b
  match on_msg {
    Some(f) => out = out.on_click(f(val))
    None => ()
  }
  match on_cb {
    Some(cb) =>
      out = out.on_ex("click", fn(_) {
        cb(val)
        None
      })
    None => ()
  }
  out
}

///|
fn[Msg, R] prim_styled_text(
  slot : String,
  cls : String,
  text : String,
  role~ : String = "",
  state~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  prim_styled_el(prim_tag_label, slot, cls, role~, state~, testid?, key?)
  .prop_str("text", text)
  .text_child(text)
}

///|
fn[Msg, R] prim_button(
  label : String,
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  variant~ : String = "primary",
  size~ : String = "md",
  disabled~ : Bool = false,
  on_press? : Msg,
  on_press_cb? : () -> Unit,
  label_class~ : String = "",
  trailing~ : String = "",
  leading? : @Ui.ViewNode[Msg, R],
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let motion = if disabled {
    ""
  } else {
    "hover:[translate:var(--lift-x)_var(--lift-y)] active:[translate:var(--press-x)_var(--press-y)] active:[scale:var(--press-scale)]"
  }
  let merged_extra = if motion.is_empty() {
    extra_class
  } else if extra_class.is_empty() {
    motion
  } else {
    motion + " " + extra_class
  }
  let root_cls = @skin.part_class_or(
    design,
    "button.root.\{variant}.\{size}",
    fallback="button.root.secondary.md",
    extra=merged_extra,
  )
  let label_key = match size {
    "sm" => "button.label.\{variant}.sm"
    "lg" => "button.label.\{variant}.lg"
    "icon" => "button.label.\{variant}.icon"
    _ => "button.label.\{variant}"
  }
  let label_cls = @skin.part_class(design, label_key, extra=label_class)
  let b = prim_with_click(
    prim_styled_el(
      prim_tag_row_button,
      "button-root",
      root_cls,
      role="button",
      state=if disabled { "disabled" } else { "idle" },
      disabled~,
      testid?,
      key?,
    ),
    disabled,
    on_press,
    on_press_cb,
  )
  let children : Array[@Ui.ViewNode[Msg, R]] = []
  if leading is Some(node) {
    children.push(node)
  }
  children.push(prim_styled_text("button-label", label_cls, label))
  if !trailing.is_empty() {
    children.push(prim_styled_text("button-trailing", label_cls, trailing))
  }
  b.children(children)
}

///|
fn[Msg, R] prim_badge(
  label : String,
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  tone~ : String = "neutral",
  dot~ : Bool = false,
  label_class~ : String = "",
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let root_cls = @skin.part_class_or(
    design,
    "badge.root.\{tone}",
    fallback="badge.root.neutral",
    extra=extra_class,
  )
  let label_cls = @skin.part_class_or(
    design,
    "badge.label.\{tone}",
    fallback="badge.label.neutral",
    extra=label_class,
  )
  let items : Array[@Ui.ViewNode[Msg, R]] = []
  if dot {
    let dot_cls = @skin.part_class(design, "badge.dot.\{tone}")
    items.push(prim_styled_el(prim_tag_vstack, "badge-dot", dot_cls).to_node())
  }
  items.push(prim_styled_text("badge-label", label_cls, label))
  prim_styled_el(
    prim_tag_hstack,
    "badge-root",
    root_cls,
    role="status",
    testid?,
    key?,
  ).children(items)
}

///|
fn[Msg, R] prim_tabs(
  items : ArrayView[@spec.Item],
  active~ : String,
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  on_select? : (String) -> Msg,
  on_select_cb? : (String) -> Unit,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let list_cls = @skin.part_class(design, "tabs.track", extra=extra_class)
  let tab_cls = @skin.part_class(design, "tab.root")
  let label_cls = @skin.part_class(design, "tab.label")
  let triggers : Array[@Ui.ViewNode[Msg, R]] = []
  for item in items {
    let (id, label) = (item.id, item.label)
    let selected = id == active
    let state = if selected { "selected" } else { "idle" }
    let t = prim_with_mapped_click(
      prim_styled_el(
        prim_tag_row_button,
        "tab-trigger",
        tab_cls,
        role="tab",
        state~,
        disabled=item.disabled,
        testid="tabs-\{id}",
        key=id,
      )
      .attr("aria-selected", if selected { "true" } else { "false" })
      .prop_str("selected", if selected { id } else { "" }),
      item.disabled,
      id,
      on_select,
      on_select_cb,
    )
    triggers.push(
      t.children(
        {
          let text = prim_styled_text("tab-label", label_cls, label, state~)
          match @UiKitAuthoring.item_icon(item.icon) {
            Some(icon) =>
              [
                @Ui.ViewBuilder::make(prim_tag_hstack)
                .prop_str("class", "items-center gap-1.5 " + label_cls)
                .children([icon, text]),
              ]
            None => [text]
          }
        },
      ),
    )
  }
  prim_styled_el(
    prim_tag_hstack,
    "tabs-track",
    list_cls,
    role="tablist",
    testid?,
    key?,
  ).children(triggers)
}

///|
fn[Msg, R] prim_separator(
  vertical~ : Bool = false,
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let part = if vertical { "separator.vertical" } else { "separator.root" }
  let cls = @skin.part_class(design, part, extra=extra_class)
  prim_styled_el(
    prim_tag_divider,
    "separator-root",
    cls,
    role="separator",
    testid?,
    key?,
  )
  .attr("aria-orientation", if vertical { "vertical" } else { "horizontal" })
  .to_node()
}

///|
fn[Msg, R] prim_callout(
  children : ArrayView[@Ui.ViewNode[Msg, R]],
  title~ : String = "",
  tone~ : String = "neutral",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let root_cls = @skin.part_class_or(
    design,
    "callout.\{tone}",
    fallback="callout.neutral",
    extra=extra_class,
  )
  let items : Array[@Ui.ViewNode[Msg, R]] = []
  if !title.is_empty() {
    let title_cls = @skin.part_class(design, "callout.title.\{tone}")
    items.push(prim_styled_text("callout-title", title_cls, title))
  }
  for child in children {
    items.push(child)
  }
  prim_styled_el(
    prim_tag_vstack,
    "callout-root",
    root_cls,
    role="note",
    testid?,
    key?,
  ).children(items)
}

///|
fn[Msg, R] prim_skeleton(
  variant~ : String = "block",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let cls = @skin.part_class(design, "skeleton.\{variant}", extra=extra_class)
  prim_styled_el(
    prim_tag_vstack,
    "skeleton-root",
    cls,
    role="presentation",
    testid?,
    key?,
  )
  .attr("aria-hidden", "true")
  .to_node()
}

///|
fn[Msg, R] prim_avatar(
  initials : String,
  size~ : String = "md",
  tone~ : String = "accent",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let root_cls = @skin.part_class_or(
    design,
    "avatar.root.\{size}.\{tone}",
    fallback="avatar.root.md.accent",
    extra=extra_class,
  )
  let text_cls = @skin.part_class(design, "avatar.initials")
  prim_styled_el(
    prim_tag_hstack,
    "avatar-root",
    root_cls,
    role="img",
    testid?,
    key?,
  )
  .attr("aria-label", initials)
  .children([prim_styled_text("avatar-initials", text_cls, initials)])
}

///|
fn[Msg, R] prim_kbd(
  text : String,
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  label_class~ : String = "",
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let root_cls = @skin.part_class(design, "kbd.root", extra=extra_class)
  let lbl_cls = @skin.part_class(design, "kbd.label", extra=label_class)
  prim_styled_el(prim_tag_hstack, "kbd-root", root_cls, testid?, key?).children([
      prim_styled_text("kbd-label", lbl_cls, text),
    ],
  )
}

///|
fn[Msg, R] prim_input(
  value~ : String = "",
  placeholder~ : String = "",
  input_type~ : String = "text",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  disabled~ : Bool = false,
  invalid~ : Bool = false,
  on_input? : (String) -> Msg,
  part_key~ : String = "input.root",
  accessibility_label~ : String = "",
  wire? : (@Ui.ViewBuilder[Msg, R]) -> @Ui.ViewBuilder[Msg, R],
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let inv_extra = if invalid && part_key == "input.root" {
    "border-destructive focus:border-destructive " + extra_class
  } else {
    extra_class
  }
  let cls = @skin.part_class(design, part_key, extra=inv_extra)
  let state = if disabled {
    "disabled"
  } else if invalid {
    "invalid"
  } else {
    "idle"
  }
  let mut b = prim_styled_el(
      prim_tag_text_field,
      "input-root",
      cls,
      role="textbox",
      state~,
      disabled~,
      testid?,
      key?,
    )
    .attr("type", input_type)
    .attr("value", value)
    .prop_str("value", value)
  if invalid {
    b = b.attr("aria-invalid", "true")
  }
  if !placeholder.is_empty() {
    b = b.attr("placeholder", placeholder).prop_str("placeholder", placeholder)
  }
  if !disabled {
    match on_input {
      Some(f) => b = b.on_input(f)
      None => ()
    }
    match wire {
      Some(f) => b = f(b)
      None => ()
    }
  }
  if !accessibility_label.is_empty() {
    b = b.attr("aria-label", accessibility_label)
  }
  b.to_node()
}

///|
fn[Msg, R] prim_field(
  control : @Ui.ViewNode[Msg, R],
  label~ : String = "",
  hint~ : String = "",
  error~ : String = "",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let root_cls = "group/field " +
    @skin.part_class(design, "field.column", extra=extra_class)
  let items : Array[@Ui.ViewNode[Msg, R]] = []
  if !label.is_empty() {
    let lbl_cls = @skin.part_class(design, "label.bold.label.xs")
    items.push(prim_styled_text("field-label", lbl_cls, label))
  }
  items.push(control)
  if !error.is_empty() {
    let err_cls = @skin.part_class(design, "label.regular.danger.xs")
    items.push(prim_styled_text("field-error", err_cls, error, role="alert"))
  } else if !hint.is_empty() {
    let hint_cls = @skin.part_class(design, "label.regular.muted.xs")
    items.push(prim_styled_text("field-hint", hint_cls, hint))
  }
  let root = prim_styled_el(
    prim_tag_vstack,
    "field-root",
    root_cls,
    role="group",
    state=if error.is_empty() { "idle" } else { "invalid" },
    testid?,
    key?,
  )
  (if error.is_empty() { root } else { root.attr("aria-invalid", "true") }).children(
    items,
  )
}

///|
fn prim_clamp_unit(v : Double) -> Double {
  if v < 0.0 {
    0.0
  } else if v > 1.0 {
    1.0
  } else {
    v
  }
}

///|
/// Self-drawn (Styled) progress: `progress.track` with a `progress.indicator`
/// fill sized by `flex_grow` (no native progress widget). Indeterminate
/// shows a fixed partial fill in `data-state="indeterminate"`.
fn[Msg, R] prim_progress_styled(
  value~ : Double = 0.0,
  indeterminate~ : Bool = false,
  label~ : String = "",
  tone~ : String = "",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let ratio = if indeterminate { 0.35 } else { prim_clamp_unit(value) }
  let pct = (ratio * 100.0).round().to_int()
  let root_cls = @skin.part_class(design, "progress.root", extra=extra_class)
  let track_cls = @skin.part_class(design, "progress.track")
  let ind_cls = @skin.part_class(
    design,
    "progress.indicator",
    extra=prim_tone_fill_class(tone),
  )
  let items : Array[@Ui.ViewNode[Msg, R]] = []
  if !label.is_empty() {
    let lbl_cls = @skin.part_class(design, "progress.label")
    items.push(prim_styled_text("progress-label", lbl_cls, label))
  }
  let fill : @Ui.ViewNode[Msg, R] = prim_styled_el(
      prim_tag_vstack, "progress-indicator", ind_cls,
    )
    .prop_num("flex_grow", ratio)
    .to_node()
  let rest : @Ui.ViewNode[Msg, R] = prim_styled_el(
      prim_tag_vstack, "progress-rest", "h-full",
    )
    .prop_num("flex_grow", 1.0 - ratio)
    .to_node()
  let mut bar = prim_styled_el(
      "ui:hstack",
      "progress-bar",
      track_cls,
      role="progressbar",
      state=if indeterminate { "indeterminate" } else { "determinate" },
    )
    .attr("aria-valuemin", "0")
    .attr("aria-valuemax", "100")
  if !indeterminate {
    bar = bar.attr("aria-valuenow", pct.to_string())
  }
  items.push(bar.children([fill, rest]))
  prim_styled_el(prim_tag_vstack, "progress-root", root_cls, testid?, key?).children(
    items,
  )
}

///|
fn[Msg, R] prim_nav_header_bar(
  title~ : String = "",
  subtitle~ : String = "",
  back_label~ : String = "Back",
  back_color~ : UInt32,
  can_back~ : Bool = false,
  large_title~ : Bool = false,
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  on_back? : Msg,
  on_back_cb? : () -> Unit,
  back_testid? : String,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let root_cls = if extra_class.is_empty() {
    "w-full min-h-11 shrink-0 flex-row items-center gap-2 px-3 py-2 border-b border-border bg-panel"
  } else {
    "w-full min-h-11 shrink-0 flex-row items-center gap-2 px-3 py-2 border-b border-border bg-panel " +
    extra_class
  }
  let items : Array[@Ui.ViewNode[Msg, R]] = []
  if can_back {
    items.push(
      prim_button(
        back_label,
        leading=@UiKitAuthoring.glyph_view(ChevronLeft, color=back_color),
        extra_class="-ml-1.5 gap-0.5 pl-1.5",
        design~,
        variant="ghost",
        size="sm",
        on_press?=on_back,
        on_press_cb?=on_back_cb,
        testid?=back_testid,
      ),
    )
  }
  let title_cls = if large_title {
    "text-lg font-semibold text-foreground"
  } else {
    "text-sm font-semibold text-foreground"
  }
  let titles : Array[@Ui.ViewNode[Msg, R]] = [
    prim_styled_text("nav-title", title_cls, title),
  ]
  if !subtitle.is_empty() {
    titles.push(
      prim_styled_text(
        "nav-subtitle", "text-xs text-muted-foreground", subtitle,
      ),
    )
  }
  items.push(
    prim_styled_el(prim_tag_vstack, "nav-titles", "flex-1 min-w-0 flex-col").children(
      titles,
    ),
  )
  prim_styled_el(
    prim_tag_hstack,
    "nav-header-bar",
    root_cls,
    role="banner",
    testid?,
    key?,
  ).children(items)
}

///|
fn[Msg, R] prim_nav_tabs_bar(
  items : ArrayView[(String, String)],
  active~ : String = "",
  placement~ : String = "top",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  on_change? : (String) -> Msg,
  on_change_cb? : (String) -> Unit,
  item_testid_prefix? : String,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let edge = if placement == "bottom" {
    "border-t border-border"
  } else {
    "border-b border-border"
  }
  let base = "w-full shrink-0 flex-row items-center px-3 py-1.5 bg-panel " +
    edge
  let root_cls = if extra_class.is_empty() {
    base
  } else {
    base + " " + extra_class
  }
  let track_tid = match item_testid_prefix {
    Some(p) if !p.is_empty() => Some("\{p}-track")
    _ => None
  }
  prim_styled_el(
    prim_tag_hstack,
    "nav-tabs-bar",
    root_cls,
    role="navigation",
    testid?,
    key?,
  ).children([
    prim_tabs(
      items.map(fn(pair) { @spec.Item::new(pair.0, label=pair.1) }),
      active~,
      design~,
      on_select?=on_change,
      on_select_cb?=on_change_cb,
      testid?=track_tid,
    ),
  ])
}

///|
fn[Msg, R] prim_apply_presence_attrs(
  b : @Ui.ViewBuilder[Msg, R],
  phase : @behaviors.PresencePhase,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut out = b
  match phase {
    Starting => out = out.attr("data-starting", "true")
    Ending => out = out.attr("data-ending", "true")
    _ => ()
  }
  out
}

///|
priv struct BagAccordionItem[Msg, R] {
  id : String
  title : String
  open : Bool
  disabled : Bool
  body : @Ui.ViewNode[Msg, R]
}

///|
fn[Msg, R] prim_accordion(
  items : ArrayView[BagAccordionItem[Msg, R]],
  mark_color~ : UInt32,
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  on_toggle? : (String) -> Msg,
  on_toggle_cb? : (String) -> Unit,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let root_cls = @skin.part_class(design, "accordion.root", extra=extra_class)
  let item_cls = @skin.part_class(design, "accordion.item")
  let trig_cls = @skin.part_class(design, "accordion.trigger")
  let title_cls = @skin.part_class(design, "accordion.title")
  let content_cls = @skin.part_class(design, "accordion.content")
  let body_cls = @skin.part_class(design, "accordion.body")
  let nodes : Array[@Ui.ViewNode[Msg, R]] = []
  for item in items {
    let state = if item.open { "open" } else { "closed" }
    let trig = prim_with_mapped_click(
      prim_styled_el(
        prim_tag_row_button,
        "accordion-trigger",
        if item.disabled {
          trig_cls + " opacity-50"
        } else {
          trig_cls
        },
        role="button",
        state~,
        disabled=item.disabled,
        testid?=testid.map(fn(t) { t + "-" + item.id }),
      ).attr("aria-expanded", if item.open { "true" } else { "false" }),
      item.disabled,
      item.id,
      on_toggle,
      on_toggle_cb,
    )
    let children : Array[@Ui.ViewNode[Msg, R]] = [
      trig.children([
        prim_styled_text("accordion-title", title_cls, item.title),
        @UiKitAuthoring.fold_mark(item.open, color=mark_color),
      ]),
    ]
    if item.open {
      children.push(
        prim_styled_el(
          prim_tag_vstack,
          "accordion-content",
          content_cls,
          state="open",
        ).children([
          prim_styled_el(prim_tag_vstack, "accordion-body", body_cls).children([
            item.body,
          ]),
        ]),
      )
    }
    nodes.push(
      prim_styled_el(
        prim_tag_vstack,
        "accordion-item",
        item_cls,
        state~,
        key=item.id,
      )
      .prop_str("animate_layout", state)
      .children(children),
    )
  }
  prim_styled_el(
    prim_tag_vstack,
    "accordion-root",
    root_cls,
    role="region",
    testid?,
    key?,
  ).children(nodes)
}

///|
fn[Msg, R] prim_dialog(
  children : ArrayView[@Ui.ViewNode[Msg, R]],
  open~ : Bool,
  phase? : @behaviors.PresencePhase,
  title~ : String = "",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  close_on_backdrop~ : Bool = true,
  on_dismiss? : Msg,
  on_dismiss_cb? : () -> Unit,
  on_escape_cb? : () -> Unit,
  extra_class~ : String = "",
  backdrop_extra_class~ : String = "",
  panel_testid? : String,
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let eff_phase = match phase {
    Some(p) => p
    None => if open { @behaviors.PresencePhase::Open } else { Closed }
  }
  if eff_phase == Closed {
    return @Ui.ViewNode::empty()
  }
  let state = match eff_phase {
    Starting | Open => "open"
    Ending | Closed => "closed"
  }
  let backdrop_cls = @skin.part_class(
    design,
    "dialog.backdrop",
    extra=prim_dialog_backdrop_layout + " " + backdrop_extra_class,
  )
  let panel_cls = @skin.part_class(design, "dialog.panel", extra=extra_class)
  let mut backdrop = prim_apply_presence_attrs(
    prim_styled_el(
      prim_tag_row_button,
      "dialog-backdrop",
      backdrop_cls,
      state~,
      testid?,
      key?,
    ),
    eff_phase,
  )
  if close_on_backdrop {
    backdrop = prim_with_click(backdrop, false, on_dismiss, on_dismiss_cb)
  }
  let body : Array[@Ui.ViewNode[Msg, R]] = []
  if !title.is_empty() {
    let title_cls = @skin.part_class(design, "card.title")
    body.push(prim_styled_text("dialog-title", title_cls, title))
  }
  for child in children {
    body.push(child)
  }
  let mut panel = prim_apply_presence_attrs(
    prim_styled_el(
      prim_tag_vstack,
      "dialog-panel",
      panel_cls,
      role="dialog",
      state~,
      testid?=panel_testid,
    ).attr("aria-modal", "true"),
    eff_phase,
  ).on_ex("click", fn(ev) {
    // Clicks inside the panel stop here, as on native hosts.
    ev.stop_propagation()
    None
  })
  match on_escape_cb {
    Some(cb) =>
      panel = panel.on_ex("keydown", fn(ev) {
        if ev.key() == "Escape" {
          cb()
        }
        None
      })
    None => ()
  }
  backdrop.children([panel.children(body)])
}

///|
/// Window-level layer of a `Dialog` backdrop: `fixed` hoists it into the
/// host's top layer so it covers the window, not just the enclosing card.
let prim_dialog_backdrop_layout : String = "fixed inset-0 z-50 w-full h-full items-center justify-center p-6"

///|
fn[Msg, R] prim_sheet(
  children : ArrayView[@Ui.ViewNode[Msg, R]],
  open~ : Bool,
  side~ : String = "right",
  phase? : @behaviors.PresencePhase,
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  close_on_backdrop~ : Bool = true,
  on_dismiss? : Msg,
  on_dismiss_cb? : () -> Unit,
  on_escape_cb? : () -> Unit,
  extra_class~ : String = "",
  backdrop_extra_class~ : String = "",
  panel_testid? : String,
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let eff_phase = match phase {
    Some(p) => p
    None => if open { @behaviors.PresencePhase::Open } else { Closed }
  }
  if eff_phase == Closed {
    return @Ui.ViewNode::empty()
  }
  let state = match eff_phase {
    Starting | Open => "open"
    Ending | Closed => "closed"
  }
  let panel_cls = @skin.part_class(design, "sheet.panel", extra=extra_class)
  let mut layer = prim_styled_el(
    prim_tag_row_button,
    "sheet-layer",
    backdrop_extra_class,
    state~,
    testid?,
    key?,
  )
  if close_on_backdrop {
    layer = prim_with_click(layer, false, on_dismiss, on_dismiss_cb)
  }
  // The dimming lies beside the panel, not around it: it fades, and what is in
  // it would fade along while it slides.
  let backdrop = prim_apply_presence_attrs(
    prim_styled_el(
      prim_tag_vstack,
      "sheet-backdrop",
      @skin.part_class(
        design,
        "sheet.backdrop",
        extra="absolute inset-0 pointer-events-none",
      ),
      state~,
    ).attr("aria-hidden", "true"),
    eff_phase,
  ).children([])
  let mut panel = prim_apply_presence_attrs(
    prim_styled_el(
      prim_tag_vstack,
      "sheet-panel",
      panel_cls,
      role="dialog",
      state~,
      testid?=panel_testid,
    )
    .attr("aria-modal", "true")
    .attr("data-side", side),
    eff_phase,
  ).on_ex("click", fn(ev) {
    // Clicks inside the panel stop here, as on native hosts.
    ev.stop_propagation()
    None
  })
  match on_escape_cb {
    Some(cb) =>
      panel = panel.on_ex("keydown", fn(ev) {
        if ev.key() == "Escape" {
          cb()
        }
        None
      })
    None => ()
  }
  layer.children([backdrop, panel.children(children)])
}

///|
/// Edge layout of a `Sheet` backdrop for `side` (`left` / `right` /
/// `bottom`): a fixed full-window layer that pins the panel to that edge.
fn prim_sheet_backdrop_layout(side : String) -> String {
  match side {
    "left" =>
      "fixed inset-0 z-50 w-full h-full flex-row items-stretch justify-start"
    "bottom" =>
      "fixed inset-0 z-50 w-full h-full flex-col items-stretch justify-end"
    _ => "fixed inset-0 z-50 w-full h-full flex-row items-stretch justify-end"
  }
}

///|
/// Edge geometry of a `Sheet` panel for `side`, and the edge it slides in from
/// (paint and pace come from the `sheet.panel` skin part).
fn prim_sheet_panel_layout(side : String) -> String {
  match side {
    "bottom" =>
      "relative w-full min-h-[220px] max-h-[420px] rounded-t-[14px] starting:translate-y-[260px]"
    "left" =>
      "relative w-[320px] max-w-full h-full starting:-translate-x-[320px]"
    _ => "relative w-[320px] max-w-full h-full starting:translate-x-[320px]"
  }
}

///|
/// Title row shared by titled overlays (`Sheet`): the title plus a ghost
/// `Close` button (testid `<testid>-close`).
fn[Msg, R] prim_overlay_header(
  design : @tw.DesignSystemSpec,
  title : String,
  testid : String?,
  on_close : () -> Unit,
) -> @Ui.ViewNode[Msg, R] {
  prim_styled_el(
    prim_tag_hstack, "overlay-header", "w-full flex-row items-center justify-between gap-4",
  ).children([
    prim_styled_text(
      "overlay-title",
      @skin.part_class(design, "card.title"),
      title,
    ),
    prim_button(
      "Close",
      design~,
      variant="ghost",
      size="sm",
      on_press_cb=on_close,
      testid?=testid.map(fn(t) { t + "-close" }),
    ),
  ])
}

///|
/// Pointer and keyboard for the rows of an open menu or option list:
/// `hover(id, inside)` and `key(name, typed)`, which returns whether it used the
/// key; `typed` says that it is a letter to find a row with.
priv struct MenuInput {
  /// The pointer lit the current row: it is in view, nothing scrolls under it.
  pointed : Bool
  hover : (String, Bool) -> Unit
  key : (String, Bool) -> Bool
}

///|
fn[Msg, R] with_menu_hover(
  row : @Ui.ViewBuilder[Msg, R],
  input : MenuInput?,
  id : String,
  disabled : Bool,
) -> @Ui.ViewBuilder[Msg, R] {
  guard input is Some(input) && !disabled else { return row }
  row
  .prop_bool("hover_enabled", true)
  .on_ex("hover", fn(ev) {
    (input.hover)(id, ev.checked())
    None
  })
}

///|
fn[Msg, R] with_menu_keys(
  el : @Ui.ViewBuilder[Msg, R],
  input : MenuInput?,
) -> @Ui.ViewBuilder[Msg, R] {
  guard input is Some(input) else { return el }
  el
  .prop_bool("type_select", true)
  .on_ex("keydown", fn(ev) {
    if (input.key)(ev.key(), @UiKitAuthoring.TypeSelect::takes(ev)) {
      ev.mark_default_prevented()
      ev.stop_propagation()
    }
    None
  })
}

///|
fn[Msg, R] prim_select_trigger(
  label~ : String,
  palette~ : @skin.SemanticPalette,
  has_value~ : Bool = true,
  open~ : Bool = false,
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  disabled~ : Bool = false,
  on_toggle? : Msg,
  on_toggle_cb? : () -> Unit,
  input? : MenuInput,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let trig_cls = @skin.part_class(design, "select.trigger", extra=extra_class)
  let text_cls = @skin.part_class(
    design,
    if has_value {
      "select.triggerText"
    } else {
      "select.triggerTextPlaceholder"
    },
  )
  let mut trig = prim_styled_el(
    prim_tag_row_button,
    "select-trigger",
    trig_cls,
    role="combobox",
    state=if open { "open" } else { "closed" },
    disabled~,
    testid?,
    key?,
  ).attr("aria-expanded", if open { "true" } else { "false" })
  trig = prim_with_click(trig, disabled, on_toggle, on_toggle_cb)
  if !disabled {
    trig = with_menu_keys(trig, input)
  }
  trig.children([
    prim_styled_text("select-trigger-text", text_cls, label),
    @UiKitAuthoring.glyph_view(
      if open {
        @UiKitAuthoring.Glyph::ChevronUp
      } else {
        ChevronDown
      },
      color=palette.muted,
    ),
  ])
}

///|
fn[Msg, R] prim_select_panel(
  options : ArrayView[@spec.Item],
  palette~ : @skin.SemanticPalette,
  value~ : String = "",
  selected_values~ : Array[String] = [],
  highlighted~ : String = "",
  show_check~ : Bool = false,
  panel_part_key~ : String = "select.panel",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  on_select? : (String) -> Msg,
  on_select_cb? : (String) -> Unit,
  input? : MenuInput,
  extra_class~ : String = "",
  option_extra_class~ : String = "",
  option_testid_prefix~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let panel_cls = @skin.part_class(design, panel_part_key, extra=extra_class)
  let opt_text_cls = @skin.part_class(design, "select.optionText")
  let opt_sel_cls = @skin.part_class(design, "select.optionTextSelected")
  let opt_nodes : Array[@Ui.ViewNode[Msg, R]] = []
  // One icon moves every label along, so that they stay in line.
  let icons = options.iter().any(fn(o) { !o.separator && !o.icon.is_empty() })
  for opt in options {
    if opt.separator {
      opt_nodes.push(
        if opt.label.is_empty() {
          prim_separator(design~, extra_class="my-0.5")
        } else {
          @UiKitAuthoring.list_heading(opt.label, design~)
        },
      )
      continue
    }
    let (id, lbl) = (opt.id, opt.label)
    let is_dis = opt.disabled
    let is_sel = id == value || selected_values.contains(id)
    let is_hi = !highlighted.is_empty() && id == highlighted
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
      Some(option_testid_prefix + id)
    }
    let mut row = prim_styled_el(
      prim_tag_row_button,
      "select-option",
      @skin.part_class(
        design,
        "select.option",
        extra=option_extra_class +
          @UiKitAuthoring.menu_row_class(is_hi, !highlighted.is_empty()),
      ),
      role="option",
      state~,
      disabled=is_dis,
      testid?=opt_tid,
      key=id,
    ).attr("aria-selected", if is_sel { "true" } else { "false" })
    if is_hi {
      row = row.attr("data-highlighted", "true")
    }
    row = prim_with_mapped_click(row, is_dis, id, on_select, on_select_cb)
    row = with_menu_hover(row, input, id, is_dis).prop_bool(
      "reveal",
      is_hi && !(input is Some({ pointed: true, .. })),
    )
    let text : @Ui.ViewNode[Msg, R] = prim_styled_text(
      "select-option-text",
      if is_sel {
        opt_sel_cls
      } else {
        opt_text_cls
      },
      lbl,
    )
    let row_children : Array[@Ui.ViewNode[Msg, R]] = [
      if icons {
        prim_styled_el(
          prim_tag_hstack, "select-option-lead", "items-center gap-2",
        ).children([
          prim_styled_el(
            prim_tag_hstack, "select-option-icon", "w-3.5 h-3.5 shrink-0 items-center justify-center",
          ).children(
            match @UiKitAuthoring.item_icon(opt.icon) {
              Some(icon) => [icon]
              None => []
            },
          ),
          text,
        ])
      } else {
        text
      },
    ]
    if show_check && is_sel {
      row_children.push(
        @UiKitAuthoring.glyph_view(Check, color=palette.accent, stroke=2.5),
      )
    }
    opt_nodes.push(row.children(row_children))
  }
  with_menu_keys(
    prim_styled_el(
      prim_tag_vstack,
      "select-panel",
      panel_cls,
      role="listbox",
      state="open",
      testid?,
      key?,
    ),
    input,
  ).children(@UiKitAuthoring.menu_rows(opt_nodes))
}

///|
fn[Msg, R] prim_select(
  options : ArrayView[@spec.Item],
  palette~ : @skin.SemanticPalette,
  value~ : String = "",
  placeholder~ : String = "Select…",
  open~ : Bool = false,
  highlighted~ : String = "",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  disabled~ : Bool = false,
  on_toggle? : Msg,
  on_toggle_cb? : () -> Unit,
  on_select? : (String) -> Msg,
  on_select_cb? : (String) -> Unit,
  on_close_cb~ : () -> Unit,
  input? : MenuInput,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut selected_label = ""
  for opt in options {
    if !opt.separator && opt.id == value {
      selected_label = opt.label
      break
    }
  }
  let has_val = !selected_label.is_empty()
  let trig_node : @Ui.ViewNode[Msg, R] = prim_select_trigger(
    palette~,
    label=if has_val { selected_label } else { placeholder },
    has_value=has_val,
    open~,
    design~,
    disabled~,
    on_toggle?,
    on_toggle_cb?,
    input?,
    extra_class~,
    testid?=testid.map(fn(t) { t + "-trigger" }),
  )
  let wrapper_children : Array[@Ui.ViewNode[Msg, R]] = [trig_node]
  if open {
    // The list floats in the same popover host as Combobox / DatePicker: an
    // inline panel would grow the parent and push its siblings.
    let panel : @Ui.ViewNode[Msg, R] = prim_select_panel(
      options,
      palette~,
      value~,
      highlighted~,
      show_check=true,
      design~,
      on_select?,
      on_select_cb?,
      input?,
      testid?=testid.map(fn(t) { t + "-list" }),
    )
    wrapper_children.push(
      @Ui.ViewBuilder::make("ui:popover")
      .attr("data-slot", "select-popover")
      .prop_bool("open", true)
      .prop_str("placement", "bottom")
      .prop_str("align", "start")
      .prop_bool("grow_to_anchor", true)
      .prop_num("offset", 4.0)
      .on_ex("dismiss", fn(_) {
        on_close_cb()
        None
      })
      .on_ex("keydown", fn(ev) {
        if ev.key() == "Escape" {
          on_close_cb()
        }
        None
      })
      .children([panel]),
    )
  }
  prim_styled_el(prim_tag_vstack, "select-root", "relative", testid?, key?).children(
    wrapper_children,
  )
}

///|
/// Fill class for a `tone` ("" / "neutral" / "info": the skin's own fill).
fn prim_tone_fill_class(tone : String) -> String {
  match tone {
    "success" => "bg-success"
    "warning" => "bg-warning"
    "danger" => "bg-destructive"
    _ => ""
  }
}

///|
fn[Msg, R] prim_toast(
  title~ : String,
  body~ : String = "",
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  action? : @Ui.ViewNode[Msg, R],
  on_dismiss? : Msg,
  on_dismiss_cb? : () -> Unit,
  title_extra_class~ : String = "",
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let root_cls = @skin.part_class(design, "toast.root", extra=extra_class)
  let title_cls = @skin.part_class(
    design,
    "toast.title",
    extra=title_extra_class,
  )
  let body_cls = @skin.part_class(design, "toast.body")
  let parts : Array[@Ui.ViewNode[Msg, R]] = [
    prim_styled_text("toast-title", title_cls, title),
  ]
  if !body.is_empty() {
    parts.push(prim_styled_text("toast-body", body_cls, body))
  }
  match action {
    Some(act) => {
      parts.push(act)
      prim_styled_el(
        prim_tag_hstack,
        "toast-root",
        root_cls,
        role="status",
        testid?,
        key?,
      ).children(parts)
    }
    None => {
      let mut root = prim_styled_el(
        prim_tag_row_button,
        "toast-root",
        root_cls,
        role="status",
        testid?,
        key?,
      )
      root = prim_with_click(root, false, on_dismiss, on_dismiss_cb)
      root.children(parts)
    }
  }
}

///|
fn[Msg, R] prim_breadcrumb(
  items : ArrayView[(String, String)],
  hrefs~ : Map[String, String] = Map([]),
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  on_navigate? : (String) -> Msg,
  on_navigate_cb? : (String) -> Unit,
  separator_text~ : String = "/",
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let row_cls = @skin.part_class(design, "breadcrumb.row", extra=extra_class)
  let sep_cls = @skin.part_class(design, "breadcrumb.sep")
  let cur_cls = @skin.part_class(design, "breadcrumb.item.current")
  let idle_cls = @skin.part_class(design, "breadcrumb.item.idle")
  let cur_lbl = @skin.part_class(design, "breadcrumb.label.current")
  let idle_lbl = @skin.part_class(design, "breadcrumb.label.idle")
  let nodes : Array[@Ui.ViewNode[Msg, R]] = []
  let last = items.length() - 1
  for i = 0; i < items.length(); i = i + 1 {
    let (id, label) = items[i]
    if i > 0 {
      nodes.push(prim_styled_text("breadcrumb-sep", sep_cls, separator_text))
    }
    if i == last {
      nodes.push(
        prim_styled_el(prim_tag_hstack, "breadcrumb-current", cur_cls, key=id)
        .attr("aria-current", "page")
        .children([prim_styled_text("breadcrumb-label", cur_lbl, label)]),
      )
    } else {
      // An item with a real href is a semantic link (`<a>` on web, native
      // fallback elsewhere); otherwise a link-role button.
      let el = match hrefs.get(id) {
        Some(href) if is_real_href(href) =>
          prim_styled_el(prim_tag_link, "breadcrumb-item", idle_cls, key=id).attr(
            "href", href,
          )
        _ =>
          prim_styled_el(
            prim_tag_row_button,
            "breadcrumb-item",
            idle_cls,
            role="link",
            key=id,
          )
      }
      let btn = prim_with_mapped_click(
        el, false, id, on_navigate, on_navigate_cb,
      )
      nodes.push(
        btn.children([prim_styled_text("breadcrumb-label", idle_lbl, label)]),
      )
    }
  }
  prim_styled_el(
    prim_tag_hstack,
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
fn[Msg, R] prim_empty_state(
  title~ : String,
  detail~ : String = "",
  icon? : @Ui.ViewNode[Msg, R],
  action? : @Ui.ViewNode[Msg, R],
  design~ : @tw.DesignSystemSpec = @skin.default_design(),
  extra_class~ : String = "",
  title_extra_class~ : String = "",
  detail_extra_class~ : String = "",
  testid? : String,
  title_testid? : String,
  detail_testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let root_cls = @skin.part_class(design, "empty.root", extra=extra_class)
  let title_cls = @skin.part_class(
    design,
    "empty.title",
    extra=title_extra_class,
  )
  let detail_cls = @skin.part_class(
    design,
    "empty.detail",
    extra=detail_extra_class,
  )
  let items : Array[@Ui.ViewNode[Msg, R]] = []
  match icon {
    Some(ic) => items.push(ic)
    None => ()
  }
  items.push(
    prim_styled_text("empty-title", title_cls, title, testid?=title_testid),
  )
  if !detail.is_empty() {
    items.push(
      prim_styled_text(
        "empty-detail",
        detail_cls,
        detail,
        testid?=detail_testid,
      ),
    )
  }
  match action {
    Some(a) => items.push(a)
    None => ()
  }
  prim_styled_el(
    prim_tag_vstack,
    "empty-root",
    root_cls,
    role="status",
    testid?,
    key?,
  ).children(items)
}
