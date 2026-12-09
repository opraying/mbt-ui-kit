///|
/// UI-set registry: components by registered name and JS export, and the
/// native reactive graph their instances run on (instance A
/// `reactive`). Subset of `element::Registry` (`register`, lookup
/// instance create). Modules, classes, assets, tokens, submodules, setups
/// are out.

///|
/// Type-erased factory stored under a component's registered name.
struct ComponentType {
  spec : ComponentSpec
  view : (Props, Scope) -> Element
}

///|
pub(all) struct Registry {
  mut by_name : Map[String, ComponentType]
  mut by_export : Map[String, String]
  /// The graph instances' props, bindings and own state live on.
  graph : @reactive.Graph
  /// Cross-instance context (Tabs ↔ Tab, Accordion ↔ AccordionItem).
  groups : GroupBook
  /// Overlays and accessibility changes for the host.
  host : HostBook
}

///|
pub fn Registry::with_graph(graph : @reactive.Graph) -> Registry {
  let host = HostBook::new()
  host.keys.bind(graph)
  host.ambient.bind(graph)
  {
    by_name: Map([]),
    by_export: Map([]),
    graph,
    groups: GroupBook::new(),
    host,
  }
}

///|
pub fn Registry::new() -> Registry {
  Registry::with_graph(@reactive.Graph::new())
}

///|
/// Registers `C` under `C::spec.name`, JS name `C::spec.js_name`, with
/// a `<part>_style` prop for each `<part>_class`
/// (`ComponentSpec::with_part_styles`).
/// Duplicate name or JS name is an error.
pub fn[C : Component] Registry::register(
  self : Registry,
  _ty : C,
) -> Result[Unit, String] {
  self.register_type(C::spec().with_part_styles(), (props, cx) => {
    C::view(props, cx)
  })
}

///|
fn Registry::register_type(
  self : Registry,
  spec : ComponentSpec,
  view : (Props, Scope) -> Element,
) -> Result[Unit, String] {
  if self.by_name.contains(spec.name) {
    return Err("component `\{spec.name}` is registered already")
  }
  match self.by_export.get(spec.js_name) {
    Some(other) =>
      return Err(
        "components `\{other}` and `\{spec.name}` are both exported as `\{spec.js_name}`",
      )
    None => ()
  }
  self.by_name.set(spec.name, { spec, view, })
  self.by_export.set(spec.js_name, spec.name)
  Ok(())
}

///|
pub fn Registry::get(self : Registry, name : String) -> ComponentSpec? {
  match self.by_name.get(name) {
    Some(t) => Some(t.spec)
    None => None
  }
}

///|
pub fn Registry::get_export(
  self : Registry,
  js_name : String,
) -> ComponentSpec? {
  match self.by_export.get(js_name) {
    None => None
    Some(name) => self.get(name)
  }
}

///|
pub fn Registry::specs(self : Registry) -> Array[ComponentSpec] {
  [
    for _, t in self.by_name => t.spec
  ]
}

///|
pub fn Registry::len(self : Registry) -> Int32 {
  self.by_name.length()
}

///|
/// Resolve a registered name or a JS export to the stored type.
fn Registry::lookup(self : Registry, name : String) -> ComponentType? {
  match self.by_name.get(name) {
    Some(t) => Some(t)
    None =>
      match self.by_export.get(name) {
        None => None
        Some(full) => self.by_name.get(full)
      }
  }
}

///|
/// One live instance: a root owner, its Held props
/// the element its single `view` run made. Destroying it disposes the
/// owner (bindings, own signals, cleanups).
pub struct Instance {
  spec : ComponentSpec
  props : Props
  element : Element
  scope : Scope
  priv owner : @reactive.Owner
  priv graph : @reactive.Graph
  /// How many times `view` ran (always 1: props follow through bindings).
  view_runs : Int32
  /// Where the app's content goes, by slot name (filled by `mount`).
  slots : Map[String, SlotTarget]
}

///|
/// Create an instance by registered name or export (`Button`): makes its
/// root, Held props, and runs `view` once.
pub fn Registry::create(
  self : Registry,
  name : String,
) -> Result[Instance, String] {
  match self.lookup(name) {
    None => Err("unknown component `\{name}`")
    Some(t) => {
      let g = self.graph
      let (owner, (props, scope, element)) = g.root(() => {
        let props = Props::new(g, t.spec)
        let scope = Scope::new(graph=g, groups=self.groups, host=self.host)
        scope.props = Some(props)
        // The root takes the state styles its spec declares (`checked_style`).
        let element = (t.view)(props, scope).root_state_styles(props)
        (props, scope, element)
      })
      Ok({
        spec: t.spec,
        props,
        element,
        scope,
        owner,
        graph: g,
        view_runs: 1,
        slots: Map([]),
      })
    }
  }
}

///|
/// Prop `name` from the guest (`Some`) or restore default (`None`). Writes
/// the Held signal; bindings that read it follow (the view does not run
/// again). Returns whether it changed.
pub fn Instance::set_prop(
  self : Instance,
  name : String,
  value : PropValue?,
) -> Result[Bool, String] {
  self.props.set(name, value)
}

///|
/// Mounts the element tree at host node `id` (the guest's node for this
/// instance): parts are created through `sink`, and attribute changes are
/// sent there from now on.
pub fn Instance::mount(self : Instance, sink : MountSink, id~ : Int32) -> Unit {
  let host = self.scope.host
  self.scope.root = id
  self.scope.groups.contexts.note_change()
  self.element.mount(sink, id~, self.slots, on_ax=el => host.note_ax(el))
  for o in host.overlays() {
    if o.root < 0 && o.layer.id > 0 && self.element.find(o.layer.id) is Some(_) {
      o.root = id
    }
  }
}

///|
/// Where the app's content for slot `name` goes, once mounted.
pub fn Instance::slot(self : Instance, name : String) -> SlotTarget? {
  self.slots.get(name)
}

///|
/// Host ids of the instance's parts (every node but the root).
pub fn Instance::part_ids(self : Instance) -> Array[Int32] {
  self.element.part_ids()
}

///|
/// Deliver a press on host node `id` (the root or a part): the nearest
/// listening node on the way up takes it. Same rules as `press`.
pub fn Instance::press_at(self : Instance, id : Int32) -> Array[EmittedEvent] {
  if !self.owner.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_press_at(self.graph, id) {
    return []
  }
  self.scope.events()[before:].to_owned()
}

///|
/// Deliver a secondary click on host node `id` at content Y-down `(x, y)`.
pub fn Instance::context_menu_at(
  self : Instance,
  id : Int32,
  x : Double,
  y : Double,
) -> Array[EmittedEvent] {
  if !self.owner.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_context_menu_at(self.graph, id, x, y) {
    return []
  }
  self.scope.events()[before:].to_owned()
}

///|
/// Deliver a press-down (`down = true`) or press-up on host node `id`: the
/// nearest `on_press_down` / `on_press_up` listener on the way up takes it
/// (none while disabled).
pub fn Instance::press_edge_at(
  self : Instance,
  id : Int32,
  down : Bool,
) -> Array[EmittedEvent] {
  if !self.owner.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_press_edge_at(self.graph, id, down) {
    return []
  }
  self.scope.events()[before:].to_owned()
}

///|
/// Pointer entered (`inside = true`) or left host node `id` (the root or a
/// part). Empty when no part listens or it is disabled.
pub fn Instance::hover_at(
  self : Instance,
  id : Int32,
  inside : Bool,
) -> Array[EmittedEvent] {
  if !self.owner.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_hover_at(self.graph, id, inside) {
    return []
  }
  self.scope.events()[before:].to_owned()
}

///|
/// Pointer moved over host node `id` at `(x, y)`. Empty when no part listens
/// or it is disabled.
pub fn Instance::pointer_move_at(
  self : Instance,
  id : Int32,
  x : Double,
  y : Double,
) -> Array[EmittedEvent] {
  if !self.owner.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_pointer_move(self.graph, id, x, y) {
    return []
  }
  self.scope.events()[before:].to_owned()
}

///|
/// Pan on host node `id`: phase `"down"` | `"move"` | `"up"` with sample
/// `dx` / `dy`. Empty when no part listens or it is disabled.
pub fn Instance::pan_at(
  self : Instance,
  id : Int32,
  phase : String,
  dx : Double,
  dy : Double,
) -> Array[EmittedEvent] {
  if !self.owner.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_pan(self.graph, id, phase, dx, dy) {
    return []
  }
  self.scope.events()[before:].to_owned()
}

///|
/// Pan with translation, velocity and laid-out size. `pan_at` is the same
/// gesture with those fields left at 0.
pub fn Instance::pan_sample_at(
  self : Instance,
  id : Int32,
  sample : PanSample,
) -> Array[EmittedEvent] {
  if !self.owner.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_pan_sample(self.graph, id, sample) {
    return []
  }
  self.scope.events()[before:].to_owned()
}

///|
/// Deliver a focus (`focused = true`) or blur (`focused = false`) on host
/// node `id` (the root or a part): updates element `STATE_FOCUSED` /
/// `STATE_FOCUS_WITHIN` and returns any events emitted by `on_focus` / `on_blur`.
pub fn Instance::focus_at(
  self : Instance,
  id : Int32,
  focused : Bool,
) -> Array[EmittedEvent] {
  if !self.owner.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_focus_at(self.graph, id, focused) {
    return []
  }
  self.scope.events()[before:].to_owned()
}

///|
/// Deliver a key-down on host node `id` (the root or a part): the nearest
/// listening node on the way up that handles `key` takes it.
pub fn Instance::key_at(
  self : Instance,
  id : Int32,
  key : String,
  repeat~ : Bool = false,
) -> Array[EmittedEvent] {
  self.key(id, key, repeat~).1
}

///|
/// Key `key` (a key-down name, `@core.Keystroke::event_key`) at part `id`:
/// whether a listener took it (a key that moves the focus emits nothing and
/// is still taken), and what it emitted. `repeat` marks an auto-repeat: a
/// binding made with `repeat=false` takes it without running.
/// `bindings_only` asks only the `on_key` bindings (a key with a default
/// action, such as Tab moving the focus, that `on_key_down` must not eat).
pub fn Instance::key(
  self : Instance,
  id : Int32,
  key : String,
  repeat~ : Bool = false,
  bindings_only~ : Bool = false,
) -> (Bool, Array[EmittedEvent]) {
  if !self.owner.is_live() {
    return (false, [])
  }
  let before = self.scope.events().length()
  let env = self.scope.host.keys
  if !self.element.deliver_key_at(
      self.graph,
      id,
      key,
      repeat~,
      rtl=env.rtl,
      apple=env.apple,
      bindings_only~,
    ) {
    return (false, [])
  }
  (true, self.scope.events()[before:].to_owned())
}

///|
/// The user edited input part `id`'s text: whether a listener took it, and
/// what the component emitted.
pub fn Instance::change_text(
  self : Instance,
  id : Int32,
  text : String,
) -> (Bool, Array[EmittedEvent]) {
  if !self.owner.is_live() {
    return (false, [])
  }
  let before = self.scope.events().length()
  if !self.element.deliver_change_text_at(self.graph, id, text) {
    return (false, [])
  }
  (true, self.scope.events()[before:].to_owned())
}

///|
/// Input part `id`'s selection moved: whether a listener took it, and what
/// the component emitted.
pub fn Instance::selection_change(
  self : Instance,
  id : Int32,
  start : Int32,
  end : Int32,
) -> (Bool, Array[EmittedEvent]) {
  if !self.owner.is_live() {
    return (false, [])
  }
  let before = self.scope.events().length()
  if !self.element.deliver_selection_at(self.graph, id, start, end) {
    return (false, [])
  }
  (true, self.scope.events()[before:].to_owned())
}

///|
/// Return in input part `id`: whether a listener took it, and what the
/// component emitted.
pub fn Instance::submit(
  self : Instance,
  id : Int32,
  text : String,
) -> (Bool, Array[EmittedEvent]) {
  if !self.owner.is_live() {
    return (false, [])
  }
  let before = self.scope.events().length()
  if !self.element.deliver_submit_at(self.graph, id, text) {
    return (false, [])
  }
  (true, self.scope.events()[before:].to_owned())
}

///|
/// Deliver a press. Disabled (or no listener) emits nothing. The
/// component's listener emits through its scope; controlled props are
/// never written here (emit-only), uncontrolled own state may be.
pub fn Instance::press(self : Instance) -> Array[EmittedEvent] {
  if !self.owner.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_press(self.graph) {
    return []
  }
  self.scope.events()[before:].to_owned()
}

///|
pub fn Instance::events(self : Instance) -> Array[EmittedEvent] {
  self.scope.events()
}

///|
pub fn Instance::take_events(self : Instance) -> Array[EmittedEvent] {
  self.scope.take()
}

///|
/// Disposes the instance's owner (bindings stop, own signals go, cleanups
/// run), then deletes its parts.
pub fn Instance::destroy(self : Instance) -> Unit {
  self.owner.dispose()
  self.element.unmount()
}

///|
/// Whether the instance is still live.
pub fn Instance::is_live(self : Instance) -> Bool {
  self.owner.is_live()
}
