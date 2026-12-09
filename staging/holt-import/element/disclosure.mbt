///|
/// Disclosure: `Collapsible`, and `Accordion` with its `AccordionItem`s
/// `AccordionHeader`s, `AccordionTrigger`s and `AccordionPanel`s, with no look of their own.
/// A collapsible is two parts: a trigger (button role, a focus stop that
/// takes presses: a press, Space or Return toggles; its app content is slot
/// `trigger`) and a content region (its app content is the default slot
/// the children). Both take `expanded:` while open (no `checked:`: screen
/// readers would say "checked" on a disclosure trigger); the trigger
/// reports the open state as its shown value.
/// The region is out of the layout while closed. With `reveal` its height
/// springs open and shut instead: the region clips its content, is
/// zero high while closed, and the layout pass that opens or closes it
/// moves the frames around it over `REVEAL_MS` (`Element::animate_layout`)
/// once shut it is invisible (out of sight, of the focus and of screen
/// readers) and keeps its content made. Under reduced motion it jumps.
/// `Collapsible`: `open` when the app controls it, else its own state
/// `defaultOpen`; a toggle reports `Change(next)`.
/// `Accordion`: the open items' `value`s (comma-separated, `value` when the
/// app controls them, else its own from `defaultValue`), one at a time
/// `multiple`; with `collapsible` off a lone open item does not close
/// (`multiple` ones always do); `disabled` disables every item. An
/// `AccordionItem` joins the nearest accordion above it (`Scope::use_group`)
/// hands its open state down to its parts (a tree-scoped context): the
/// `AccordionHeader` (heading role, `level`, default 3), the
/// `AccordionTrigger` in it (a button that toggles the item, `expanded`)
/// the `AccordionPanel` (region role, revealed with `reveal`).
/// A toggle opens / closes the item natively, the item reports its own
/// `Change(open)`, and the accordion reports `Change(values)`. An item
/// outside an accordion is a collapsible of its own. The triggers are
/// plain focus stops: as, no arrow keys move between them.

///|
/// The content region of a disclosure: shown while `open`, its height
/// springing open and shut while `reveal` holds. Its children are slot
/// `slot`.
fn disclosure_region(
  cx : Scope,
  open~ : () -> Bool,
  reveal~ : () -> Bool,
  class~ : () -> Int32,
  label~ : Prop[String?],
  slot~ : String,
) -> Element {
  let region = Element::new(cx)
  let shown = cx.follow_open(open, reveal, region)
  region
  .role(@core.AX_ROLE_REGION)
  .optional_accessibility_label(label)
  .style(class)
  .expanded(open)
  // A reveal keeps the region in the layout: clipped, zero high while
  // closed, invisible once shut; else it is out of the layout.
  .clips(reveal)
  .layout_follows(@core.PROP_HEIGHT, () => {
    if reveal() && !open() {
      Some(0.0)
    } else {
      None
    }
  })
  .hidden(() => !reveal() && !open())
  .invisible(() => reveal() && !open() && !shown())
  .accessibility_hidden(() => !open())
  .slot(slot)
}

///|
/// The trigger of a disclosure: a button that toggles it.
fn disclosure_trigger(
  cx : Scope,
  open~ : () -> Bool,
  disabled~ : () -> Bool,
  toggle~ : () -> Unit,
  class~ : () -> Int32,
  label~ : Prop[String?],
  slot~ : String,
) -> Element {
  Element::new(cx)
  .role(@core.AX_ROLE_BUTTON)
  .optional_accessibility_label(label)
  .style(class)
  .disabled(disabled)
  .expanded(open)
  .value(() => Some(Bool(open())))
  .on_press(() => if !disabled() { toggle() })
  .slot(slot)
}

///|
pub(all) struct CollapsibleProps {
  /// App-controlled open state when set.
  open : Prop[Bool?]
  /// Seed of the own state (read once).
  default_open : Prop[Bool]
  disabled : Prop[Bool]
  /// The region's height springs open and shut.
  reveal : Prop[Bool]
  trigger_class : Prop[Int32]
  content_class : Prop[Int32]
  /// What screen readers say for the trigger.
  accessibility_label : Prop[String?]
}

///|
pub fn CollapsibleProps::default() -> CollapsibleProps {
  {
    open: Prop::value(None),
    default_open: Prop::value(false),
    disabled: Prop::value(false),
    reveal: Prop::value(false),
    trigger_class: Prop::value(NO_STYLE),
    content_class: Prop::value(NO_STYLE),
    accessibility_label: Prop::value(None),
  }
}

///|
pub(all) struct Collapsible {
  mark : Unit
}

///|
pub fn Collapsible::new() -> Collapsible {
  { mark: (), }
}

///|
pub fn Collapsible::component_spec() -> ComponentSpec {
  {
    name: "element::Collapsible",
    js_name: "Collapsible",
    props: [
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("reveal", optional=true, ty=Bool),
      PropSpec::value("trigger_class", optional=true, ty=StyleClass),
      PropSpec::value("content_class", optional=true, ty=StyleClass),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("trigger"),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Bool)],
  }
}

///|
pub fn Collapsible::view(props : CollapsibleProps, cx : Scope) -> Element {
  let own = cx.graph.signal(props.default_open.peek())
  let open = () => {
    match props.open.get() {
      Some(v) => v
      None => own.get()
    }
  }
  let disabled = () => props.disabled.get()
  let toggle = () => {
    let next = !open()
    if props.open.peek() is None {
      ignore(own.set(next))
    }
    cx.emit_event(EmittedEvent::change(next))
  }
  Element::new(cx)
  .disabled(disabled)
  .expanded(open)
  .child(
    disclosure_trigger(
      cx,
      open~,
      disabled~,
      toggle~,
      class=() => props.trigger_class.get(),
      label=props.accessibility_label,
      slot="trigger",
    ),
  )
  .child(
    disclosure_region(
      cx,
      open~,
      reveal=() => props.reveal.get(),
      class=() => props.content_class.get(),
      label=Prop::value(None),
      slot="children",
    ),
  )
}

///|
pub fn Collapsible::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Collapsible::new())
}

///|
pub impl Component for Collapsible with fn spec() -> ComponentSpec {
  Collapsible::component_spec()
}

///|
pub impl Component for Collapsible with fn view(props : Props, cx : Scope) -> Element {
  Collapsible::view(
    {
      open: props.bool_opt("open"),
      default_open: props.bool("default_open"),
      disabled: props.bool("disabled"),
      reveal: props.bool("reveal"),
      trigger_class: props.style_id("trigger_class"),
      content_class: props.style_id("content_class"),
      accessibility_label: props.string_prop("accessibilityLabel"),
    },
    cx,
  )
}

///|
pub(all) struct Accordion {
  mark : Unit
}

///|
pub fn Accordion::new() -> Accordion {
  { mark: (), }
}

///|
pub fn Accordion::component_spec() -> ComponentSpec {
  {
    name: "element::Accordion",
    js_name: "Accordion",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("default_value", optional=true, ty=Text),
      PropSpec::value("multiple", optional=true, ty=Bool),
      PropSpec::value("collapsible", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Text)],
  }
}

///|
/// Whether an accordion's single open item may close (`collapsible`, on
/// unless the app turns it off), by accordion root.
let accordion_collapsible : TreeContext[() -> Bool] = TreeContext::new()

///|
/// Opens the accordion's group under the instance owner; its root reports
/// `Change(values)` routed from its items.
pub fn Accordion::view(props : Props, cx : Scope) -> Element {
  let root = ElementRef::new()
  let value = props.text_prop("value")
  let multiple = props.bool("multiple")
  let collapsible = props.bool("collapsible", default=true)
  let disabled = props.bool("disabled")
  let seed = match props.text_prop("default_value").peek() {
    Some(s) => split_values(s)
    None => []
  }
  ignore(
    cx.groups.open_group(
      cx.graph,
      Accordion,
      root~,
      value=() => {
        match value.get() {
          Some(s) => Some(split_values(s))
          None => None
        }
      },
      default_value=seed,
      multiple=() => multiple.get(),
      disabled=() => disabled.get(),
    ),
  )
  cx.provide(accordion_collapsible, () => collapsible.get())
  Element::new(cx)
  .bind_ref(root)
  .role(@core.AX_ROLE_GROUP)
  .optional_accessibility_label(props.string_prop("accessibilityLabel"))
  .disabled(() => disabled.get())
  .slot("children")
}

///|
pub fn Accordion::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Accordion::new())
}

///|
pub impl Component for Accordion with fn spec() -> ComponentSpec {
  Accordion::component_spec()
}

///|
pub impl Component for Accordion with fn view(props : Props, cx : Scope) -> Element {
  Accordion::view(props, cx)
}

///|
/// The values an accordion asks for when item `value` toggles: closing a
/// lone open item only when `collapsible` (or `multiple`).
pub fn accordion_next(
  current : Array[String],
  value : String,
  multiple~ : Bool,
  collapsible~ : Bool = true,
) -> Array[String] {
  if current.contains(value) {
    if !multiple && !collapsible {
      current
    } else {
      current.filter(v => v != value)
    }
  } else if multiple {
    [..current, value]
  } else {
    [value]
  }
}

///|
/// What an item's parts find of their `AccordionItem`.
priv struct AccordionItemCtx {
  open : () -> Bool
  disabled : () -> Bool
  toggle : () -> Unit
}

///|
let accordion_item : TreeContext[AccordionItemCtx] = TreeContext::new()

///|
pub(all) struct AccordionItem {
  mark : Unit
}

///|
pub fn AccordionItem::new() -> AccordionItem {
  { mark: (), }
}

///|
pub fn AccordionItem::component_spec() -> ComponentSpec {
  {
    name: "element::AccordionItem",
    js_name: "AccordionItem",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Bool)],
  }
}

///|
/// Joins the accordion above (or is a collapsible of its own) and hands
/// its open state to its header, trigger and panel.
pub fn AccordionItem::view(props : Props, cx : Scope) -> Element {
  let value_prop = props.text_prop("value")
  let value = () => {
    match value_prop.get() {
      Some(v) => v
      None => ""
    }
  }
  let own_disabled = props.bool("disabled")
  let group = cx.use_group(Accordion)
  let collapsible = cx.use_context(accordion_collapsible)
  let alone = cx.graph.signal(false)
  let disabled = () => {
    own_disabled.get() ||
    (match group() {
      Some(g) => (g.disabled)()
      None => false
    })
  }
  cx.join_group(group, value~, disabled~)
  let open = () => {
    match group() {
      Some(g) => g.has(value())
      None => alone.get()
    }
  }
  let toggle = () => {
    if disabled() {
      return
    }
    let next = !open()
    match group() {
      Some(g) => {
        let values = accordion_next(
          g.peek(),
          value(),
          multiple=(g.multiple)(),
          collapsible=match collapsible() {
            Some(f) => f()
            None => true
          },
        )
        if values == g.peek() {
          return
        }
        // The press is the trigger's: the item's own `change` is routed.
        cx.emit_routed(EmittedEvent::change(next))
        g.request(values, cx=None)
      }
      None => {
        ignore(alone.set(next))
        cx.emit_routed(EmittedEvent::change(next))
      }
    }
  }
  cx.provide(accordion_item, { open, disabled, toggle, })
  Element::new(cx).disabled(disabled).expanded(open).slot("children")
}

///|
pub fn AccordionItem::register(reg : Registry) -> Result[Unit, String] {
  reg.register(AccordionItem::new())
}

///|
pub impl Component for AccordionItem with fn spec() -> ComponentSpec {
  AccordionItem::component_spec()
}

///|
pub impl Component for AccordionItem with fn view(props : Props, cx : Scope) -> Element {
  AccordionItem::view(props, cx)
}

///|
/// The item around this instance: its open state, disabled, toggle
/// (closed, enabled, nothing outside one).
fn Scope::accordion_item(self : Scope) -> AccordionItemCtx {
  let item = self.use_context(accordion_item)
  {
    open: () => {
      match item() {
        Some(i) => (i.open)()
        None => false
      }
    },
    disabled: () => {
      match item() {
        Some(i) => (i.disabled)()
        None => false
      }
    },
    toggle: () => {
      match item() {
        Some(i) => (i.toggle)()
        None => ()
      }
    },
  }
}

///|
pub(all) struct AccordionHeader {
  mark : Unit
}

///|
pub fn AccordionHeader::new() -> AccordionHeader {
  { mark: (), }
}

///|
pub fn AccordionHeader::component_spec() -> ComponentSpec {
  {
    name: "element::AccordionHeader",
    js_name: "AccordionHeader",
    props: [
      PropSpec::value("level", optional=true, ty=Number),
      PropSpec::slot("children"),
    ],
    events: [],
  }
}

///|
/// The heading of an item (heading role at `level`, default 3) that holds
/// its trigger.
pub fn AccordionHeader::view(props : Props, cx : Scope) -> Element {
  let item = cx.accordion_item()
  let level = props.number_prop("level")
  Element::new(cx)
  .role(@core.AX_ROLE_HEADER)
  .accessibility_level(() => {
    match level.get() {
      Some(n) if n >= 1.0 => n.to_int()
      _ => 3
    }
  })
  .disabled(item.disabled)
  .expanded(item.open)
  .slot("children")
}

///|
pub fn AccordionHeader::register(reg : Registry) -> Result[Unit, String] {
  reg.register(AccordionHeader::new())
}

///|
pub impl Component for AccordionHeader with fn spec() -> ComponentSpec {
  AccordionHeader::component_spec()
}

///|
pub impl Component for AccordionHeader with fn view(props : Props, cx : Scope) -> Element {
  AccordionHeader::view(props, cx)
}

///|
pub(all) struct AccordionTrigger {
  mark : Unit
}

///|
pub fn AccordionTrigger::new() -> AccordionTrigger {
  { mark: (), }
}

///|
pub fn AccordionTrigger::component_spec() -> ComponentSpec {
  {
    name: "element::AccordionTrigger",
    js_name: "AccordionTrigger",
    props: [
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [],
  }
}

///|
/// The button that toggles the item around it (a press, Space or Return),
/// `expanded` while it is open, disabled with it.
pub fn AccordionTrigger::view(props : Props, cx : Scope) -> Element {
  let item = cx.accordion_item()
  disclosure_trigger(
    cx,
    open=item.open,
    disabled=item.disabled,
    toggle=item.toggle,
    class=() => NO_STYLE,
    label=props.string_prop("accessibilityLabel"),
    slot="children",
  )
}

///|
pub fn AccordionTrigger::register(reg : Registry) -> Result[Unit, String] {
  reg.register(AccordionTrigger::new())
}

///|
pub impl Component for AccordionTrigger with fn spec() -> ComponentSpec {
  AccordionTrigger::component_spec()
}

///|
pub impl Component for AccordionTrigger with fn view(props : Props, cx : Scope) -> Element {
  AccordionTrigger::view(props, cx)
}

///|
pub(all) struct AccordionPanel {
  mark : Unit
}

///|
pub fn AccordionPanel::new() -> AccordionPanel {
  { mark: (), }
}

///|
pub fn AccordionPanel::component_spec() -> ComponentSpec {
  {
    name: "element::AccordionPanel",
    js_name: "AccordionPanel",
    props: [
      PropSpec::value("reveal", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [],
  }
}

///|
/// The content region of the item around it, its height springing open
/// shut with `reveal`.
pub fn AccordionPanel::view(props : Props, cx : Scope) -> Element {
  let item = cx.accordion_item()
  let reveal = props.bool("reveal")
  disclosure_region(
    cx,
    open=item.open,
    reveal=() => reveal.get(),
    class=() => NO_STYLE,
    label=props.string_prop("accessibilityLabel"),
    slot="children",
  )
}

///|
pub fn AccordionPanel::register(reg : Registry) -> Result[Unit, String] {
  reg.register(AccordionPanel::new())
}

///|
pub impl Component for AccordionPanel with fn spec() -> ComponentSpec {
  AccordionPanel::component_spec()
}

///|
pub impl Component for AccordionPanel with fn view(props : Props, cx : Scope) -> Element {
  AccordionPanel::view(props, cx)
}
