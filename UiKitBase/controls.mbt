///|
/// Unstyled headless primitives over `@Ui.ViewNode[Msg, R]`, `opraying/ui-kit`,
/// (`opraying/ui-kit/UiKitBase`, zero-FFI).

///|
pub using @UiKitSpec {
  type ComponentMeta,
  type ComponentSpec,
  type NativeWidgetKind,
  type SlotSpec,
  STATE_CHECKED,
  STATE_DISABLED,
  STATE_EXPANDED,
  STATE_FOCUSED,
  STATE_FOCUS_VISIBLE,
  STATE_FOCUS_WITHIN,
  STATE_HIGHLIGHTED,
  STATE_HOVERED,
  STATE_INDETERMINATE,
  STATE_NONE,
  STATE_PRESSED,
  STATE_SELECTED,
  all_component_specs,
  find_component_spec,
  state_mask_to_data_attrs,
}

///|
pub using @UiKitBehaviors {
  type OpenState,
  type OverlayAlign,
  type OverlayPlacement,
  type OverlayRect,
  type OverlaySide,
  type PresencePhase,
  type PresenceState,
  type RovingFocus,
  type SelectState,
  overlay_place,
  place_overlay,
}

///|
let tag_row_button : String = "ui:row_button"

///|
let tag_slider : String = "ui:slider"

///|
fn effective_testid(testid : String?, id : String) -> String? {
  match testid {
    Some(t) if !t.is_empty() => Some(t)
    _ => if !id.is_empty() { Some(id) } else { None }
  }
}

///|
fn[Msg, R] headless_el(
  tag : String,
  slot : String,
  role~ : String = "",
  state~ : String = "",
  disabled~ : Bool = false,
  class~ : String = "",
  id~ : String = "",
  testid? : String,
  key? : String,
  accessibility_label~ : String? = None,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = @Ui.ViewBuilder::make(tag).attr(
    "data-slot", slot,
  )
  if !class.is_empty() {
    b = b.class_name(class).prop_str("class", class)
  }
  if !role.is_empty() {
    b = b.attr("role", role)
  }
  if !state.is_empty() {
    b = b.attr("data-state", state).prop_str("data_state", state)
  }
  if disabled {
    b = b.bool_attr("disabled", true).prop_bool("disabled", true)
  }
  match accessibility_label {
    Some(lbl) if !lbl.is_empty() => b = b.attr("aria-label", lbl)
    _ => ()
  }
  match effective_testid(testid, id) {
    Some(tid) => b = b.attr("data-testid", tid).prop_str("testid", tid)
    None => ()
  }
  match key {
    Some(k) if !k.is_empty() => b = b.key(k)
    _ => ()
  }
  b
}

///|
fn parse_base_double(raw : String) -> Double? {
  let s = raw.trim().to_owned()
  if s.is_empty() {
    return None
  }
  let mut neg = false
  let mut started = false
  let mut seen_dot = false
  let mut frac_div = 1.0
  let mut acc = 0.0
  for ch in s {
    if !started && ch == '-' {
      neg = true
      started = true
    } else if ch >= '0' && ch <= '9' {
      started = true
      let d = (ch.to_int() - '0'.to_int()).to_double()
      if seen_dot {
        frac_div = frac_div * 10.0
        acc = acc + d / frac_div
      } else {
        acc = acc * 10.0 + d
      }
    } else if ch == '.' && !seen_dot {
      seen_dot = true
      started = true
    } else {
      return None
    }
  }
  if !started {
    None
  } else if neg {
    Some(-acc)
  } else {
    Some(acc)
  }
}

///|
pub(all) struct SelectItemSpec {
  value : String
  title : String
  disabled : Bool
  group : String?
}

///|
pub fn SelectItemSpec::new(
  value : String,
  title : String,
  disabled~ : Bool = false,
  group~ : String? = None,
) -> SelectItemSpec {
  { value, title, disabled, group, }
}

///|
pub fn SelectItemSpec::to_json(self : SelectItemSpec) -> Json {
  let obj : Map[String, Json] = Map([
    ("value", Json::string(self.value)),
    ("title", Json::string(self.title)),
    ("disabled", Json::boolean(self.disabled)),
  ])
  match self.group {
    Some(g) => obj.set("group", Json::string(g))
    None => ()
  }
  Json::object(obj)
}

///|
pub fn select_items_json(items : Array[SelectItemSpec]) -> Json {
  Json::array(items.map(fn(it) { it.to_json() }))
}

///|
pub fn[Msg, R] slider(
  value : () -> Double,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  disabled~ : Bool = false,
  track_class~ : String = "",
  indicator_class~ : String = "",
  range_class~ : String = "",
  thumb_class~ : String = "",
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((Double) -> Unit)? = None,
  on_change_msg? : (Double) -> Msg,
  class~ : String = "",
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let _ = children
  let mut b : @Ui.ViewBuilder[Msg, R] = headless_el(
      tag_slider,
      "slider-root",
      role="slider",
      state=if disabled { "disabled" } else { "idle" },
      disabled~,
      class~,
      id~,
      testid?,
      key?,
      accessibility_label~,
    )
    .prop_num("min", min)
    .prop_num("max", max)
    .prop_num("step", step)
    .attr("aria-valuemin", min.to_string())
    .attr("aria-valuemax", max.to_string())
    .dyn_attr("aria-valuenow", fn() { value().to_string() })
    .dyn_attr("ui_prop:num_value", fn() { value().to_string() })
  if !track_class.is_empty() {
    b = b.attr("data-track-class", track_class)
  }
  if !indicator_class.is_empty() {
    b = b.attr("data-indicator-class", indicator_class)
  }
  if !range_class.is_empty() {
    b = b.attr("data-range-class", range_class)
  }
  if !thumb_class.is_empty() {
    b = b.attr("data-thumb-class", thumb_class)
  }
  if !disabled {
    b = b.on_ex("change", fn(p) {
      match parse_base_double(p.value()) {
        Some(next) => {
          match on_change {
            Some(cb) => cb(next)
            None => ()
          }
          match on_change_msg {
            Some(f) => Some(f(next))
            None => None
          }
        }
        None => None
      }
    })
  }
  b.to_node()
}

///|
pub fn[Msg, R] toggle(
  pressed : () -> Bool,
  value~ : String = "",
  disabled~ : Bool = false,
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((Bool) -> Unit)? = None,
  on_change_msg? : (Bool) -> Msg,
  class~ : String = "",
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = headless_el(
      tag_row_button,
      "toggle-root",
      role="button",
      disabled~,
      class~,
      id~,
      testid?,
      key?,
      accessibility_label~,
    )
    .dyn_attr("aria-pressed", fn() { if pressed() { "true" } else { "false" } })
    .dyn_attr("data-state", fn() {
      if disabled {
        "disabled"
      } else if pressed() {
        "on"
      } else {
        "off"
      }
    })
  if !value.is_empty() {
    b = b.prop_str("value", value)
  }
  if !disabled {
    b = b.on_ex("click", fn(_) {
      let next = !pressed()
      match on_change {
        Some(cb) => cb(next)
        None => ()
      }
      match on_change_msg {
        Some(f) => Some(f(next))
        None => None
      }
    })
  }
  b.children(children)
}
