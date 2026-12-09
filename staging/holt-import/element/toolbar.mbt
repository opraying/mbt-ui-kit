///|
/// `Toolbar` and `ToolbarGroup`: a bar of the app's controls (a text
/// editor's formatting, a player's transport, a palette of tools), with no
/// look of their own.
/// The toolbar is one stop of the keyboard focus whose arrow keys move
/// between its items (`Roving`, `roving.mbt`): the `Button`s, `Toggle`s
/// `Link`s and `Popover` triggers inside it, in its `ToolbarGroup`s
/// `ToggleGroup`s too, join it (`Scope::bar_item`). Tab enters at the item
/// the focus last left (else the first), Left / Right (Up / Down when
/// `axis` is `"vertical"`) move to the previous / next item around the
/// ends, Home / End to the first / last, past disabled items; in a
/// right-to-left layout Left and Right trade places. Other controls inside
/// (a field, a select, a slider) are no items: they keep their arrow keys
/// stay stops of their own. What a popup an item opens shows is not
/// part of the bar. `disabled` disables every item, whatever
/// its own `disabled` (`Scope::bar_disabled`). A horizontal toolbar lays
/// its children out in a row; the rest of its layout is the app's `class`.
/// `Separator` is the line between runs of items.

///|
/// What the items inside a `Toolbar` find of it
/// through the tree-scoped context.
pub(all) struct BarContext {
  /// Every item inside is disabled.
  disabled : () -> Bool
  /// The toolbar's axis is horizontal (`None`: no bar, below a popup a
  /// bar's item opens).
  horizontal : Bool?
  /// The group of the focus the items join (`None`: no bar), tracked.
  roving : () -> Roving?
}

///|
let bar_context : TreeContext[BarContext] = TreeContext::new()

///|
/// Whether the bar around this instance disables its items (tracked;
/// `false` outside a toolbar). Read it before `leave_bar`.
pub fn Scope::bar_disabled(self : Scope) -> () -> Bool {
  let bar = self.use_context(bar_context)
  () => {
    match bar() {
      Some(b) => (b.disabled)()
      None => false
    }
  }
}

///|
/// What this instance makes is no part of the bar around it (a popup's
/// content: its controls are stops of their own, its buttons not disabled
/// with the bar), though the instance itself is an item.
pub fn Scope::leave_bar(self : Scope) -> Unit {
  self.provide(bar_context, {
    disabled: () => false,
    horizontal: None,
    roving: () => None,
  })
}

///|
/// The bar around this instance (tracked), if any: what `bar_item` joins
/// and a nested group (`ToggleGroup`) shares.
pub fn Scope::bar(self : Scope) -> () -> BarContext? {
  let bar = self.use_context(bar_context)
  () => {
    match bar() {
      Some(b) if (b.roving)() is Some(_) => Some(b)
      _ => None
    }
  }
}

///|
/// The focus group of the bar around this instance (tracked; `None`
/// outside one). Read it before `leave_bar`.
pub fn Scope::bar_roving(self : Scope) -> () -> Roving? {
  let bar = self.use_context(bar_context)
  () => {
    match bar() {
      Some(b) => (b.roving)()
      None => None
    }
  }
}

///|
/// Root element `el` of this instance is an item of the bar around it
/// when there is one: one of its stops of the
/// keyboard focus (`Scope::rove`). `current`: where Tab enters a toggle
/// group on its own (a pressed toggle). Call it last in the view.
pub fn Scope::bar_item(
  self : Scope,
  el : Element,
  current~ : () -> Bool = () => false,
  disabled~ : () -> Bool,
) -> Unit {
  self.rove(el, self.bar_roving(), current~, disabled~)
}

///|
/// Provides a bar to what this instance makes: a toolbar's, a toggle
/// group's, or a group of either sharing the outer one's focus group.
pub fn Scope::provide_bar(self : Scope, bar : BarContext) -> Unit {
  self.provide(bar_context, bar)
}

///|
pub(all) struct Toolbar {
  mark : Unit
}

///|
pub fn Toolbar::new() -> Toolbar {
  { mark: (), }
}

///|
pub fn Toolbar::component_spec() -> ComponentSpec {
  {
    name: "element::Toolbar",
    js_name: "Toolbar",
    props: [
      PropSpec::value("axis", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [],
  }
}

///|
fn toolbar_axis(p : Prop[String?]) -> String {
  match p.get() {
    Some("vertical") => "vertical"
    _ => "horizontal"
  }
}

///|
pub fn Toolbar::view(props : Props, cx : Scope) -> Element {
  let axis = props.text_prop("axis")
  let disabled = props.bool("disabled")
  // Read when the toolbar is made: its row and its groups' rows.
  let horizontal = axis.peek() != Some("vertical")
  let roving = Roving::new(
    cx,
    keys=() => {
      if toolbar_axis(axis) == "vertical" {
        Vertical
      } else {
        Horizontal
      }
    },
    remember=true,
  )
  cx.provide(bar_context, {
    disabled: () => disabled.get(),
    horizontal: Some(horizontal),
    roving: () => Some(roving),
  })
  let el = Element::new(cx)
    .role(@core.AX_ROLE_TOOLBAR)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .focusable(() => false)
    .disabled(() => disabled.get())
  if horizontal {
    ignore(el.flex_row())
  }
  el.slot("children")
}

///|
pub fn Toolbar::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Toolbar::new())
}

///|
pub impl Component for Toolbar with fn spec() -> ComponentSpec {
  Toolbar::component_spec()
}

///|
pub impl Component for Toolbar with fn view(props : Props, cx : Scope) -> Element {
  Toolbar::view(props, cx)
}

///|
/// `ToolbarGroup`: a run of related items in a `Toolbar` (undo and redo,
/// the paragraph's alignment). Screen readers hear it as a group named
/// `accessibilityLabel`; its items stay the toolbar's (the arrows move
/// through them as through the others, the toolbar stays one stop of the
/// focus). `disabled` disables its items, with the toolbar's. It lays its
/// children out in a row unless `axis` is `"vertical"` (match the
/// toolbar's).
pub(all) struct ToolbarGroup {
  mark : Unit
}

///|
pub fn ToolbarGroup::new() -> ToolbarGroup {
  { mark: (), }
}

///|
pub fn ToolbarGroup::component_spec() -> ComponentSpec {
  {
    name: "element::ToolbarGroup",
    js_name: "ToolbarGroup",
    props: [
      PropSpec::value("axis", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [],
  }
}

///|
pub fn ToolbarGroup::view(props : Props, cx : Scope) -> Element {
  let outer = cx.bar_disabled()
  let around = cx.use_context(bar_context)
  let own = props.bool("disabled")
  let disabled = () => own.get() || outer()
  let horizontal = props.text_prop("axis").peek() != Some("vertical")
  // The focus group of the toolbar it is in.
  let roving = () => {
    match around() {
      Some(b) => (b.roving)()
      None => None
    }
  }
  cx.provide(bar_context, { disabled, horizontal: Some(horizontal), roving, })
  let el = Element::new(cx)
    .role(@core.AX_ROLE_GROUP)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .focusable(() => false)
    .disabled(disabled)
  if horizontal {
    ignore(el.flex_row())
  }
  el.slot("children")
}

///|
pub fn ToolbarGroup::register(reg : Registry) -> Result[Unit, String] {
  reg.register(ToolbarGroup::new())
}

///|
pub impl Component for ToolbarGroup with fn spec() -> ComponentSpec {
  ToolbarGroup::component_spec()
}

///|
pub impl Component for ToolbarGroup with fn view(props : Props, cx : Scope) -> Element {
  ToolbarGroup::view(props, cx)
}
