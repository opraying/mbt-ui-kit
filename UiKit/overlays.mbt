///|
/// Tier 2 Compound Overlays & Navigation (`accordion`, `dialog`, `sheet`,
/// `popover`, `tooltip`, `menu`, `select`, `toast`, `toast_region`).
/// Integrates `PresencePhase` (`data-starting`/`data-ending`) and ARIA active-descendant states.

///|
fn[Msg, R] apply_presence_attrs(
  b : @ui.ViewBuilder[Msg, R],
  phase : @behaviors.PresencePhase,
) -> @ui.ViewBuilder[Msg, R] {
  let mut out = b
  match phase {
    Starting => out = out.attr("data-starting", "true")
    Ending => out = out.attr("data-ending", "true")
    _ => ()
  }
  out
}

///|
/// Accordion item specification (`id`, `title`, `body`, `open`).
pub(all) struct AccordionItem[Msg, R] {
  id : String
  title : String
  open : Bool
  body : @ui.ViewNode[Msg, R]
}

///|
/// Portable Accordion compound component.
pub fn[Msg, R] accordion(
  items : ArrayView[AccordionItem[Msg, R]],
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  on_toggle? : (String) -> Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "accordion.root", extra=extra_class)
  let item_cls = part_class(design, "accordion.item")
  let trig_cls = part_class(design, "accordion.trigger")
  let title_cls = part_class(design, "accordion.title")
  let mark_cls = part_class(design, "accordion.mark")
  let content_cls = part_class(design, "accordion.content")
  let body_cls = part_class(design, "accordion.body")
  let nodes : Array[@ui.ViewNode[Msg, R]] = []
  for item in items {
    let state = if item.open { "open" } else { "closed" }
    let mut trig = styled_el(
      "button",
      "accordion-trigger",
      trig_cls,
      role="button",
      state~,
    ).attr("aria-expanded", if item.open { "true" } else { "false" })
    match on_toggle {
      Some(f) => trig = trig.on_click(f(item.id))
      None => ()
    }
    let children : Array[@ui.ViewNode[Msg, R]] = [
      trig.children([
        styled_el("span", "accordion-title", title_cls).text_child(item.title),
        styled_el("span", "accordion-mark", mark_cls).text_child(
          if item.open {
            "−"
          } else {
            "+"
          },
        ),
      ]),
    ]
    if item.open {
      children.push(
        styled_el("div", "accordion-content", content_cls, state="open").children([
            styled_el("div", "accordion-body", body_cls).children([item.body]),
          ],
        ),
      )
    }
    nodes.push(
      styled_el("div", "accordion-item", item_cls, state~, key=item.id).children(
        children,
      ),
    )
  }
  styled_el("div", "accordion-root", root_cls, role="region", key?).children(
    nodes,
  )
}

///|
/// Modal Dialog overlay with backdrop, `PresencePhase` hooks, and dismiss click on backdrop.
pub fn[Msg, R] dialog(
  children : ArrayView[@ui.ViewNode[Msg, R]],
  open~ : Bool,
  phase? : @behaviors.PresencePhase,
  title~ : String = "",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  on_dismiss? : Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let eff_phase = match phase {
    Some(p) => p
    None => if open { @behaviors.PresencePhase::Open } else { Closed }
  }
  if eff_phase == Closed {
    return @ui.ViewNode::empty()
  }
  let state = match eff_phase {
    Starting | Open => "open"
    Ending | Closed => "closed"
  }
  let backdrop_cls = part_class(design, "dialog.backdrop")
  let panel_cls = part_class(design, "dialog.panel", extra=extra_class)
  let mut backdrop = apply_presence_attrs(
    styled_el("div", "dialog-backdrop", backdrop_cls, state~, key?),
    eff_phase,
  )
  match on_dismiss {
    Some(msg) => backdrop = backdrop.on_click(msg)
    None => ()
  }
  let body : Array[@ui.ViewNode[Msg, R]] = []
  if !title.is_empty() {
    let title_cls = part_class(design, "card.title")
    body.push(styled_el("h2", "dialog-title", title_cls).text_child(title))
  }
  for child in children {
    body.push(child)
  }
  let panel = apply_presence_attrs(
    styled_el("div", "dialog-panel", panel_cls, role="dialog", state~).attr(
      "aria-modal", "true",
    ),
    eff_phase,
  ).children(body)
  backdrop.children([panel])
}

///|
/// Edge Sheet overlay (`side`: `"top"|"bottom"|"left"|"right"`).
pub fn[Msg, R] sheet(
  children : ArrayView[@ui.ViewNode[Msg, R]],
  open~ : Bool,
  side~ : String = "right",
  phase? : @behaviors.PresencePhase,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  on_dismiss? : Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let eff_phase = match phase {
    Some(p) => p
    None => if open { @behaviors.PresencePhase::Open } else { Closed }
  }
  if eff_phase == Closed {
    return @ui.ViewNode::empty()
  }
  let state = match eff_phase {
    Starting | Open => "open"
    Ending | Closed => "closed"
  }
  let backdrop_cls = part_class(design, "sheet.backdrop")
  let panel_cls = part_class(design, "sheet.panel", extra=extra_class)
  let mut backdrop = apply_presence_attrs(
    styled_el("div", "sheet-backdrop", backdrop_cls, state~, key?),
    eff_phase,
  )
  match on_dismiss {
    Some(msg) => backdrop = backdrop.on_click(msg)
    None => ()
  }
  let panel = apply_presence_attrs(
    styled_el("div", "sheet-panel", panel_cls, role="dialog", state~)
    .attr("aria-modal", "true")
    .attr("data-side", side),
    eff_phase,
  ).children(children)
  backdrop.children([panel])
}

///|
/// Anchored Popover panel.
pub fn[Msg, R] popover(
  children : ArrayView[@ui.ViewNode[Msg, R]],
  open~ : Bool,
  phase? : @behaviors.PresencePhase,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let eff_phase = match phase {
    Some(p) => p
    None => if open { @behaviors.PresencePhase::Open } else { Closed }
  }
  if eff_phase == Closed {
    return @ui.ViewNode::empty()
  }
  let state = match eff_phase {
    Starting | Open => "open"
    Ending | Closed => "closed"
  }
  let cls = part_class(design, "popover.panel", extra=extra_class)
  apply_presence_attrs(
    styled_el("div", "popover-panel", cls, role="dialog", state~, key?),
    eff_phase,
  ).children(children)
}

///|
/// Tooltip hint panel.
pub fn[Msg, R] tooltip(
  text : String,
  open~ : Bool = true,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  if !open {
    return @ui.ViewNode::empty()
  }
  let panel_cls = part_class(design, "tooltip.panel", extra=extra_class)
  let lbl_cls = part_class(design, "tooltip.label")
  styled_el(
    "div",
    "tooltip-panel",
    panel_cls,
    role="tooltip",
    state="open",
    key?,
  ).children([styled_el("span", "tooltip-label", lbl_cls).text_child(text)])
}

///|
/// Menu item descriptor (`id`, `label`, `disabled`, `shortcut`).
pub(all) struct MenuItemSpec {
  id : String
  label : String
  disabled : Bool
  shortcut : String
}

///|
pub fn MenuItemSpec::new(
  id : String,
  label : String,
  disabled~ : Bool = false,
  shortcut~ : String = "",
) -> MenuItemSpec {
  { id, label, disabled, shortcut, }
}

///|
/// Portable Menu popup (`highlighted` drives ARIA active-descendant `data-highlighted`).
pub fn[Msg, R] menu(
  items : ArrayView[MenuItemSpec],
  open~ : Bool = true,
  highlighted~ : String = "",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  on_select? : (String) -> Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  if !open {
    return @ui.ViewNode::empty()
  }
  let panel_cls = part_class(design, "menu.panel", extra=extra_class)
  let item_cls = part_class(design, "menu.item")
  let lbl_cls = part_class(design, "menu.itemLabel")
  let rows : Array[@ui.ViewNode[Msg, R]] = []
  for item in items {
    let is_hi = !highlighted.is_empty() && item.id == highlighted
    let state = if item.disabled {
      "disabled"
    } else if is_hi {
      "highlighted"
    } else {
      "idle"
    }
    let mut row = styled_el(
      "button",
      "menu-item",
      item_cls,
      role="menuitem",
      state~,
      key=item.id,
    ).bool_attr("disabled", item.disabled)
    if is_hi {
      row = row.attr("data-highlighted", "true")
    }
    if !item.disabled {
      match on_select {
        Some(f) => row = row.on_click(f(item.id))
        None => ()
      }
    }
    let parts : Array[@ui.ViewNode[Msg, R]] = [
      styled_el("span", "menu-item-label", lbl_cls).text_child(item.label),
    ]
    if !item.shortcut.is_empty() {
      parts.push(kbd(item.shortcut, design~))
    }
    rows.push(row.children(parts))
  }
  styled_el("div", "menu-panel", panel_cls, role="menu", state="open", key?).children(
    rows,
  )
}

///|
/// Portable Select trigger + optional dropdown listbox (`options`: `(value, label)` pairs).
pub fn[Msg, R] select(
  options : ArrayView[(String, String)],
  value~ : String = "",
  placeholder~ : String = "Select…",
  open~ : Bool = false,
  highlighted~ : String = "",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  disabled~ : Bool = false,
  on_toggle? : Msg,
  on_select? : (String) -> Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let mut selected_label = ""
  for opt in options {
    if opt.0 == value {
      selected_label = opt.1
      break
    }
  }
  let has_val = !selected_label.is_empty()
  let trig_cls = part_class(design, "select.trigger", extra=extra_class)
  let text_cls = part_class(
    design,
    if has_val {
      "select.triggerText"
    } else {
      "select.triggerTextPlaceholder"
    },
  )
  let mut trig = styled_el(
      "button",
      "select-trigger",
      trig_cls,
      role="combobox",
      state=if open { "open" } else { "closed" },
    )
    .attr("aria-expanded", if open { "true" } else { "false" })
    .bool_attr("disabled", disabled)
  if !disabled {
    match on_toggle {
      Some(msg) => trig = trig.on_click(msg)
      None => ()
    }
  }
  let trig_node = trig.children([
    styled_el("span", "select-trigger-text", text_cls).text_child(
      if has_val {
        selected_label
      } else {
        placeholder
      },
    ),
  ])
  let wrapper_children : Array[@ui.ViewNode[Msg, R]] = [trig_node]
  if open {
    let panel_cls = part_class(design, "select.panel")
    let opt_cls = part_class(design, "select.option")
    let opt_text_cls = part_class(design, "select.optionText")
    let opt_sel_cls = part_class(design, "select.optionTextSelected")
    let opt_nodes : Array[@ui.ViewNode[Msg, R]] = []
    for opt in options {
      let (id, lbl) = opt
      let is_sel = id == value
      let is_hi = !highlighted.is_empty() && id == highlighted
      let state = if is_sel {
        "selected"
      } else if is_hi {
        "highlighted"
      } else {
        "idle"
      }
      let mut row = styled_el(
        "button",
        "select-option",
        opt_cls,
        role="option",
        state~,
        key=id,
      ).attr("aria-selected", if is_sel { "true" } else { "false" })
      if is_hi {
        row = row.attr("data-highlighted", "true")
      }
      match on_select {
        Some(f) => row = row.on_click(f(id))
        None => ()
      }
      opt_nodes.push(
        row.children([
          styled_el(
            "span",
            "select-option-text",
            if is_sel {
              opt_sel_cls
            } else {
              opt_text_cls
            },
          ).text_child(lbl),
        ]),
      )
    }
    wrapper_children.push(
      styled_el("div", "select-panel", panel_cls, role="listbox", state="open").children(
        opt_nodes,
      ),
    )
  }
  styled_el("div", "select-root", "relative", key?).children(wrapper_children)
}

///|
/// Single Toast notification card.
pub fn[Msg, R] toast(
  title~ : String,
  body~ : String = "",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  on_dismiss? : Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "toast.root", extra=extra_class)
  let title_cls = part_class(design, "toast.title")
  let body_cls = part_class(design, "toast.body")
  let parts : Array[@ui.ViewNode[Msg, R]] = [
    styled_el("div", "toast-title", title_cls).text_child(title),
  ]
  if !body.is_empty() {
    parts.push(styled_el("div", "toast-body", body_cls).text_child(body))
  }
  let mut root = styled_el("div", "toast-root", root_cls, role="status", key?)
  match on_dismiss {
    Some(msg) => root = root.on_click(msg)
    None => ()
  }
  root.children(parts)
}

///|
/// Positioned Toast viewport container (`placement`: `"top"|"bottom"|"top-start"|"top-end"|"bottom-start"|"bottom-end"`).
pub fn[Msg, R] toast_region(
  toasts : ArrayView[@ui.ViewNode[Msg, R]],
  placement~ : String = "bottom-end",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let cls = part_class(design, "toast.region.\{placement}", extra=extra_class)
  styled_el("div", "toast-region", cls, role="region", key?)
  .attr("aria-live", "polite")
  .children(toasts)
}
