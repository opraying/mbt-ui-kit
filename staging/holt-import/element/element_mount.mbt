///|
/// Mounts the tree at host node `id` (the root exists already): creates
/// and inserts every part, sends each node's attributes, and from then on
/// sends one op per changed attribute. Records slot targets in `slots`.
pub fn Element::mount(
  self : Element,
  sink : MountSink,
  id~ : Int32,
  slots : Map[String, SlotTarget],
  on_ax? : (Element) -> Unit,
  part~ : Bool = false,
) -> Unit {
  self.id = id
  self.sink = Some(sink)
  self.ax_note = on_ax
  self.place_render(id)
  match self.ref_slot {
    Some(r) => r.id = id
    None => ()
  }
  if self.base_layout.length() > 0 {
    self.send(SetBaseLayout(id~, props=self.base_layout.copy()))
  }
  if self.style != NO_STYLE ||
    self.inline != NO_STYLE ||
    self.gated.iter().any(l => l.style != NO_STYLE) {
    self.send_style()
  }
  if self.states != 0 {
    self.send(SetStates(id~, states=self.states))
  }
  if self.role != 0 {
    self.send(SetRole(id~, role=self.role))
  }
  if self.ax_label != "" {
    self.send(SetAccessibilityLabel(id~, label=self.ax_label))
  }
  if self.text != "" {
    self.send(SetText(id~, text=self.text))
  }
  if self.data.length() > 0 {
    self.send(SetData(id~, names=self.data.copy()))
  }
  if self.placeholder != "" {
    self.send(SetPlaceholder(id~, text=self.placeholder))
  }
  for option in self.input_options {
    self.send(SetInputOption(id~, option~))
  }
  if self.hidden {
    self.send(SetHidden(id~, hidden=true))
  }
  if self.pointer_events >= 0 {
    self.send(SetPointerEvents(id~, mode=self.pointer_events))
  }
  // A translate set before mount (a carousel opening on a later slide).
  if self.motion_x != 0.0 || self.motion_y != 0.0 {
    self.send(SetTranslate(id~, x=self.motion_x, y=self.motion_y))
  }
  // The root's focus stop is the guest's (its spec, `onPress`).
  if part && self.focusable {
    self.send(SetFocusable(id~, focusable=true))
  }
  if self.on_layout is Some(_) {
    self.send(WatchLayout(id~, on=true))
  }
  match self.follow {
    Some((target, vertical, transition)) if target > 0 =>
      self.send(Follow(id~, target~, vertical~, transition~))
    _ => ()
  }
  let pending : Array[String] = []
  // Regions waiting for the node after them (their rows' anchor).
  let open_regions : Array[Region] = []
  for c in self.children {
    match c {
      Slot(name) => {
        if open_regions.length() > 0 {
          abort("a slot cannot follow a dynamic region")
        }
        pending.push(name)
      }
      Node(el) => {
        for r in open_regions {
          r.anchor = Some(el)
        }
        open_regions.clear()
        let cid = (sink.alloc)()
        (sink.emit)(Create(id=cid, kind=el.kind))
        el.mount(sink, id=cid, slots, on_ax?, part=true)
        (sink.emit)(Insert(parent=id, child=cid, before=-1))
        for name in pending {
          slots[name] = { parent: id, before: cid, }
        }
        pending.clear()
      }
      Region(r) => {
        open_regions.push(r)
        r.attach(sink, id, slots, on_ax)
      }
    }
  }
  for name in pending {
    slots[name] = { parent: id, before: -1, }
  }
  if self.role != 0 ||
    self.value is Some(_) ||
    self.expandable ||
    self.ax_extra is Some(_) {
    self.note_ax()
  }
  if self.wants_focus {
    self.wants_focus = false
    self.send(Focus(id~))
  }
  self.mount_ax_extra()
  self.mount_scroll_ext()
  self.mount_image()
  self.mount_anim()
}

///|
/// Deletes every part (deepest first) and stops sending ops. The root is
/// the host's to delete.
pub fn Element::unmount(self : Element) -> Unit {
  for el in self.parts() {
    el.unmount()
    self.send(Delete(id=el.id))
  }
  for c in self.children {
    if c is Region(r) {
      r.detach()
    }
  }
  match self.ref_slot {
    Some(r) => r.id = -1
    None => ()
  }
  self.unplace_render()
  self.sink = None
  self.ax_note = None
}

///|
/// Host ids of the mounted parts, in tree order.
pub fn Element::part_ids(self : Element) -> Array[Int32] {
  let out = []
  for el in self.parts() {
    out.push(el.id)
    out.push_iter(el.part_ids().iter())
  }
  out
}

///|
/// Path from this node to the node with host id `id`, both included.
fn Element::path_to(self : Element, id : Int32, path : Array[Element]) -> Bool {
  path.push(self)
  if self.id == id {
    return true
  }
  for el in self.parts() {
    if el.path_to(id, path) {
      return true
    }
  }
  ignore(path.pop())
  false
}

///|
/// Delivers a press to the listener: nothing when disabled or without
/// one. Returns whether the listener ran.
pub fn Element::deliver_press(self : Element, graph : @reactive.Graph) -> Bool {
  if self.disabled || !self.listens_press {
    return false
  }
  match self.on_press {
    None => false
    Some(f) => {
      graph.batch(() => graph.untrack(f))
      true
    }
  }
}

///|
/// A press on host node `id` (this node or a part): the nearest node on
/// the way up that listens takes it.
pub fn Element::deliver_press_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
) -> Bool {
  let path = []
  if !self.path_to(id, path) {
    return false
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    if path[i].listens_press {
      return path[i].deliver_press(graph)
    }
    if path[i].press_boundary {
      return false
    }
  }
  false
}

///|
/// A secondary click on host node `id`: nearest ancestor with
/// `on_context_menu` takes it (same walk as press, stops at `press_boundary`).
pub fn Element::deliver_context_menu_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  x : Double,
  y : Double,
) -> Bool {
  let path = []
  if !self.path_to(id, path) {
    return false
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    match path[i].on_context_menu {
      Some(f) => {
        if path[i].disabled {
          return false
        }
        graph.batch(() => graph.untrack(() => f(x, y)))
        return true
      }
      None => if path[i].press_boundary { return false }
    }
  }
  false
}

///|
/// Whether a press on host node `id` (this node or a part) has a listener
/// on its way up (stopping at a `press_boundary`), enabled or not. Without
/// one the press is the guest's: content in a slot keeps its own `onPress`.
pub fn Element::press_listener_at(self : Element, id : Int32) -> Bool {
  let path = []
  if !self.path_to(id, path) {
    return false
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    if path[i].listens_press {
      return true
    }
    if path[i].press_boundary {
      return false
    }
  }
  false
}

///|
/// Whether a secondary click on host node `id` (this node or a part) has
/// an `on_context_menu` listener on its way up (stopping at a
/// `press_boundary`), enabled or not.
pub fn Element::context_menu_listener_at(self : Element, id : Int32) -> Bool {
  let path = []
  if !self.path_to(id, path) {
    return false
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    if path[i].on_context_menu is Some(_) {
      return true
    }
    if path[i].press_boundary {
      return false
    }
  }
  false
}

///|
/// The node with host id `id` in this tree (`None` when it is not in it).
pub fn Element::find(self : Element, id : Int32) -> Element? {
  let path = []
  if self.path_to(id, path) {
    Some(path[path.length() - 1])
  } else {
    None
  }
}

///|
/// A press-down (`down = true`) or press-up (`down = false`) on host node
/// `id` (this node or a part): the nearest node on the way up with that
/// listener takes it, unless it is disabled. Returns whether one ran.
pub fn Element::deliver_press_edge_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  down : Bool,
) -> Bool {
  let path = []
  if !self.path_to(id, path) {
    return false
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    let cb = if down { path[i].on_press_down } else { path[i].on_press_up }
    match cb {
      Some(f) => {
        if path[i].disabled {
          return false
        }
        graph.batch(() => graph.untrack(f))
        return true
      }
      None => ()
    }
  }
  false
}

///|
/// Pointer entered (`inside = true`) or left host node `id` (this node or a
/// part): the nearest `on_hover_in` / `on_hover_out` on the way up takes it,
/// unless that node is disabled. Returns whether one ran.
pub fn Element::deliver_hover_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  inside : Bool,
) -> Bool {
  let path = []
  if !self.path_to(id, path) {
    return false
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    let cb = if inside { path[i].on_hover_in } else { path[i].on_hover_out }
    match cb {
      Some(f) => {
        if path[i].disabled {
          return false
        }
        graph.batch(() => graph.untrack(f))
        return true
      }
      None => ()
    }
  }
  false
}

///|
/// Pointer moved over host node `id` (this node or a part) at `(x, y)`: the
/// nearest `on_pointer_move` on the way up takes it, unless that node is
/// disabled. Returns whether one ran.
pub fn Element::deliver_pointer_move(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  x : Double,
  y : Double,
) -> Bool {
  let path = []
  if !self.path_to(id, path) {
    return false
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    match path[i].on_pointer_move {
      Some(f) => {
        if path[i].disabled {
          return false
        }
        graph.batch(() => graph.untrack(() => f(x, y)))
        return true
      }
      None => ()
    }
  }
  false
}

///|
/// Pan on host node `id` (this node or a part): phase `"down"` | `"move"` |
/// `"up"` with sample `dx` / `dy`. The nearest `on_pan` / `on_pan_sample`
/// on the way up takes it, unless that node is disabled. Returns whether one ran.
pub fn Element::deliver_pan(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  phase : String,
  dx : Double,
  dy : Double,
) -> Bool {
  self.deliver_pan_sample(graph, id, PanSample::delta(phase, dx, dy))
}

///|
/// `deliver_pan` with translation, velocity and laid-out size. A node that
/// has either listener takes the gesture and runs both.
pub fn Element::deliver_pan_sample(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  sample : PanSample,
) -> Bool {
  let path = []
  if !self.path_to(id, path) {
    return false
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    let node = path[i]
    if node.on_pan is None && node.on_pan_sample is None {
      continue
    }
    if node.disabled {
      return false
    }
    // A part that claims its pan along an axis (`pan_claim`) hears the
    // moves once the drag passed the slop along it, none of a drag that
    // went along the other axis first (`claim_pan`).
    let sample = match node.claim_pan(sample) {
      Some(s) => s
      None => return true
    }
    let phase = sample.phase
    let dx = sample.dx
    let dy = sample.dy
    let pan = node.on_pan
    let detailed = node.on_pan_sample
    graph.batch(() => {
      graph.untrack(() => {
        match pan {
          Some(f) => f(phase, dx, dy)
          None => ()
        }
        match detailed {
          Some(f) => f(sample)
          None => ()
        }
      })
    })
    return true
  }
  false
}

///|
/// Deliver a focus (`focused = true`) or blur (`focused = false`) on host
/// node `id` (this node or a part): updates `STATE_FOCUSED` on the target,
/// `STATE_FOCUS_WITHIN` along the path inside the component, and runs the
/// nearest `on_focus` / `on_blur` handler if enabled.
pub fn Element::deliver_focus_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  focused : Bool,
) -> Bool {
  let path : Array[Element] = []
  if !self.path_to(id, path) {
    return false
  }
  let n = path.length()
  let leaf = path[n - 1]
  if leaf.disabled && focused {
    return false
  }
  let leaf_bits = STATE_FOCUSED | STATE_FOCUS_WITHIN
  leaf.write_states(
    if focused {
      leaf.states | leaf_bits
    } else {
      leaf.states & leaf_bits.lnot()
    },
  )
  for i = 0; i < n - 1; i = i + 1 {
    let anc = path[i]
    anc.write_states(
      if focused {
        anc.states | STATE_FOCUS_WITHIN
      } else {
        anc.states & STATE_FOCUS_WITHIN.lnot()
      },
    )
  }
  for i = n - 1; i >= 0; i = i - 1 {
    let cb = if focused { path[i].on_focus } else { path[i].on_blur }
    match cb {
      Some(f) => {
        graph.batch(() => graph.untrack(f))
        return true
      }
      None => ()
    }
  }
  true
}

///|
/// Deliver a key-down (`key`, e.g. `"ArrowRight"`, `"Escape"`) on host node
/// `id` (this node or a part): walks from leaf up to root until an enabled
/// `on_key_down` handler returns `true`.
pub fn Element::deliver_change_text_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  text : String,
) -> Bool {
  match self.find(id) {
    Some(el) if !el.disabled =>
      match el.on_change_text {
        Some(f) => {
          // The field holds `text` now: a binding that sends it again
          // changes nothing.
          el.text = text
          graph.batch(() => graph.untrack(() => f(text)))
          true
        }
        None => false
      }
    _ => false
  }
}

///|
/// Input part `id`'s selection moved: its `on_selection_change` takes it.
pub fn Element::deliver_selection_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  start : Int32,
  end : Int32,
) -> Bool {
  match self.find(id) {
    Some(el) =>
      match el.on_selection_change {
        Some(f) => {
          graph.batch(() => graph.untrack(() => f(start, end)))
          true
        }
        None => false
      }
    None => false
  }
}

///|
/// Return in input part `id`: its `on_submit` takes it.
pub fn Element::deliver_submit_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  text : String,
) -> Bool {
  match self.find(id) {
    Some(el) if !el.disabled =>
      match el.on_submit {
        Some(f) => {
          graph.batch(() => graph.untrack(() => f(text)))
          true
        }
        None => false
      }
    _ => false
  }
}

///|
/// Key-down `key` (`@core.Keystroke::event_key`) on host node `id`: from the
/// leaf up, each enabled node's `on_key` bindings are tried (`repeat` marks
/// an auto-repeat, `rtl` mirrors `directed` bindings, `apple` makes `mod`
/// Command), then its `on_key_down` (skipped when `bindings_only`). The
/// input part the key came from edits text (`When`).
pub fn Element::deliver_key_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  key : String,
  repeat~ : Bool = false,
  rtl~ : Bool = false,
  apple~ : Bool = true,
  bindings_only~ : Bool = false,
) -> Bool {
  let path : Array[Element] = []
  if !self.path_to(id, path) {
    return false
  }
  let stroke = @core.Keystroke::from_event_key(key)
  let editing = path[path.length() - 1].kind is Input
  for i = path.length() - 1; i >= 0; i = i - 1 {
    if !path[i].disabled {
      match stroke {
        Some(k) =>
          if path[i].fire_key_binding(graph, k, editing~, repeat~, rtl~, apple~) {
            return true
          }
        None => ()
      }
      match path[i].on_key_down {
        Some(f) if !bindings_only => {
          let mut handled = false
          graph.batch(() => graph.untrack(() => handled = f(key)))
          if handled {
            return true
          }
        }
        _ => ()
      }
    }
  }
  false
}
