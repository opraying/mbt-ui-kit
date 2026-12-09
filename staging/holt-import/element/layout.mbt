///|
/// Layout feedback: what the host's layout pass tells a component about its
/// parts.

///|
/// A part's laid-out frame after a host layout pass (`Element::on_layout`).
/// `x` / `y` are relative to the component's root node, `window_x` /
/// `window_y` to the window content (Y down, scroll offsets taken off).
/// `width` / `height` are the border box.
#derive(Eq, Debug)
pub(all) struct LayoutFrame {
  x : Double
  y : Double
  width : Double
  height : Double
  window_x : Double
  window_y : Double
}

///|
/// A frame at `(x, y)` of `width`×`height`; the window position defaults to
/// `(x, y)` (a component at the window origin).
pub fn LayoutFrame::new(
  x~ : Double,
  y~ : Double,
  width~ : Double,
  height~ : Double,
  window_x? : Double,
  window_y? : Double,
) -> LayoutFrame {
  {
    x,
    y,
    width,
    height,
    window_x: window_x.unwrap_or(x),
    window_y: window_y.unwrap_or(y),
  }
}

///|
/// `f` runs with the part's frame once it is laid out, and again whenever a
/// layout pass changes it. It runs batched
/// untracked, so writing a signal there re-runs the bindings that read it
/// what they change is laid out on the next pass.
pub fn Element::on_layout(self : Element, f : (LayoutFrame) -> Unit) -> Element {
  let watched = self.on_layout is Some(_)
  self.on_layout = Some(f)
  if !watched && self.id > 0 {
    self.send(WatchLayout(id=self.id, on=true))
  }
  self
}

///|
/// The part tracks host node `f`'s frame along the main axis of its parent
/// (`vertical` picks y), animated on a change of target when `transition`. `f` <= 0 stops tracking. The host places it after each
/// layout pass.
pub fn Element::follow(
  self : Element,
  f : () -> Int32,
  vertical~ : Bool = false,
  transition~ : Bool = true,
) -> Element {
  self.bind(() => {
    let target = f()
    let next = Some((target, vertical, transition))
    if next != self.follow {
      let was = match self.follow {
        Some((t, _, _)) => t
        None => 0
      }
      self.follow = next
      if self.id > 0 && (target > 0 || was > 0) {
        self.send(Follow(id=self.id, target~, vertical~, transition~))
      }
    }
    self.writes += 1
  })
  self
}

///|
/// Runs node `id`'s `on_layout` listener with `frame`. Returns whether one ran.
pub fn Element::deliver_layout_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  frame : LayoutFrame,
) -> Bool {
  match self.find(id) {
    Some(node) =>
      match node.on_layout {
        Some(f) => {
          graph.batch(() => graph.untrack(() => f(frame)))
          true
        }
        None => false
      }
    None => false
  }
}

///|
/// Host id of the node whose `on_pan` / `on_pan_sample` takes a pan on host
/// node `id` (this node or a part): the nearest on the way up.
pub fn Element::pan_listener_at(self : Element, id : Int32) -> Int32? {
  let path = []
  if !self.path_to(id, path) {
    return None
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    let node = path[i]
    if node.on_pan is Some(_) || node.on_pan_sample is Some(_) {
      return Some(node.id)
    }
  }
  None
}

///|
/// The node that would take a pan on host node `id`: the host measures it
/// to fill `PanSample`'s `width` / `height` / `local_*`.
pub fn ComponentSurface::pan_listener(
  self : ComponentSurface,
  id : Int32,
) -> Int32? {
  match self.owner_of(id) {
    None => None
    Some(root) =>
      match self.nodes.get(root) {
        Some(inst) if inst.is_live() => inst.element.pan_listener_at(id)
        _ => None
      }
  }
}

///|
/// The host's frames of watched parts (`TreeOp::WatchLayout`) that changed
/// in the last layout pass. Every listener runs inside one batch, so effects
/// that read several frames run once. Returns `(root, event)` for what the
/// components emitted meanwhile.
pub fn ComponentSurface::deliver_layouts(
  self : ComponentSurface,
  frames : Array[(Int32, LayoutFrame)],
) -> Array[(Int32, EmittedEvent)] {
  let out = []
  if frames.length() == 0 {
    return out
  }
  let touched : Array[(Int32, Instance, Int32)] = []
  let g = self.registry.graph
  g.batch(() => {
    for pair in frames {
      let (id, frame) = pair
      let root = match self.owner_of(id) {
        Some(r) => r
        None => continue
      }
      let inst = match self.nodes.get(root) {
        Some(i) if i.is_live() => i
        _ => continue
      }
      if !touched.iter().any(t => t.0 == root) {
        touched.push((root, inst, inst.scope.events().length()))
      }
      ignore(inst.element.deliver_layout_at(g, id, frame))
    }
  })
  for t in touched {
    let (root, inst, before) = t
    for ev in inst.scope.events()[before:] {
      out.push((root, ev))
    }
  }
  out
}

///|
/// Where the host put an overlay's popup:
/// `side` is the side of the anchor it went to (`"top"` / `"bottom"`
/// `"left"` / `"right"`, `"center"` with no anchor), `x` / `y` / `width`
/// `height` its frame in the window, and `available_*` the room on that side
/// inside the window's margin (a list caps its height to it).
#derive(Eq, Debug)
pub(all) struct OverlayPosition {
  side : String
  x : Double
  y : Double
  width : Double
  height : Double
  available_width : Double
  available_height : Double
}

///|
/// The room on `side` of the anchor box `(ax, ay, aw, ah)` in a window of
/// `win_w`×`win_h`, `offset` away from the anchor and `margin` inside the
/// window (the same sides `overlay_place` measures). `(width, height)`.
pub fn overlay_room(
  ax : Double,
  ay : Double,
  aw : Double,
  ah : Double,
  win_w : Double,
  win_h : Double,
  side~ : String,
  offset~ : Double,
  margin~ : Double,
) -> (Double, Double) {
  let full_w = win_w - 2.0 * margin
  let full_h = win_h - 2.0 * margin
  let pos = (v : Double) => if v > 0.0 { v } else { 0.0 }
  match side {
    "top" => (pos(full_w), pos(ay - offset - margin))
    "bottom" => (pos(full_w), pos(win_h - margin - (ay + ah) - offset))
    "left" => (pos(ax - offset - margin), pos(full_h))
    "right" => (pos(win_w - margin - (ax + aw) - offset), pos(full_h))
    _ => (pos(full_w), pos(full_h))
  }
}

///|
/// Tells `part`'s component where its popup went (`on_position`): returns
/// `(root, events)` like `overlay_dismiss`. Nothing without a listener.
pub fn ComponentSurface::overlay_position(
  self : ComponentSurface,
  part : OverlayPart,
  pos : OverlayPosition,
) -> (Int32, Array[EmittedEvent]) {
  match part.on_position {
    None => (part.root, [])
    Some(f) => self.overlay_run(part, () => f(pos))
  }
}

///|
/// Delivers part `id`'s laid-out frame to this instance (`deliver_layouts`
/// for one instance). Returns what the component emitted.
pub fn Instance::layout_at(
  self : Instance,
  id : Int32,
  frame : LayoutFrame,
) -> Array[EmittedEvent] {
  if !self.owner.is_live() {
    return []
  }
  let before = self.scope.events().length()
  if !self.element.deliver_layout_at(self.graph, id, frame) {
    return []
  }
  self.scope.events()[before:].to_owned()
}
