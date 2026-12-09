///|
/// One pan sample. `dx` / `dy` are the delta since the previous sample.
/// `translation_*` is from the gesture's down. `velocity_*` is points per
/// second (zero when the host has no tracker). `width` / `height` are the
/// laid-out size of the node whose listener takes the gesture (not the node
/// hit under the pointer), or 0 before layout. `local_x` / `local_y` are the
/// pointer in that node's own coordinates (Y down from its top-left).
pub(all) struct PanSample {
  phase : String
  dx : Double
  dy : Double
  translation_x : Double
  translation_y : Double
  velocity_x : Double
  velocity_y : Double
  width : Double
  height : Double
  local_x : Double
  local_y : Double
}

///|
/// A sample that only carries the per-sample delta. Translation, velocity
/// and size stay 0 (unit tests that do not go through the host).
pub fn PanSample::delta(phase : String, dx : Double, dy : Double) -> PanSample {
  PanSample::make(phase, dx, dy, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
}

///|
pub fn PanSample::make(
  phase : String,
  dx : Double,
  dy : Double,
  translation_x : Double,
  translation_y : Double,
  velocity_x : Double,
  velocity_y : Double,
  width : Double,
  height : Double,
  local_x~ : Double = 0.0,
  local_y~ : Double = 0.0,
) -> PanSample {
  {
    phase,
    dx,
    dy,
    translation_x,
    translation_y,
    velocity_x,
    velocity_y,
    width,
    height,
    local_x,
    local_y,
  }
}

///|
/// Pointer-move / pan delivery on a `ComponentSurface` (same shape as
/// `ComponentSurface::hover`). Lives beside the surface; does not extend
/// `surface.mbt`.

///|
/// Pointer moved over host node `id` at content Y-down `(x, y)`.
pub fn ComponentSurface::pointer_move(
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
        Some(inst) => inst.pointer_move_at(id, x, y)
      }
  }
}

///|
/// Pan on host node `id`: phase `"down"` | `"move"` | `"up"` with sample
/// `dx` / `dy`.
pub fn ComponentSurface::pan(
  self : ComponentSurface,
  id : Int32,
  phase : String,
  dx : Double,
  dy : Double,
) -> Array[EmittedEvent] {
  match self.owner_of(id) {
    None => []
    Some(root) =>
      match self.nodes.get(root) {
        None => []
        Some(inst) => inst.pan_at(id, phase, dx, dy)
      }
  }
}

///|
/// Pan with translation, velocity and the node's laid-out size.
pub fn ComponentSurface::pan_sample(
  self : ComponentSurface,
  id : Int32,
  sample : PanSample,
) -> Array[EmittedEvent] {
  match self.owner_of(id) {
    None => []
    Some(root) =>
      match self.nodes.get(root) {
        None => []
        Some(inst) => {
          let events = inst.pan_sample_at(id, sample)
          // A claimed drag is the part's: its release is no click.
          if sample.phase == "move" && self.pan_claimed(id) {
            self.registry.host.take_gesture()
          }
          events
        }
      }
  }
}

///|
/// Queues `events` a component at `root` emitted outside a drain (a pan in
/// the pointer step) with the routed events, so the next drain
/// (`take_routed_events`) delivers them to the guest.
pub fn ComponentSurface::queue_events(
  self : ComponentSurface,
  root : Int32,
  events : Array[EmittedEvent],
) -> Unit {
  for ev in events {
    self.registry.groups.outbox.push((root, ev))
  }
}
