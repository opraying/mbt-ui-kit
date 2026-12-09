///|
/// Overlays: the part of a component shown on top of everything in the
/// window, placed against an anchor part of the same
/// component.
/// A component marks its parts: the **layer** (lifted by the host to the
/// window: a zero-size box at the window's origin), the **popup** inside it
/// (the box the app styles, placed against the anchor; a dialog's panel
/// centered in the window), and for a popup or a dialog the **backdrop**
/// (lifted too, under the layer: a full-window part that takes the presses
/// outside the popup; a dialog's dim).
/// The host (`host/overlay.mbt`) reads `open` after every flush, shows
/// places the layer, asks it to close through `on_dismiss` (an
/// `OpenChangeReason`) on Escape (`Cancel`), on a press going down outside
/// it on a desktop popup, which then goes on to what is under the pointer
/// (`PressOutside`, `OverlayPart::watches_press_outside`), and on a press
/// the backdrop elsewhere (`OverlayPart::backdrop_reason`), traps the keyboard focus
/// a dialog and gives it back on close. The element tree stays as the
/// component made it, so presses and keys inside the popup reach the
/// component's listeners as on any of its parts.

///|
/// What an overlay is.
#derive(Eq, Debug)
pub(all) enum OverlayKind {
  /// Placed against the anchor (Popover, Select, Menu): on a desktop a
  /// press outside closes it and goes on; on a touch screen a transparent
  /// backdrop takes the presses outside it.
  Popup
  /// Centered in the window over a backdrop the app styles (Dialog,
  /// AlertDialog); the keyboard focus stays in it while open.
  Modal
  /// A hint against the anchor (Tooltip): takes no presses, no backdrop.
  Hint
  /// Viewport-edge chrome (ToastStack): no trigger anchor, no backdrop,
  /// no focus trap; `placement`/`align` against the window box.
  Toast
  /// Edge panel over a backdrop (Sheet): full width/height on that edge;
  /// Escape / outside dismiss like Modal; focus stays in the panel.
  Sheet
}

///|
/// Why an overlay opened or closed: the
/// reason of `open_change`, and what the host reports through `on_dismiss`
/// (`Cancel`, `PressOutside`, `BackdropPress`).
#derive(Eq, Debug)
pub(all) enum OpenChangeReason {
  /// Its trigger was pressed.
  TriggerPress
  /// A press went down outside it (its anchor and the overlays opened
  /// from it are not outside).
  PressOutside
  /// Its backdrop was pressed (a dialog's dim, a sheet's).
  BackdropPress
  /// A sheet was swiped toward its edge.
  Swipe
  /// Escape (or the host's cancel).
  Cancel
  /// An item was chosen (a menu's, a select's).
  Select
  /// The pointer rested on its trigger or left it (a tooltip's, a hover
  /// card's).
  Hover
  /// The keyboard focus came to its trigger or left it (a hover card's).
  Focus
  /// A finger was held on its trigger (a context menu's on a touch screen).
  LongPress
  /// The secondary button was pressed on its trigger (a context menu's).
  ContextMenu
  /// The user typed in its input (a combobox's).
  InputChange
}

///|
/// The reason as the guest reads it.
pub fn OpenChangeReason::name(self : OpenChangeReason) -> String {
  match self {
    TriggerPress => "triggerPress"
    PressOutside => "pressOutside"
    BackdropPress => "backdropPress"
    Swipe => "swipe"
    Cancel => "cancel"
    Select => "select"
    Hover => "hover"
    Focus => "focus"
    LongPress => "longPress"
    ContextMenu => "contextMenu"
    InputChange => "inputChange"
  }
}

///|
/// A close the host asked of the overlay (Escape, a press outside or on
/// the backdrop): also reported as `dismiss(reason)`.
pub fn OpenChangeReason::dismisses(self : OpenChangeReason) -> Bool {
  match self {
    Cancel | PressOutside | BackdropPress => true
    _ => false
  }
}

///|
/// Where an overlay is in its life: `Starting`
/// the first frame after it opens, `Open`, `Ending` while it stays
/// mounted for its exit transition after it closed, then `Closed`.
#derive(Eq, Debug)
pub(all) enum PresenceStatus {
  Closed
  Starting
  Open
  Ending
}

///|
/// The presence of an overlay: whether it is mounted, separate from its
/// open state.
///
/// - Opening moves `Closed` to `Starting` and, at the next timer tick, to
/// `Open`. The popup (and the backdrop) shows the data attribute
/// `starting` meanwhile, so its `data-starting:` classes are the look it
/// comes in from and its `transition-*` eases it to the open look.
/// - Closing moves to `Ending` for the longest `transition-*` (duration +
/// delay, at most 2 s) of the popup's and the backdrop's styles, as the
/// host reports it (`HostBook::set_transition_query`); with none it moves
/// to `Closed` at once. The parts show `ending` (the `data-ending:` look)
/// from then until the next opening, and the host takes no presses on
/// them while ending. Opening while ending goes straight back to `Open`.
/// - `open` is emitted after the enter transition, `close` after the exit
/// (each from a timer tick, never inside the change that caused it).
pub struct Presence {
  priv status : @reactive.Signal[PresenceStatus]
}

///|
/// The status (tracked).
pub fn Presence::status(self : Presence) -> PresenceStatus {
  self.status.get()
}

///|
/// Mounted: anything but `Closed` (tracked).
pub fn Presence::shown(self : Presence) -> Bool {
  self.status.get() != Closed
}

///|
/// Longest exit wait the presence keeps an overlay mounted for (ms).
pub const PRESENCE_MAX_WAIT_MS : Double = 2000.0

///|
/// One overlay of a component, read (and its `host_*` fields kept) by the
/// host.
pub(all) struct OverlayPart {
  /// What it is now: a dropdown (`Scope::overlay(touch_sheet=true)`) is a
  /// `Popup` on a desktop and a bottom `Sheet` on a touch screen.
  mut kind : OverlayKind
  /// The part lifted to the window.
  layer : Element
  /// The box placed against the anchor (inside `layer`).
  popup : Element
  /// The full-window part under the popup that takes the presses outside
  /// it (Popup, Modal: the app styles a dialog's dim); `None` for a hint.
  backdrop : Element?
  /// What the popup is placed against (the trigger), `None` for a dialog.
  anchor : Element?
  /// Optional content Y-down point (ContextMenu pointer). When set, used as a
  /// 0×0 anchor instead of `anchor`'s frame.
  point : (() -> (Double, Double))?
  /// Open (follows the component's open state).
  open : () -> Bool
  /// Mounted: open, or still in its exit transition (`Presence`). The host
  /// shows the layer while this holds.
  presence : Presence
  /// Side of the anchor: `"top"`, `"bottom"`, `"left"`, `"right"`.
  placement : () -> String
  /// Along that side: `"start"`, `"center"`, `"end"`.
  align : () -> String
  /// Gap between anchor and popup.
  offset : () -> Double
  /// Distance kept from the window's edges.
  margin : () -> Double
  /// At least as wide as the anchor (a Select's list).
  match_width : Bool
  close_on_escape : () -> Bool
  close_on_outside : () -> Bool
  /// Asks to close (`Cancel`, `PressOutside`, `BackdropPress`); the
  /// component reports `open_change(false)` and closes its own state when
  /// the app does not control it.
  on_dismiss : (OpenChangeReason) -> Unit
  /// Hint only: the pointer rests on (`true`) or left (`false`) the anchor
  /// (after the delay).
  on_hint : ((Bool) -> Unit)?
  /// Hint only: milliseconds the pointer rests before `on_hint(true)`.
  hint_delay : () -> Double
  /// Modal only: the part to focus on open (`None`: the first focus stop).
  initial_focus : Element?
  /// Told where the host placed the popup and how much room its side has, whenever that changes.
  on_position : ((OverlayPosition) -> Unit)?
  /// Host bookkeeping: the last placement, and the last one told.
  mut host_position : OverlayPosition?
  mut host_position_sent : OverlayPosition?
  /// Host bookkeeping (`macos/overlay.mbt`), opaque here.
  mut host_lifted : Bool
  mut host_shown : Bool
  mut host_order : Int32
  mut host_x : Double
  mut host_y : Double
  mut host_min_w : Double
  mut host_prev_focus : Int32
  mut host_prev_scope : Int32
  mut host_hover_since : Double
  mut host_hinted : Bool
  mut host_ending : Bool
  /// The component is gone; the host drops it after taking it down.
  mut live : Bool
  /// Root id of the instance that owns it (set when it mounts).
  mut root : Int32
}

///|
/// What a mounted registry tells its host besides tree ops: the live
/// overlays and the nodes whose accessibility state changed.
pub struct HostBook {
  priv overlays : Array[OverlayPart]
  priv ax_dirty : Array[Element]
  priv mut next_order : Int32
  /// Timers the instances started (`Scope::set_timeout`).
  timers : TimerBook
  /// Layout direction and key conventions key bindings read (`KeyEnv`).
  keys : KeyEnv
  /// Reduced motion, device class, window size, safe area, announcements
  /// (`Ambient`).
  ambient : Ambient
  /// The wall clock and the local time zone's offset (`Scope::today`).
  priv mut wall : (() -> Double, (Double) -> Double)?
  /// The `transition-*` (duration + delay, ms) of host node `id`'s style.
  priv mut transition_query : ((Int32) -> Double)?
  /// The app's render functions placed in the trees (`Element::render`).
  renders : RenderBook
  /// Platform alerts asked for and taken down (`Scope::show_alert`).
  alerts : AlertBook
  /// Part animations waiting for their end (`Scope::animate`).
  anims : AnimBook
  /// Host bookkeeping: a part's long press or pan claim took the pointer
  /// gesture, so the platform's press at its release is no click
  /// (`HostBook::take_gesture`); the release time (ms, `-1` while down).
  priv mut gesture_taken : Bool
  priv mut gesture_release_ms : Double
  /// Host bookkeeping: the node the pointer went down on; a part's pan
  /// keeps it until the release (`HostBook::pointer_down_hit`).
  priv mut down_hit : Int32
}

///|
pub fn HostBook::new() -> HostBook {
  {
    overlays: [],
    ax_dirty: [],
    next_order: 0,
    timers: TimerBook::new(),
    keys: KeyEnv::new(),
    ambient: Ambient::new(),
    wall: None,
    transition_query: None,
    renders: RenderBook::new(),
    alerts: AlertBook::new(),
    anims: AnimBook::new(),
    gesture_taken: false,
    gesture_release_ms: -1.0,
    down_hit: 0,
  }
}

///|
/// The host answers how long node `id`'s style transition runs (duration +
/// delay, ms; 0 with none): what an overlay waits for before it unmounts.
pub fn HostBook::set_transition_query(
  self : HostBook,
  f : (Int32) -> Double,
) -> Unit {
  self.transition_query = Some(f)
}

///|
/// How long node `id`'s style transition runs (ms), 0 without a host.
pub fn HostBook::transition_ms(self : HostBook, id : Int32) -> Double {
  match self.transition_query {
    Some(f) if id > 1 => {
      let ms = f(id)
      if ms > 0.0 {
        ms
      } else {
        0.0
      }
    }
    _ => 0.0
  }
}

///|
/// `el` changed what screen readers read of it (queued once per flush).
pub fn HostBook::note_ax(self : HostBook, el : Element) -> Unit {
  for e in self.ax_dirty {
    if physical_equal(e, el) {
      return
    }
  }
  self.ax_dirty.push(el)
}

///|
/// Takes the nodes whose accessibility state changed since the last call.
pub fn HostBook::take_ax(self : HostBook) -> Array[Element] {
  let out = self.ax_dirty.copy()
  self.ax_dirty.clear()
  out
}

///|
/// The overlays (live or just gone) the host has to look at.
pub fn HostBook::overlays(self : HostBook) -> Array[OverlayPart] {
  self.overlays
}

///|
/// Drops the overlays the host took down.
pub fn HostBook::prune(self : HostBook) -> Unit {
  let keep = self.overlays.filter(o => o.live || o.host_lifted)
  self.overlays.clear()
  self.overlays.append(keep)
}

///|
/// The next stacking order (newer overlays above older ones).
pub fn HostBook::next_order(self : HostBook) -> Int32 {
  self.next_order += 1
  self.next_order
}

///|
/// An overlay of the component whose view is running: registered with the
/// registry's host book, gone when the instance is destroyed.
pub fn Scope::overlay(
  self : Scope,
  kind : OverlayKind,
  layer~ : Element,
  popup~ : Element,
  backdrop? : Element,
  anchor? : Element,
  point? : () -> (Double, Double),
  open~ : () -> Bool,
  placement~ : () -> String = () => "bottom",
  align~ : () -> String = () => "center",
  offset~ : () -> Double = () => 4.0,
  margin~ : () -> Double = () => 4.0,
  match_width~ : Bool = false,
  close_on_escape~ : () -> Bool = () => true,
  close_on_outside~ : () -> Bool = () => true,
  on_dismiss~ : (OpenChangeReason) -> Unit,
  on_hint? : (Bool) -> Unit,
  hint_delay~ : () -> Double = () => 500.0,
  initial_focus? : Element,
  on_position? : (OverlayPosition) -> Unit,
  lifecycle~ : Bool = true,
  touch_sheet~ : Bool = false,
  motion_ms? : () -> Double,
) -> OverlayPart {
  let presence = self.presence(popup, backdrop, open, lifecycle~, motion_ms?)
  // A dropdown on a touch screen: a sheet at the
  // bottom, as wide as the window, over a backdrop that takes the presses
  // outside it; its own placement props are the desktop popup's.
  let sheet = Ref(false)
  let part : OverlayPart = {
    kind,
    layer,
    popup,
    backdrop,
    anchor,
    point,
    open,
    presence,
    placement: () => if sheet.val { "bottom" } else { placement() },
    align,
    offset: () => if sheet.val { 0.0 } else { offset() },
    margin: () => if sheet.val { 0.0 } else { margin() },
    match_width,
    close_on_escape,
    close_on_outside,
    on_dismiss,
    on_hint,
    hint_delay,
    initial_focus,
    on_position,
    host_position: None,
    host_position_sent: None,
    host_lifted: false,
    host_shown: false,
    host_order: 0,
    host_x: 0.0,
    host_y: 0.0,
    host_min_w: 0.0,
    host_prev_focus: 0,
    host_prev_scope: 0,
    host_hover_since: -1.0,
    host_hinted: false,
    host_ending: false,
    live: true,
    root: -1,
  }
  self.host.overlays.push(part)
  self.graph.on_cleanup(() => part.live = false)
  if touch_sheet {
    // Follows the device class; a shown dropdown keeps its form until it
    // is gone (the host placed and lifted it as such).
    let g = self.graph
    ignore(
      g.render_effect(() => {
        let touch = !self.is_desktop()
        let shown = presence.shown()
        g.untrack(() => {
          if !shown || !part.host_shown {
            sheet.val = touch
            part.kind = if touch { Sheet } else { kind }
          }
        })
      }),
    )
  }
  part
}

///|
/// Whether this overlay is presented as a bottom sheet now (a dropdown on a
/// touch screen, or a `Sheet`).
pub fn OverlayPart::is_sheet(self : OverlayPart) -> Bool {
  self.kind == Sheet
}

///|
/// The presence of an overlay whose `popup` (and `backdrop`) follow `open`
/// (`Presence`): drives their `starting` / `ending` data attributes and,
/// with `lifecycle`, emits `open` / `close`.
fn Scope::presence(
  self : Scope,
  popup : Element,
  backdrop : Element?,
  open : () -> Bool,
  lifecycle~ : Bool,
  motion_ms? : () -> Double,
) -> Presence {
  let g = self.graph
  let status : @reactive.Signal[PresenceStatus] = g.signal(Closed)
  let timer : Ref[Timer?] = Ref(None)
  let cancel = () => {
    match timer.val {
      Some(t) => t.cancel()
      None => ()
    }
    timer.val = None
  }
  let later = (ms : Double, f : () -> Unit) => {
    timer.val = Some(
      self.set_timeout_in_root(ms, () => {
        timer.val = None
        f()
      }),
    )
  }
  // Under reduced motion the parts skip their transitions: no wait.
  let wait_ms = () => {
    if self.host.reduce_motion() {
      return 0.0
    }
    let mut ms = self.host.transition_ms(popup.id)
    match backdrop {
      Some(b) => {
        let bm = self.host.transition_ms(b.id)
        if bm > ms {
          ms = bm
        }
      }
      None => ()
    }
    // A sheet's own motion (`SheetMotion`) runs as long as its styles'.
    match motion_ms {
      Some(f) => {
        let mm = f()
        if mm > ms {
          ms = mm
        }
      }
      None => ()
    }
    if ms > PRESENCE_MAX_WAIT_MS {
      PRESENCE_MAX_WAIT_MS
    } else {
      ms
    }
  }
  let emit = (name : String) => {
    if lifecycle {
      self.emit_event(EmittedEvent::named(name))
    }
  }
  ignore(
    g.render_effect(() => {
      let want = open()
      g.untrack(() => {
        match (want, status.peek()) {
          (true, Closed) if self.host.reduce_motion() => {
            // No starting look to ease from: open at once.
            cancel()
            ignore(status.set(Open))
            later(0.0, () => emit("open"))
          }
          (true, Closed) => {
            cancel()
            ignore(status.set(Starting))
            // The starting look is on for the first frame; the next display
            // frame lets the transition ease it to the open look.
            timer.val = Some(
              self.next_frame_in_root(() => {
                timer.val = None
                ignore(status.set(Open))
                let ms = wait_ms()
                if ms > 0.0 {
                  later(ms, () => emit("open"))
                } else {
                  emit("open")
                }
              }),
            )
          }
          (true, Ending) => {
            cancel()
            ignore(status.set(Open))
          }
          (false, Starting) | (false, Open) => {
            cancel()
            let ms = wait_ms()
            if ms > 0.0 {
              ignore(status.set(Ending))
              later(ms, () => {
                ignore(status.set(Closed))
                emit("close")
              })
            } else {
              ignore(status.set(Closed))
              later(0.0, () => emit("close"))
            }
          }
          _ => ()
        }
      })
    }),
  )
  let starting = () => status.get() == Starting
  // Kept after the exit too, so the look does not ease back while hidden.
  let ending = () => {
    let s = status.get()
    s == Ending || s == Closed
  }
  ignore(popup.data("starting", starting).data("ending", ending))
  match backdrop {
    Some(b) => ignore(b.data("starting", starting).data("ending", ending))
    None => ()
  }
  // The app's `popup_starting_*` / `popup_ending_*` looks, when the component declares them (`overlay_place_props`).
  match self.props {
    Some(props) => popup.presence_looks(props)
    None => ()
  }
  { status, }
}

///|
/// The registry's host book (overlays, accessibility changes).
pub fn ComponentSurface::host_book(self : ComponentSurface) -> HostBook {
  self.registry.host
}

///|
/// The overlay whose layer or popup is host node `id`.
pub fn ComponentSurface::overlay_of(
  self : ComponentSurface,
  id : Int32,
) -> OverlayPart? {
  for o in self.registry.host.overlays {
    if o.live && (o.layer.id == id || o.popup.id == id) {
      return Some(o)
    }
    match o.backdrop {
      Some(b) if o.live && b.id == id => return Some(o)
      _ => ()
    }
  }
  None
}

///|
/// The open overlay on top (the last shown), if any.
pub fn ComponentSurface::top_overlay(self : ComponentSurface) -> OverlayPart? {
  let mut best : OverlayPart? = None
  for o in self.registry.host.overlays {
    if o.live && o.host_shown && (o.open)() {
      match best {
        Some(b) if b.host_order >= o.host_order => ()
        _ => best = Some(o)
      }
    }
  }
  best
}

///|
/// Runs `f` on `part`'s component graph and returns `(root, events)` its
/// component emitted meanwhile (delivered like the root's own events).
fn ComponentSurface::overlay_run(
  self : ComponentSurface,
  part : OverlayPart,
  f : () -> Unit,
) -> (Int32, Array[EmittedEvent]) {
  match self.nodes.get(part.root) {
    None => (part.root, [])
    Some(inst) => {
      if !inst.is_live() {
        return (part.root, [])
      }
      let before = inst.scope.events().length()
      let g = self.registry.graph
      g.batch(() => g.untrack(f))
      (part.root, inst.scope.events()[before:].to_owned())
    }
  }
}

///|
/// The overlay asks to close (`reason`): returns `(root, events)`.
pub fn ComponentSurface::overlay_dismiss(
  self : ComponentSurface,
  part : OverlayPart,
  reason : OpenChangeReason,
) -> (Int32, Array[EmittedEvent]) {
  self.overlay_run(part, () => (part.on_dismiss)(reason))
}

///|
/// Whether a press going down outside this overlay closes it
/// (`PressOutside`) and goes on to what is under the pointer, instead
/// landing on its backdrop. The host
/// then keeps the backdrop hidden. Outside is neither the overlay, nor its
/// anchor, nor an overlay opened from inside it (a submenu).
pub fn OverlayPart::watches_press_outside(
  self : OverlayPart,
  desktop : Bool,
) -> Bool {
  match self.kind {
    Popup => desktop
    Hint => (self.close_on_outside)()
    _ => false
  }
}

///|
/// What a press on this overlay's backdrop reports: a popup's transparent
/// backdrop takes a press outside (`PressOutside`, a touch screen's), a
/// dialog's or a sheet's dim a `BackdropPress`.
pub fn OverlayPart::backdrop_reason(self : OverlayPart) -> OpenChangeReason {
  match self.kind {
    Popup | Hint => PressOutside
    _ => BackdropPress
  }
}

///|
/// The device is a desktop (untracked, `Scope::is_desktop`).
pub fn HostBook::is_desktop(self : HostBook) -> Bool {
  self.ambient.desktop.value
}

///|
/// A hint's pointer rested on (`true`) or left the anchor: `(root, events)`.
pub fn ComponentSurface::overlay_hint(
  self : ComponentSurface,
  part : OverlayPart,
  on : Bool,
) -> (Int32, Array[EmittedEvent]) {
  match part.on_hint {
    None => (part.root, [])
    Some(f) => self.overlay_run(part, () => f(on))
  }
}

///|
/// Whether a press on host node `id` (a component root or part) has a
/// listener in its component (`Element::press_listener_at`).
pub fn ComponentSurface::press_listener_at(
  self : ComponentSurface,
  id : Int32,
) -> Bool {
  match self.owner_of(id) {
    None => false
    Some(root) =>
      match self.nodes.get(root) {
        None => false
        Some(inst) => inst.element.press_listener_at(id)
      }
  }
}

///|
/// Whether a secondary click on host node `id` has an `on_context_menu`
/// listener in its component (`Element::context_menu_listener_at`).
pub fn ComponentSurface::context_menu_listener_at(
  self : ComponentSurface,
  id : Int32,
) -> Bool {
  match self.owner_of(id) {
    None => false
    Some(root) =>
      match self.nodes.get(root) {
        None => false
        Some(inst) => inst.element.context_menu_listener_at(id)
      }
  }
}

///|
/// Takes the nodes whose accessibility state changed (`HostBook::take_ax`).
pub fn ComponentSurface::take_ax_changes(
  self : ComponentSurface,
) -> Array[Element] {
  self.registry.host.take_ax()
}

///|
/// The overlay state the guest reads as `open_change(open, reason)`: the
/// reason travels as the event's text (`OpenChangeReason::name`).
pub fn EmittedEvent::open_change(
  open : Bool,
  reason : OpenChangeReason,
) -> EmittedEvent {
  {
    name: "open_change",
    checked: Some(open),
    number: None,
    string: Some(reason.name()),
    json: None,
  }
}

///|
/// An overlay's open state: the app's `open` when it sets one, else the
/// component's own from `default_open`.
pub struct OpenState {
  priv controlled : Prop[Bool?]
  priv own : @reactive.Signal[Bool]
}

///|
pub fn OpenState::new(
  cx : Scope,
  open : Prop[Bool?],
  default_open : Prop[Bool],
) -> OpenState {
  { controlled: open, own: cx.graph.signal(default_open.peek()), }
}

///|
/// Open (tracked).
pub fn OpenState::get(self : OpenState) -> Bool {
  match self.controlled.get() {
    Some(v) => v
    None => self.own.get()
  }
}

///|
/// Open (untracked).
pub fn OpenState::peek(self : OpenState) -> Bool {
  match self.controlled.peek() {
    Some(v) => v
    None => self.own.peek()
  }
}

///|
/// The user asks for `next` (`reason`): reported through `cx` when it
/// changes; the own state follows when the app does not control it.
pub fn OpenState::request(
  self : OpenState,
  cx : Scope,
  next : Bool,
  reason : OpenChangeReason,
) -> Unit {
  ignore(self.request_with(next, reason, ev => cx.emit_event(ev)))
}

///|
/// `request` reporting through `emit` (a select's events go through its
/// group's outbox, as an option's press asks for them). Returns whether it
/// changed.
pub fn OpenState::request_with(
  self : OpenState,
  next : Bool,
  reason : OpenChangeReason,
  emit : (EmittedEvent) -> Unit,
) -> Bool {
  if self.peek() == next {
    return false
  }
  if self.controlled.peek() is None {
    ignore(self.own.set(next))
  }
  emit(EmittedEvent::open_change(next, reason))
  // The guest reads one value per event (`open_change`'s Bool): a close
  // the overlay asked for also reports `dismiss(reason)`.
  if !next && reason.dismisses() {
    emit(EmittedEvent::named_string("dismiss", reason.name()))
  }
  true
}

///|
/// Events of an overlay component: `open_change(open)`, `dismiss(reason)`
/// (`"cancel"`, `"pressOutside"`, `"backdropPress"`), and the presence's `open`
/// (after the enter transition) / `close` (after the exit, `Presence`).
fn overlay_events() -> Array[EventSpec] {
  [
    EventSpec::new("open_change", payload=Bool),
    EventSpec::new("dismiss", payload=Text),
    ..overlay_lifecycle_events(),
  ]
}

///|
/// The presence's `open` / `close` (an overlay whose open state is not the
/// app's, a Submenu).
fn overlay_lifecycle_events() -> Array[EventSpec] {
  [EventSpec::new("open", payload=Void), EventSpec::new("close", payload=Void)]
}

///|
/// Where a popup of `w`×`h` goes against the anchor box `(ax, ay, aw, ah)`
/// a window of `win_w`×`win_h`: on `placement`'s
/// side `offset` away, the other side when only that one has room, lined up
/// by `align`, kept `margin` inside the window. Returns `(x, y, side)`.
pub fn overlay_place(
  ax : Double,
  ay : Double,
  aw : Double,
  ah : Double,
  w : Double,
  h : Double,
  win_w : Double,
  win_h : Double,
  placement~ : String,
  align~ : String,
  offset~ : Double,
  margin~ : Double,
) -> (Double, Double, String) {
  let lo_x = margin
  let lo_y = margin
  let hi_x = win_w - margin
  let hi_y = win_h - margin
  let room = (side : String) => {
    match side {
      "top" => ay - offset - lo_y
      "left" => ax - offset - lo_x
      "right" => hi_x - (ax + aw) - offset
      _ => hi_y - (ay + ah) - offset
    }
  }
  let needs = (side : String) => {
    if side == "left" || side == "right" {
      w
    } else {
      h
    }
  }
  let other = match placement {
    "top" => "bottom"
    "left" => "right"
    "right" => "left"
    _ => "top"
  }
  let asked = match placement {
    "top" | "left" | "right" => placement
    _ => "bottom"
  }
  let side = if room(asked) < needs(asked) &&
    (room(other) >= needs(other) || room(other) > room(asked)) {
    other
  } else {
    asked
  }
  let cross = (lo : Double, len_anchor : Double, len : Double) => {
    match align {
      "start" => lo
      "end" => lo + len_anchor - len
      _ => lo + (len_anchor - len) / 2.0
    }
  }
  let (x0, y0) = match side {
    "top" => (cross(ax, aw, w), ay - offset - h)
    "left" => (ax - offset - w, cross(ay, ah, h))
    "right" => (ax + aw + offset, cross(ay, ah, h))
    _ => (cross(ax, aw, w), ay + ah + offset)
  }
  let keep = (v : Double, lo : Double, hi : Double, len : Double) => {
    let top = hi - len
    let v1 = if v > top { top } else { v }
    if v1 < lo {
      lo
    } else {
      v1
    }
  }
  (keep(x0, lo_x, hi_x, w), keep(y0, lo_y, hi_y, h), side)
}
