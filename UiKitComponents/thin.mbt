///|
/// Generated thin functions (P4b/P4c "migration skeleton"): one
/// prefix-free entry per prop-bag catalog component. Each assembles a
/// `PropBag` from labelled arguments, maps component events to the typed
/// callbacks, and mounts the entry registered under the component name in
/// the nearest `KitEnv` (falling back to the static catalog entry).
/// Callbacks are `Unit` closures (§3.2); state is owned by the caller
/// (controlled), so `sync` patches are not applied here.
/// Regenerate with the table in COMPONENT_AUTHORING_PROGRESS.md (P4c).

///|
fn pairs_value(items : Array[(String, String)]) -> @spec.PropValue {
  Json(
    Json::array(
      items.map(fn(p) { Json::array([Json::string(p.0), Json::string(p.1)]) }),
    ),
  )
}

///|
let fallback_cache : Ref[@UiKitAuthoring.ComponentRegistry?] = Ref(None)

///|
fn fallback_entry(name : String) -> @UiKitAuthoring.RegistryEntry {
  let reg = match fallback_cache.val {
    Some(r) => r
    None => {
      let r = catalog_registry()
      fallback_cache.val = Some(r)
      r
    }
  }
  match reg.get(name) {
    Some(e) => e
    None => abort("UiKitComponents: " + name + " is not a catalog entry")
  }
}

///|
fn common_props(
  bag : @spec.PropBag,
  testid : String,
  class : String,
) -> @spec.PropBag {
  let b1 = if testid.is_empty() { bag } else { bag.set("testid", Str(testid)) }
  if class.is_empty() {
    b1
  } else {
    b1.set("class", Str(class))
  }
}

///|
/// `Badge` (catalog entry; see `@spec.find_component_spec("Badge")`).
pub fn[PProps, Msg, R] badge(
  h : @Ui.ViewCtx[PProps],
  label~ : String = "Badge",
  tone~ : String = "neutral",
  dot~ : Bool = false,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("label", Str(label)),
    ("tone", Str(tone)),
    ("dot", Bool(dot)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Badge",
    fallback_entry("Badge"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Card` (catalog entry; see `@spec.find_component_spec("Card")`).
pub fn[PProps, Msg, R] card(
  h : @Ui.ViewCtx[PProps],
  title? : String,
  detail? : String,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([])
  let bag = match title {
    Some(v) => bag.set("title", Str(v))
    None => bag
  }
  let bag = match detail {
    Some(v) => bag.set("detail", Str(v))
    None => bag
  }
  @UiKitAuthoring.mount_bag_named(
    h,
    "Card",
    fallback_entry("Card"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Checkbox` (catalog entry; see `@spec.find_component_spec("Checkbox")`).
pub fn[PProps, Msg, R] checkbox(
  h : @Ui.ViewCtx[PProps],
  checked~ : Bool = false,
  label~ : String = "Option",
  disabled~ : Bool = false,
  on_change? : (Bool) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("checked", Bool(checked)),
    ("label", Str(label)),
    ("disabled", Bool(disabled)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Checkbox",
    fallback_entry("Checkbox"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("change", [Bool(v), ..]) =>
          match on_change {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Tabs` (catalog entry; see `@spec.find_component_spec("Tabs")`).
pub fn[PProps, Msg, R] tabs(
  h : @Ui.ViewCtx[PProps],
  items~ : Array[(String, String)] = [],
  active~ : String = "",
  on_select? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", pairs_value(items)),
    ("active", Str(active)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Tabs",
    fallback_entry("Tabs"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("select", [Str(v), ..]) =>
          match on_select {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Input` (catalog entry; see `@spec.find_component_spec("Input")`).
pub fn[PProps, Msg, R] input(
  h : @Ui.ViewCtx[PProps],
  value~ : String = "",
  placeholder~ : String = "",
  input_type~ : String = "text",
  disabled~ : Bool = false,
  invalid~ : Bool = false,
  on_input? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("value", Str(value)),
    ("placeholder", Str(placeholder)),
    ("input_type", Str(input_type)),
    ("disabled", Bool(disabled)),
    ("invalid", Bool(invalid)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Input",
    fallback_entry("Input"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("input", [Str(v), ..]) =>
          match on_input {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `TextArea` (catalog entry; see `@spec.find_component_spec("TextArea")`).
pub fn[PProps, Msg, R] text_area(
  h : @Ui.ViewCtx[PProps],
  value~ : String = "",
  placeholder~ : String = "",
  disabled~ : Bool = false,
  on_input? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("value", Str(value)),
    ("placeholder", Str(placeholder)),
    ("disabled", Bool(disabled)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "TextArea",
    fallback_entry("TextArea"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("input", [Str(v), ..]) =>
          match on_input {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Field` (catalog entry; see `@spec.find_component_spec("Field")`).
pub fn[PProps, Msg, R] field(
  h : @Ui.ViewCtx[PProps],
  label~ : String = "",
  hint~ : String = "",
  error~ : String = "",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("label", Str(label)),
    ("hint", Str(hint)),
    ("error", Str(error)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Field",
    fallback_entry("Field"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Slider` (catalog entry; see `@spec.find_component_spec("Slider")`).
pub fn[PProps, Msg, R] slider(
  h : @Ui.ViewCtx[PProps],
  value~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  disabled~ : Bool = false,
  label~ : String = "",
  on_change? : (Double) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("value", Num(value)),
    ("min", Num(min)),
    ("max", Num(max)),
    ("disabled", Bool(disabled)),
    ("label", Str(label)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Slider",
    fallback_entry("Slider"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("change", [Num(v), ..]) =>
          match on_change {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Progress` (catalog entry; see `@spec.find_component_spec("Progress")`).
pub fn[PProps, Msg, R] progress(
  h : @Ui.ViewCtx[PProps],
  value~ : Double = 0.0,
  indeterminate~ : Bool = false,
  label~ : String = "",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("value", Num(value)),
    ("indeterminate", Bool(indeterminate)),
    ("label", Str(label)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Progress",
    fallback_entry("Progress"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Separator` (catalog entry; see `@spec.find_component_spec("Separator")`).
pub fn[PProps, Msg, R] separator(
  h : @Ui.ViewCtx[PProps],
  vertical~ : Bool = false,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("vertical", Bool(vertical))])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Separator",
    fallback_entry("Separator"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Callout` (catalog entry; see `@spec.find_component_spec("Callout")`).
pub fn[PProps, Msg, R] callout(
  h : @Ui.ViewCtx[PProps],
  title~ : String = "",
  tone~ : String = "neutral",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("title", Str(title)), ("tone", Str(tone))])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Callout",
    fallback_entry("Callout"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Skeleton` (catalog entry; see `@spec.find_component_spec("Skeleton")`).
pub fn[PProps, Msg, R] skeleton(
  h : @Ui.ViewCtx[PProps],
  variant~ : String = "block",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("variant", Str(variant))])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Skeleton",
    fallback_entry("Skeleton"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Avatar` (catalog entry; see `@spec.find_component_spec("Avatar")`).
pub fn[PProps, Msg, R] avatar(
  h : @Ui.ViewCtx[PProps],
  initials~ : String = "?",
  size~ : String = "md",
  tone~ : String = "accent",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("initials", Str(initials)),
    ("size", Str(size)),
    ("tone", Str(tone)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Avatar",
    fallback_entry("Avatar"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Kbd` (catalog entry; see `@spec.find_component_spec("Kbd")`).
pub fn[PProps, Msg, R] kbd(
  h : @Ui.ViewCtx[PProps],
  text~ : String = "⌘K",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("text", Str(text))])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Kbd",
    fallback_entry("Kbd"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `RadioGroup` (catalog entry; see `@spec.find_component_spec("RadioGroup")`).
pub fn[PProps, Msg, R] radio_group(
  h : @Ui.ViewCtx[PProps],
  options~ : Array[(String, String)] = [],
  value~ : String = "",
  disabled~ : Bool = false,
  on_change? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("options", pairs_value(options)),
    ("value", Str(value)),
    ("disabled", Bool(disabled)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "RadioGroup",
    fallback_entry("RadioGroup"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("change", [Str(v), ..]) =>
          match on_change {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `ToggleGroup` (catalog entry; see `@spec.find_component_spec("ToggleGroup")`).
pub fn[PProps, Msg, R] toggle_group(
  h : @Ui.ViewCtx[PProps],
  options~ : Array[(String, String)] = [],
  active~ : String = "",
  selected_ids~ : Array[String] = [],
  disabled~ : Bool = false,
  fill~ : Bool = false,
  on_toggle? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("options", pairs_value(options)),
    ("active", Str(active)),
    ("selected_ids", @UiKitAuthoring.encode_str_array(selected_ids)),
    ("disabled", Bool(disabled)),
    ("fill", Bool(fill)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "ToggleGroup",
    fallback_entry("ToggleGroup"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("toggle", [Str(v), ..]) =>
          match on_toggle {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Accordion` (catalog entry; see `@spec.find_component_spec("Accordion")`).
pub fn[PProps, Msg, R] accordion(
  h : @Ui.ViewCtx[PProps],
  items~ : Array[(String, String)] = [],
  active~ : String = "",
  open_ids~ : Array[String] = [],
  on_toggle? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", pairs_value(items)),
    ("active", Str(active)),
    ("open_ids", @UiKitAuthoring.encode_str_array(open_ids)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Accordion",
    fallback_entry("Accordion"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("toggle", [Str(v), ..]) =>
          match on_toggle {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Sheet` (catalog entry; see `@spec.find_component_spec("Sheet")`).
pub fn[PProps, Msg, R] sheet(
  h : @Ui.ViewCtx[PProps],
  open~ : Bool = false,
  side~ : String = "right",
  close_on_backdrop~ : Bool = true,
  on_dismiss? : () -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("open", Bool(open)),
    ("side", Str(side)),
    ("close_on_backdrop", Bool(close_on_backdrop)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Sheet",
    fallback_entry("Sheet"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("dismiss", _) =>
          match on_dismiss {
            Some(f) => f()
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Popover` (catalog entry; see `@spec.find_component_spec("Popover")`).
pub fn[PProps, Msg, R] popover(
  h : @Ui.ViewCtx[PProps],
  open~ : Bool = false,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("open", Bool(open))])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Popover",
    fallback_entry("Popover"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Tooltip` (catalog entry; see `@spec.find_component_spec("Tooltip")`).
pub fn[PProps, Msg, R] tooltip(
  h : @Ui.ViewCtx[PProps],
  text~ : String = "",
  open~ : Bool = true,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("text", Str(text)), ("open", Bool(open))])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Tooltip",
    fallback_entry("Tooltip"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Menu` (catalog entry; see `@spec.find_component_spec("Menu")`).
pub fn[PProps, Msg, R] menu(
  h : @Ui.ViewCtx[PProps],
  items~ : Json = Json::array([]),
  open~ : Bool = true,
  highlighted~ : String = "",
  on_select? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", Json(items)),
    ("open", Bool(open)),
    ("highlighted", Str(highlighted)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Menu",
    fallback_entry("Menu"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("select", [Str(v), ..]) =>
          match on_select {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Select` (catalog entry; see `@spec.find_component_spec("Select")`).
pub fn[PProps, Msg, R] select(
  h : @Ui.ViewCtx[PProps],
  options~ : Array[(String, String)] = [],
  value~ : String = "",
  placeholder~ : String = "Select…",
  open~ : Bool = false,
  highlighted~ : String = "",
  disabled~ : Bool = false,
  on_open_change? : (Bool) -> Unit,
  on_select? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("options", pairs_value(options)),
    ("value", Str(value)),
    ("placeholder", Str(placeholder)),
    ("open", Bool(open)),
    ("highlighted", Str(highlighted)),
    ("disabled", Bool(disabled)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Select",
    fallback_entry("Select"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("open_change", [Bool(v), ..]) =>
          match on_open_change {
            Some(f) => f(v)
            None => ()
          }
        ("select", [Str(v), ..]) =>
          match on_select {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Toast` (catalog entry; see `@spec.find_component_spec("Toast")`).
pub fn[PProps, Msg, R] toast(
  h : @Ui.ViewCtx[PProps],
  title~ : String = "Notification",
  body~ : String = "",
  open~ : Bool = true,
  on_dismiss? : () -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("title", Str(title)),
    ("body", Str(body)),
    ("open", Bool(open)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Toast",
    fallback_entry("Toast"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("dismiss", _) =>
          match on_dismiss {
            Some(f) => f()
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Breadcrumb` (catalog entry; see `@spec.find_component_spec("Breadcrumb")`).
pub fn[PProps, Msg, R] breadcrumb(
  h : @Ui.ViewCtx[PProps],
  items~ : Array[(String, String)] = [],
  separator~ : String = "/",
  on_navigate? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", pairs_value(items)),
    ("separator", Str(separator)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Breadcrumb",
    fallback_entry("Breadcrumb"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("navigate", [Str(v), ..]) =>
          match on_navigate {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `Pagination` (catalog entry; see `@spec.find_component_spec("Pagination")`).
pub fn[PProps, Msg, R] pagination(
  h : @Ui.ViewCtx[PProps],
  page~ : Int32 = 1,
  total_pages~ : Int32 = 1,
  disabled~ : Bool = false,
  prev_label~ : String = "Prev",
  next_label~ : String = "Next",
  on_change? : (Int32) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("page", Num(page.to_double())),
    ("total_pages", Num(total_pages.to_double())),
    ("disabled", Bool(disabled)),
    ("prev_label", Str(prev_label)),
    ("next_label", Str(next_label)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Pagination",
    fallback_entry("Pagination"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("change", [Num(v), ..]) =>
          match on_change {
            Some(f) => f(v.to_int())
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `EmptyState` (catalog entry; see `@spec.find_component_spec("EmptyState")`).
pub fn[PProps, Msg, R] empty_state(
  h : @Ui.ViewCtx[PProps],
  title~ : String = "Empty",
  detail~ : String = "",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("title", Str(title)), ("detail", Str(detail))])
  @UiKitAuthoring.mount_bag_named(
    h,
    "EmptyState",
    fallback_entry("EmptyState"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Combobox` (catalog entry; see `@spec.find_component_spec("Combobox")`).
pub fn[PProps, Msg, R] combobox(
  h : @Ui.ViewCtx[PProps],
  options~ : Array[(String, String)] = [],
  query~ : String = "",
  placeholder~ : String = "Search…",
  open~ : Bool = false,
  selected~ : String = "",
  on_query? : (String) -> Unit,
  on_select? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("options", pairs_value(options)),
    ("query", Str(query)),
    ("placeholder", Str(placeholder)),
    ("open", Bool(open)),
    ("selected", Str(selected)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Combobox",
    fallback_entry("Combobox"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("query", [Str(v), ..]) =>
          match on_query {
            Some(f) => f(v)
            None => ()
          }
        ("select", [Str(v), ..]) =>
          match on_select {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `CommandPalette` (catalog entry; see `@spec.find_component_spec("CommandPalette")`).
pub fn[PProps, Msg, R] command_palette(
  h : @Ui.ViewCtx[PProps],
  commands~ : Json = Json::array([]),
  open~ : Bool = false,
  query~ : String = "",
  placeholder~ : String = "Type a command…",
  highlighted~ : String = "",
  on_query? : (String) -> Unit,
  on_select? : (String) -> Unit,
  on_dismiss? : () -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("commands", Json(commands)),
    ("open", Bool(open)),
    ("query", Str(query)),
    ("placeholder", Str(placeholder)),
    ("highlighted", Str(highlighted)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "CommandPalette",
    fallback_entry("CommandPalette"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("query", [Str(v), ..]) =>
          match on_query {
            Some(f) => f(v)
            None => ()
          }
        ("select", [Str(v), ..]) =>
          match on_select {
            Some(f) => f(v)
            None => ()
          }
        ("dismiss", _) =>
          match on_dismiss {
            Some(f) => f()
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `DataTable` (catalog entry; see `@spec.find_component_spec("DataTable")`).
pub fn[PProps, Msg, R] data_table(
  h : @Ui.ViewCtx[PProps],
  columns~ : Json = Json::array([]),
  rows~ : Json = Json::array([]),
  selected_id~ : String = "",
  sort_column~ : String = "",
  sort_dir~ : String = "",
  on_sort? : (String) -> Unit,
  on_select? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("columns", Json(columns)),
    ("rows", Json(rows)),
    ("selected_id", Str(selected_id)),
    ("sort_column", Str(sort_column)),
    ("sort_dir", Str(sort_dir)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "DataTable",
    fallback_entry("DataTable"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("sort", [Str(v), ..]) =>
          match on_sort {
            Some(f) => f(v)
            None => ()
          }
        ("select", [Str(v), ..]) =>
          match on_select {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `TreeView` (catalog entry; see `@spec.find_component_spec("TreeView")`).
pub fn[PProps, Msg, R] tree_view(
  h : @Ui.ViewCtx[PProps],
  rows~ : Json = Json::array([]),
  selected_id~ : String = "",
  on_toggle? : (String) -> Unit,
  on_select? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("rows", Json(rows)),
    ("selected_id", Str(selected_id)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "TreeView",
    fallback_entry("TreeView"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("toggle", [Str(v), ..]) =>
          match on_toggle {
            Some(f) => f(v)
            None => ()
          }
        ("select", [Str(v), ..]) =>
          match on_select {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `NavStack` (catalog entry; see `@spec.find_component_spec("NavStack")`).
pub fn[PProps, Msg, R] nav_stack(
  h : @Ui.ViewCtx[PProps],
  title~ : String = "",
  subtitle~ : String = "",
  back_label~ : String = "Back",
  can_back~ : Bool = false,
  header_hidden~ : Bool = false,
  large_title~ : Bool = false,
  on_back? : () -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("title", Str(title)),
    ("subtitle", Str(subtitle)),
    ("back_label", Str(back_label)),
    ("can_back", Bool(can_back)),
    ("header_hidden", Bool(header_hidden)),
    ("large_title", Bool(large_title)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "NavStack",
    fallback_entry("NavStack"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("back", _) =>
          match on_back {
            Some(f) => f()
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// `NavTabs` (catalog entry; see `@spec.find_component_spec("NavTabs")`).
pub fn[PProps, Msg, R] nav_tabs(
  h : @Ui.ViewCtx[PProps],
  items~ : Array[(String, String)] = [],
  active~ : String = "",
  placement~ : String = "top",
  on_change? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", pairs_value(items)),
    ("active", Str(active)),
    ("placement", Str(placement)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "NavTabs",
    fallback_entry("NavTabs"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("change", [Str(v), ..]) =>
          match on_change {
            Some(f) => f(v)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}

///|
/// The prefix-free single facade (§3.5 rule 2, P4b): `Button`, `Switch`
/// and `Dialog` are the typed authoring pilots; the P6a stateful-input
/// batch (`SegmentedControl`, `StepperControl`, `NumberInput`,
/// `SecureField`, `OtpInput`) follows the same shape.
pub using @UiKitAuthoring {
  button,
  switch,
  dialog,
  segmented_control,
  stepper_control,
  number_input,
  secure_field,
  otp_input,
  calendar_grid,
  date_picker,
  time_field,
  color_picker,
  emoji_picker,
}
