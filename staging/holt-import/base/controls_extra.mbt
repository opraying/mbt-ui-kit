///|
/// Additional headless input/scroll primitives wrapping `holt/element` (`holt/base`).

///|
pub fn secure_field(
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
    "SecureField",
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
pub fn text_area(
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
    "TextArea",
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
pub fn link(
  children~ : Array[@view.ViewNode] = [],
  href~ : String? = None,
  open_with~ : String? = None,
  disabled~ : Bool = false,
  current~ : Bool = false,
  accessibility_label~ : String? = None,
  on_open~ : ((String) -> Unit)? = None,
  on_press~ : (() -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
    ("current", @element.Bool(current)),
  ]
  push_opt_str_prop(props, "href", href)
  push_opt_str_prop(props, "open_with", open_with)
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Link",
    props~,
    children~,
    on_event=Some(fn(ev, payload) {
      match ev {
        "open" =>
          match (on_open, payload) {
            (Some(cb), Some(@element.String(u))) => cb(u)
            _ => ()
          }
        "press" =>
          match on_press {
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
pub fn color_well(
  value : () -> String?,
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
    "ColorWell",
    props~,
    dyn_props=[
      (
        "value",
        fn() {
          match value() {
            Some(s) => Some(@element.String(s))
            None => None
          }
        },
      ),
    ],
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
pub fn color_field(
  value : () -> String,
  disabled~ : Bool = false,
  on_change~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node(
    "ColorField",
    props=[("disabled", @element.Bool(disabled))],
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
pub fn time_field(
  value : () -> String,
  precision~ : String = "minute",
  hour_cycle~ : String = "h12",
  disabled~ : Bool = false,
  segment_class~ : String = "",
  separator_class~ : String = "",
  accessibility_label~ : String? = None,
  on_change~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("precision", @element.String(precision)),
    ("hour_cycle", @element.String(hour_cycle)),
    ("disabled", @element.Bool(disabled)),
  ]
  if segment_class != "" {
    props.push(("segment_class", @element.String(segment_class)))
  }
  if separator_class != "" {
    props.push(("separator_class", @element.String(separator_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "TimeField",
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
pub fn input_otp(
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
  otp_input(
    value,
    length~,
    masked~,
    disabled~,
    cell_class~,
    group_class~,
    accessibility_label~,
    on_change~,
    on_complete~,
    class~,
    id~,
  )
}

///|
pub fn scroll_area(
  horizontal~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  on_scroll~ : (() -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node(
    "Scroll",
    props=[("horizontal", @element.Bool(horizontal))],
    children~,
    on_event=Some(fn(ev, _payload) {
      if ev == "scroll" {
        match on_scroll {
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
pub fn scrollbar(
  scroll~ : Double? = None,
  axis~ : String = "vertical",
  mode~ : String = "auto",
  min_thumb_length~ : Double = 24.0,
  thumb_class~ : String = "",
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("axis", @element.String(axis)),
    ("mode", @element.String(mode)),
    ("min_thumb_length", @element.Number(min_thumb_length)),
  ]
  push_opt_num_prop(props, "scroll", scroll)
  if thumb_class != "" {
    props.push(("thumb_class", @element.String(thumb_class)))
  }
  push_opt_str_prop(props, "accessibility_label", accessibility_label)
  @view.element_node("Scrollbar", props~, class~, id~)
}

///|
pub fn list_view(
  item_count~ : Double = 0.0,
  estimated_size~ : Double = 50.0,
  horizontal~ : Bool = false,
  gap~ : Double = 0.0,
  children~ : Array[@view.ViewNode] = [],
  on_scroll~ : (() -> Unit)? = None,
  on_load_more~ : (() -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node(
    "List",
    props=[
      ("item_count", @element.Number(item_count)),
      ("estimated_size", @element.Number(estimated_size)),
      ("horizontal", @element.Bool(horizontal)),
      ("gap", @element.Number(gap)),
    ],
    children~,
    on_event=Some(fn(ev, _payload) {
      match ev {
        "scroll" =>
          match on_scroll {
            Some(cb) => cb()
            None => ()
          }
        "loadMore" =>
          match on_load_more {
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
