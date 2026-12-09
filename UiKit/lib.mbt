///|
/// Unified public facade and portable `@Ui.ViewNode` component kit (`opraying/ui-kit/UiKit`).
/// Components are 100% driven by `DesignSystemSpec` + `UiKitRecipes` semantic Tailwind classes
/// (zero hardcoded RGB) and emit `UiKitSpec`-aligned `data-slot`, `data-state`, and ARIA roles.

///|
pub using @recipes {
  type KitPreset,
  kit_all_presets,
  kit_default_parts,
  kit_shadcn_parts,
  kit_eightbit_parts,
  kit_design_system,
  kit_design_system_by_name,
  part_class,
}

///|
pub using @spec {
  type ValueType,
  type PropSpec,
  type EventSpec,
  type SlotSpec,
  type ComponentMeta,
  type ComponentSpec,
  type ActionSource,
  type AgentNodeSnapshot,
  type AgentActionResult,
  type AgentTarget,
  type AgentRegistry,
  type NativeWidgetKind,
  STATE_NONE,
  STATE_DISABLED,
  STATE_CHECKED,
  STATE_INDETERMINATE,
  STATE_SELECTED,
  STATE_FOCUSED,
  STATE_FOCUS_WITHIN,
  STATE_FOCUS_VISIBLE,
  STATE_HOVERED,
  STATE_PRESSED,
  STATE_EXPANDED,
  STATE_HIGHLIGHTED,
  state_mask_to_data_attrs,
  core_component_specs,
  all_component_specs,
  find_component_spec,
  component_catalog_json,
}

///|
pub using @behaviors {
  type TableAxis,
  type TableColumns,
  type TableSelection,
  type ComboboxState,
  type CommandPaletteState,
  type DockPanelState,
  type MenuAimState,
  type OtpState,
  type SelectState,
  type SidebarShellState,
  type SplitNode,
  type TooltipGroup,
  type TreeFlat,
  type OverlayKind,
  type OpenChangeReason,
  type OpenTransition,
  type OpenState,
  type PresencePhase,
  type PresenceState,
  type OverlaySide,
  type OverlayAlign,
  type OverlayRect,
  type OverlayPlacement,
  type RovingOrientation,
  type RovingItem,
  type RovingFocus,
  type TypeaheadItem,
  type TypeaheadState,
  type KeyWhen,
  type KeyEnv,
  type KeyEvent,
  type KeyStroke,
  type VirtualListModel,
  overlay_place,
  place_overlay,
}

///|
/// Return the semantic version string of `opraying/ui-kit`.
pub fn version() -> String {
  "0.2.0"
}

///|
fn[Msg, R] styled_el(
  tag : String,
  slot : String,
  cls : String,
  role~ : String = "",
  state~ : String = "",
  key? : String,
) -> @ui.ViewBuilder[Msg, R] {
  let mut b = @ui.ViewBuilder::make(tag)
    .attr("data-slot", slot)
    .class_name(cls)
    .prop_str("class", cls)
  if !role.is_empty() {
    b = b.attr("role", role)
  }
  if !state.is_empty() {
    b = b.attr("data-state", state)
  }
  match key {
    Some(k) => b = b.key(k)
    None => ()
  }
  b
}

///|
/// Portable styled Button (`variant`: `"primary"|"secondary"|"outline"|"ghost"|"danger"`,
/// `size`: `"sm"|"md"|"lg"`).
pub fn[Msg, R] button(
  label : String,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  variant~ : String = "primary",
  size~ : String = "md",
  disabled~ : Bool = false,
  on_press? : Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(
    design,
    "button.root.\{variant}.\{size}",
    extra=extra_class,
  )
  let label_key = if size == "lg" {
    "button.label.\{variant}.lg"
  } else {
    "button.label.\{variant}"
  }
  let label_cls = part_class(design, label_key)
  let mut b = styled_el(
    "button",
    "button-root",
    root_cls,
    role="button",
    state=if disabled { "disabled" } else { "idle" },
    key?,
  ).bool_attr("disabled", disabled)
  if !disabled {
    match on_press {
      Some(msg) => b = b.on_click(msg)
      None => ()
    }
  }
  b.children([styled_el("span", "button-label", label_cls).text_child(label)])
}

///|
/// Portable styled Badge (`tone`: `"neutral"|"info"|"success"|"warning"|"destructive"|"secondary"|"outline"`).
pub fn[Msg, R] badge(
  label : String,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  tone~ : String = "neutral",
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "badge.root.\{tone}", extra=extra_class)
  let label_cls = part_class(design, "badge.label.\{tone}")
  styled_el("span", "badge-root", root_cls, role="status", key?).children([
    styled_el("span", "badge-label", label_cls).text_child(label),
  ])
}

///|
/// Portable styled Card surface with optional title and detail subtitle.
pub fn[Msg, R] card(
  children : ArrayView[@ui.ViewNode[Msg, R]],
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  title~ : String = "",
  detail~ : String = "",
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "card.root", extra=extra_class)
  let items : Array[@ui.ViewNode[Msg, R]] = []
  if !title.is_empty() {
    let title_cls = part_class(design, "card.title")
    items.push(styled_el("div", "card-title", title_cls).text_child(title))
  }
  if !detail.is_empty() {
    let detail_cls = part_class(design, "card.description")
    items.push(
      styled_el("div", "card-description", detail_cls).text_child(detail),
    )
  }
  for child in children {
    items.push(child)
  }
  styled_el("section", "card-root", root_cls, role="region", key?).children(
    items,
  )
}

///|
/// Portable styled Switch toggle.
pub fn[Msg, R] switch_toggle(
  checked~ : Bool,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  disabled~ : Bool = false,
  label~ : String = "",
  on_toggle? : Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let track_cls = part_class(design, "switch.track", extra=extra_class)
  let thumb_cls = part_class(design, "switch.thumb")
  let state = if checked { "checked" } else { "unchecked" }
  let mut b = styled_el(
      "button",
      "switch-track",
      track_cls,
      role="switch",
      state~,
      key?,
    )
    .attr("aria-checked", if checked { "true" } else { "false" })
    .bool_attr("disabled", disabled)
  if !label.is_empty() {
    b = b.attr("aria-label", label)
  }
  if !disabled {
    match on_toggle {
      Some(msg) => b = b.on_click(msg)
      None => ()
    }
  }
  b.children([styled_el("span", "switch-thumb", thumb_cls, state~).to_node()])
}

///|
/// Portable styled Checkbox with label.
pub fn[Msg, R] checkbox(
  checked~ : Bool,
  label~ : String,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  disabled~ : Bool = false,
  on_toggle? : Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let box_cls = part_class(design, "checkbox.indicator", extra=extra_class)
  let label_cls = part_class(design, "label.regular.label.sm")
  let state = if checked { "checked" } else { "unchecked" }
  let mut b = styled_el(
      "button",
      "checkbox-indicator",
      box_cls,
      role="checkbox",
      state~,
      key?,
    )
    .attr("aria-checked", if checked { "true" } else { "false" })
    .bool_attr("disabled", disabled)
  if !disabled {
    match on_toggle {
      Some(msg) => b = b.on_click(msg)
      None => ()
    }
  }
  b.children([styled_el("span", "checkbox-label", label_cls).text_child(label)])
}

///|
/// Portable styled Tabs strip (`items`: `(id, label)` pairs).
pub fn[Msg, R] tabs(
  items : ArrayView[(String, String)],
  active~ : String,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  on_select? : (String) -> Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let list_cls = part_class(design, "tabs.track", extra=extra_class)
  let tab_cls = part_class(design, "tab.root")
  let label_cls = part_class(design, "tab.label")
  let triggers : Array[@ui.ViewNode[Msg, R]] = []
  for item in items {
    let (id, label) = item
    let selected = id == active
    let state = if selected { "selected" } else { "idle" }
    let mut t = styled_el(
      "button",
      "tab-trigger",
      tab_cls,
      role="tab",
      state~,
      key=id,
    ).attr("aria-selected", if selected { "true" } else { "false" })
    match on_select {
      Some(f) => t = t.on_click(f(id))
      None => ()
    }
    triggers.push(
      t.children([styled_el("span", "tab-label", label_cls).text_child(label)]),
    )
  }
  styled_el("div", "tabs-track", list_cls, role="tablist", key?).children(
    triggers,
  )
}
