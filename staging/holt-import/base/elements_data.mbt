///|
/// Additional headless primitives wrapping remaining `holt/element` specs
/// (`Carousel`, `Resizable`, `Pagination`, `Command`, `Tree`, `Table*`,
/// `AccordionHeader`/`Trigger`/`Panel`) and structural container/layout patterns.

///|
pub fn accordion_header(
  level~ : Int32 = 3,
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node(
    "AccordionHeader",
    props=[("level", @element.Number(level.to_double()))],
    children~,
    class~,
    id~,
  )
}

///|
pub fn accordion_trigger(
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = []
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node("AccordionTrigger", props~, children~, class~, id~)
}

///|
pub fn accordion_panel(
  reveal~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("reveal", @element.Bool(reveal)),
  ]
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node("AccordionPanel", props~, children~, class~, id~)
}

///|
pub fn carousel(
  index : () -> Int32,
  axis~ : String = "horizontal",
  looping~ : Bool = false,
  gap~ : Double = 0.0,
  pagination~ : Bool = true,
  content_class~ : String = "",
  slide_class~ : String = "",
  previous_class~ : String = "",
  next_class~ : String = "",
  pagination_class~ : String = "",
  dot_class~ : String = "",
  indicator_class~ : String = "",
  previous~ : Array[@view.ViewNode] = [],
  next~ : Array[@view.ViewNode] = [],
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((Int32) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("axis", @element.String(axis)),
    ("looping", @element.Bool(looping)),
    ("gap", @element.Number(gap)),
    ("pagination", @element.Bool(pagination)),
  ]
  if content_class != "" {
    props.push(("content_class", @element.String(content_class)))
  }
  if slide_class != "" {
    props.push(("slide_class", @element.String(slide_class)))
  }
  if previous_class != "" {
    props.push(("previous_class", @element.String(previous_class)))
  }
  if next_class != "" {
    props.push(("next_class", @element.String(next_class)))
  }
  if pagination_class != "" {
    props.push(("pagination_class", @element.String(pagination_class)))
  }
  if dot_class != "" {
    props.push(("dot_class", @element.String(dot_class)))
  }
  if indicator_class != "" {
    props.push(("indicator_class", @element.String(indicator_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if previous.length() > 0 {
    slots.push(("previous", previous))
  }
  if next.length() > 0 {
    slots.push(("next", next))
  }
  @view.element_node(
    "Carousel",
    props~,
    dyn_props=[("index", fn() { Some(@element.Number(index().to_double())) })],
    children~,
    slots~,
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.Number(n))) => cb(n.to_int())
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn resizable(
  sizes : () -> String,
  axis~ : String = "horizontal",
  min~ : Double = 0.0,
  disabled~ : Bool = false,
  on_change~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node(
    "Resizable",
    props=[
      ("axis", @element.String(axis)),
      ("min", @element.Number(min)),
      ("disabled", @element.Bool(disabled)),
    ],
    dyn_props=[("sizes", fn() { Some(@element.String(sizes())) })],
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
pub fn pagination(
  page : () -> Int32,
  total_pages~ : Int32 = 1,
  visible_pages~ : Int32 = 5,
  compact~ : Bool = false,
  disabled~ : Bool = false,
  item_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_change~ : ((Int32) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("total_pages", @element.Number(total_pages.to_double())),
    ("visible_pages", @element.Number(visible_pages.to_double())),
    ("compact", @element.Bool(compact)),
    ("disabled", @element.Bool(disabled)),
  ]
  if item_class != "" {
    props.push(("item_class", @element.String(item_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Pagination",
    props~,
    dyn_props=[("page", fn() { Some(@element.Number(page().to_double())) })],
    children~,
    on_event=Some(fn(ev, payload) {
      if ev == "change" {
        match (on_change, payload) {
          (Some(cb), Some(@element.Number(n))) => cb(n.to_int())
          _ => ()
        }
      }
    }),
    class~,
    id~,
  )
}

///|
pub fn command(
  items_json : Json,
  query : () -> String,
  placeholder~ : String = "Type a command...",
  searchable~ : Bool = true,
  filterable~ : Bool = true,
  search_bar_class~ : String = "",
  search_class~ : String = "",
  list_class~ : String = "",
  item_class~ : String = "",
  group_class~ : String = "",
  separator_class~ : String = "",
  header~ : Array[@view.ViewNode] = [],
  footer~ : Array[@view.ViewNode] = [],
  empty~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  on_select~ : ((String) -> Unit)? = None,
  on_query_change~ : ((String) -> Unit)? = None,
  on_cancel~ : (() -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("items", @element.Json(items_json)),
    ("placeholder", @element.String(placeholder)),
    ("searchable", @element.Bool(searchable)),
    ("filterable", @element.Bool(filterable)),
  ]
  if search_bar_class != "" {
    props.push(("search_bar_class", @element.String(search_bar_class)))
  }
  if search_class != "" {
    props.push(("search_class", @element.String(search_class)))
  }
  if list_class != "" {
    props.push(("list_class", @element.String(list_class)))
  }
  if item_class != "" {
    props.push(("item_class", @element.String(item_class)))
  }
  if group_class != "" {
    props.push(("group_class", @element.String(group_class)))
  }
  if separator_class != "" {
    props.push(("separator_class", @element.String(separator_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  let slots : Array[(String, Array[@view.ViewNode])] = []
  if header.length() > 0 {
    slots.push(("header", header))
  }
  if footer.length() > 0 {
    slots.push(("footer", footer))
  }
  if empty.length() > 0 {
    slots.push(("empty", empty))
  }
  @view.element_node(
    "Command",
    props~,
    dyn_props=[("query", fn() { Some(@element.String(query())) })],
    slots~,
    on_event=Some(fn(ev, payload) {
      match ev {
        "select" =>
          match (on_select, payload) {
            (Some(cb), Some(@element.String(s))) => cb(s)
            _ => ()
          }
        "query_change" =>
          match (on_query_change, payload) {
            (Some(cb), Some(@element.String(s))) => cb(s)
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
pub fn tree_view(
  items_json : Json,
  expanded : () -> Array[String],
  selected : () -> String?,
  disabled~ : Bool = false,
  list_class~ : String = "",
  item_class~ : String = "",
  accessibility_label~ : String? = None,
  on_expanded_change~ : ((Array[String]) -> Unit)? = None,
  on_selected_change~ : ((String) -> Unit)? = None,
  on_action~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = [
    ("items", @element.Json(items_json)),
    ("disabled", @element.Bool(disabled)),
  ]
  if list_class != "" {
    props.push(("list_class", @element.String(list_class)))
  }
  if item_class != "" {
    props.push(("item_class", @element.String(item_class)))
  }
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node(
    "Tree",
    props~,
    dyn_props=[
      (
        "expanded",
        fn() { Some(@element.Json(Json::array(expanded().map(Json::string)))) },
      ),
      (
        "selected",
        fn() {
          match selected() {
            Some(s) => Some(@element.String(s))
            None => Some(@element.Json(Json::null()))
          }
        },
      ),
    ],
    on_event=Some(fn(ev, payload) {
      match ev {
        "expanded_change" =>
          match (on_expanded_change, payload) {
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
        "selected_change" =>
          match (on_selected_change, payload) {
            (Some(cb), Some(@element.String(s))) => cb(s)
            _ => ()
          }
        "action" =>
          match (on_action, payload) {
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
pub fn table(
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let props : Array[(String, @element.PropValue)] = []
  push_opt_str_prop(props, "accessibilityLabel", accessibility_label)
  @view.element_node("Table", props~, children~, class~, id~)
}

///|
pub fn table_header(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node("TableHeader", children~, class~, id~)
}

///|
pub fn table_body(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node("TableBody", children~, class~, id~)
}

///|
pub fn table_footer(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node("TableFooter", children~, class~, id~)
}

///|
pub fn table_row(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node("TableRow", children~, class~, id~)
}

///|
pub fn table_head(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node("TableHead", children~, class~, id~)
}

///|
pub fn table_cell(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node("TableCell", children~, class~, id~)
}

///|
pub fn table_caption(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.element_node("TableCaption", children~, class~, id~)
}

///|
pub fn menubar(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "flex-row items-center gap-1",
  id~ : String = "",
) -> @view.ViewNode {
  toolbar(axis="horizontal", children~, class~, id~)
}

///|
pub fn navigation_menu(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "flex-row items-center gap-1",
  id~ : String = "",
) -> @view.ViewNode {
  toolbar(axis="horizontal", children~, class~, id~)
}

///|
pub fn drawer(
  open : () -> Bool,
  side~ : String = "bottom",
  close_on_swipe~ : Bool = true,
  panel_class~ : String = "",
  backdrop_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  on_open_change~ : ((Bool) -> Unit)? = None,
  on_cancel~ : (() -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  sheet(
    open,
    side~,
    close_on_swipe~,
    panel_class~,
    backdrop_class~,
    children~,
    on_open_change~,
    on_cancel~,
    class~,
    id~,
  )
}

///|
pub fn sonner(
  open : () -> Bool,
  placement~ : String = "bottom",
  align~ : String = "end",
  popup_class~ : String = "",
  item_class~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  on_change~ : ((Bool) -> Unit)? = None,
  on_dismiss~ : ((String) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  toast_stack(
    open,
    placement~,
    align~,
    popup_class~,
    item_class~,
    children~,
    on_change~,
    on_dismiss~,
    class~,
    id~,
  )
}

///|
pub fn data_table(
  children~ : Array[@view.ViewNode] = [],
  accessibility_label~ : String? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  table(children~, accessibility_label~, class~, id~)
}

///|
pub fn aspect_ratio(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.view(id~, class~, children~)
}

///|
pub fn alert(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.column(id~, class~, children~).str_prop("accessibilityRole", "alert")
}

///|
pub fn card(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.column(id~, class~, children~)
}

///|
pub fn kbd(
  text : String,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.view(id~, class~, children=[@view.text(text)])
}

///|
pub fn empty(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.column(id~, class~, children~)
}

///|
pub fn skeleton(class~ : String = "", id~ : String = "") -> @view.ViewNode {
  @view.view(id~, class~)
}

///|
pub fn spinner(class~ : String = "", id~ : String = "") -> @view.ViewNode {
  @view.view(id~, class~)
}

///|
pub fn typography(
  text : String,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.text(text, class~, id~)
}

///|
pub fn field(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.column(id~, class~, children~)
}

///|
pub fn input_group(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "flex-row items-center",
  id~ : String = "",
) -> @view.ViewNode {
  @view.row(id~, class~, children~)
}

///|
pub fn chart(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.column(id~, class~, children~)
}

///|
pub fn sidebar(
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "flex-col",
  id~ : String = "",
) -> @view.ViewNode {
  @view.column(id~, class~, children~)
}

///|
pub fn direction(
  dir~ : String = "ltr",
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  @view.view(id~, class~, children~).str_prop("dir", dir)
}
