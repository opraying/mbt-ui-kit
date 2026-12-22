///|
/// The point a host reports with `contextmenu` ("x,y"). `None` on a host that
/// reports none: the menu then opens below the content.
fn context_point(value : String) -> (Double, Double)? {
  let parts = value.split(",").map(fn(s) { s.to_owned() }).collect()
  guard parts is [x, y] else { return None }
  Some((@string.parse_double(x), @string.parse_double(y))) catch {
    _ => None
  }
}

///|
/// A menu on the secondary click, for a component that has one per row: its
/// rows call `listen`, and `view` goes right after the row `target` names.
pub struct MenuPopup {
  /// How many times it was opened (0 = closed); each opening is a new popover.
  priv shown : @Reactive.Signal[Int32]
  priv count : Ref[Int32]
  priv owner : Ref[String]
  priv point : Ref[(Double, Double)?]
  priv path : @Reactive.Signal[Array[Int32]]
  priv under : Ref[String]
  priv typed : TypeSelect
}

///|
pub fn MenuPopup::new() -> MenuPopup {
  let graph = @Reactive.Graph::default_graph()
  {
    shown: graph.signal(0),
    count: Ref(0),
    owner: Ref(""),
    point: Ref(None),
    path: graph.signal([]),
    under: Ref(""),
    typed: TypeSelect::new(),
  }
}

///|
/// What it is open for. Read in a render, that render follows it.
pub fn MenuPopup::target(self : MenuPopup) -> String? {
  if self.shown.get() > 0 {
    Some(self.owner.val)
  } else {
    None
  }
}

///|
fn MenuPopup::is_open(self : MenuPopup) -> Bool {
  self.shown.peek() > 0
}

///|
pub fn MenuPopup::close(self : MenuPopup) -> Unit {
  ignore(self.path.set([]))
  ignore(self.shown.set(0))
}

///|
/// Open for `target` at the point a `contextmenu` event carries.
pub fn MenuPopup::open(
  self : MenuPopup,
  target : String,
  at~ : String = "",
) -> Unit {
  self.owner.val = target
  self.point.val = context_point(at)
  self.under.val = ""
  self.count.val += 1
  ignore(self.path.set([]))
  ignore(self.shown.set(self.count.val))
}

///|
/// `row` opens the menu for `target`. `before` runs first (select the row) and
/// tells whether there is a menu at all.
pub fn[Msg, R] MenuPopup::listen(
  self : MenuPopup,
  row : @Ui.ViewBuilder[Msg, R],
  target : String,
  before~ : () -> Bool,
) -> @Ui.ViewBuilder[Msg, R] {
  row.on_ex("contextmenu", fn(ev) {
    ev.mark_default_prevented()
    ev.stop_propagation()
    if before() {
      self.open(target, at=ev.value())
    }
    None
  })
}

///|
fn[Msg, R] MenuPopup::view_entries(
  self : MenuPopup,
  entries : Array[@behaviors.MenuEntry],
  id : String,
  on_item : (String) -> Unit,
  design~ : @tw.DesignSystemSpec?,
  palette~ : @skin.SemanticPalette,
) -> @Ui.ViewNode[Msg, R] {
  let now = self.shown.get()
  let menu : OpenMenu = {
    design,
    palette,
    items: entries,
    prefix: id,
    path: self.path,
    under: self.under,
    typed: self.typed,
    close: fn() { self.close() },
    on_item,
    on_side: fn(_) { () },
  }
  let mut overlay = @Ui.ViewBuilder::make("ui:popover")
    .key("\{id}-overlay-\{now}")
    .attr("id", "\{id}-overlay")
    .attr("data-testid", "\{id}-overlay")
    .prop_str("testid", "\{id}-overlay")
    .prop_bool("open", true)
    .prop_str("placement", "bottom")
    .prop_str("align", "start")
    .prop_num("offset", 0.0)
    .on_ex("dismiss", fn(_) {
      if self.shown.peek() == now {
        self.close()
      }
      None
    })
    .on_ex("keydown", fn(ev) {
      if ev.key() == "Escape" {
        self.close()
      }
      None
    })
  if self.point.val is Some((x, y)) {
    overlay = overlay.prop_num("anchor_x", x).prop_num("anchor_y", y)
  }
  overlay.children([menu.render(entries, 0, id)])
}

///|
/// The open menu. Place it right after the row it is open for; `on_select` gets
/// the id of the item, once the menu is closed.
pub fn[Msg, R] MenuPopup::view(
  self : MenuPopup,
  items : Array[@spec.Item],
  id~ : String,
  on_select~ : (String) -> Unit,
  design~ : @tw.DesignSystemSpec? = None,
  palette~ : @skin.SemanticPalette? = None,
) -> @Ui.ViewNode[Msg, R] {
  self.view_entries(
    menu_entries_of_items(items),
    id,
    on_select,
    design~,
    palette=resolve_palette(palette),
  )
}
