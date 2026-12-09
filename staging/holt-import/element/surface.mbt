///|
/// Memory HostOps-shaped hook: Registry `create` → node id, `setProp`,
/// `destroy`, `press`. Spike S2/S3 glue so hermes `MemoryUiSurface` can
/// map existing UI tree ops onto a registered component without AppKit or a
/// JSI redesign.

///|
pub(all) struct ComponentSurface {
  registry : Registry
  priv mut disposed : Bool
  mut nodes : Map[Int32, Instance]
  /// Part id → the root id of the instance that owns it.
  priv owners : Map[Int32, Int32]
  /// Tree ops the mounted instances asked for, oldest first.
  priv ops : Array[TreeOp]
  /// Next part id when the host gives no allocator (`set_alloc`).
  priv mut next_part : Int32
  priv mut alloc : (() -> Int32)?
  /// List root id → Fenwick window state (`@layout.ListState`).
  priv lists : Map[Int32, @layout.ListState]
  /// Immediate `(listId, slot, index)` binds from `ListState::update_window`.
  priv pending_list_binds : Array[(Int32, UInt32, UInt32)]
  /// Pending `(listId, eventName)` component events from `ListState::update_window` (`loadMore` / `loadMoreAtStart`).
  priv pending_list_events : Array[(Int32, String)]
  /// Recycling cell host id → owning List id. Cells are their own layout
  /// roots: the host lays them out apart from the List flow.
  priv list_cell_owner : Map[Int32, Int32]
  /// Guest node id → the wrapped slot it is a child of
  /// (`Element::children_each`).
  priv child_of : Map[Int32, ChildList]
}

///|
/// Part ids a surface hands out on its own, clear of guest node ids.
pub const FIRST_PART_ID : Int32 = 0x40000000

///|
pub fn ComponentSurface::empty() -> ComponentSurface {
  {
    registry: Registry::new(),
    disposed: false,
    nodes: Map([]),
    owners: Map([]),
    ops: [],
    next_part: FIRST_PART_ID,
    alloc: None,
    lists: Map([]),
    pending_list_binds: [],
    pending_list_events: [],
    list_cell_owner: Map([]),
    child_of: Map([]),
  }
}

///|
/// Part ids come from `f` (the host's node id counter) from now on.
pub fn ComponentSurface::set_alloc(
  self : ComponentSurface,
  f : () -> Int32,
) -> Unit {
  if !self.disposed {
    self.alloc = Some(f)
  }
}

///|
fn ComponentSurface::sink(
  self : ComponentSurface,
  root_id~ : Int32 = 0,
) -> MountSink {
  {
    alloc: () => {
      match self.alloc {
        Some(f) => f()
        None => {
          let id = self.next_part
          self.next_part += 1
          id
        }
      }
    },
    emit: op => {
      if root_id > 0 {
        match op {
          Create(id~, ..) => self.owners[id] = root_id
          Delete(id~) => self.owners.remove(id)
          _ => ()
        }
      }
      self.ops.push(op)
    },
  }
}

///|
/// Advance every component spring by `dt` seconds. True while one still runs.
pub fn ComponentSurface::tick_motion(
  self : ComponentSurface,
  dt : Double,
) -> Bool {
  let mut live = false
  for _, inst in self.nodes {
    if inst.element.step_motion_tree(dt) {
      live = true
    }
  }
  live
}

///|
/// Whether any mounted component still has a translate spring.
pub fn ComponentSurface::motion_active(self : ComponentSurface) -> Bool {
  for _, inst in self.nodes {
    if inst.element.any_spring() {
      return true
    }
  }
  false
}

///|
/// Tree-scoped contexts resolve through the host's tree `tree` from now on
/// (`context.mbt`): an item joins the nearest group above it, not the last
/// one made.
pub fn ComponentSurface::set_tree(
  self : ComponentSurface,
  tree : HostTree,
) -> Unit {
  if !self.disposed {
    self.registry.groups.contexts.set_tree(tree)
  }
}

///|
/// The host inserted, moved or removed a node: contexts are resolved again
/// at the next `settle_context` (`take_ops`).
pub fn ComponentSurface::note_tree_change(self : ComponentSurface) -> Unit {
  self.registry.groups.contexts.note_change()
}

///|
/// Whether a tree change waits for `settle_context`.
pub fn ComponentSurface::context_dirty(self : ComponentSurface) -> Bool {
  !self.disposed && self.registry.groups.contexts.is_dirty()
}

///|
/// Resolves every tree-scoped context consumer through the host tree and
/// puts group members in document order, when the tree changed. Whether it
/// ran.
pub fn ComponentSurface::settle_context(self : ComponentSurface) -> Bool {
  if self.disposed {
    return false
  }
  self.registry.groups.contexts.settle(id => {
    match self.owners.get(id) {
      Some(root) if root != id => root
      _ => 0
    }
  })
}

///|
/// Takes the tree ops queued since the last call. The host applies them in
/// order (parts, styles, states) after every op it forwards here. Within
/// one batch a node's attribute is sent once, with its last value.
/// Tree-scoped contexts are settled first (`settle_context`), so what an
/// insert or move changed goes out with them. The renders placed or gone
/// in the batch are flushed (`RenderBook::flush`): their holders' moves go
/// out last, their requests with the routed events (`take_routed_events`).
pub fn ComponentSurface::take_ops(self : ComponentSurface) -> Array[TreeOp] {
  ignore(self.settle_context())
  self.registry.host.renders.flush(op => self.ops.push(op))
  if self.ops.is_empty() {
    return []
  }
  let seen : Set[(Int32, Int32)] = Set([])
  let deleted : Set[Int32] = Set([])
  let out = []
  for i = self.ops.length() - 1; i >= 0; i = i - 1 {
    let op = self.ops[i]
    // Barriers: do not coalesce SetAnimProp across Animate, nor SetText across SetSelection.
    match op {
      Animate(id~, prop~, ..) => {
        if deleted.contains(id) {
          continue
        }
        let _ = seen.remove((id, 100 + prop))
      }
      SetSelection(id~, ..) => {
        if deleted.contains(id) {
          continue
        }
        let _ = seen.remove((id, 2))
      }
      SetInputOption(id~, ..)
      | WatchLayout(id~, ..)
      | WatchScroll(id~, ..)
      | Follow(id~, ..)
      | Focus(id~)
      | AccessibilityFocus(id~)
      | Reveal(id~)
      | ScrollTo(id~, ..)
      | AnimateLayout(id~, ..) => if deleted.contains(id) { continue }
      _ => ()
    }
    let key = match op {
      SetStyle(id~, ..) | SetStyles(id~, ..) => Some((id, 0))
      SetStates(id~, ..) => Some((id, 1))
      SetText(id~, ..) => Some((id, 2))
      SetAccessibilityLabel(id~, ..) => Some((id, 3))
      SetTranslate(id~, ..) => Some((id, 4))
      SetData(id~, ..) => Some((id, 5))
      SetHidden(id~, ..) => Some((id, 6))
      SetFocusable(id~, ..) => Some((id, 7))
      SetBaseLayout(id~, ..) => Some((id, 8))
      SetPlaceholder(id~, ..) => Some((id, 9))
      SetSelection(id~, ..) => Some((id, 10))
      SetImageSource(id~, ..) => Some((id, 11))
      SetInvisible(id~, ..) => Some((id, 12))
      SetPointerEvents(id~, ..) => Some((id, 13))
      SetClip(id~, ..) => Some((id, 14))
      SetRole(id~, ..) => Some((id, 15))
      SetScrollConfig(id~, ..) => Some((id, 16))
      SetAnimProp(id~, prop~, ..) => Some((id, 100 + prop))
      _ => None
    }
    match key {
      Some((oid, _)) if deleted.contains(oid) => continue
      Some(k) if seen.contains(k) => continue
      Some(k) => seen.add(k)
      None => ()
    }
    if op is Delete(id~) {
      deleted.add(id)
    }
    out.push(op)
  }
  self.ops.clear()
  out.rev_in_place()
  out
}

///|
/// JS name of the component that owns `id` (the root or one of its parts).
pub fn ComponentSurface::js_name_of(
  self : ComponentSurface,
  id : Int32,
) -> String? {
  let root = if self.nodes.contains(id) {
    id
  } else {
    match self.owners.get(id) {
      Some(r) => r
      None => return None
    }
  }
  match self.nodes.get(root) {
    Some(inst) => Some(inst.spec.js_name)
    None => None
  }
}

///|
/// The root id of the instance host node `id` belongs to (itself for a
/// root).
pub fn ComponentSurface::owner_of(
  self : ComponentSurface,
  id : Int32,
) -> Int32? {
  if self.nodes.contains(id) {
    return Some(id)
  }
  self.owners.get(id)
}

///|
/// Where the app's content for slot `name` of component `id` goes. The
/// guest inserting into the component goes to slot `"children"`.
pub fn ComponentSurface::slot(
  self : ComponentSurface,
  id : Int32,
  name : String,
) -> SlotTarget? {
  match self.nodes.get(id) {
    None => None
    Some(inst) => inst.slot(name)
  }
}

///|
/// The guest inserts `child` into slot `name` of component `id`: where it
/// goes. A render's holder (`render_slot_name`) goes into the placeholder
/// showing it, `Ok(None)` while none does (it stays out of the tree). `Err`
/// when `id` is no component or has no such slot.
pub fn ComponentSurface::insert_slot(
  self : ComponentSurface,
  id : Int32,
  name : String,
  child : Int32,
) -> Result[SlotTarget?, String] {
  guard self.nodes.get(id) is Some(inst) else {
    return Err("node `\{id}` is no component")
  }
  if is_render_slot_name(name) {
    return Ok(self.registry.host.renders.insert_holder(id, name, child))
  }
  // A slot the view wraps child by child places it itself.
  if inst.scope.child_lists.get(name) is Some(list) {
    self.list_insert(list, child, -1)
    return Ok(None)
  }
  match inst.slot(name) {
    Some(t) => Ok(Some(t))
    None => Err("component node `\{id}` has no slot `\{name}`")
  }
}

///|
/// Shown / own number for a Slider node (0.0 if missing / non-Slider).
pub fn ComponentSurface::number_value(
  self : ComponentSurface,
  id : Int32,
) -> Double {
  match self.nodes.get(id) {
    Some({ element: { value: Some(Number(v)), .. }, .. }) => v
    _ => 0.0
  }
}

///|
/// Shown string for a TextField-like node (`""` if missing / non-text).
pub fn ComponentSurface::string_value(
  self : ComponentSurface,
  id : Int32,
) -> String {
  match self.nodes.get(id) {
    Some({ element: { value: Some(String(s)), .. }, .. }) => s
    _ => ""
  }
}

///|
pub fn ComponentSurface::own_is_controlled(
  self : ComponentSurface,
  id : Int32,
) -> Bool {
  match self.nodes.get(id) {
    None => false
    Some(inst) => inst.props.has("value")
  }
}

///|
pub fn ComponentSurface::len(self : ComponentSurface) -> Int32 {
  let mut n = 0
  self.nodes.each(fn(_k, _v) { n = n + 1 })
  n
}

///|
pub fn ComponentSurface::contains(self : ComponentSurface, id : Int32) -> Bool {
  self.nodes.contains(id)
}

///|
/// `name` is a registered name or JS export (`Button`).
pub fn ComponentSurface::is_registered(
  self : ComponentSurface,
  name : String,
) -> Bool {
  match self.registry.get(name) {
    Some(_) => true
    None =>
      match self.registry.get_export(name) {
        Some(_) => true
        None => false
      }
  }
}

///|
/// Where a guest `insertBefore(parent, child, before)` lands: into a
/// component, the guest's child goes to the `"children"` slot (`before`
/// is the guest's own sibling there, or the slot's anchor when appending:
/// `before <= 0`, as the guest sends `0` for none). Any other parent is
/// left as is.
pub fn ComponentSurface::insert_target(
  self : ComponentSurface,
  parent : Int32,
  before : Int32,
) -> SlotTarget {
  match self.slot(parent, "children") {
    Some(t) if before <= 0 => t
    Some(t) => { parent: t.parent, before, }
    None => { parent, before, }
  }
}

///|
/// Instantiate `name` (registered or JS export) and store under host node `id`.
pub fn ComponentSurface::create(
  self : ComponentSurface,
  id : Int32,
  name : String,
) -> Result[Unit, String] {
  if self.disposed {
    return Err("component surface is disposed")
  }
  if self.nodes.contains(id) {
    return Err("component node `\{id}` exists already")
  }
  match self.registry.create(name) {
    Err(e) => Err(e)
    Ok(inst) => {
      self.nodes.set(id, inst)
      inst.mount(self.sink(root_id=id), id~)
      for part in inst.part_ids() {
        self.owners[part] = id
      }
      if inst.spec.js_name == "List" {
        let state = @layout.ListState::new()
        state.set_estimated(inst.props.number_or("estimated_size", 50.0))
        state.set_count(list_count_u32(inst.props.number_or("item_count", 0.0)))
        state.set_horizontal(inst.props.bool("horizontal").peek())
        self.lists.set(id, state)
      }
      Ok(())
    }
  }
}

///|
pub fn ComponentSurface::set_prop(
  self : ComponentSurface,
  id : Int32,
  name : String,
  value : PropValue?,
) -> Result[Bool, String] {
  match self.nodes.get(id) {
    None => Err("unknown component node `\{id}`")
    Some(inst) =>
      match inst.set_prop(name, value) {
        Err(e) => Err(e)
        Ok(changed) => {
          self.nodes.set(id, inst)
          self.sync_list_prop(id, name, value)
          Ok(changed)
        }
      }
  }
}

///|
/// Deliver a press on host node `id`, a component root or one of its
/// parts. Missing / disabled / no listener → empty.
pub fn ComponentSurface::press(
  self : ComponentSurface,
  id : Int32,
) -> Array[EmittedEvent] {
  match self.owner_of(id) {
    None => []
    Some(root) =>
      match self.nodes.get(root) {
        None => []
        Some(inst) => inst.press_at(id)
      }
  }
}

///|
/// Deliver a press-down (`down = true`) or press-up on host node `id` (a
/// component root or one of its parts). Empty when no part listens (most
/// components) or it is disabled: the host then leaves the event to the
/// guest's generic path.
pub fn ComponentSurface::press_edge(
  self : ComponentSurface,
  id : Int32,
  down : Bool,
) -> Array[EmittedEvent] {
  match self.owner_of(id) {
    None => []
    Some(root) =>
      match self.nodes.get(root) {
        None => []
        Some(inst) => inst.press_edge_at(id, down)
      }
  }
}

///|
/// Deliver a secondary click on host node `id` at content Y-down `(x, y)`.
/// Empty when no ancestor listens — host then leaves the event to the guest.
pub fn ComponentSurface::context_menu(
  self : ComponentSurface,
  id : Int32,
  x : Double,
  y : Double,
) -> Array[EmittedEvent] {
  match self.owner_of(id) {
    None => []
    Some(root) =>
      match self.nodes.get(root) {
        None => []
        Some(inst) => inst.context_menu_at(id, x, y)
      }
  }
}

///|
/// The keyboard focus came into (`inside = true`) or left the host subtree
/// of node `id` (a component root or part): its `on_focus_within` listener
/// runs. Returns what the component emitted (empty when nothing listens).
pub fn ComponentSurface::focus_within(
  self : ComponentSurface,
  id : Int32,
  inside : Bool,
) -> Array[EmittedEvent] {
  match self.owner_of(id) {
    None => []
    Some(root) =>
      match self.nodes.get(root) {
        Some(inst) if inst.is_live() => {
          let before = inst.scope.events().length()
          if !inst.element.deliver_focus_within_at(inst.graph, id, inside) {
            return []
          }
          inst.scope.events()[before:].to_owned()
        }
        _ => []
      }
  }
}

///|
/// Queues `events`, emitted by the component owning node `id` outside a
/// host call that waits for them (a hover, a focus moving within), as
/// routed events of its root: the next drain delivers them
/// (`take_routed_events`).
pub fn ComponentSurface::queue_emitted(
  self : ComponentSurface,
  id : Int32,
  events : Array[EmittedEvent],
) -> Unit {
  if events.is_empty() {
    return
  }
  match self.owner_of(id) {
    Some(root) =>
      for ev in events {
        self.registry.groups.outbox.push((root, ev))
      }
    None => ()
  }
}

///|
/// Takes the events components routed to another component's root since
/// the last call, as `(root id, event)`: a `Tab` press reports `change` on
/// its `Tabs`, an `AccordionItem` toggle on its `Accordion`. The host
/// delivers each like that root's own events (`__holtComponentEvent`).
/// The render requests of the renders flushed so far (`"__render"`,
/// `"__unrender"`, `RenderBook::flush`) come last.
pub fn ComponentSurface::take_routed_events(
  self : ComponentSurface,
) -> Array[(Int32, EmittedEvent)] {
  let out = self.registry.groups.take_routed()
  out.append(self.registry.host.renders.take_events())
  out
}

///|
/// Deliver a focus (`focused = true`) or blur (`focused = false`) on host
/// node `id` (a component root or one of its parts).
pub fn ComponentSurface::focus(
  self : ComponentSurface,
  id : Int32,
  focused : Bool,
) -> Array[EmittedEvent] {
  match self.owner_of(id) {
    None => []
    Some(root) =>
      match self.nodes.get(root) {
        None => []
        Some(inst) => inst.focus_at(id, focused)
      }
  }
}

///|
/// Pointer entered (`inside = true`) or left host node `id` (a component
/// root or one of its parts). Empty when nothing listens: the host still
/// updates `hover:` and may deliver the guest `mouseEnter` / `mouseLeave`.
pub fn ComponentSurface::hover(
  self : ComponentSurface,
  id : Int32,
  inside : Bool,
) -> Array[EmittedEvent] {
  match self.owner_of(id) {
    None => []
    Some(root) =>
      match self.nodes.get(root) {
        None => []
        Some(inst) => inst.hover_at(id, inside)
      }
  }
}

///|
/// Deliver a key-down (`key`) on host node `id` (a component root or one of its parts).
pub fn ComponentSurface::key_down(
  self : ComponentSurface,
  id : Int32,
  key : String,
  repeat~ : Bool = false,
) -> Array[EmittedEvent] {
  match self.owner_of(id) {
    None => []
    Some(root) =>
      match self.nodes.get(root) {
        None => []
        Some(inst) => inst.key_at(id, key, repeat~)
      }
  }
}

///|
/// Key `key` (a key-down name, `@core.Keystroke::event_key`) at host node
/// `id`, `repeat` for an auto-repeat: whether its component took it, and
/// what it emitted (`Instance::key`; `bindings_only` asks only `on_key`).
pub fn ComponentSurface::key(
  self : ComponentSurface,
  id : Int32,
  key : String,
  repeat~ : Bool = false,
  bindings_only~ : Bool = false,
) -> (Bool, Array[EmittedEvent]) {
  match self.owner_of(id) {
    None => (false, [])
    Some(root) =>
      match self.nodes.get(root) {
        None => (false, [])
        Some(inst) => inst.key(id, key, repeat~, bindings_only~)
      }
  }
}

///|
/// The user edited input part `id`'s text (`Instance::change_text`).
pub fn ComponentSurface::change_text(
  self : ComponentSurface,
  id : Int32,
  text : String,
) -> (Bool, Array[EmittedEvent]) {
  match self.owner_of(id) {
    None => (false, [])
    Some(root) =>
      match self.nodes.get(root) {
        None => (false, [])
        Some(inst) => inst.change_text(id, text)
      }
  }
}

///|
/// Input part `id`'s selection moved (`Instance::selection_change`).
pub fn ComponentSurface::selection_change(
  self : ComponentSurface,
  id : Int32,
  start : Int32,
  end : Int32,
) -> (Bool, Array[EmittedEvent]) {
  match self.owner_of(id) {
    None => (false, [])
    Some(root) =>
      match self.nodes.get(root) {
        None => (false, [])
        Some(inst) => inst.selection_change(id, start, end)
      }
  }
}

///|
/// Return in input part `id` (`Instance::submit`).
pub fn ComponentSurface::submit(
  self : ComponentSurface,
  id : Int32,
  text : String,
) -> (Bool, Array[EmittedEvent]) {
  match self.owner_of(id) {
    None => (false, [])
    Some(root) =>
      match self.nodes.get(root) {
        None => (false, [])
        Some(inst) => inst.submit(id, text)
      }
  }
}

///|
pub fn ComponentSurface::destroy(self : ComponentSurface, id : Int32) -> Bool {
  match self.nodes.get(id) {
    Some(inst) => {
      for part in inst.part_ids() {
        self.owners.remove(part)
      }
      for _, list in inst.scope.child_lists {
        for kid in list.kids {
          self.child_of.remove(kid)
        }
      }
      inst.destroy()
      self.nodes.remove(id)
      if self.lists.contains(id) {
        self.lists.remove(id)
        let gone : Array[Int32] = []
        for (cell, owner) in self.list_cell_owner {
          if owner == id {
            gone.push(cell)
          }
        }
        for cell in gone {
          self.list_cell_owner.remove(cell)
        }
      }
      true
    }
    None => false
  }
}

///|
pub fn ComponentSurface::spec_of(
  self : ComponentSurface,
  id : Int32,
) -> ComponentSpec? {
  match self.nodes.get(id) {
    None => None
    Some(inst) => Some(inst.spec)
  }
}

///|
pub fn ComponentSurface::disabled(self : ComponentSurface, id : Int32) -> Bool {
  match self.nodes.get(id) {
    None => false
    Some(inst) => inst.props.disabled()
  }
}

///|
pub fn ComponentSurface::checked(self : ComponentSurface, id : Int32) -> Bool {
  match self.nodes.get(id) {
    None => false
    Some(inst) => inst.props.checked()
  }
}

///|
/// Every registered component's spec by JS name, as JSON text (host op
/// `componentSpecs`).
pub fn ComponentSurface::specs_json(self : ComponentSurface) -> String {
  let out : Map[String, Json] = Map([])
  for spec in self.registry.specs() {
    out[spec.js_name] = spec.to_json_with_meta()
  }
  Json::object(out).stringify()
}

///|
/// Terminal, idempotent retirement of mounted owners and host allocator. Detach
/// the instance table before running cleanups, so reentrant dispose cannot run
/// an instance twice. No new instances/allocator captures are accepted thereafter.
/// Pending mount operations are discarded: the owning Host is retiring/replacing
/// this surface, not applying an additional guest tree mutation.
pub fn ComponentSurface::dispose(self : ComponentSurface) -> Unit {
  if self.disposed {
    return
  }
  self.disposed = true
  self.alloc = None
  let nodes = self.nodes
  self.nodes = Map([])
  self.owners.clear()
  for _, inst in nodes {
    inst.destroy()
  }
  self.ops.clear()
  self.lists.clear()
  self.pending_list_binds.clear()
  self.pending_list_events.clear()
  self.list_cell_owner.clear()
  self.child_of.clear()
  self.registry.host.timers.clear()
}
