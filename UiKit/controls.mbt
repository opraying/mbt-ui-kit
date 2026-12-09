///|
/// Tier 1 Form & Input Controls (`input`, `textarea`, `field`, `slider`,
/// `progress`, `radio_group`, `toggle_group`) — 100% DesignSystemSpec + semantic Tailwind.

///|
/// Single-line text input (`input_type`: `"text"|"search"|"password"|"email"|"number"`).
pub fn[Msg, R] input(
  value~ : String = "",
  placeholder~ : String = "",
  input_type~ : String = "text",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  disabled~ : Bool = false,
  on_input? : (String) -> Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let cls = part_class(design, "input.root", extra=extra_class)
  let mut b = styled_el(
      "input",
      "input-root",
      cls,
      role="textbox",
      state=if disabled { "disabled" } else { "idle" },
      key?,
    )
    .attr("type", input_type)
    .attr("value", value)
    .prop_str("value", value)
    .bool_attr("disabled", disabled)
  if !placeholder.is_empty() {
    b = b.attr("placeholder", placeholder).prop_str("placeholder", placeholder)
  }
  if !disabled {
    match on_input {
      Some(f) => b = b.on_input(f)
      None => ()
    }
  }
  b.to_node()
}

///|
/// Multi-line text area (`field.multi`).
pub fn[Msg, R] textarea(
  value~ : String = "",
  placeholder~ : String = "",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  disabled~ : Bool = false,
  on_input? : (String) -> Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let cls = part_class(design, "field.multi", extra=extra_class)
  let mut b = styled_el(
      "textarea",
      "textarea-root",
      cls,
      role="textbox",
      state=if disabled { "disabled" } else { "idle" },
      key?,
    )
    .prop_str("value", value)
    .bool_attr("disabled", disabled)
  if !placeholder.is_empty() {
    b = b.attr("placeholder", placeholder).prop_str("placeholder", placeholder)
  }
  if !disabled {
    match on_input {
      Some(f) => b = b.on_input(f)
      None => ()
    }
  }
  b.text_child(value)
}

///|
/// Form field wrapper combining label, control slot, and optional hint/error text.
pub fn[Msg, R] field(
  control : @ui.ViewNode[Msg, R],
  label~ : String = "",
  hint~ : String = "",
  error~ : String = "",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "field.column", extra=extra_class)
  let items : Array[@ui.ViewNode[Msg, R]] = []
  if !label.is_empty() {
    let lbl_cls = part_class(design, "label.bold.label.xs")
    items.push(styled_el("label", "field-label", lbl_cls).text_child(label))
  }
  items.push(control)
  if !error.is_empty() {
    let err_cls = part_class(design, "label.regular.danger.xs")
    items.push(
      styled_el("span", "field-error", err_cls, role="alert").text_child(error),
    )
  } else if !hint.is_empty() {
    let hint_cls = part_class(design, "label.regular.muted.xs")
    items.push(styled_el("span", "field-hint", hint_cls).text_child(hint))
  }
  styled_el("div", "field-root", root_cls, role="group", key?).children(items)
}

///|
fn clamp_unit(v : Double) -> Double {
  if v < 0.0 {
    0.0
  } else if v > 1.0 {
    1.0
  } else {
    v
  }
}

///|
/// Portable Slider (`value` in `[min, max]`, emits percentage fill + ARIA slider attrs).
pub fn[Msg, R] slider(
  value~ : Double,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  disabled~ : Bool = false,
  label~ : String = "",
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let span = if max > min { max - min } else { 1.0 }
  let ratio = clamp_unit((value - min) / span)
  let pct = (ratio * 100.0).round().to_int()
  let root_cls = part_class(design, "slider.root", extra=extra_class)
  let track_cls = part_class(design, "slider.track")
  let ind_cls = part_class(design, "slider.indicator")
  let range_cls = part_class(design, "slider.range")
  let thumb_cls = part_class(design, "slider.thumb")
  let mut root = styled_el(
      "div",
      "slider-root",
      root_cls,
      role="slider",
      state=if disabled { "disabled" } else { "idle" },
      key?,
    )
    .attr("aria-valuemin", min.to_string())
    .attr("aria-valuemax", max.to_string())
    .attr("aria-valuenow", value.to_string())
    .prop_num("value", ratio)
  if !label.is_empty() {
    root = root.attr("aria-label", label)
  }
  let fill = styled_el("div", "slider-range", range_cls)
    .style("width: \{pct}%")
    .to_node()
  let thumb = styled_el("div", "slider-thumb", thumb_cls).to_node()
  let ind = styled_el("div", "slider-indicator", ind_cls).children([fill, thumb])
  let track = styled_el("div", "slider-track", track_cls).children([ind])
  root.children([track])
}

///|
/// Portable Progress bar (determinate `[0.0, 1.0]` or `indeterminate`).
pub fn[Msg, R] progress(
  value~ : Double = 0.0,
  indeterminate~ : Bool = false,
  label~ : String = "",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let ratio = clamp_unit(value)
  let pct = (ratio * 100.0).round().to_int()
  let root_cls = part_class(design, "progress.root", extra=extra_class)
  let track_cls = part_class(design, "progress.track")
  let ind_key = if indeterminate {
    "progress.indicatorIndeterminate"
  } else {
    "progress.indicator"
  }
  let ind_cls = part_class(design, ind_key)
  let mut ind = styled_el("div", "progress-indicator", ind_cls)
  if !indeterminate {
    ind = ind.style("width: \{pct}%")
  }
  let items : Array[@ui.ViewNode[Msg, R]] = []
  if !label.is_empty() {
    let lbl_cls = part_class(design, "progress.label")
    items.push(styled_el("span", "progress-label", lbl_cls).text_child(label))
  }
  items.push(
    styled_el("div", "progress-track", track_cls).children([ind.to_node()]),
  )
  let mut root = styled_el(
      "div",
      "progress-root",
      root_cls,
      role="progressbar",
      state=if indeterminate { "indeterminate" } else { "determinate" },
      key?,
    )
    .attr("aria-valuemin", "0")
    .attr("aria-valuemax", "100")
  if !indeterminate {
    root = root.attr("aria-valuenow", pct.to_string())
  }
  root.children(items)
}

///|
/// Portable RadioGroup (`items`: `(value, label)` pairs).
pub fn[Msg, R] radio_group(
  items : ArrayView[(String, String)],
  value~ : String,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  disabled~ : Bool = false,
  on_change? : (String) -> Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "radio.root", extra=extra_class)
  let opt_cls = part_class(design, "radio.option")
  let ctrl_cls = part_class(design, "radio.control")
  let lbl_cls = part_class(design, "label.regular.label.sm")
  let rows : Array[@ui.ViewNode[Msg, R]] = []
  for item in items {
    let (id, label) = item
    let checked = id == value
    let state = if checked { "checked" } else { "unchecked" }
    let mut btn = styled_el(
        "button",
        "radio-control",
        ctrl_cls,
        role="radio",
        state~,
        key=id,
      )
      .attr("aria-checked", if checked { "true" } else { "false" })
      .bool_attr("disabled", disabled)
    if !disabled {
      match on_change {
        Some(f) => btn = btn.on_click(f(id))
        None => ()
      }
    }
    rows.push(
      styled_el("div", "radio-option", opt_cls, key="opt-\{id}").children([
        btn.to_node(),
        styled_el("span", "radio-label", lbl_cls).text_child(label),
      ]),
    )
  }
  styled_el("div", "radio-root", root_cls, role="radiogroup", key?).children(
    rows,
  )
}

///|
/// Portable ToggleGroup (`items`: `(id, label)` pairs; active item renders with primary emphasis).
pub fn[Msg, R] toggle_group(
  items : ArrayView[(String, String)],
  active~ : String,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  disabled~ : Bool = false,
  on_toggle? : (String) -> Msg,
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let row_cls = part_class(design, "toggle.row", extra=extra_class)
  let children : Array[@ui.ViewNode[Msg, R]] = []
  for item in items {
    let (id, label) = item
    let selected = id == active
    let variant = if selected { "primary" } else { "secondary" }
    let root_cls = part_class(design, "button.root.\{variant}.sm")
    let lbl_cls = part_class(design, "button.label.\{variant}")
    let mut b = styled_el(
        "button",
        "toggle-item",
        root_cls,
        role="button",
        state=if selected { "selected" } else { "idle" },
        key=id,
      )
      .attr("aria-pressed", if selected { "true" } else { "false" })
      .bool_attr("disabled", disabled)
    if !disabled {
      match on_toggle {
        Some(f) => b = b.on_click(f(id))
        None => ()
      }
    }
    children.push(
      b.children([styled_el("span", "toggle-label", lbl_cls).text_child(label)]),
    )
  }
  styled_el("div", "toggle-row", row_cls, role="group", key?).children(children)
}
