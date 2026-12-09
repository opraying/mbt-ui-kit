///|
/// Host facts a component reads besides the layout direction: reduced motion, a desktop (pointer) or touch device, the
/// window's content size and safe-area insets, plus screen-reader
/// announcements going the other way. The host pushes each fact when it
/// changes (`ComponentSurface::set_reduce_motion`, …); a `Scope` accessor
/// reads it tracked, so a view that reads it follows the change.

///|
/// One host fact: the plain value, backed by a signal once the registry's
/// graph is known (`bind`).
struct EnvCell[T] {
  mut value : T
  mut signal : @reactive.Signal[T]?
}

///|
fn[T] EnvCell::new(value : T) -> EnvCell[T] {
  { value, signal: None, }
}

///|
fn[T : Eq] EnvCell::bind(self : EnvCell[T], graph : @reactive.Graph) -> Unit {
  if self.signal is None {
    self.signal = Some(graph.signal(self.value))
  }
}

///|
/// Sets the value; `true` when it changed.
fn[T : Eq] EnvCell::set(self : EnvCell[T], value : T) -> Bool {
  if self.value == value {
    return false
  }
  self.value = value
  match self.signal {
    Some(s) => ignore(s.try_set(value))
    None => ()
  }
  true
}

///|
/// The value, tracked when a signal backs it.
fn[T] EnvCell::get(self : EnvCell[T]) -> T {
  match self.signal {
    Some(s) =>
      match s.try_get() {
        Some(v) => v
        None => self.value
      }
    None => self.value
  }
}

///|
/// The window's safe-area insets in points (title bar, notch, home
/// indicator).
#derive(Eq, Debug)
pub(all) struct SafeArea {
  top : Double
  right : Double
  bottom : Double
  left : Double
}

///|
pub fn SafeArea::zero() -> SafeArea {
  { top: 0.0, right: 0.0, bottom: 0.0, left: 0.0, }
}

///|
/// The host facts of one registry (`HostBook::ambient`).
pub struct Ambient {
  priv reduce_motion : EnvCell[Bool]
  priv desktop : EnvCell[Bool]
  priv window : EnvCell[(Double, Double)]
  priv safe_area : EnvCell[SafeArea]
  /// Announcements the views asked for: `(text, live)`, `live` 1 polite,
  /// 2 assertive (`@core` live-region ordinals).
  priv announcements : Array[(String, Int32)]
}

///|
fn Ambient::new() -> Ambient {
  {
    reduce_motion: EnvCell::new(false),
    desktop: EnvCell::new(true),
    window: EnvCell::new((0.0, 0.0)),
    safe_area: EnvCell::new(SafeArea::zero()),
    announcements: [],
  }
}

///|
/// Backs the facts with signals on `graph` (`Registry::new`).
fn Ambient::bind(self : Ambient, graph : @reactive.Graph) -> Unit {
  self.reduce_motion.bind(graph)
  self.desktop.bind(graph)
  self.window.bind(graph)
  self.safe_area.bind(graph)
}

///|
/// Reduced motion is on (untracked): transitions and springs jump.
pub fn HostBook::reduce_motion(self : HostBook) -> Bool {
  self.ambient.reduce_motion.value
}

///|
/// The user asks for reduced motion (System Settings, tracked): overlays
/// skip their enter / exit transitions, springs jump to their target.
pub fn Scope::reduce_motion(self : Scope) -> Bool {
  self.host.ambient.reduce_motion.get()
}

///|
/// A desktop with a pointer and a keyboard (`true`, the default) rather
/// than a touch device (tracked): presentation forks on it (a popup vs a
/// bottom sheet).
pub fn Scope::is_desktop(self : Scope) -> Bool {
  self.host.ambient.desktop.get()
}

///|
/// The window's content size `(width, height)` in points, `(0, 0)` before
/// the host knows it (tracked).
pub fn Scope::window_size(self : Scope) -> (Double, Double) {
  self.host.ambient.window.get()
}

///|
/// The window's safe-area insets (tracked).
pub fn Scope::safe_area(self : Scope) -> SafeArea {
  self.host.ambient.safe_area.get()
}

///|
/// Has the screen reader speak `text`: politely after what it is saying, or at
/// once when `assertive`. The host posts it after the current flush.
pub fn Scope::announce(
  self : Scope,
  text : String,
  assertive~ : Bool = false,
) -> Unit {
  if text.length() == 0 {
    return
  }
  self.host.ambient.announcements.push((text, if assertive { 2 } else { 1 }))
}

///|
/// Moves `el`'s layer to `(to_x, to_y)`: springing from velocity
/// `(vx, vy)`, or at once under reduced motion.
pub fn Scope::spring_translate(
  self : Scope,
  el : Element,
  to_x : Double,
  to_y : Double,
  vx : Double,
  vy : Double,
) -> Unit {
  if self.host.reduce_motion() {
    el.set_translate(to_x, to_y)
  } else {
    el.spring_translate(to_x, to_y, vx, vy)
  }
}

///|
/// Reduced motion is on (`on`) or off from now on.
pub fn ComponentSurface::set_reduce_motion(
  self : ComponentSurface,
  on : Bool,
) -> Bool {
  self.registry.host.ambient.reduce_motion.set(on)
}

///|
/// The device is a desktop (`true`) or a touch device.
pub fn ComponentSurface::set_desktop(
  self : ComponentSurface,
  desktop : Bool,
) -> Bool {
  self.registry.host.ambient.desktop.set(desktop)
}

///|
/// The window's content size changed.
pub fn ComponentSurface::set_window_size(
  self : ComponentSurface,
  width : Double,
  height : Double,
) -> Bool {
  self.registry.host.ambient.window.set((width, height))
}

///|
/// The window's safe-area insets changed.
pub fn ComponentSurface::set_safe_area(
  self : ComponentSurface,
  insets : SafeArea,
) -> Bool {
  self.registry.host.ambient.safe_area.set(insets)
}

///|
/// Takes the announcements the views asked for since the last call, as
/// `(text, live)` (`Scope::announce`).
pub fn ComponentSurface::take_announcements(
  self : ComponentSurface,
) -> Array[(String, Int32)] {
  let book = self.registry.host.ambient.announcements
  let out = book.copy()
  book.clear()
  out
}
