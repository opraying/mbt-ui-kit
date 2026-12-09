///|
/// Unstyled headless primitives wrapping `holt/element` controls (`holt/base`),
/// symmetric with TypeScript `holt/base` (`jsx/src/base.ts`).

///|
fn push_opt_str_prop(
  props : Array[(String, @element.PropValue)],
  key : String,
  val : String?,
) -> Unit {
  match val {
    Some(s) if s != "" => props.push((key, @element.String(s)))
    _ => ()
  }
}

///|
fn push_opt_num_prop(
  props : Array[(String, @element.PropValue)],
  key : String,
  val : Double?,
) -> Unit {
  match val {
    Some(n) => props.push((key, @element.Number(n)))
    None => ()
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
pub fn button(
  children~ : Array[@view.ViewNode] = [],
  disabled~ : Bool = false,
  selected~ : Bool = false,
  accessibility_label~ : String? = None,
  on_press~ : (() -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
    ("selected", @element.Bool(selected)),
  ]
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Button",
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
pub fn checkbox(
  checked : () -> Bool,
  disabled~ : Bool = false,
  indeterminate~ : Bool = false,
  indicator_class~ : String = "",
  indicator~ : Array[@view.ViewNode] = [],
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
    ("indeterminate", @element.Bool(indeterminate)),
  ]
  if indicator_class != "" {
    props.push(("indicator_class", @element.String(indicator_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if indicator.length() > 0 {
    slots.push(("indicator", indicator))
  }
  @view.element_node(
    "Checkbox",
    props~,
    dyn_props=[("checked", fn() { Some(@element.Bool(checked())) })],
    children~,
    slots~,
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.Bool(next))) => cb(next)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn switch_toggle(
  checked : () -> Bool,
  disabled~ : Bool = false,
  track_class~ : String = "",
  thumb_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
  ]
  if track_class != "" {
    props.push(("track_class", @element.String(track_class)))
  }
  if thumb_class != "" {
    props.push(("thumb_class", @element.String(thumb_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Switch",
    props~,
    dyn_props=[("checked", fn() { Some(@element.Bool(checked())) })],
    children~,
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.Bool(next))) => cb(next)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn radio_group(
  value : () -> String,
  disabled~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
  ]
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "RadioGroup",
    props~,
    dyn_props=[("value", fn() { Some(@element.String(value())) })],
    children~,
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.String(next))) => cb(next)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn radio_item(
  value : String,
  checked~ : Bool? = None,
  disabled~ : Bool = false,
  indicator_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("value", @element.String(value)),
    ("disabled", @element.Bool(disabled)),
  ]
  match checked {
    Some(b) => props.push(("checked", @element.Bool(b)))
    None => ()
  }
  if indicator_class != "" {
    props.push(("indicator_class", @element.String(indicator_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node("Radio", props~, children~, class~, id~)
}

///|
pub fn slider(
  value : () -> Double,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  disabled~ : Bool = false,
  track_class~ : String = "",
  indicator_class~ : String = "",
  range_class~ : String = "",
  thumb_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((Double) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("min", @element.Number(min)),
    ("max", @element.Number(max)),
    ("step", @element.Number(step)),
    ("disabled", @element.Bool(disabled)),
  ]
  if track_class != "" {
    props.push(("track_class", @element.String(track_class)))
  }
  if indicator_class != "" {
    props.push(("indicator_class", @element.String(indicator_class)))
  }
  if range_class != "" {
    props.push(("range_class", @element.String(range_class)))
  }
  if thumb_class != "" {
    props.push(("thumb_class", @element.String(thumb_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Slider",
    props~,
    dyn_props=[("value", fn() { Some(@element.Number(value())) })],
    children~,
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.Number(next))) => cb(next)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn stepper(
  value : () -> Double,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  disabled~ : Bool = false,
  decrement_class~ : String = "",
  increment_class~ : String = "",
  decrement~ : Array[@view.ViewNode] = [],
  increment~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((Double) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("min", @element.Number(min)),
    ("max", @element.Number(max)),
    ("step", @element.Number(step)),
    ("disabled", @element.Bool(disabled)),
  ]
  if decrement_class != "" {
    props.push(("decrement_class", @element.String(decrement_class)))
  }
  if increment_class != "" {
    props.push(("increment_class", @element.String(increment_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if decrement.length() > 0 {
    slots.push(("decrement", decrement))
  }
  if increment.length() > 0 {
    slots.push(("increment", increment))
  }
  @view.element_node(
    "Stepper",
    props~,
    dyn_props=[("value", fn() { Some(@element.Number(value())) })],
    slots~,
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.Number(next))) => cb(next)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn number_input(
  value : () -> Double?,
  min~ : Double? = None,
  max~ : Double? = None,
  step~ : Double = 1.0,
  disabled~ : Bool = false,
  read_only~ : Bool = false,
  placeholder~ : String? = None,
  input_class~ : String = "",
  decrement_class~ : String = "",
  increment_class~ : String = "",
  accessibility_label~ : String? = None,
  on_change~ : ((Double?) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("step", @element.Number(step)),
    ("disabled", @element.Bool(disabled)),
    ("readonly", @element.Bool(read_only)),
  ]
  push_opt_num_prop(props, "min", min)
  push_opt_num_prop(props, "max", max)
  push_opt_str_prop(props, "placeholder", placeholder)
  if input_class != "" {
    props.push(("input_class", @element.String(input_class)))
  }
  if decrement_class != "" {
    props.push(("decrement_class", @element.String(decrement_class)))
  }
  if increment_class != "" {
    props.push(("increment_class", @element.String(increment_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "NumberInput",
    props~,
    dyn_props=[
      (
        "value",
        fn() {
          match value() {
            Some(n) => Some(@element.Number(n))
            None => None
          }
        },
      ),
    ],
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match on_change {
          Some(cb) =>
            match payload {
              Some(@element.Number(n)) => cb(Some(n))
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
pub fn otp_input(
  value : () -> String,
  length~ : Int32 = 6,
  masked~ : Bool = false,
  disabled~ : Bool = false,
  cell_class~ : String = "",
  group_class~ : String = "",
  accessibility_label~ : String? = None,
  on_change~ : ((String) -> Unit)? = None,
  on_complete~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("length", @element.Number(length.to_double())),
    ("masked", @element.Bool(masked)),
    ("disabled", @element.Bool(disabled)),
  ]
  if cell_class != "" {
    props.push(("cell_class", @element.String(cell_class)))
  }
  if group_class != "" {
    props.push(("group_class", @element.String(group_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "OtpInput",
    props~,
    dyn_props=[("value", fn() { Some(@element.String(value())) })],
    on_event=Some(fn(ev, payload) {
      match (ev, payload) {
        ("change", Some(@element.String(s))) =>
          match on_change {
            Some(cb) => cb(s)
            None => ()
          }
        ("complete", Some(@element.String(s))) =>
          match on_complete {
            Some(cb) => cb(s)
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
pub fn select(
  items : Array[SelectItemSpec],
  value : () -> String?,
  open~ : (() -> Bool)? = None,
  searchable~ : Bool = false,
  disabled~ : Bool = false,
  popup_class~ : String = "",
  list_class~ : String = "",
  item_class~ : String = "",
  trigger~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((String?) -> Unit)? = None,
  on_open_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("items", @element.Json(select_items_json(items))),
    ("searchable", @element.Bool(searchable)),
    ("disabled", @element.Bool(disabled)),
  ]
  if popup_class != "" {
    props.push(("popup_class", @element.String(popup_class)))
  }
  if list_class != "" {
    props.push(("list_class", @element.String(list_class)))
  }
  if item_class != "" {
    props.push(("item_class", @element.String(item_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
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
    "Select",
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
pub fn combobox(
  items : Array[SelectItemSpec],
  value : () -> Array[String],
  multiple~ : Bool = false,
  placeholder~ : String = "Search...",
  disabled~ : Bool = false,
  popup_class~ : String = "",
  item_class~ : String = "",
  input_class~ : String = "",
  accessibility_label~ : String? = None,
  on_change~ : ((Array[String]) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("items", @element.Json(select_items_json(items))),
    ("multiple", @element.Bool(multiple)),
    ("placeholder", @element.String(placeholder)),
    ("disabled", @element.Bool(disabled)),
  ]
  if popup_class != "" {
    props.push(("popup_class", @element.String(popup_class)))
  }
  if item_class != "" {
    props.push(("item_class", @element.String(item_class)))
  }
  if input_class != "" {
    props.push(("input_class", @element.String(input_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Combobox",
    props~,
    dyn_props=[
      (
        "value",
        fn() { Some(@element.Json(Json::array(value().map(Json::string)))) },
      ),
    ],
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.Json(Array(arr)))) => {
            let out : Array[String] = []
            for el in arr {
              match el {
                String(s) => out.push(s)
                _ => ()
              }
            }
            cb(out)
          }
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn text_field(
  value : () -> String,
  placeholder~ : String = "",
  disabled~ : Bool = false,
  accessibility_label~ : String? = None,
  on_change~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("placeholder", @element.String(placeholder)),
    ("disabled", @element.Bool(disabled)),
  ]
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "TextField",
    props~,
    dyn_props=[("value", fn() { Some(@element.String(value())) })],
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
pub fn search_field(
  value : () -> String,
  placeholder~ : String = "Search...",
  disabled~ : Bool = false,
  accessibility_label~ : String? = None,
  on_change~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("placeholder", @element.String(placeholder)),
    ("disabled", @element.Bool(disabled)),
  ]
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "SearchField",
    props~,
    dyn_props=[("value", fn() { Some(@element.String(value())) })],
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
pub fn toggle(
  pressed : () -> Bool,
  value~ : String = "",
  disabled~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
  ]
  if value != "" {
    props.push(("value", @element.String(value)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Toggle",
    props~,
    dyn_props=[("pressed", fn() { Some(@element.Bool(pressed())) })],
    children~,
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
pub fn toggle_group(
  value : () -> String,
  multiple~ : Bool = false,
  disabled~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("multiple", @element.Bool(multiple)),
    ("disabled", @element.Bool(disabled)),
  ]
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "ToggleGroup",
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
