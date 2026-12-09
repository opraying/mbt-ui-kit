///|
/// Gestures of a part beyond presses, hover and pans.
/// - **Long press** (`Element::on_long_press`): the host's pointer step
/// (`InputState`) times a press that stays within the press slop; past
/// `duration` it delivers `(x, y)` (content Y-down) to the nearest part
/// the way up with the listener, and the platform's press at the release
/// is no click (`HostBook::take_gesture_press`).
/// - **Wheel** (`Element::on_wheel`): a wheel or touchpad scroll over the
/// part along `axis` reaches it instead of the scroll views around it (the
/// host's wheel target is the innermost listener or scroll view along the
/// scroll's axis, `@core.scroll_target`); one along the other axis goes
/// to them.
/// - **Pan claim** (`Element::pan_claim`): the part's pan listener hears the
/// moves of a drag only once it passed the pan slop along `axis`, the
/// first move carrying the whole translation so far; a drag that passed
/// it along the other axis first is not its own (the scroll view around
/// it, or nothing, keeps it), and its release is a `"cancel"`.

///|
/// How long a press rests before it is a long press (ms), as the host's.
pub const LONG_PRESS_MS : Double = 500.0

///|
/// One wheel or touchpad scroll step over a part (`Element::on_wheel`).
/// `dx` / `dy` are in scroll-offset sense: positive moves the content toward
/// its end (what lies right or below comes in). `phase` is `"none"` for a
/// mouse wheel's notches, else the touchpad gesture's `"began"`,
/// `"changed"`, `"ended"`, or `"momentum"` for the glide after the fingers
/// left. `precise` is true for a touchpad's (or a precise mouse's) point
/// deltas, false for line notches the platform scaled.
#derive(Eq, Debug)
pub(all) struct WheelSample {
  dx : Double
  dy : Double
  phase : String
  precise : Bool
}

///|
pub fn WheelSample::new(
  dx : Double,
  dy : Double,
  phase~ : String = "none",
  precise~ : Bool = false,
) -> WheelSample {
  { dx, dy, phase, precise, }
}

///|
/// A pan claim's state through one drag.
#derive(Eq)
priv enum PanClaim {
  PanIdle
  PanPending
  PanClaimed
  PanDeclined
}

///|
/// What a part listens to beyond `Element`'s own listeners.
priv struct GestureExt {
  mut long_press : ((Double, Double) -> Unit)?
  mut long_press_ms : Double
  mut wheel : ((WheelSample) -> Unit)?
  mut wheel_axis : () -> String
  mut pan_axis : (() -> String)?
  mut pan_state : PanClaim
}

///|
fn Element::gestures(self : Element) -> GestureExt {
  match self.gesture {
    Some(g) => g
    None => {
      let g : GestureExt = {
        long_press: None,
        long_press_ms: LONG_PRESS_MS,
        wheel: None,
        wheel_axis: () => "both",
        pan_axis: None,
        pan_state: PanIdle,
      }
      self.gesture = Some(g)
      g
    }
  }
}

///|
/// Runs `f` with the pointer `(x, y)` (content Y-down) once a press on this
/// part (or under it) rested `duration` ms within the press slop. The press then is no click.
pub fn Element::on_long_press(
  self : Element,
  f : (Double, Double) -> Unit,
  duration~ : Double = LONG_PRESS_MS,
) -> Element {
  let g = self.gestures()
  g.long_press = Some(f)
  g.long_press_ms = if duration > 0.0 { duration } else { 0.0 }
  self
}

///|
/// Runs `f` for each wheel or touchpad scroll over this part along `axis`
/// (`"horizontal"`, `"vertical"`, or `"both"`, read untracked as each scroll
/// comes); a scroll along the other axis goes on to the scroll views around
/// it.
pub fn Element::on_wheel(
  self : Element,
  f : (WheelSample) -> Unit,
  axis~ : () -> String = () => "both",
) -> Element {
  let g = self.gestures()
  g.wheel = Some(f)
  g.wheel_axis = axis
  self
}

///|
/// This part's pan listener (`on_pan` / `on_pan_sample`) claims a drag only
/// along `axis` (`"horizontal"`, `"vertical"`, `"both"`; read as the drag
/// passes the slop): see the file's header.
pub fn Element::pan_claim(self : Element, axis : () -> String) -> Element {
  self.gestures().pan_axis = Some(axis)
  self
}

///|
/// The sample this node's pan listener hears (`None`: none) under its claim.
fn Element::claim_pan(self : Element, sample : PanSample) -> PanSample? {
  let g = match self.gesture {
    Some(g) => g
    None => return Some(sample)
  }
  let axis = match g.pan_axis {
    Some(a) => a
    None => return Some(sample)
  }
  match sample.phase {
    "down" => {
      g.pan_state = PanPending
      Some(sample)
    }
    "move" =>
      match g.pan_state {
        PanClaimed => Some(sample)
        PanDeclined => None
        _ => {
          let tx = sample.translation_x
          let ty = sample.translation_y
          if (tx * tx + ty * ty).sqrt() <= 6.0 {
            return None
          }
          let horizontal = tx.abs() > ty.abs()
          let along = match axis() {
            "horizontal" => horizontal
            "vertical" => !horizontal
            _ => true
          }
          if along {
            g.pan_state = PanClaimed
            // The moves held back while it waited: one move.
            Some({ ..sample, dx: tx, dy: ty, })
          } else {
            g.pan_state = PanDeclined
            None
          }
        }
      }
    _ => {
      let was = g.pan_state
      g.pan_state = PanIdle
      if was == PanDeclined {
        Some({ ..sample, phase: "cancel", })
      } else {
        Some(sample)
      }
    }
  }
}

///|
/// Whether this node's pan claim holds the drag now.
fn Element::pan_claimed(self : Element) -> Bool {
  match self.gesture {
    Some(g) => g.pan_axis is Some(_) && g.pan_state == PanClaimed
    None => false
  }
}

///|
/// How long a press on host node `id` (this node or a part) rests before
/// its long press (`None`: no part on the way up listens, or a
/// `press_boundary` stops the walk first).
pub fn Element::long_press_ms_at(self : Element, id : Int32) -> Double? {
  let path = []
  if !self.path_to(id, path) {
    return None
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    match path[i].gesture {
      Some({ long_press: Some(_), long_press_ms, .. }) =>
        return Some(long_press_ms)
      _ => ()
    }
    if path[i].press_boundary {
      return None
    }
  }
  None
}

///|
/// A long press on host node `id`: the nearest `on_long_press` on the way
/// up takes it unless disabled. Returns whether one ran.
pub fn Element::deliver_long_press_at(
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
    match path[i].gesture {
      Some({ long_press: Some(f), .. }) => {
        if path[i].disabled {
          return false
        }
        graph.batch(() => graph.untrack(() => f(x, y)))
        return true
      }
      _ => ()
    }
    if path[i].press_boundary {
      return false
    }
  }
  false
}

///|
/// The axis the wheel listener of host node `id` itself takes
/// (`"horizontal"`, `"vertical"`, `"both"`), `None` without one or while
/// disabled.
pub fn Element::wheel_axis_of(self : Element, id : Int32) -> String? {
  match self.find(id) {
    Some(node) if !node.disabled =>
      match node.gesture {
        Some({ wheel: Some(_), wheel_axis, .. }) =>
          match node.graph {
            Some(g) => Some(g.untrack(wheel_axis))
            None => Some(wheel_axis())
          }
        _ => None
      }
    _ => None
  }
}

///|
/// A wheel step for host node `id`'s own wheel listener. Returns whether it
/// ran.
pub fn Element::deliver_wheel_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  sample : WheelSample,
) -> Bool {
  match self.find(id) {
    Some(node) if !node.disabled =>
      match node.gesture {
        Some({ wheel: Some(f), .. }) => {
          graph.batch(() => graph.untrack(() => f(sample)))
          true
        }
        _ => false
      }
    _ => false
  }
}

///|
/// Runs `f` on a live instance's element and returns whether it took the
/// gesture and what the component emitted meanwhile.
fn Instance::gesture_at(
  self : Instance,
  f : (Element, @reactive.Graph) -> Bool,
) -> (Bool, Array[EmittedEvent]) {
  if !self.owner.is_live() {
    return (false, [])
  }
  let before = self.scope.events().length()
  if !f(self.element, self.graph) {
    return (false, [])
  }
  (true, self.scope.events()[before:].to_owned())
}

///|
/// The live instance host node `id` belongs to.
fn ComponentSurface::gesture_instance(
  self : ComponentSurface,
  id : Int32,
) -> Instance? {
  match self.owner_of(id) {
    None => None
    Some(root) =>
      match self.nodes.get(root) {
        Some(inst) if inst.is_live() => Some(inst)
        _ => None
      }
  }
}

///|
/// How long a press on host node `id` (a component root or part) rests
/// before a part's long press (`Element::long_press_ms_at`).
pub fn ComponentSurface::long_press_ms_at(
  self : ComponentSurface,
  id : Int32,
) -> Double? {
  match self.gesture_instance(id) {
    Some(inst) => inst.element.long_press_ms_at(id)
    None => None
  }
}

///|
/// A long press on host node `id` at content `(x, y)`: whether a part took
/// it, and what its component emitted. A taken one makes the platform's
/// press at the release no click (`HostBook::take_gesture_press`).
pub fn ComponentSurface::long_press(
  self : ComponentSurface,
  id : Int32,
  x : Double,
  y : Double,
) -> (Bool, Array[EmittedEvent]) {
  match self.gesture_instance(id) {
    None => (false, [])
    Some(inst) => {
      let (taken, events) = inst.gesture_at((el, g) => {
        el.deliver_long_press_at(g, id, x, y)
      })
      if taken {
        self.registry.host.gesture_taken = true
      }
      (taken, events)
    }
  }
}

///|
/// The axis host node `id`'s own wheel listener takes (`Element::wheel_axis_of`).
pub fn ComponentSurface::wheel_axis_at(
  self : ComponentSurface,
  id : Int32,
) -> String? {
  match self.gesture_instance(id) {
    Some(inst) => inst.element.wheel_axis_of(id)
    None => None
  }
}

///|
/// A wheel step for host node `id`'s wheel listener: what its component
/// emitted (empty when none took it).
pub fn ComponentSurface::wheel(
  self : ComponentSurface,
  id : Int32,
  sample : WheelSample,
) -> Array[EmittedEvent] {
  match self.gesture_instance(id) {
    None => []
    Some(inst) =>
      inst.gesture_at((el, g) => el.deliver_wheel_at(g, id, sample)).1
  }
}

///|
/// Whether the pan listener a drag on host node `id` reaches claims it now
/// (`Element::pan_claim`).
pub fn ComponentSurface::pan_claimed(
  self : ComponentSurface,
  id : Int32,
) -> Bool {
  match self.gesture_instance(id) {
    None => false
    Some(inst) =>
      match inst.element.pan_listener_at(id) {
        Some(lid) =>
          match inst.element.find(lid) {
            Some(node) => node.pan_claimed()
            None => false
          }
        None => false
      }
  }
}

///|
/// The pointer went down on host node `hit` (`down`, a new gesture) or came
/// up at `now_ms`.
pub fn HostBook::note_pointer(
  self : HostBook,
  down : Bool,
  now_ms : Double,
  hit~ : Int32 = 0,
) -> Unit {
  if down {
    self.gesture_taken = false
    self.gesture_release_ms = -1.0
    self.down_hit = hit
  } else {
    self.gesture_release_ms = now_ms
  }
}

///|
/// The node the pointer last went down on (0: none): a part's pan follows
/// it to the release wherever the pointer goes, as a responder keeps its
/// touches.
pub fn HostBook::pointer_down_hit(self : HostBook) -> Int32 {
  self.down_hit
}

///|
/// A part's pan claim took the pointer gesture (its release is no click).
pub fn HostBook::take_gesture(self : HostBook) -> Unit {
  self.gesture_taken = true
}

///|
/// Whether the platform's press at `now_ms` ends a gesture a part took (a
/// long press, a claimed pan) and is no click: true once, while the pointer
/// is down or within `GESTURE_PRESS_MS` of its release.
pub fn HostBook::take_gesture_press(self : HostBook, now_ms : Double) -> Bool {
  if !self.gesture_taken {
    return false
  }
  self.gesture_taken = false
  self.gesture_release_ms < 0.0 ||
  now_ms - self.gesture_release_ms <= GESTURE_PRESS_MS
}

///|
/// How long after a release the platform's press still belongs to it (ms).
pub const GESTURE_PRESS_MS : Double = 300.0
