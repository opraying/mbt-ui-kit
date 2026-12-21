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
/// The binds map of a thin function with one bindable key.
fn bind_one(
  key : String,
  bind : @UiKitAuthoring.BagBind?,
) -> Map[String, @UiKitAuthoring.BagBind] {
  match bind {
    Some(b) => Map([(key, b)])
    None => Map([])
  }
}

///|
/// The value a stateful key starts from: the binding's current value, else
/// the caller's initial value.
fn[T] seed(bind : @Ui.Bind[T]?, initial : T) -> T {
  match bind {
    Some(b) => b.peek()
    None => initial
  }
}

///|
fn binds_of(
  pairs : Array[(String, @UiKitAuthoring.BagBind?)],
) -> Map[String, @UiKitAuthoring.BagBind] {
  let out : Map[String, @UiKitAuthoring.BagBind] = Map([])
  for p in pairs {
    match p.1 {
      Some(b) => out[p.0] = b
      None => ()
    }
  }
  out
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
pub fn[Msg, R] badge(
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
    "Badge",
    fallback_entry("Badge"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Tabs` (catalog entry; see `@spec.find_component_spec("Tabs")`).
pub fn[Msg, R] tabs(
  items~ : Array[@spec.Item] = [],
  active? : @Ui.Bind[String],
  initial~ : String = "",
  on_change? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", @spec.items_value(items)),
    ("active", Str(seed(active, initial))),
  ])
  @UiKitAuthoring.mount_bag_named(
    "Tabs",
    fallback_entry("Tabs"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=fn(ev, args) {
        match (ev, args) {
          ("change", [Str(v), ..]) =>
            match on_change {
              Some(f) => f(v)
              None => ()
            }
          _ => ()
        }
      },
      binds=bind_one("active", active.map(@UiKitAuthoring.BagBind::str)),
    ),
    key?,
  )
}

///|
/// `Input` (catalog entry; see `@spec.find_component_spec("Input")`).
pub fn[Msg, R] input(
  value~ : String = "",
  placeholder~ : String = "",
  kind~ : String = "text",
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
    ("kind", Str(kind)),
    ("disabled", Bool(disabled)),
    ("invalid", Bool(invalid)),
  ])
  @UiKitAuthoring.mount_bag_named(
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
/// `Field` (catalog entry; see `@spec.find_component_spec("Field")`).
pub fn[Msg, R] field(
  label~ : String = "",
  hint~ : String = "",
  error~ : String = "",
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("label", Str(label)),
    ("hint", Str(hint)),
    ("error", Str(error)),
  ])
  let slots : Array[(String, @Ui.ViewNode[Msg, R])] = []
  push_slot(slots, "default", children, column=true)
  @UiKitAuthoring.mount_bag_named_slots(
    "Field",
    fallback_entry("Field"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    slots,
    key?,
  )
}

///|
/// `Slider` (catalog entry; see `@spec.find_component_spec("Slider")`).
/// `value` binds the value (spec v11 §0.3); without it the component keeps
/// it, starting at `initial`. `on_change` reports each change.
pub fn[Msg, R] slider(
  value? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  disabled~ : Bool = false,
  label~ : String = "",
  on_change? : (Double) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("value", Num(seed(value, initial))),
    ("min", Num(min)),
    ("max", Num(max)),
    ("step", Num(step)),
    ("disabled", Bool(disabled)),
    ("label", Str(label)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "Slider",
    fallback_entry("Slider"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=fn(ev, args) {
        match (ev, args) {
          ("change", [Num(v), ..]) =>
            match on_change {
              Some(f) => f(v)
              None => ()
            }
          _ => ()
        }
      },
      binds=bind_one("value", value.map(@UiKitAuthoring.BagBind::num)),
    ),
    key?,
  )
}

///|
/// `Progress` (catalog entry; see `@spec.find_component_spec("Progress")`).
pub fn[Msg, R] progress(
  value~ : Double = 0.0,
  indeterminate~ : Bool = false,
  label~ : String = "",
  tone~ : String = "",
  variant~ : String = "bar",
  size~ : Int32 = 40,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("value", Num(value)),
    ("indeterminate", Bool(indeterminate)),
    ("label", Str(label)),
    ("tone", Str(tone)),
    ("variant", Str(variant)),
    ("size", Num(size.to_double())),
  ])
  @UiKitAuthoring.mount_bag_named(
    "Progress",
    fallback_entry("Progress"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Separator` (catalog entry; see `@spec.find_component_spec("Separator")`).
pub fn[Msg, R] separator(
  vertical~ : Bool = false,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("vertical", Bool(vertical))])
  @UiKitAuthoring.mount_bag_named(
    "Separator",
    fallback_entry("Separator"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Callout` (catalog entry; see `@spec.find_component_spec("Callout")`).
pub fn[Msg, R] callout(
  title~ : String = "",
  body~ : String = "",
  tone~ : String = "neutral",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("title", Str(title)),
    ("body", Str(body)),
    ("tone", Str(tone)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "Callout",
    fallback_entry("Callout"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Skeleton` (catalog entry; see `@spec.find_component_spec("Skeleton")`).
pub fn[Msg, R] skeleton(
  variant~ : String = "block",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("variant", Str(variant))])
  @UiKitAuthoring.mount_bag_named(
    "Skeleton",
    fallback_entry("Skeleton"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Avatar` (catalog entry; see `@spec.find_component_spec("Avatar")`).
pub fn[Msg, R] avatar(
  initials~ : String = "?",
  size~ : String = "md",
  size_px? : Double,
  bg? : UInt32,
  tone~ : String = "accent",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut bag = @spec.PropBag::of([
    ("initials", Str(initials)),
    ("size", Str(size)),
    ("tone", Str(tone)),
  ])
  match size_px {
    Some(px) => bag = bag.set("size_px", Num(px))
    None => ()
  }
  match bg {
    Some(c) => bag = bag.set("bg", Num((c & 0xFFFFFFU).to_double()))
    None => ()
  }
  @UiKitAuthoring.mount_bag_named(
    "Avatar",
    fallback_entry("Avatar"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Kbd` (catalog entry; see `@spec.find_component_spec("Kbd")`).
pub fn[Msg, R] kbd(
  text~ : String = "⌘K",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("text", Str(text))])
  @UiKitAuthoring.mount_bag_named(
    "Kbd",
    fallback_entry("Kbd"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `Accordion` (catalog entry; see `@spec.find_component_spec("Accordion")`).
pub fn[Msg, R] accordion(
  items~ : Array[@spec.Item] = [],
  active? : @Ui.Bind[String],
  initial~ : String = "",
  open_ids~ : Array[String] = [],
  on_toggle? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", @spec.items_value(items)),
    ("active", Str(seed(active, initial))),
    ("open_ids", @UiKitAuthoring.encode_str_array(open_ids)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "Accordion",
    fallback_entry("Accordion"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=fn(ev, args) {
        match (ev, args) {
          ("toggle", [Str(v), ..]) =>
            match on_toggle {
              Some(f) => f(v)
              None => ()
            }
          _ => ()
        }
      },
      binds=bind_one("active", active.map(@UiKitAuthoring.BagBind::str)),
    ),
    key?,
  )
}

///|
/// `Sheet` (catalog entry; see `@spec.find_component_spec("Sheet")`).
pub fn[Msg, R] sheet(
  open? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  side~ : String = "right",
  title~ : String = "",
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  close_on_backdrop~ : Bool = true,
  on_dismiss? : () -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("open", Bool(seed(open, initial))),
    ("side", Str(side)),
    ("title", Str(title)),
    ("close_on_backdrop", Bool(close_on_backdrop)),
  ])
  let slots : Array[(String, @Ui.ViewNode[Msg, R])] = []
  push_slot(slots, "default", children, column=true)
  @UiKitAuthoring.mount_bag_named_slots(
    "Sheet",
    fallback_entry("Sheet"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=fn(ev, args) {
        match (ev, args) {
          ("dismiss", _) =>
            match on_dismiss {
              Some(f) => f()
              None => ()
            }
          _ => ()
        }
      },
      binds=bind_one("open", open.map(@UiKitAuthoring.BagBind::bool)),
    ),
    slots,
    key?,
  )
}

///|
/// `Menu` (catalog entry; see `@spec.find_component_spec("Menu")`).
pub fn[Msg, R] menu(
  items~ : Array[@spec.Item] = [],
  open~ : Bool = true,
  highlighted~ : String = "",
  on_select? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", @spec.items_value(items)),
    ("open", Bool(open)),
    ("highlighted", Str(highlighted)),
  ])
  @UiKitAuthoring.mount_bag_named(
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
pub fn[Msg, R] select(
  items~ : Array[@spec.Item] = [],
  value? : @Ui.Bind[String],
  initial_value~ : String = "",
  placeholder~ : String = "Select…",
  open? : @Ui.Bind[Bool],
  initial_open~ : Bool = false,
  highlighted~ : String = "",
  disabled~ : Bool = false,
  on_open_change? : (Bool) -> Unit,
  on_change? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", @spec.items_value(items)),
    ("value", Str(seed(value, initial_value))),
    ("placeholder", Str(placeholder)),
    ("open", Bool(seed(open, initial_open))),
    ("highlighted", Str(highlighted)),
    ("disabled", Bool(disabled)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "Select",
    fallback_entry("Select"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=fn(ev, args) {
        match (ev, args) {
          ("open_change", [Bool(v), ..]) =>
            match on_open_change {
              Some(f) => f(v)
              None => ()
            }
          ("change", [Str(v), ..]) =>
            match on_change {
              Some(f) => f(v)
              None => ()
            }
          _ => ()
        }
      },
      binds=binds_of([
        ("value", value.map(@UiKitAuthoring.BagBind::str)),
        ("open", open.map(@UiKitAuthoring.BagBind::bool)),
      ]),
    ),
    key?,
  )
}

///|
/// `Toast` (catalog entry; see `@spec.find_component_spec("Toast")`).
pub fn[Msg, R] toast(
  title~ : String = "Notification",
  body~ : String = "",
  tone~ : String = "",
  open? : @Ui.Bind[Bool],
  initial~ : Bool = true,
  on_dismiss? : () -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("title", Str(title)),
    ("body", Str(body)),
    ("tone", Str(tone)),
    ("open", Bool(seed(open, initial))),
  ])
  @UiKitAuthoring.mount_bag_named(
    "Toast",
    fallback_entry("Toast"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=fn(ev, args) {
        match (ev, args) {
          ("dismiss", _) =>
            match on_dismiss {
              Some(f) => f()
              None => ()
            }
          _ => ()
        }
      },
      binds=bind_one("open", open.map(@UiKitAuthoring.BagBind::bool)),
    ),
    key?,
  )
}

///|
/// `Breadcrumb` (catalog entry; see `@spec.find_component_spec("Breadcrumb")`).
pub fn[Msg, R] breadcrumb(
  items~ : Array[@spec.Item] = [],
  separator~ : String = "/",
  on_navigate? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  // An item with `href` renders as a semantic link.
  let items_value = @spec.items_value(items)
  let bag = @spec.PropBag::of([
    ("items", items_value),
    ("separator", Str(separator)),
  ])
  @UiKitAuthoring.mount_bag_named(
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
/// `EmptyState` (catalog entry; see `@spec.find_component_spec("EmptyState")`).
pub fn[Msg, R] empty_state(
  title~ : String = "Empty",
  detail~ : String = "",
  icon? : @Ui.ViewNode[Msg, R],
  action_label~ : String = "",
  on_action? : () -> Unit,
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("title", Str(title)),
    ("detail", Str(detail)),
    ("action_label", Str(action_label)),
  ])
  let slots : Array[(String, @Ui.ViewNode[Msg, R])] = []
  match icon {
    Some(ic) => slots.push(("icon", ic))
    None => ()
  }
  push_slot(slots, "default", children)
  @UiKitAuthoring.mount_bag_named_slots(
    "EmptyState",
    fallback_entry("EmptyState"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      _args,
    ) {
      match ev {
        "action" =>
          match on_action {
            Some(f) => f()
            None => ()
          }
        _ => ()
      }
    }),
    slots,
    key?,
  )
}

///|
/// `NavStack` (catalog entry; see `@spec.find_component_spec("NavStack")`).
pub fn[Msg, R] nav_stack(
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
pub fn[Msg, R] nav_tabs(
  items~ : Array[@spec.Item] = [],
  active? : @Ui.Bind[String],
  initial~ : String = "",
  placement~ : String = "top",
  on_change? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", @spec.items_value(items)),
    ("active", Str(seed(active, initial))),
    ("placement", Str(placement)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "NavTabs",
    fallback_entry("NavTabs"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=fn(ev, args) {
        match (ev, args) {
          ("change", [Str(v), ..]) =>
            match on_change {
              Some(f) => f(v)
              None => ()
            }
          _ => ()
        }
      },
      binds=bind_one("active", active.map(@UiKitAuthoring.BagBind::str)),
    ),
    key?,
  )
}

///|
/// `Chip` (catalog entry; see `@spec.find_component_spec("Chip")`).
pub fn[Msg, R] chip(
  label : String,
  selected~ : Bool = false,
  on_press? : () -> Unit,
  on_change? : (Bool) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("label", Str(label)),
    ("selected", Bool(selected)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "Chip",
    fallback_entry("Chip"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("press", _) =>
          match on_press {
            Some(f) => f()
            None => ()
          }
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
/// `Spinner` (catalog entry; see `@spec.find_component_spec("Spinner")`).
pub fn[Msg, R] spinner(
  label~ : String = "",
  size~ : Int32 = 24,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("label", Str(label)),
    ("size", Num(size.to_double())),
  ])
  @UiKitAuthoring.mount_bag_named(
    "Spinner",
    fallback_entry("Spinner"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `StatCard` (catalog entry; merged with legacy `MetricCard`; see `@spec.find_component_spec("StatCard")`).
pub fn[Msg, R] stat_card(
  title : String,
  value : String,
  detail~ : String = "",
  tone~ : String = "",
  selected~ : Bool = false,
  accent? : UInt32,
  on_press? : () -> Unit,
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("title", Str(title)),
    ("value", Str(value)),
    ("detail", Str(detail)),
    ("tone", Str(tone)),
    ("selected", Bool(selected)),
  ])
  let bag = match accent {
    Some(c) => bag.set("accent", Num(c.to_double()))
    None => bag
  }
  let bag = match on_press {
    Some(_) => bag.set("__interactive", Bool(true))
    None => bag
  }
  let slots : Array[(String, @Ui.ViewNode[Msg, R])] = []
  push_slot(slots, "children", children)
  let props = @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
    ev,
    _args,
  ) {
    match ev {
      "press" =>
        match on_press {
          Some(f) => f()
          None => ()
        }
      _ => ()
    }
  })
  @UiKitAuthoring.mount_bag_named_slots(
    "StatCard",
    fallback_entry("StatCard"),
    props,
    slots,
    key?,
  )
}

///|
/// `KeyValueTable` (catalog entry; see `@spec.find_component_spec("KeyValueTable")`).
pub fn[Msg, R] key_value_table(
  rows~ : Array[(String, String)] = [],
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("rows", pairs_value(rows))])
  @UiKitAuthoring.mount_bag_named(
    "KeyValueTable",
    fallback_entry("KeyValueTable"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `LinkView` (catalog entry; see `@spec.find_component_spec("LinkView")`).
pub fn[Msg, R] link_view(
  label : String,
  href~ : String = "",
  kind~ : String = "inline",
  disabled~ : Bool = false,
  current~ : Bool = false,
  on_press? : () -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("label", Str(label)),
    ("href", Str(href)),
    ("kind", Str(kind)),
    ("disabled", Bool(disabled)),
    ("current", Bool(current)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "LinkView",
    fallback_entry("LinkView"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      _args,
    ) {
      match ev {
        "press" =>
          match on_press {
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
/// `AvatarGroup` (catalog entry; see `@spec.find_component_spec("AvatarGroup")`).
/// Each item shows `label` (initials); an `icon` of `#rrggbb` sets its background.
pub fn[Msg, R] avatar_group(
  items~ : Array[@spec.Item] = [],
  max_visible~ : Int32 = 3,
  size~ : Double = 32.0,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("items", @spec.items_value(items)),
    ("max_visible", Num(max_visible.to_double())),
    ("size", Num(size)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "AvatarGroup",
    fallback_entry("AvatarGroup"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `GlassCard` (catalog entry; see `@spec.find_component_spec("GlassCard")`).
pub fn[Msg, R] glass_card(
  title~ : String = "",
  subtitle~ : String = "",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("title", Str(title)),
    ("subtitle", Str(subtitle)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "GlassCard",
    fallback_entry("GlassCard"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    key?,
  )
}

///|
/// `ShortcutSheet` (catalog entry; see `@spec.find_component_spec("ShortcutSheet")`).
/// Each entry shows `label` (what it does) beside `shortcut` (the keys).
pub fn[Msg, R] shortcut_sheet(
  entries~ : Array[@spec.Item] = [],
  open~ : Bool = false,
  title~ : String = "Keyboard Shortcuts",
  on_dismiss? : () -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("entries", @spec.items_value(entries)),
    ("open", Bool(open)),
    ("title", Str(title)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "ShortcutSheet",
    fallback_entry("ShortcutSheet"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      _args,
    ) {
      match ev {
        "dismiss" =>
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
/// `NavScreen` (catalog entry; see `@spec.find_component_spec("NavScreen")`).
pub fn[Msg, R] nav_screen(
  content : @Ui.ViewNode[Msg, R],
  screen_key~ : String = "",
  title~ : String = "",
  subtitle~ : String = "",
  header_hidden~ : Bool = false,
  active~ : Bool = true,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKitAuthoring.with_kit_env(fn(env) {
    let design = env.design()
    let base_cls = if active {
      @skin.part_class(design, "nav.screen", extra=class)
    } else {
      "hidden"
    }
    let mut b : @Ui.ViewBuilder[Msg, R] = @Ui.ViewBuilder::make("ui:vstack")
      .attr("data-slot", "nav-screen-body")
      .attr("role", "region")
      .class_name(base_cls)
      .prop_str("class", base_cls)
      .prop_str("screen_key", screen_key)
      .prop_str("title", title)
      .prop_str("subtitle", subtitle)
      .prop_bool("header_hidden", header_hidden)
      .prop_bool("active", active)
    if !testid.is_empty() {
      b = b
        .attr("id", testid)
        .attr("data-testid", testid)
        .prop_str("testid", testid)
    }
    match key {
      Some(k) => b = b.key(k)
      None => ()
    }
    b.children([content])
  })
}

///|
/// `NavSplit` (catalog entry; see `@spec.find_component_spec("NavSplit")`).
pub fn[Msg, R] nav_split(
  content : @Ui.ViewNode[Msg, R],
  sidebar? : @Ui.ViewNode[Msg, R],
  trailing? : @Ui.ViewNode[Msg, R],
  sidebar_open~ : Bool = true,
  sidebar_width~ : Double = 240.0,
  trailing_open~ : Bool = false,
  trailing_width~ : Double = 280.0,
  title~ : String = "",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKitAuthoring.with_kit_env(fn(env) {
    let design = env.design()
    let panes : Array[@Ui.ViewNode[Msg, R]] = []
    match sidebar {
      Some(sb_node) if sidebar_open => {
        let cls = @skin.part_class(design, "nav.sidebar")
        panes.push(
          @Ui.ViewBuilder::make("ui:vstack")
          .attr("data-slot", "sidebar")
          .attr("role", "complementary")
          .class_name(cls)
          .prop_str("class", cls)
          .prop_num("width", sidebar_width)
          .children([sb_node]),
        )
      }
      _ => ()
    }
    let main_cls = @skin.part_class(
      design,
      "nav.content",
      extra="flex-1 min-w-0",
    )
    panes.push(
      @Ui.ViewBuilder::make("ui:vstack")
      .attr("data-slot", "nav-split-content")
      .class_name(main_cls)
      .prop_str("class", main_cls)
      .children([content]),
    )
    match trailing {
      Some(tr_node) if trailing_open => {
        let cls = @skin.part_class(design, "nav.trailing")
        panes.push(
          @Ui.ViewBuilder::make("ui:vstack")
          .attr("data-slot", "trailing")
          .attr("role", "complementary")
          .class_name(cls)
          .prop_str("class", cls)
          .prop_num("width", trailing_width)
          .children([tr_node]),
        )
      }
      _ => ()
    }
    let root_cls = "w-full h-full flex-row \{class}"
    let mut b : @Ui.ViewBuilder[Msg, R] = @Ui.ViewBuilder::make("ui:hstack")
      .attr("data-slot", "nav-split-root")
      .attr("role", "navigation")
      .class_name(root_cls)
      .prop_str("class", root_cls)
      .prop_str("title", title)
    if !testid.is_empty() {
      b = b
        .attr("id", testid)
        .attr("data-testid", testid)
        .prop_str("testid", testid)
    }
    match key {
      Some(k) => b = b.key(k)
      None => ()
    }
    b.children(panes)
  })
}

///|
/// Generic `TreeView` wrapper over `@UiKitAuthoring.tree_view`, flattening
/// `@UiKitBehaviors.TreeItem[T]` hierarchies with filter-keep-ancestors.
pub fn[T, Msg, R] tree_view_items(
  roots : () -> Array[@behaviors.TreeItem[T]],
  selected_id : @Reactive.Signal[String?],
  expanded_ids? : @Reactive.Signal[Array[String]],
  query~ : () -> String = fn() { "" },
  on_select? : (@behaviors.TreeFlatRow[T]) -> Unit,
  id~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let exp_map : Map[String, Bool] = Map([])
  match expanded_ids {
    Some(sig) =>
      for eid in sig.get() {
        exp_map.set(eid, true)
      }
    None => ()
  }
  let q = query().trim().to_owned().to_lower()
  let pred : ((@behaviors.TreeItem[T]) -> Bool)? = if q.is_empty() {
    None
  } else {
    Some(fn(it) { it.label.to_lower().contains(q) })
  }
  let flat_rows = @behaviors.TreeFlat::flatten(
      roots(),
      exp_map,
      filter_pred=pred,
    ).rows
  let rows : Array[@behaviors.TreeViewRow] = []
  for row in flat_rows {
    rows.push({
      id: row.id,
      label: row.label,
      depth: row.depth,
      has_children: row.expandable,
      expanded: row.expanded,
      disabled: row.disabled,
    })
  }
  let toggle_expand = fn(nid : String) {
    match expanded_ids {
      Some(sig) => {
        let next = sig.peek().copy()
        if next.contains(nid) {
          next.retain(fn(x) { x != nid })
        } else {
          next.push(nid)
        }
        ignore(sig.set(next))
      }
      None => ()
    }
  }
  let eff = if !testid.is_empty() { testid } else { id }
  @UiKitAuthoring.tree_view(
    rows~,
    selected=@Ui.Bind::signal(selected_id),
    row_testid_prefix=if eff.is_empty() { "" } else { "\{eff}-node-" },
    on_toggle=toggle_expand,
    on_select=fn(rid) {
      for r in flat_rows {
        if r.id == rid {
          if r.expandable {
            toggle_expand(rid)
          }
          match on_select {
            Some(cb) => cb(r)
            None => ()
          }
          break
        }
      }
    },
    id~,
    testid~,
    key?,
  )
}

///|
pub using @spec {type Item}

///|
pub using @behaviors {
  type Tone,
  type DataTableRow,
  type TreeViewRow,
  tone_part_key,
}

///|
/// The prefix-free single facade (§3.5 rule 2, P4b): `Button`, `Switch`
/// and `Dialog` are the typed authoring pilots; the P6a/Phase B batches
/// migrate stateful composites from `UiKitReactive` to typed authoring
/// entries.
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
  alert_dialog,
  terminal_view,
  carousel,
  collapsing_header,
  hover_card,
  menu_bar,
  object_inspector,
  collapsible,
  number_roller,
  card,
  aspect_ratio_box,
  popover,
  tooltip,
  checkbox,
  radio_group,
  text_area,
  toggle_group,
  pagination,
  combobox,
  command_palette,
  data_table,
  tree_view,
}

///|
/// Where a `Toolbar` sits: `Top` (app/window/navigation bar, a window-drag
/// region on desktop by default) or `Bottom` (status / footer bar).
#derive(Eq, Debug)
pub(all) enum ToolbarPlacement {
  Top
  Bottom
}

///|
/// Pack caller nodes into one named Mode 3 slot (none: omitted; several:
/// wrapped in a row or column container).
fn[Msg, R] push_slot(
  slots : Array[(String, @Ui.ViewNode[Msg, R])],
  name : String,
  nodes : Array[@Ui.ViewNode[Msg, R]],
  column~ : Bool = false,
) -> Unit {
  match nodes.length() {
    0 => ()
    1 => slots.push((name, nodes[0]))
    _ => {
      let tag = if column { "ui:vstack" } else { "ui:hstack" }
      let cls = if column {
        "w-full flex-col gap-0.5"
      } else {
        "flex-row items-center gap-2"
      }
      slots.push(
        (
          name,
          @Ui.ViewBuilder::make(tag).prop_str("class", cls).children(nodes),
        ),
      )
    }
  }
}

///|
fn press_emit(
  on_press : (() -> Unit)?,
) -> (String, Array[@spec.PropValue]) -> Unit {
  fn(ev, _args) {
    match (ev, on_press) {
      ("press", Some(f)) => f()
      _ => ()
    }
  }
}

///|
/// `Toolbar` (catalog entry; see `@spec.find_component_spec("Toolbar")`):
/// platform-neutral app/window bar with `leading` / `trailing` groups and a
/// centered `title` (or `children`). Put platform-only chrome such as
/// `@UiKitMacos.traffic_light_spacer()` in `leading`.
pub fn[Msg, R] toolbar(
  title~ : String = "",
  leading~ : Array[@Ui.ViewNode[Msg, R]] = [],
  trailing~ : Array[@Ui.ViewNode[Msg, R]] = [],
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  placement~ : ToolbarPlacement = Top,
  drag? : Bool,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("title", Str(title)),
    (
      "placement",
      Str(
        match placement {
          Top => "top"
          Bottom => "bottom"
        },
      ),
    ),
  ])
  let bag = match drag {
    Some(d) => bag.set("drag", Bool(d))
    None => bag
  }
  let slots : Array[(String, @Ui.ViewNode[Msg, R])] = []
  push_slot(slots, "leading", leading)
  push_slot(slots, "default", children)
  push_slot(slots, "trailing", trailing)
  @UiKitAuthoring.mount_bag_named_slots(
    "Toolbar",
    fallback_entry("Toolbar"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    slots,
    key?,
  )
}

///|
/// `ListRow` (catalog entry; see `@spec.find_component_spec("ListRow")`):
/// pressable row with title / subtitle, trailing `detail` and `chevron`,
/// and optional `leading` / `trailing` nodes.
pub fn[Msg, R] list_row(
  title : String,
  subtitle~ : String = "",
  detail~ : String = "",
  chevron~ : Bool = false,
  selected~ : Bool = false,
  disabled~ : Bool = false,
  compact~ : Bool = false,
  leading~ : Array[@Ui.ViewNode[Msg, R]] = [],
  trailing~ : Array[@Ui.ViewNode[Msg, R]] = [],
  on_press? : () -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("title", Str(title)),
    ("subtitle", Str(subtitle)),
    ("detail", Str(detail)),
    ("chevron", Bool(chevron)),
    ("selected", Bool(selected)),
    ("disabled", Bool(disabled)),
    ("compact", Bool(compact)),
  ])
  let slots : Array[(String, @Ui.ViewNode[Msg, R])] = []
  push_slot(slots, "leading", leading)
  push_slot(slots, "trailing", trailing)
  @UiKitAuthoring.mount_bag_named_slots(
    "ListRow",
    fallback_entry("ListRow"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=press_emit(on_press),
    ),
    slots,
    key?,
  )
}

///|
/// `ListSection` (catalog entry; see `@spec.find_component_spec("ListSection")`):
/// titled inset group of rows (`children`) with optional `footer` text.
pub fn[Msg, R] list_section(
  title~ : String = "",
  footer~ : String = "",
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([("title", Str(title)), ("footer", Str(footer))])
  let slots : Array[(String, @Ui.ViewNode[Msg, R])] = []
  push_slot(slots, "default", children, column=true)
  @UiKitAuthoring.mount_bag_named_slots(
    "ListSection",
    fallback_entry("ListSection"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class)),
    slots,
    key?,
  )
}
