///|
/// Controlled form & choice typed registry entries (Phase B): `Checkbox`,
/// `RadioGroup`, `TextArea`, `ToggleGroup`, and `Pagination`. All five are
/// pure data/signal entries with `cache_view=true` and read latest callbacks
/// through `props_of()` inside every event handler.

///|
fn parse_agent_bool(payload : Json) -> Bool? {
  match payload {
    True => Some(true)
    False => Some(false)
    String(s) =>
      match s.trim().to_lower() {
        "true" | "1" | "on" | "yes" => Some(true)
        "false" | "0" | "off" | "no" => Some(false)
        _ => None
      }
    _ => None
  }
}

///|
fn parse_agent_int(payload : Json) -> Int32? {
  match payload {
    Number(n, ..) => Some(n.to_int())
    String(s) => {
      let mut res = 0
      let mut saw = false
      for ch in s.trim() {
        if ch >= '0' && ch <= '9' {
          res = res * 10 + (ch.to_int() - '0'.to_int())
          saw = true
        } else {
          return None
        }
      }
      if saw {
        Some(res)
      } else {
        None
      }
    }
    _ => None
  }
}

///|
fn same_str_array(a : Array[String], b : Array[String]) -> Bool {
  if a.length() != b.length() {
    return false
  }
  for i in 0..<a.length() {
    if a[i] != b[i] {
      return false
    }
  }
  true
}

// =============================================================================
// Checkbox
// =============================================================================

///|
pub(all) struct CheckboxProps {
  label : String
  accessibility_label : String
  checked : @Ui.Bind[Bool]?
  initial : Bool
  disabled : Bool
  on_change : ((Bool) -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let checkbox_props_key : @Ui.SlotKey[CheckboxProps] = @Ui.SlotKey::new()

///|
fn checkbox_props_eq(a : CheckboxProps, b : CheckboxProps) -> Bool {
  a.label == b.label &&
  a.accessibility_label == b.accessibility_label &&
  same_bind(a.checked, b.checked) &&
  a.initial == b.initial &&
  a.disabled == b.disabled &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn checkbox_cur(
  props_of : () -> CheckboxProps,
  internal : @Reactive.Signal[Bool],
) -> Bool {
  let p = props_of()
  bound(p.checked, internal).peek()
}

///|
fn checkbox_apply(
  props_of : () -> CheckboxProps,
  internal : @Reactive.Signal[Bool],
  next : Bool,
) -> Bool {
  let p = props_of()
  if p.disabled {
    return checkbox_cur(props_of, internal)
  }
  bound(p.checked, internal).set(next)
  match p.on_change {
    Some(cb) => cb(next)
    None => ()
  }
  next
}

///|
/// Agent hooks shared by both `Checkbox` realizations (one channel).
fn checkbox_agent_hooks(
  props_of : () -> CheckboxProps,
  internal : @Reactive.Signal[Bool],
) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      Map([
        ("checked", Json::boolean(checkbox_cur(props_of, internal))),
        ("disabled", Json::boolean(p.disabled)),
        ("label", Json::string(p.label)),
      ])
    },
    invoke=fn(action, payload, _source) {
      let p = props_of()
      if p.disabled {
        return Denied("Checkbox is disabled")
      }
      match action {
        "toggle" => {
          let next = checkbox_apply(
            props_of,
            internal,
            !checkbox_cur(props_of, internal),
          )
          Ok(Json::string(next.to_string()))
        }
        "set_checked" =>
          match parse_agent_bool(payload) {
            Some(v) => {
              let next = checkbox_apply(props_of, internal, v)
              Ok(Json::string(next.to_string()))
            }
            None =>
              InvalidAction(
                "set_checked expects boolean arg, got: " + payload.stringify(),
              )
          }
        _ => InvalidAction("unsupported Checkbox action: " + action)
      }
    },
  )
}

///|
fn checkbox_setup(
  _env : KitEnv,
  props_of : () -> CheckboxProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, CheckboxProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal = @Reactive.Graph::default_graph().signal(props_of().initial)
  registrar.register(checkbox_agent_hooks(props_of, internal))
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let cur = bound(p.checked, internal).get()
    let state = if cur { "checked" } else { "unchecked" }
    let eff_id = eff_testid(p.id, p.testid)
    let tid = if eff_id.is_empty() { None } else { Some(eff_id) }
    let extra = if p.extra_class.is_empty() { "w-fit" } else { p.extra_class }
    let root_cls = @skin.part_class(design, "checkbox.root", extra~)
    let box_cls = @skin.part_class(design, "checkbox.indicator")
    let lbl_cls = @skin.part_class(design, "label.regular.label.sm")
    let mut b = slot_el(
      "ui:row_button",
      "checkbox-root",
      root_cls,
      role="checkbox",
      state~,
      disabled=p.disabled,
      checked=cur,
      testid?=tid,
    ).attr("aria-checked", if cur { "true" } else { "false" })
    if !p.disabled {
      b = b.on_ex("click", fn(_) {
        ignore(
          checkbox_apply(props_of, internal, !checkbox_cur(props_of, internal)),
        )
        None
      })
    }
    let ind_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = if cur {
      [glyph_view(Check, color=env.palette().on_accent, size=12, stroke=3.5)]
    } else {
      []
    }
    let ind = slot_el(
      "ui:hstack",
      "checkbox-indicator",
      box_cls,
      state~,
      disabled=p.disabled,
      checked=cur,
    ).children(ind_kids)
    if p.accessibility_label != "" {
      b = b.attr("aria-label", p.accessibility_label)
    }
    if p.label == "" {
      return b.children([ind])
    }
    let lbl = slot_el("ui:label", "checkbox-label", lbl_cls)
      .prop_str("text", p.label)
      .text_child(p.label)
    b.children([ind, lbl])
  }
}

///|
/// `Checkbox` setup (System): the native `ui:checkbox` element (NSButton

///|
/// The `Checkbox` component definition (Styled).
pub fn checkbox_def() -> ComponentDef[CheckboxProps] {
  define_component_with_key(
    @spec.checkbox_spec(),
    checkbox_setup,
    checkbox_props_key,
    props_eq=checkbox_props_eq,
    cache_view=true,
  )
}

///|
/// Render a styled `Checkbox`. `checked` binds the value
/// (`@Ui.Bind::signal` / `@Ui.Bind::of`); unbound, the checkbox keeps its
/// own state from `initial`. Without a `label` only the box is drawn; say what
/// it is for with `accessibility_label`.
pub fn[Msg, R] checkbox(
  checked? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  label~ : String = "",
  accessibility_label~ : String = "",
  disabled~ : Bool = false,
  on_change? : (Bool) -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = testid
  let props : CheckboxProps = {
    label,
    accessibility_label,
    checked,
    initial,
    disabled,
    on_change,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("Checkbox", checkbox_props_key, props, key?)
}

// =============================================================================
// RadioGroup
// =============================================================================

///|
pub(all) struct RadioGroupProps {
  options : Array[@spec.Item]
  value : @Ui.Bind[String]?
  initial : String
  direction : String
  disabled : Bool
  on_change : ((String) -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let radio_group_props_key : @Ui.SlotKey[RadioGroupProps] = @Ui.SlotKey::new()

///|
fn radio_group_props_eq(a : RadioGroupProps, b : RadioGroupProps) -> Bool {
  a.options == b.options &&
  same_bind(a.value, b.value) &&
  a.initial == b.initial &&
  a.direction == b.direction &&
  a.disabled == b.disabled &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn radio_select(
  props_of : () -> RadioGroupProps,
  internal : @Reactive.Signal[String],
  val : String,
) -> String {
  let p = props_of()
  if p.disabled || p.options.any(fn(o) { o.id == val && o.disabled }) {
    return bound(p.value, internal).peek()
  }
  bound(p.value, internal).set(val)
  match p.on_change {
    Some(cb) => cb(val)
    None => ()
  }
  val
}

///|
/// Agent hooks shared by both `RadioGroup` realizations (one channel).
fn radio_group_agent_hooks(
  props_of : () -> RadioGroupProps,
  internal : @Reactive.Signal[String],
) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      let cur = bound(p.value, internal).peek()
      Map([
        ("value", Json::string(cur)),
        ("disabled", Json::boolean(p.disabled)),
      ])
    },
    invoke=fn(action, payload, _source) {
      let p = props_of()
      if p.disabled {
        return Denied("RadioGroup is disabled")
      }
      match action {
        "select" =>
          match payload {
            String(val) =>
              Ok(Json::string(radio_select(props_of, internal, val)))
            _ => InvalidAction("select expects string value")
          }
        _ => InvalidAction("unsupported RadioGroup action: " + action)
      }
    },
  )
}

///|
fn radio_group_setup(
  _env : KitEnv,
  props_of : () -> RadioGroupProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, RadioGroupProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal = @Reactive.Graph::default_graph().signal(props_of().initial)
  registrar.register(radio_group_agent_hooks(props_of, internal))
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let cur = bound(p.value, internal).get()
    let dir_extra = if p.direction == "horizontal" || p.direction == "row" {
      if p.extra_class.is_empty() {
        "flex-row flex-wrap gap-x-5 gap-y-2"
      } else {
        "flex-row flex-wrap gap-x-5 gap-y-2 \{p.extra_class}"
      }
    } else {
      p.extra_class
    }
    let root_cls = @skin.part_class(design, "radio.root", extra=dir_extra)
    let opt_cls = @skin.part_class(design, "radio.option")
    let tall_cls = @skin.part_class(design, "radio.option", extra="items-start")
    let ctrl_cls = @skin.part_class(design, "radio.control")
    let dot_cls = @skin.part_class(design, "radio.dot")
    let lbl_cls = @skin.part_class(design, "label.regular.label.sm")
    let eff_id = eff_testid(p.id, p.testid)
    let tid = if eff_id.is_empty() { None } else { Some(eff_id) }
    let rows : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for opt in p.options {
      let (opt_id, opt_lbl) = (opt.id, opt.label)
      let off = p.disabled || opt.disabled
      let is_checked = opt_id == cur
      let state = if is_checked { "checked" } else { "unchecked" }
      let item_tid = if eff_id.is_empty() {
        None
      } else {
        Some("\{eff_id}-\{opt_id}")
      }
      let cls = if opt.detail.is_empty() { opt_cls } else { tall_cls }
      let mut row = slot_el(
        "ui:row_button",
        "radio-option",
        if off {
          cls + " opacity-50"
        } else {
          cls
        },
        role="radio",
        state~,
        disabled=off,
        checked=is_checked,
        testid?=item_tid,
        key=opt_id,
      ).attr("aria-checked", if is_checked { "true" } else { "false" })
      if !off {
        row = row.on_ex("click", fn(_) {
          ignore(radio_select(props_of, internal, opt_id))
          None
        })
      }
      let ctrl_kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = if is_checked {
        [slot_el("ui:vstack", "radio-dot", dot_cls, state~).to_node()]
      } else {
        []
      }
      let ctrl = slot_el(
        "ui:hstack",
        "radio-control",
        ctrl_cls,
        state~,
        checked=is_checked,
      ).children(ctrl_kids)
      let lbl = slot_el("ui:label", "radio-label", lbl_cls)
        .prop_str("text", opt_lbl)
        .text_child(opt_lbl)
      let text = if opt.detail.is_empty() {
        lbl
      } else {
        comp_col(class="gap-0.5", children=[
          lbl,
          text_el(opt.detail, class="text-xs text-muted-foreground"),
        ])
      }
      // Beside the first line, however many follow.
      let mark = if opt.detail.is_empty() {
        ctrl
      } else {
        comp_row(class="h-5 shrink-0 items-center", children=[ctrl])
      }
      rows.push(row.children([mark, text]))
    }
    slot_el("ui:vstack", "radio-root", root_cls, role="radiogroup", testid?=tid).children(
      rows,
    )
  }
}

///|
/// `RadioGroup` setup (System): a chrome-less layout container holding one
/// native radio per option (`ui:custom:radio`: NSButton radio / RadioButton /
/// GtkCheckButton group / WinUI RadioButton / input radio). Each native radio

///|
/// The `RadioGroup` component definition (Styled).
pub fn radio_group_def() -> ComponentDef[RadioGroupProps] {
  define_component_with_key(
    @spec.radio_group_spec(),
    radio_group_setup,
    radio_group_props_key,
    props_eq=radio_group_props_eq,
    cache_view=true,
  )
}

///|
/// Render a styled `RadioGroup`. `value` binds the selected option
/// (`@Ui.Bind::signal` / `@Ui.Bind::of`); unbound, the group keeps its own
/// selection from `initial`.
pub fn[Msg, R] radio_group(
  items~ : Array[@spec.Item] = [],
  value? : @Ui.Bind[String],
  initial~ : String = "",
  direction~ : String = "vertical",
  disabled~ : Bool = false,
  on_change? : (String) -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = testid
  let props : RadioGroupProps = {
    options: items.filter(fn(it) { !it.separator }),
    value,
    initial,
    direction,
    disabled,
    on_change,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("RadioGroup", radio_group_props_key, props, key?)
}

// =============================================================================
// TextArea
// =============================================================================

///|
pub(all) struct TextAreaProps {
  value : @Ui.Bind[String]?
  initial : String
  label : String
  placeholder : String
  rows : Int32
  max_length : Int32?
  error_text : String
  disabled : Bool
  on_input : ((String) -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let text_area_props_key : @Ui.SlotKey[TextAreaProps] = @Ui.SlotKey::new()

///|
fn text_area_props_eq(a : TextAreaProps, b : TextAreaProps) -> Bool {
  same_bind(a.value, b.value) &&
  a.initial == b.initial &&
  a.label == b.label &&
  a.placeholder == b.placeholder &&
  a.rows == b.rows &&
  a.max_length == b.max_length &&
  a.error_text == b.error_text &&
  a.disabled == b.disabled &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn text_area_apply(
  props_of : () -> TextAreaProps,
  internal : @Reactive.Signal[String],
  raw : String,
) -> String {
  let p = props_of()
  let clamped = match p.max_length {
    Some(limit) if limit >= 0 && raw.length() > limit => raw[:limit].to_owned()
    _ => raw
  }
  bound(p.value, internal).set(clamped)
  match p.on_input {
    Some(cb) => cb(clamped)
    None => ()
  }
  clamped
}

///|
fn text_area_setup_for(
  props_of : () -> TextAreaProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, TextAreaProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal = @Reactive.Graph::default_graph().signal(props_of().initial)
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        let cur = bound(p.value, internal).peek()
        Map([
          ("value", Json::string(cur)),
          ("disabled", Json::boolean(p.disabled)),
        ])
      },
      invoke=fn(action, payload, _source) {
        let p = props_of()
        if p.disabled {
          return Denied("TextArea is disabled")
        }
        match action {
          "set_value" =>
            match payload {
              String(v) =>
                Ok(Json::string(text_area_apply(props_of, internal, v)))
              _ => InvalidAction("set_value expects string value")
            }
          "clear" => Ok(Json::string(text_area_apply(props_of, internal, "")))
          _ => InvalidAction("unsupported TextArea action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let cur = bound(p.value, internal).get()
    let has_chrome = !p.label.is_empty() ||
      p.max_length is Some(_) ||
      !p.error_text.is_empty()
    let input_tid = if eff_id.is_empty() {
      None
    } else if has_chrome {
      Some("\{eff_id}-input")
    } else {
      Some(eff_id)
    }
    let extra = if p.extra_class.is_empty() && has_chrome {
      "h-auto"
    } else {
      p.extra_class
    }
    let cls = @skin.part_class(design, "field.multi", extra~)
    let mut b = slot_el(
        "ui:text_field",
        "textarea-root",
        cls,
        role="textbox",
        state=if p.disabled { "disabled" } else { "idle" },
        disabled=p.disabled,
        testid?=input_tid,
      )
      .prop_str("value", cur)
      .prop_bool("__multiline", true)
    if p.rows > 0 && has_chrome {
      let min_h = (p.rows.max(2) * 20 + 16).to_double()
      b = b.prop_num("min_height", min_h)
    }
    if !p.placeholder.is_empty() {
      b = b
        .attr("placeholder", p.placeholder)
        .prop_str("placeholder", p.placeholder)
    }
    if !p.disabled {
      b = b.on_ex("input", fn(ev) {
        ignore(text_area_apply(props_of, internal, ev.value()))
        None
      })
    }
    let field_node = b.text_child(cur)
    if !has_chrome {
      return field_node
    }
    let rows_ui : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    let hdr : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    if !p.label.is_empty() {
      hdr.push(
        text_el(p.label, class="text-[12px] font-semibold text-foreground"),
      )
    }
    match p.max_length {
      Some(ml) =>
        hdr.push(
          text_el(
            "\{cur.length()}/\{ml}",
            class="text-[12px] font-mono text-muted-foreground",
          ),
        )
      None => ()
    }
    if !hdr.is_empty() {
      rows_ui.push(
        comp_row(
          class="w-full shrink-0 items-center justify-between",
          children=hdr,
        ),
      )
    }
    rows_ui.push(field_node)
    if !p.error_text.is_empty() {
      rows_ui.push(
        text_el(
          p.error_text,
          class=@skin.part_class(design, "label.regular.danger.xs"),
        ),
      )
    }
    comp_col(id=eff_id, class="w-full gap-1.5", children=rows_ui)
  }
}

///|
/// `TextArea` setup (Styled): the skin-classed multi-line text field carrier.
fn text_area_setup(
  _env : KitEnv,
  props_of : () -> TextAreaProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, TextAreaProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  text_area_setup_for(props_of, registrar)
}

///|
/// The `TextArea` component definition (Styled).
pub fn text_area_def() -> ComponentDef[TextAreaProps] {
  define_component_with_key(
    @spec.textarea_spec(),
    text_area_setup,
    text_area_props_key,
    props_eq=text_area_props_eq,
    cache_view=true,
  )
}

///|
/// Render a styled multi-line `TextArea`. `value` binds the text
/// (`@Ui.Bind::signal` / `@Ui.Bind::of`); unbound, the area keeps its own
/// text from `initial`.
pub fn[Msg, R] text_area(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  label~ : String = "",
  placeholder~ : String = "",
  rows~ : Int32 = 4,
  max_length? : Int32,
  error_text~ : String = "",
  disabled~ : Bool = false,
  on_input? : (String) -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = testid
  let props : TextAreaProps = {
    value,
    initial,
    label,
    placeholder,
    rows,
    max_length,
    error_text,
    disabled,
    on_input,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("TextArea", text_area_props_key, props, key?)
}

// =============================================================================
// ToggleGroup
// =============================================================================

///|
pub(all) struct ToggleGroupProps {
  items : Array[@behaviors.ToggleItem]
  selected : @Ui.Bind[Array[String]]?
  initial : Array[String]
  multiple : Bool
  disabled : Bool
  fill : Bool
  icons_only : Bool
  on_toggle : ((String) -> Unit)?
  on_change : ((Array[String]) -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let toggle_group_props_key : @Ui.SlotKey[ToggleGroupProps] = @Ui.SlotKey::new()

///|
fn toggle_group_props_eq(a : ToggleGroupProps, b : ToggleGroupProps) -> Bool {
  a.items == b.items &&
  same_str_array(a.initial, b.initial) &&
  same_bind(a.selected, b.selected) &&
  a.multiple == b.multiple &&
  a.disabled == b.disabled &&
  a.fill == b.fill &&
  a.icons_only == b.icons_only &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn toggle_item_next(
  cur : Array[String],
  item_id : String,
  multiple : Bool,
) -> (Array[String], Bool) {
  if cur.contains(item_id) {
    if multiple {
      (cur.filter(fn(v) { v != item_id }), false)
    } else {
      (cur.copy(), true)
    }
  } else if multiple {
    let next = cur.copy()
    next.push(item_id)
    (next, true)
  } else {
    ([item_id], true)
  }
}

///|
/// Initial selection of an unbound `ToggleGroup`.
fn toggle_group_initial(p : ToggleGroupProps) -> Array[String] {
  p.initial.copy()
}

///|
fn toggle_group_apply(
  props_of : () -> ToggleGroupProps,
  internal : @Reactive.Signal[Array[String]],
  item_id : String,
) -> Bool {
  let p = props_of()
  if p.disabled {
    return false
  }
  for it in p.items {
    if it.id == item_id && it.disabled {
      return false
    }
  }
  let state = bound(p.selected, internal)
  let cur = state.peek()
  let (next, now_on) = toggle_item_next(cur, item_id, p.multiple)
  if !same_str_array(cur, next) {
    state.set(next)
    match p.on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  match p.on_toggle {
    Some(cb) => cb(item_id)
    None => ()
  }
  now_on
}

///|
/// Agent hooks shared by both `ToggleGroup` realizations (one channel).
fn toggle_group_agent_hooks(
  props_of : () -> ToggleGroupProps,
  internal : @Reactive.Signal[Array[String]],
) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      let cur_ids = bound(p.selected, internal).peek()
      Map([
        ("selected_ids", Json::array(cur_ids.map(Json::string))),
        ("disabled", Json::boolean(p.disabled)),
      ])
    },
    invoke=fn(action, payload, _source) {
      let p = props_of()
      if p.disabled {
        return Denied("ToggleGroup is disabled")
      }
      match action {
        "toggle" =>
          match payload {
            String(item_id) =>
              Ok(
                Json::string(
                  toggle_group_apply(props_of, internal, item_id).to_string(),
                ),
              )
            _ => InvalidAction("toggle expects item id string")
          }
        _ => InvalidAction("unsupported ToggleGroup action: " + action)
      }
    },
  )
}

///|
/// The Styled `ToggleGroup` view (skin-drawn toggle buttons); also the
/// System realization's fallback for `multiple`, which native segmented
/// controls do not portably support.
fn toggle_group_styled_view(
  props_of : () -> ToggleGroupProps,
  internal : @Reactive.Signal[Array[String]],
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, ToggleGroupProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let tid = if eff_id.is_empty() { None } else { Some(eff_id) }
    let row_extra = if p.fill {
      if p.extra_class.is_empty() {
        "w-full flex-nowrap"
      } else {
        "w-full flex-nowrap \{p.extra_class}"
      }
    } else {
      p.extra_class
    }
    let row_cls = @skin.part_class(design, "toggle.row", extra=row_extra)
    let item_extra = if p.fill { "flex-1 min-w-0" } else { "" }
    let sig_ids = bound(p.selected, internal).get()
    let children : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for item in p.items {
      let selected = sig_ids.contains(item.id)
      let item_disabled = p.disabled || item.disabled
      let variant = if selected { "primary" } else { "secondary" }
      let root_cls = @skin.part_class(
        design,
        "button.root.\{variant}.sm",
        extra=item_extra,
      )
      let lbl_cls = @skin.part_class(design, "button.label.\{variant}")
      let item_tid = if eff_id.is_empty() {
        None
      } else {
        Some("\{eff_id}-\{item.id}")
      }
      let item_id = item.id
      let mut b = slot_el(
          "ui:row_button",
          "toggle-item",
          root_cls,
          role="button",
          state=if selected { "selected" } else { "idle" },
          disabled=item_disabled,
          testid?=item_tid,
          key=item_id,
        )
        .attr("aria-pressed", if selected { "true" } else { "false" })
        .prop_str("selected", if selected { item_id } else { "" })
      if !item_disabled {
        b = b.on_ex("click", fn(_) {
          ignore(toggle_group_apply(props_of, internal, item_id))
          None
        })
      }
      let lbl = slot_el("ui:label", "toggle-label", lbl_cls)
        .prop_str("text", item.label)
        .text_child(item.label)
      children.push(
        with_item_name(b, item.label, icons_only=p.icons_only).children(
          item_face(item.icon, lbl, ink=lbl_cls, icons_only=p.icons_only),
        ),
      )
    }
    slot_el("ui:hstack", "toggle-row", row_cls, role="group", testid?=tid).children(
      children,
    )
  }
}

///|
fn toggle_group_setup(
  _env : KitEnv,
  props_of : () -> ToggleGroupProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, ToggleGroupProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal = @Reactive.Graph::default_graph().signal(
    toggle_group_initial(props_of()),
  )
  registrar.register(toggle_group_agent_hooks(props_of, internal))
  toggle_group_styled_view(props_of, internal)
}

///|
/// `ToggleGroup` setup (System): single-select groups are the native
/// `ui:segmented` (items + `selected`, value reported on `"change"` and routed

///|
pub fn toggle_group_def() -> ComponentDef[ToggleGroupProps] {
  define_component_with_key(
    @spec.toggle_group_spec(),
    toggle_group_setup,
    toggle_group_props_key,
    props_eq=toggle_group_props_eq,
    cache_view=true,
  )
}

///|
/// Render a styled `ToggleGroup` from `items` (`@spec.Item`; `disabled`
/// items are inert). `selected` binds the selected ids (`@Ui.Bind::signal` /
/// `@Ui.Bind::of`); unbound, the group keeps its own selection, seeded from
/// `initial`.
/// With `icons_only` the icons of the items show, and their labels are only
/// read aloud.
pub fn[Msg, R] toggle_group(
  items~ : Array[@spec.Item] = [],
  selected? : @Ui.Bind[Array[String]],
  initial~ : Array[String] = [],
  multiple~ : Bool = false,
  disabled~ : Bool = false,
  fill~ : Bool = false,
  icons_only~ : Bool = false,
  on_toggle? : (String) -> Unit,
  on_change? : (Array[String]) -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = testid
  let resolved_items = items
    .filter(fn(it) { !it.separator })
    .map(fn(it) {
      @behaviors.ToggleItem::new(
        it.id,
        it.label,
        icon=it.icon,
        disabled=it.disabled,
      )
    })
  let props : ToggleGroupProps = {
    items: resolved_items,
    selected,
    initial,
    multiple,
    disabled,
    fill,
    icons_only,
    on_toggle,
    on_change,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("ToggleGroup", toggle_group_props_key, props, key?)
}

// =============================================================================
// Pagination
// =============================================================================

///|
pub(all) struct PaginationProps {
  page : @Ui.Bind[Int32]?
  initial : Int32
  total_pages : Int32
  visible_pages : Int32
  disabled : Bool
  prev_label : String
  next_label : String
  on_change : ((Int32) -> Unit)?
  extra_class : String
  id : String
  testid : String
}

///|
pub let pagination_props_key : @Ui.SlotKey[PaginationProps] = @Ui.SlotKey::new()

///|
fn pagination_props_eq(a : PaginationProps, b : PaginationProps) -> Bool {
  same_bind(a.page, b.page) &&
  a.initial == b.initial &&
  a.total_pages == b.total_pages &&
  a.visible_pages == b.visible_pages &&
  a.disabled == b.disabled &&
  a.prev_label == b.prev_label &&
  a.next_label == b.next_label &&
  a.extra_class == b.extra_class &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn pagination_window(
  page : Int32,
  total_pages : Int32,
  visible_pages : Int32,
) -> Array[Int32] {
  let total = total_pages.max(1)
  if total == 1 {
    return [1]
  }
  let raw = @behaviors.pagination_items(page, total, visible_pages)
  let out : Array[Int32] = []
  for tok in raw {
    match tok {
      Page(p) => out.push(p)
      Ellipsis(_, _) => out.push(-1)
    }
  }
  out
}

///|
fn pagination_go(
  props_of : () -> PaginationProps,
  internal : @Reactive.Signal[Int32],
  next_p : Int32,
) -> Int32 {
  let p = props_of()
  let total = p.total_pages.max(1)
  let cur = bound(p.page, internal).peek().max(1).min(total)
  if p.disabled || next_p < 1 || next_p > total || next_p == cur {
    return cur
  }
  bound(p.page, internal).set(next_p)
  match p.on_change {
    Some(cb) => cb(next_p)
    None => ()
  }
  next_p
}

///|
fn pagination_setup(
  _env : KitEnv,
  props_of : () -> PaginationProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, PaginationProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal = @Reactive.Graph::default_graph().signal(props_of().initial)
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        let total = p.total_pages.max(1)
        let cur = bound(p.page, internal).peek().max(1).min(total)
        Map([
          ("page", Json::number(cur.to_double())),
          ("total_pages", Json::number(total.to_double())),
        ])
      },
      invoke=fn(action, payload, _source) {
        let p = props_of()
        if p.disabled {
          return Denied("Pagination is disabled")
        }
        let total = p.total_pages.max(1)
        let cur = bound(p.page, internal).peek().max(1).min(total)
        match action {
          "next" =>
            Ok(
              Json::number(
                pagination_go(props_of, internal, cur + 1).to_double(),
              ),
            )
          "prev" =>
            Ok(
              Json::number(
                pagination_go(props_of, internal, cur - 1).to_double(),
              ),
            )
          "set_page" =>
            match parse_agent_int(payload) {
              Some(n) =>
                Ok(
                  Json::number(pagination_go(props_of, internal, n).to_double()),
                )
              None => InvalidAction("set_page expects integer page")
            }
          _ => InvalidAction("unsupported Pagination action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let total = p.total_pages.max(1)
    let cur = bound(p.page, internal).get().max(1).min(total)
    let eff_id = eff_testid(p.id, p.testid)
    let tid = if eff_id.is_empty() { None } else { Some(eff_id) }
    let prefix = if eff_id.is_empty() { "pagination" } else { eff_id }
    let row_cls = @skin.part_class(
      design,
      "pagination.row",
      extra=p.extra_class,
    )
    let gap_cls = @skin.part_class(
      design,
      "pagination.gap",
      extra="min-w-[20px] h-(--control-h-sm)",
    )
    let gap_lbl_cls = @skin.part_class(design, "pagination.gapLabel")
    let make_btn = fn(
      btn_id : String,
      lbl : String,
      selected : Bool,
      is_dis : Bool,
      target_p : Int32,
      btn_key : String,
    ) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      let root_extra = if selected {
        "bg-primary"
      } else if is_dis {
        "opacity-40"
      } else {
        ""
      }
      let lbl_extra = if selected {
        "font-bold text-primary-foreground"
      } else if is_dis {
        "text-muted-foreground"
      } else {
        ""
      }
      let item_cls = @skin.part_class(
        design,
        "pagination.root",
        extra=root_extra,
      )
      let lbl_cls = @skin.part_class(
        design,
        "pagination.label",
        extra=lbl_extra,
      )
      let mut b = slot_el(
        "ui:row_button",
        "pagination-item",
        item_cls,
        role="button",
        state=if is_dis {
          "disabled"
        } else if selected {
          "selected"
        } else {
          "idle"
        },
        disabled=is_dis,
        testid=btn_id,
        key=btn_key,
      ).attr("aria-current", if selected { "page" } else { "false" })
      if !is_dis {
        b = b.on_ex("click", fn(_) {
          ignore(pagination_go(props_of, internal, target_p))
          None
        })
      }
      let l = slot_el("ui:label", "pagination-label", lbl_cls)
        .prop_str("text", lbl)
        .text_child(lbl)
      b.children([l])
    }
    let nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
      make_btn(
        "\{prefix}-prev",
        p.prev_label,
        false,
        p.disabled || cur <= 1,
        cur - 1,
        "prev",
      ),
    ]
    for tok in pagination_window(cur, total, p.visible_pages) {
      if tok < 0 {
        nodes.push(
          slot_el("ui:hstack", "pagination-gap", gap_cls).children([
            slot_el("ui:label", "pagination-gap-label", gap_lbl_cls)
            .prop_str("text", "…")
            .text_child("…"),
          ]),
        )
      } else {
        nodes.push(
          make_btn(
            "\{prefix}-page-\{tok}",
            tok.to_string(),
            tok == cur,
            p.disabled,
            tok,
            "p-\{tok}",
          ),
        )
      }
    }
    nodes.push(
      make_btn(
        "\{prefix}-next",
        p.next_label,
        false,
        p.disabled || cur >= total,
        cur + 1,
        "next",
      ),
    )
    slot_el(
      "ui:hstack",
      "pagination-row",
      row_cls,
      role="navigation",
      testid?=tid,
    ).children(nodes)
  }
}

///|
pub fn pagination_def() -> ComponentDef[PaginationProps] {
  define_component_with_key(
    @spec.pagination_spec(),
    pagination_setup,
    pagination_props_key,
    props_eq=pagination_props_eq,
    cache_view=true,
  )
}

///|
/// Render a styled `Pagination` bar. `page` binds the current page
/// (`@Ui.Bind::signal` / `@Ui.Bind::of`); unbound, the bar keeps its own
/// page from `initial`.
pub fn[Msg, R] pagination(
  page? : @Ui.Bind[Int32],
  initial~ : Int32 = 1,
  total_pages~ : Int32 = 1,
  visible_pages~ : Int32 = 5,
  disabled~ : Bool = false,
  prev_label~ : String = "Prev",
  next_label~ : String = "Next",
  on_change? : (Int32) -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = testid
  let props : PaginationProps = {
    page,
    initial,
    total_pages,
    visible_pages,
    disabled,
    prev_label,
    next_label,
    on_change,
    extra_class: class,
    id,
    testid,
  }
  mount_registered("Pagination", pagination_props_key, props, key?)
}
