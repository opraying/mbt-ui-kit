///|
/// Additional headless overlay/navigation primitives wrapping `holt/element` (`holt/base`).

///|
pub fn toolbar(
  axis~ : String = "horizontal",
  disabled~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("axis", @element.String(axis)),
    ("disabled", @element.Bool(disabled)),
  ]
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node("Toolbar", props~, children~, class~, id~)
}

///|
pub fn toolbar_group(
  axis~ : String = "horizontal",
  disabled~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("axis", @element.String(axis)),
    ("disabled", @element.Bool(disabled)),
  ]
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node("ToolbarGroup", props~, children~, class~, id~)
}

///|
pub fn context_menu(
  open : () -> Bool,
  disabled~ : Bool = false,
  popup_class~ : String = "",
  backdrop_class~ : String = "",
  trigger~ : Array[@view.ViewNode] = [],
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_open_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
  ]
  if popup_class != "" {
    props.push(("popup_class", @element.String(popup_class)))
  }
  if backdrop_class != "" {
    props.push(("backdrop_class", @element.String(backdrop_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if trigger.length() > 0 {
    slots.push(("trigger", trigger))
  }
  @view.element_node(
    "ContextMenu",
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
pub fn submenu(
  label~ : String = "",
  disabled~ : Bool = false,
  offset~ : Double = 4.0,
  popup_class~ : String = "",
  backdrop_class~ : String = "",
  trigger~ : Array[@view.ViewNode] = [],
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
    ("offset", @element.Number(offset)),
  ]
  if label != "" {
    props.push(("label", @element.String(label)))
  }
  if popup_class != "" {
    props.push(("popup_class", @element.String(popup_class)))
  }
  if backdrop_class != "" {
    props.push(("backdrop_class", @element.String(backdrop_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if trigger.length() > 0 {
    slots.push(("trigger", trigger))
  }
  @view.element_node("Submenu", props~, children~, slots~, class~, id~)
}

///|
pub fn hover_card(
  open : () -> Bool,
  disabled~ : Bool = false,
  open_delay~ : Double = 250.0,
  close_delay~ : Double = 150.0,
  placement~ : String = "bottom",
  popup_class~ : String = "",
  content~ : Array[@view.ViewNode] = [],
  children~ : Array[@view.ViewNode] = [],
  on_open_change~ : ((Bool) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
    ("open_delay", @element.Number(open_delay)),
    ("close_delay", @element.Number(close_delay)),
    ("placement", @element.String(placement)),
  ]
  if popup_class != "" {
    props.push(("popup_class", @element.String(popup_class)))
  }
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if content.length() > 0 {
    slots.push(("content", content))
  }
  @view.element_node(
    "HoverCard",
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
pub fn sheet(
  open : () -> Bool,
  side~ : String = "bottom",
  close_on_escape~ : Bool = true,
  close_on_backdrop_press~ : Bool = true,
  close_on_swipe~ : Bool = false,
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
    ("side", @element.String(side)),
    ("close_on_escape", @element.Bool(close_on_escape)),
    ("close_on_backdrop_press", @element.Bool(close_on_backdrop_press)),
    ("close_on_swipe", @element.Bool(close_on_swipe)),
  ]
  if panel_class != "" {
    props.push(("panel_class", @element.String(panel_class)))
  }
  if backdrop_class != "" {
    props.push(("backdrop_class", @element.String(backdrop_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Sheet",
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
pub fn toast(
  disabled~ : Bool = false,
  swipe_direction~ : String = "right",
  timeout~ : Double = 4000.0,
  paused~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_dismiss_request~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("disabled", @element.Bool(disabled)),
    ("swipe_direction", @element.String(swipe_direction)),
    ("timeout", @element.Number(timeout)),
    ("paused", @element.Bool(paused)),
  ]
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Toast",
    props~,
    children~,
    on_event=Some(fn(ev, payload) {
      if ev == "dismiss_request" {
        match (on_dismiss_request, payload) {
          (Some(cb), Some(@element.String(s))) => cb(s)
          (Some(cb), Some(@element.Json(String(s)))) => cb(s)
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn toast_stack(
  open : () -> Bool,
  placement~ : String = "bottom",
  align~ : String = "end",
  popup_class~ : String = "",
  item_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((Bool) -> Unit)? = None,
  on_dismiss~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("placement", @element.String(placement)),
    ("align", @element.String(align)),
  ]
  if popup_class != "" {
    props.push(("popup_class", @element.String(popup_class)))
  }
  if item_class != "" {
    props.push(("item_class", @element.String(item_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "ToastStack",
    props~,
    dyn_props=[("open", fn() { Some(@element.Bool(open())) })],
    children~,
    on_event=Some(fn(ev, payload) {
      match ev {
        "change" =>
          match (on_change, payload) {
            (Some(cb), Some(@element.Bool(b))) => cb(b)
            _ => ()
          }
        "dismiss" =>
          match (on_dismiss, payload) {
            (Some(cb), Some(@element.String(s))) => cb(s)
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
pub fn avatar_group(
  limit~ : Int32 = 3,
  total~ : Int32 = 0,
  item_class~ : String = "",
  overflow_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("limit", @element.Number(limit.to_double())),
    ("total", @element.Number(total.to_double())),
  ]
  if item_class != "" {
    props.push(("item_class", @element.String(item_class)))
  }
  if overflow_class != "" {
    props.push(("overflow_class", @element.String(overflow_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node("AvatarGroup", props~, children~, class~, id~)
}
