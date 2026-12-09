///|
/// Unstyled headless primitives wrapping `holt/element` containers, overlays,
/// navigation, calendar, progress, and surfaces (`holt/base`).

///|
pub fn tabs(
  value : () -> String,
  orientation~ : String = "horizontal",
  activation_mode~ : String = "automatic",
  disabled~ : Bool = false,
  indicator_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("orientation", @element.String(orientation)),
    ("activation_mode", @element.String(activation_mode)),
    ("disabled", @element.Bool(disabled)),
  ]
  if indicator_class != "" {
    props.push(("indicator_class", @element.String(indicator_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Tabs",
    props~,
    dyn_props=[("value", fn() { Some(@element.String(value())) })],
    children~,
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.String(s))) => cb(s)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn tab(
  value : String,
  selected~ : Bool? = None,
  disabled~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_press~ : (() -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("value", @element.String(value)),
    ("disabled", @element.Bool(disabled)),
  ]
  match selected {
    Some(b) => props.push(("selected", @element.Bool(b)))
    None => ()
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Tab",
    props~,
    children~,
    on_event=Some(fn(ev, _payload) {
      if ev == "press" {
        match on_press {
          Some(cb) => cb()
          None => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn collapsible(
  open : () -> Bool,
  disabled~ : Bool = false,
  trigger_class~ : String = "",
  content_class~ : String = "",
  trigger~ : Array[@view.ViewNode] = [],
  children~ : Array[@view.ViewNode] = [],
  on_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
  ]
  if trigger_class != "" {
    props.push(("trigger_class", @element.String(trigger_class)))
  }
  if content_class != "" {
    props.push(("content_class", @element.String(content_class)))
  }
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if trigger.length() > 0 {
    slots.push(("trigger", trigger))
  }
  @view.element_node(
    "Collapsible",
    props~,
    dyn_props=[("open", fn() { Some(@element.Bool(open())) })],
    children~,
    slots~,
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.Bool(b))) => cb(b)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn accordion(
  value : () -> String,
  multiple~ : Bool = false,
  collapsible~ : Bool = true,
  disabled~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  on_change~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("multiple", @element.Bool(multiple)),
    ("collapsible", @element.Bool(collapsible)),
    ("disabled", @element.Bool(disabled)),
  ]
  @view.element_node(
    "Accordion",
    props~,
    dyn_props=[("value", fn() { Some(@element.String(value())) })],
    children~,
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.String(s))) => cb(s)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn accordion_item(
  value : String,
  disabled~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node(
    "AccordionItem",
    props=[
      ("value", @element.String(value)),
      ("disabled", @element.Bool(disabled)),
    ],
    children~,
    class~,
    id~,
  )
}

///|
pub fn dialog(
  open : () -> Bool,
  close_on_escape~ : Bool = true,
  close_on_backdrop_press~ : Bool = true,
  panel_class~ : String = "",
  backdrop_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_open_change~ : ((Bool) -> Unit)? = None,
  on_cancel~ : (() -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("close_on_escape", @element.Bool(close_on_escape)),
    ("close_on_backdrop_press", @element.Bool(close_on_backdrop_press)),
  ]
  if panel_class != "" {
    props.push(("panel_class", @element.String(panel_class)))
  }
  if backdrop_class != "" {
    props.push(("backdrop_class", @element.String(backdrop_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Dialog",
    props~,
    dyn_props=[("open", fn() { Some(@element.Bool(open())) })],
    children~,
    on_event=Some(fn(ev, payload) {
      match ev {
        "open_change" =>
          match (on_open_change, payload) {
            (Some(cb), Some(@element.Bool(b))) => cb(b)
            _ => ()
          }
        "cancel" =>
          match on_cancel {
            Some(cb) => cb()
            None => ()
          }
        _ => ()
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn alert_dialog(
  open : () -> Bool,
  title~ : String = "",
  description~ : String = "",
  presentation~ : String = "dialog",
  close_on_escape~ : Bool = true,
  close_on_backdrop_press~ : Bool = true,
  panel_class~ : String = "",
  backdrop_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  on_open_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("presentation", @element.String(presentation)),
    ("close_on_escape", @element.Bool(close_on_escape)),
    ("close_on_backdrop_press", @element.Bool(close_on_backdrop_press)),
  ]
  if title != "" {
    props.push(("title", @element.String(title)))
  }
  if description != "" {
    props.push(("description", @element.String(description)))
  }
  if panel_class != "" {
    props.push(("panel_class", @element.String(panel_class)))
  }
  if backdrop_class != "" {
    props.push(("backdrop_class", @element.String(backdrop_class)))
  }
  @view.element_node(
    "AlertDialog",
    props~,
    dyn_props=[("open", fn() { Some(@element.Bool(open())) })],
    children~,
    on_event=Some(fn(ev, payload) {
      if ev == "open_change" {
        match (on_open_change, payload) {
          (Some(cb), Some(@element.Bool(b))) => cb(b)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn popover(
  open : () -> Bool,
  placement~ : String = "bottom",
  align~ : String = "start",
  offset~ : Double = 4.0,
  popup_class~ : String = "",
  trigger~ : Array[@view.ViewNode] = [],
  children~ : Array[@view.ViewNode] = [],
  on_open_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("placement", @element.String(placement)),
    ("align", @element.String(align)),
    ("offset", @element.Number(offset)),
  ]
  if popup_class != "" {
    props.push(("popup_class", @element.String(popup_class)))
  }
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if trigger.length() > 0 {
    slots.push(("trigger", trigger))
  }
  @view.element_node(
    "Popover",
    props~,
    dyn_props=[("open", fn() { Some(@element.Bool(open())) })],
    children~,
    slots~,
    on_event=Some(fn(ev, payload) {
      if ev == "open_change" {
        match (on_open_change, payload) {
          (Some(cb), Some(@element.Bool(b))) => cb(b)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn tooltip(
  open : () -> Bool,
  placement~ : String = "top",
  delay~ : Double = 300.0,
  content_class~ : String = "",
  content~ : Array[@view.ViewNode] = [],
  children~ : Array[@view.ViewNode] = [],
  on_open_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("placement", @element.String(placement)),
    ("delay", @element.Number(delay)),
  ]
  if content_class != "" {
    props.push(("content_class", @element.String(content_class)))
  }
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if content.length() > 0 {
    slots.push(("content", content))
  }
  @view.element_node(
    "Tooltip",
    props~,
    dyn_props=[("open", fn() { Some(@element.Bool(open())) })],
    children~,
    slots~,
    on_event=Some(fn(ev, payload) {
      if ev == "open_change" {
        match (on_open_change, payload) {
          (Some(cb), Some(@element.Bool(b))) => cb(b)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn menu(
  open : () -> Bool,
  popup_class~ : String = "",
  backdrop_class~ : String = "",
  trigger~ : Array[@view.ViewNode] = [],
  children~ : Array[@view.ViewNode] = [],
  on_open_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = []
  if popup_class != "" {
    props.push(("popup_class", @element.String(popup_class)))
  }
  if backdrop_class != "" {
    props.push(("backdrop_class", @element.String(backdrop_class)))
  }
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if trigger.length() > 0 {
    slots.push(("trigger", trigger))
  }
  @view.element_node(
    "Menu",
    props~,
    dyn_props=[("open", fn() { Some(@element.Bool(open())) })],
    children~,
    slots~,
    on_event=Some(fn(ev, payload) {
      if ev == "open_change" {
        match (on_open_change, payload) {
          (Some(cb), Some(@element.Bool(b))) => cb(b)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn menu_item(
  label : String,
  disabled~ : Bool = false,
  on_select~ : (() -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node(
    "MenuItem",
    props=[
      ("label", @element.String(label)),
      ("disabled", @element.Bool(disabled)),
    ],
    on_event=Some(fn(ev, _payload) {
      if ev == "select" {
        match on_select {
          Some(cb) => cb()
          None => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn calendar(
  value : () -> String?,
  first_day_of_week~ : Int32 = 0,
  header_class~ : String = "",
  body_class~ : String = "",
  month_class~ : String = "",
  row_class~ : String = "",
  item_class~ : String = "",
  on_change~ : ((String?) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("first_day_of_week", @element.Number(first_day_of_week.to_double())),
  ]
  if header_class != "" {
    props.push(("header_class", @element.String(header_class)))
  }
  if body_class != "" {
    props.push(("body_class", @element.String(body_class)))
  }
  if month_class != "" {
    props.push(("month_class", @element.String(month_class)))
  }
  if row_class != "" {
    props.push(("row_class", @element.String(row_class)))
  }
  if item_class != "" {
    props.push(("item_class", @element.String(item_class)))
  }
  @view.element_node(
    "Calendar",
    props~,
    dyn_props=[
      (
        "value",
        fn() {
          match value() {
            Some(v) => Some(@element.String(v))
            None => Some(@element.Json(Json::null()))
          }
        },
      ),
    ],
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match on_change {
          Some(cb) =>
            match payload {
              Some(@element.String(s)) => cb(Some(s))
              Some(@element.Json(String(s))) => cb(Some(s))
              _ => cb(None)
            }
          None => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn date_picker(
  value : () -> String?,
  open~ : (() -> Bool)? = None,
  popup_class~ : String = "",
  calendar_class~ : String = "",
  trigger~ : Array[@view.ViewNode] = [],
  on_change~ : ((String?) -> Unit)? = None,
  on_open_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = []
  if popup_class != "" {
    props.push(("popup_class", @element.String(popup_class)))
  }
  if calendar_class != "" {
    props.push(("calendar_class", @element.String(calendar_class)))
  }
  let dyn_props : Array[(String, () -> @element.PropValue?)] = [
    (
      "value",
      fn() {
        match value() {
          Some(v) => Some(@element.String(v))
          None => Some(@element.Json(Json::null()))
        }
      },
    ),
  ]
  match open {
    Some(f) => dyn_props.push(("open", fn() { Some(@element.Bool(f())) }))
    None => ()
  }
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if trigger.length() > 0 {
    slots.push(("trigger", trigger))
  }
  @view.element_node(
    "DatePicker",
    props~,
    dyn_props~,
    slots~,
    on_event=Some(fn(ev, payload) {
      match ev {
        "change" =>
          match on_change {
            Some(cb) =>
              match payload {
                Some(@element.String(s)) => cb(Some(s))
                Some(@element.Json(String(s))) => cb(Some(s))
                _ => cb(None)
              }
            None => ()
          }
        "open_change" =>
          match (on_open_change, payload) {
            (Some(cb), Some(@element.Bool(b))) => cb(b)
            _ => ()
          }
        _ => ()
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn progress(
  value : () -> Double,
  indeterminate~ : Bool = false,
  track_class~ : String = "",
  indicator_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("indeterminate", @element.Bool(indeterminate)),
  ]
  if track_class != "" {
    props.push(("track_class", @element.String(track_class)))
  }
  if indicator_class != "" {
    props.push(("indicator_class", @element.String(indicator_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Progress",
    props~,
    dyn_props=[("value", fn() { Some(@element.Number(value())) })],
    children~,
    class~,
    id~,
  )
}

///|
pub fn avatar(
  name~ : String = "",
  src~ : String = "",
  show_initials~ : Bool = true,
  image_class~ : String = "",
  fallback_class~ : String = "",
  initials_class~ : String = "",
  fallback~ : Array[@view.ViewNode] = [],
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("show_initials", @element.Bool(show_initials)),
  ]
  if name != "" {
    props.push(("name", @element.String(name)))
  }
  if src != "" {
    props.push(("src", @element.String(src)))
  }
  if image_class != "" {
    props.push(("image_class", @element.String(image_class)))
  }
  if fallback_class != "" {
    props.push(("fallback_class", @element.String(fallback_class)))
  }
  if initials_class != "" {
    props.push(("initials_class", @element.String(initials_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if fallback.length() > 0 {
    slots.push(("fallback", fallback))
  }
  @view.element_node("Avatar", props~, children~, slots~, class~, id~)
}

///|
pub fn badge(
  label : String,
  label_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("label", @element.String(label)),
  ]
  if label_class != "" {
    props.push(("label_class", @element.String(label_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node("Badge", props~, children~, class~, id~)
}

///|
pub fn separator(
  vertical~ : Bool = false,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node(
    "Separator",
    props=[("vertical", @element.Bool(vertical))],
    class~,
    id~,
  )
}

///|
pub fn glass(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node("Glass", children~, class~, id~)
}
