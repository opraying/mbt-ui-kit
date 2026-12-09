///|
/// `Scrollbar`: a scroll bar of the app's own look over a scroll view it
/// names (`scroll`, a node the app passes as a `ref`), placed by the app
/// like any other view. The bar watches its
/// target (`Element::watch_scroll`): the host reports the view's offset
/// content and viewport after every scroll and every layout pass that
/// changed them, so the thumb's length and place follow the content, the
/// viewport and the offset, also while the content grows or the window
/// resizes. Dragging the thumb, or pressing the track, scrolls the target
/// (`TreeOp::ScrollTo`). The target's own indicator is the app's to turn
/// off.
/// Parts: the track (root, the app's `class`: placed and padded by it), the
/// rail (the track's content box, measured with `on_layout`), the holder
/// (sized along the axis to the thumb's length and translated to its place)
/// the thumb (`thumb_class`). The bar shows (`data-visible`) by `mode`:
/// `"scrolling"` (default) while the target scrolls and `idle` ms after
/// `"hover"` also while the pointer is over the track, `"always"` always
/// never while the content fits. A drag keeps it shown. Its fade is the
/// app's class (`opacity-0 data-[visible]:opacity-100 transition-opacity`).
/// A hidden bar lets the pointer through to the content under it
/// (`Element::pointer_events`), except where hover shows it (`"hover"` on a
/// desktop); it takes no press and no hover then.

///|
pub(all) struct ScrollbarProps {
  /// The scroll view it follows and moves (a host node id, `ref`). `None`
  /// or below 1: the bar shows nothing.
  scroll : Prop[Double?]
  /// `"vertical"` (default) or `"horizontal"`: the axis of the target the
  /// track runs along.
  axis : Prop[String]
  /// `"scrolling"` (default), `"hover"` or `"always"`.
  mode : Prop[String]
  /// How long (ms) it stays after the last scroll, drag or hover (2000).
  idle : Prop[Double]
  /// The shortest the thumb gets on a long content (48), so it stays easy
  /// to grab.
  min_thumb_length : Prop[Double]
  /// The thumb's class, inside the track's padding and sized along the axis
  /// by the bar.
  thumb_class : Prop[Int32]
  /// What screen readers say of the bar.
  accessibility_label : Prop[String?]
}

///|
pub fn ScrollbarProps::default() -> ScrollbarProps {
  {
    scroll: Prop::value(None),
    axis: Prop::value("vertical"),
    mode: Prop::value("scrolling"),
    idle: Prop::value(2000.0),
    min_thumb_length: Prop::value(48.0),
    thumb_class: Prop::value(NO_STYLE),
    accessibility_label: Prop::value(None),
  }
}

///|
pub(all) struct Scrollbar {
  mark : Unit
}

///|
pub fn Scrollbar::new() -> Scrollbar {
  { mark: (), }
}

///|
pub fn Scrollbar::component_spec() -> ComponentSpec {
  {
    name: "element::Scrollbar",
    js_name: "Scrollbar",
    props: [
      PropSpec::value("scroll", optional=true, ty=Number),
      PropSpec::value("axis", optional=true, ty=Text),
      PropSpec::value("mode", optional=true, ty=Text),
      PropSpec::value("idle", optional=true, ty=Number),
      PropSpec::value("min_thumb_length", optional=true, ty=Number),
      PropSpec::value("thumb_class", optional=true, ty=StyleClass),
      PropSpec::value("accessibility_label", optional=true, ty=Text),
    ],
    events: [],
  }
}

///|
/// The thumb's length on a rail of `rail` points for a viewport `view` of a
/// content `content` long: in proportion, at least `min_thumb` (no longer
/// than the rail).
pub fn Scrollbar::thumb_length(
  rail : Double,
  view : Double,
  content : Double,
  min_thumb : Double,
) -> Double {
  let rail = if rail > 0.0 { rail } else { 0.0 }
  let min = if min_thumb < rail { min_thumb } else { rail }
  let c = if content > 1.0 { content } else { 1.0 }
  let t = rail * view / c
  if t < min {
    min
  } else if t > rail {
    rail
  } else {
    t
  }
}

///|
/// Where a thumb of `thumb` starts on a rail of `rail` for `offset` of a
/// `range`: the offset held to the content, so overscrolls leave it at an
/// end.
pub fn Scrollbar::thumb_position(
  rail : Double,
  thumb : Double,
  offset : Double,
  range : Double,
) -> Double {
  if range <= 0.0 {
    return 0.0
  }
  let travel = if rail - thumb > 0.0 { rail - thumb } else { 0.0 }
  let f = offset / range
  let f = if f < 0.0 { 0.0 } else if f > 1.0 { 1.0 } else { f }
  travel * f
}

///|
/// What the bar's parts and listeners share.
pub struct ScrollbarCtl {
  props : ScrollbarProps
  cx : Scope
  /// What the target reported last.
  metrics : @reactive.Signal[ScrollState?]
  /// The rail's frame in the track: the track's content box.
  rail_frame : @reactive.Signal[LayoutFrame?]
  /// The target scrolled, or the pointer came or went, a moment ago.
  active : @reactive.Signal[Bool]
  /// The pointer is over the track.
  over_track : @reactive.Signal[Bool]
  /// A drag of the thumb: the target's offset when it started.
  drag : @reactive.Signal[Double?]
  /// When the bar hides (ms), unless activity comes first.
  mut deadline : Double?
  /// The track, whose sink sends the scrolls.
  mut track : Element?
}

///|
/// The track runs along x (tracked).
pub fn ScrollbarCtl::horizontal(self : ScrollbarCtl) -> Bool {
  self.props.axis.get() == "horizontal"
}

///|
fn ScrollbarCtl::horizontal_peek(self : ScrollbarCtl) -> Bool {
  self.props.axis.peek() == "horizontal"
}

///|
/// The rail's length along the axis (tracked).
fn ScrollbarCtl::rail(self : ScrollbarCtl) -> Double {
  match self.rail_frame.get() {
    Some(f) => if self.horizontal() { f.width } else { f.height }
    None => 0.0
  }
}

///|
fn ScrollbarCtl::target(self : ScrollbarCtl) -> Int32 {
  match self.props.scroll.peek() {
    Some(id) if id >= 1.0 => id.to_int()
    _ => -1
  }
}

///|
/// The target's offset along the axis (tracked).
pub fn ScrollbarCtl::offset(self : ScrollbarCtl) -> Double {
  match self.metrics.get() {
    Some(m) => m.offset_along(self.horizontal())
    None => 0.0
  }
}

///|
/// How far the target scrolls along the axis (tracked).
pub fn ScrollbarCtl::range(self : ScrollbarCtl) -> Double {
  match self.metrics.get() {
    Some(m) => m.range_along(self.horizontal())
    None => 0.0
  }
}

///|
/// The content overflows the viewport by more than a point (tracked).
pub fn ScrollbarCtl::scrolls(self : ScrollbarCtl) -> Bool {
  self.range() > 1.0
}

///|
/// The thumb's length (tracked).
pub fn ScrollbarCtl::thumb(self : ScrollbarCtl) -> Double {
  let rail = self.rail()
  match self.metrics.get() {
    None => rail
    Some(m) =>
      Scrollbar::thumb_length(
        rail,
        m.viewport_along(self.horizontal()),
        m.content_along(self.horizontal()),
        self.props.min_thumb_length.get(),
      )
  }
}

///|
/// Where the thumb starts along the rail (tracked).
pub fn ScrollbarCtl::position(self : ScrollbarCtl) -> Double {
  Scrollbar::thumb_position(
    self.rail(),
    self.thumb(),
    self.offset(),
    self.range(),
  )
}

///|
/// The target's offset that puts the thumb at `position` on the rail.
fn ScrollbarCtl::offset_at(self : ScrollbarCtl, position : Double) -> Double {
  self.cx.graph.untrack(() => {
    let travel = self.rail() - self.thumb()
    if travel <= 0.0 {
      return 0.0
    }
    let f = position / travel
    let f = if f < 0.0 { 0.0 } else if f > 1.0 { 1.0 } else { f }
    f * self.range()
  })
}

///|
/// Scrolls the target to `offset` along the axis. The thumb moves in the
/// same batch, not when the host reports the scroll a frame later.
fn ScrollbarCtl::scroll_to(self : ScrollbarCtl, offset : Double) -> Unit {
  let target = self.target()
  guard self.metrics.peek() is Some(now) else { return }
  let next = if self.horizontal_peek() {
    { ..now, offset_x: offset, }
  } else {
    { ..now, offset_y: offset, }
  }
  match self.track {
    Some(el) if target > 0 =>
      if self.horizontal_peek() {
        el.scroll_node_to(target, x=offset)
      } else {
        el.scroll_node_to(target, y=offset)
      }
    _ => ()
  }
  ignore(self.metrics.set(Some(next)))
}

///|
/// Something kept the bar shown: it hides `idle` ms after the last.
fn ScrollbarCtl::touch(self : ScrollbarCtl) -> Unit {
  if !self.active.peek() {
    ignore(self.active.set(true))
  }
  let idle = self.props.idle.peek()
  let idle = if idle > 0.0 { idle } else { 0.0 }
  let had = self.deadline is Some(_)
  self.deadline = Some(self.cx.now_ms() + idle)
  if !had {
    self.hide_after(idle)
  }
}

///|
/// Hides the bar at the deadline, waiting again while it moved on.
fn ScrollbarCtl::hide_after(self : ScrollbarCtl, delay : Double) -> Unit {
  ignore(
    self.cx.set_timeout(delay, () => {
      guard self.deadline is Some(deadline) else { return }
      let left = deadline - self.cx.now_ms()
      if left <= 0.0 {
        self.deadline = None
        ignore(self.active.set(false))
      } else {
        self.hide_after(left)
      }
    }),
  )
}

///|
/// The bar shows (tracked): never while the content fits; else always, while
/// dragged, while the pointer is on it, or until `idle` after activity.
pub fn ScrollbarCtl::shown(self : ScrollbarCtl) -> Bool {
  if !self.scrolls() {
    return false
  }
  self.props.mode.get() == "always" ||
  self.drag.get() is Some(_) ||
  self.over_track.get() ||
  self.active.get()
}

///|
/// The bar takes the pointer (tracked): while it shows, and where hover
/// shows it (`"hover"` on a desktop). Else presses, hovers and wheels go
/// to the content under it (`Element::pointer_events`).
pub fn ScrollbarCtl::takes_pointer(self : ScrollbarCtl) -> Bool {
  self.shown() || (self.props.mode.get() == "hover" && self.cx.is_desktop())
}

///|
/// The pointer came onto the track or left it. A hidden bar takes the
/// pointer only where hover shows it; leaving a bar it never came onto
/// does nothing.
fn ScrollbarCtl::hover_track(self : ScrollbarCtl, over : Bool) -> Unit {
  let g = self.cx.graph
  if over {
    if !g.untrack(() => self.takes_pointer()) {
      return
    }
  } else if !self.over_track.peek() {
    return
  }
  ignore(self.over_track.set(over))
  self.touch()
}

///|
/// A press on the track at `at` (along the axis, in the track): the thumb's
/// middle jumps there, and a drag goes on from there.
fn ScrollbarCtl::press_track(self : ScrollbarCtl, at : Double) -> Unit {
  let origin = match self.rail_frame.peek() {
    Some(f) => if self.horizontal_peek() { f.x } else { f.y }
    None => 0.0
  }
  let along = at - origin
  let thumb = self.cx.graph.untrack(() => self.thumb())
  let offset = self.offset_at(along - thumb / 2.0)
  ignore(self.drag.set(Some(offset)))
  self.scroll_to(offset)
}

///|
/// A press on the thumb: a drag moves it by the pointer's travel.
fn ScrollbarCtl::press_thumb(self : ScrollbarCtl) -> Unit {
  let (from, range) = self.cx.graph.untrack(() => (self.offset(), self.range()))
  let from = if from < 0.0 { 0.0 } else if from > range { range } else { from }
  ignore(self.drag.set(Some(from)))
}

///|
/// The drag moved `delta` points along the axis since it started.
fn ScrollbarCtl::drag_by(self : ScrollbarCtl, delta : Double) -> Unit {
  guard self.drag.peek() is Some(from) else { return }
  let (travel, range) = self.cx.graph.untrack(() => {
    (self.rail() - self.thumb(), self.range())
  })
  if travel <= 0.0 {
    return
  }
  let offset = from + delta * range / travel
  let offset = if offset < 0.0 {
    0.0
  } else if offset > range {
    range
  } else {
    offset
  }
  self.scroll_to(offset)
}

///|
fn ScrollbarCtl::release(self : ScrollbarCtl) -> Unit {
  if self.drag.peek() is Some(_) {
    ignore(self.drag.set(None))
    self.touch()
  }
}

///|
/// The target reported `e`. While a drag scrolls it the thumb stays where
/// the drag put it (the reports of the commands before trail it); a move
/// (not the first report, nor a resize) shows the bar.
pub fn ScrollbarCtl::measured(self : ScrollbarCtl, e : ScrollState) -> Unit {
  let before = self.metrics.peek()
  let e = match before {
    Some(b) if self.drag.peek() is Some(_) =>
      if self.horizontal_peek() {
        { ..e, offset_x: b.offset_x, }
      } else {
        { ..e, offset_y: b.offset_y, }
      }
    _ => e
  }
  ignore(self.metrics.set(Some(e)))
  match before {
    Some(b) if b.offset_x != e.offset_x || b.offset_y != e.offset_y =>
      self.touch()
    _ => ()
  }
}

///|
/// One pan sample on the track (`thumb = false`) or the thumb.
fn ScrollbarCtl::pan(
  self : ScrollbarCtl,
  sample : PanSample,
  thumb~ : Bool,
) -> Unit {
  let takes = self.cx.graph.untrack(() => self.takes_pointer())
  match sample.phase {
    // A hidden bar takes no press (its pointer events are off; a press
    // that comes anyway does nothing).
    "down" if !takes => ()
    "down" =>
      if thumb {
        self.press_thumb()
      } else {
        self.press_track(
          if self.horizontal_peek() {
            sample.local_x
          } else {
            sample.local_y
          },
        )
      }
    "move" =>
      self.drag_by(
        if self.horizontal_peek() {
          sample.translation_x
        } else {
          sample.translation_y
        },
      )
    _ => self.release()
  }
}

///|
/// Makes the bar: track > rail > holder > thumb, watching the target.
pub fn Scrollbar::view(props : ScrollbarProps, cx : Scope) -> Element {
  let g = cx.graph
  let ctl : ScrollbarCtl = {
    props,
    cx,
    metrics: g.signal(None),
    rail_frame: g.signal(None),
    active: g.signal(false),
    over_track: g.signal(false),
    drag: g.signal(None),
    deadline: None,
    track: None,
  }
  let along_dir = () => {
    Some(
      if ctl.horizontal() {
        @spec.ENUMS_FLEX_DIR_ROW.to_double()
      } else {
        @spec.ENUMS_FLEX_DIR_COL.to_double()
      },
    )
  }
  let thumb = Element::new(cx)
    .flex_1()
    .style(() => props.thumb_class.get())
    .role(@core.AX_ROLE_BUTTON)
    .on_pan_sample(s => ctl.pan(s, thumb=true))
  // The thumb's place and length, on a part of the bar's own around it: the
  // app's transitions on the thumb would make it trail the content.
  let holder = Element::new(cx)
    .layout(@core.PROP_SHRINK, 0.0)
    .layout_follows(@core.PROP_FLEX_DIR, along_dir)
    .layout_follows(@core.PROP_WIDTH, () => {
      if ctl.horizontal() {
        Some(ctl.thumb())
      } else {
        None
      }
    })
    .layout_follows(@core.PROP_HEIGHT, () => {
      if ctl.horizontal() {
        None
      } else {
        Some(ctl.thumb())
      }
    })
    .child(thumb)
  holder.bind(() => {
    let p = ctl.position()
    let (x, y) = if ctl.horizontal() { (p, 0.0) } else { (0.0, p) }
    if x != holder.motion_x || y != holder.motion_y {
      holder.set_translate(x, y)
    }
  })
  // The thumb's room: the track's content box, measured.
  let rail = Element::new(cx)
    .flex_1()
    .layout_follows(@core.PROP_FLEX_DIR, along_dir)
    .on_layout(frame => ignore(ctl.rail_frame.set(Some(frame))))
    .child(holder)
  let el = Element::new(cx)
    .layout_follows(@core.PROP_FLEX_DIR, along_dir)
    .role(@core.AX_ROLE_SCROLLBAR)
    .optional_accessibility_label(props.accessibility_label)
    .data("visible", () => ctl.shown())
    .data("dragging", () => ctl.drag.get() is Some(_))
    .value(() => Some(Number(ctl.offset())))
    .range(() => (0.0, ctl.range()))
    .pointer_events(() => {
      if ctl.takes_pointer() {
        @core.POINTER_EVENTS_AUTO
      } else {
        @core.POINTER_EVENTS_NONE
      }
    })
    .on_hover_in(() => ctl.hover_track(true))
    .on_hover_out(() => ctl.hover_track(false))
    .on_pan_sample(s => ctl.pan(s, thumb=false))
    .watch_scroll(
      () => {
        match props.scroll.get() {
          Some(id) if id >= 1.0 => id.to_int()
          _ => -1
        }
      },
      e => ctl.measured(e),
    )
    .child(rail)
  ctl.track = Some(el)
  el
}

///|
pub fn Scrollbar::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Scrollbar::new())
}

///|
fn scrollbar_text_prop(
  props : Props,
  name : String,
  dflt : String,
) -> Prop[String] {
  let decode = (v : PropValue?) => {
    match v {
      Some(String(s)) => s
      _ => dflt
    }
  }
  {
    read: () => decode(props.get(name)),
    untracked: () => decode(props.peek(name)),
  }
}

///|
pub impl Component for Scrollbar with fn spec() -> ComponentSpec {
  Scrollbar::component_spec()
}

///|
pub impl Component for Scrollbar with fn view(props : Props, cx : Scope) -> Element {
  Scrollbar::view(
    {
      scroll: props.number_prop("scroll"),
      axis: scrollbar_text_prop(props, "axis", "vertical"),
      mode: scrollbar_text_prop(props, "mode", "scrolling"),
      idle: props.number_or_prop("idle", 2000.0),
      min_thumb_length: props.number_or_prop("min_thumb_length", 48.0),
      thumb_class: props.style_id("thumb_class"),
      accessibility_label: props.string_prop("accessibility_label"),
    },
    cx,
  )
}
