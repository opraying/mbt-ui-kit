///|
/// `Carousel`: slides shown one place at a time, with no look of its own.
/// - **The index**: the app's `index`, else its own from `default_index`
/// a swipe, a control, a pagination dot, a key or a method reports the
/// next one with `change`. Without `index` it shows at once; with it, a
/// control or a key waits for the app, and a swipe shows the slide it
/// rests on until the app has answered (`Scope::after_answer`): an app
/// that keeps its `index` gets its slide back, the track springing back.
/// - **The slides**: each guest child goes into a slide part of its own: a `group` for
/// screen readers named "2 of 5", styled `slide_class`, not shrinking
/// as long along the axis as `slide_size`, else the viewport's
/// laid-out length plus `gap` over `slides_per_view` less the gap (a
/// fraction of the viewport before layout); the app's class overrides it.
/// The number of children is the number of slides.
/// - **The track** (pure, tested on its own: `CarouselTrack`): each slide
/// rests where it starts, from the slides' laid-out frames (`on_layout`
/// whatever their lengths), else one step apart, held to the end of the
/// range so the slides that cannot reach the first place rest with the
/// last (one stop: the first of them).
/// - **The view**: the slides in a track part that the carousel translates
/// inside the `content_class` viewport (its overflow hidden). A discrete
/// change springs the track to the slide; a drag follows the finger
/// (rubber-banded past the ends) and snaps to the nearest slide
/// release, one slide per fling; the wheel and the touchpad step.
/// - **The loop**: `looping` wraps seamlessly while the slides span the
/// viewport and one slide more: the offset is
/// unbounded, the rests repeat every period (the slides and the gap after
/// the last), and each slide is translated by whole periods into the
/// period nearest the viewport's center, so a swipe, previous, next
/// the keys cross the seam; the track moves back into the middle period
/// before each move, which changes nothing on screen. With fewer slides
/// previous, next and the keys go around by scrolling back.
/// - **The parts**: `previous` / `next` buttons (disabled at an end unless
/// it loops; one that turns disabled with the focus hands it to the
/// carousel), pagination dots (`pagination`, one per slide, `selected:`
/// the slide shown) and an `indicator_class` part that follows the
/// dot of the slide shown (`Element::follow`, at once under reduced
/// motion).
/// - **The keys**, while the carousel or one of its parts has the focus:
/// Left / Right (Up / Down when vertical) step, Home / End go to the
/// first / last stop.
/// Until the host has laid the viewport out (no `slide_size`) the track is
/// moved back by a layout inset in fractions of the viewport (the signed
/// percent window), at once rather than sprung.

///|
/// How far apart two offsets may be and still be one rest.
const CAROUSEL_EPSILON : Double = 0.5

///|
/// Release speed (points per second along the axis) that moves one stop
/// even when the drag did not pass half a slide.
const CAROUSEL_FLING : Double = 500.0

///|
/// How much of a drag past either end the track follows.
const CAROUSEL_RUBBER : Double = 0.35

///|
/// Where the slides rest along the axis, from where they are laid out.
#derive(Eq, Debug)
pub(all) struct CarouselTrack {
  /// Each slide's rest offset (held to `max` unless the loop is
  /// seamless). Empty while the slides' places are unknown.
  snaps : Array[Double]
  /// The end of the range.
  max : Double
  /// The period of a seamless loop (the first slide's start to the last
  /// one's end, and the gap after it); `None` while it does not loop
  /// seamlessly.
  period : Double?
  /// Each slide's start (from the first one's) and length along the axis.
  slides : Array[(Double, Double)]
  /// The viewport's length (`0`: unknown).
  viewport : Double
}

///|
fn CarouselTrack::empty() -> CarouselTrack {
  { snaps: [], max: 0.0, period: None, slides: [], viewport: 0.0, }
}

///|
/// The track of `count` slides `step` apart with `gap` after each but the
/// last, in a viewport `viewport` long (≤ 0: unknown, no end held).
pub fn CarouselTrack::new(
  count : Int32,
  step : Double,
  gap : Double,
  viewport : Double,
  looping~ : Bool = false,
) -> CarouselTrack {
  if count <= 0 || !(step > 0.0) {
    return CarouselTrack::empty()
  }
  CarouselTrack::from_frames(
    Array::makei(count, i => (i.to_double() * step, step - gap)),
    viewport,
    looping~,
  )
}

///|
/// The track of slides laid out at `frames` (each one's start and length
/// along the axis, in the slides' order) in a viewport `viewport` long
/// (≤ 0: unknown, no end held). While `looping`, it wraps seamlessly when
/// the slides span the viewport and the longest slide more.
pub fn CarouselTrack::from_frames(
  frames : Array[(Double, Double)],
  viewport : Double,
  looping~ : Bool = false,
) -> CarouselTrack {
  let n = frames.length()
  if n == 0 {
    return CarouselTrack::empty()
  }
  let first = frames[0].0
  let (last_start, last_len) = frames[n - 1]
  let gap = if n > 1 {
    (frames[1].0 - first - frames[0].1).max(0.0)
  } else {
    0.0
  }
  let content = last_start + last_len - first
  let period = content + gap
  let mut widest = 0.0
  for f in frames {
    widest = widest.max(f.1)
  }
  let seamless = looping &&
    n > 1 &&
    viewport > 0.0 &&
    period + CAROUSEL_EPSILON >= viewport + widest
  let max = if viewport > 0.0 { (content - viewport).max(0.0) } else { content }
  let snaps = []
  let slides = []
  for f in frames {
    let at = (f.0 - first).max(0.0)
    snaps.push(if !seamless && at > max { max } else { at })
    slides.push((f.0 - first, f.1))
  }
  {
    snaps,
    max,
    period: if seamless {
      Some(period)
    } else {
      None
    },
    slides,
    viewport: viewport.max(0.0),
  }
}

///|
/// `x` rounded to the nearest whole number.
fn carousel_round(x : Double) -> Double {
  (x + 0.5).floor()
}

///|
/// The rest nearest `offset` in any period: its slide (not yet the first of
/// those sharing it), where it is and its period (`0` unless seamless).
fn CarouselTrack::nearest_k(
  self : CarouselTrack,
  offset : Double,
) -> (Int32, Double, Int32)? {
  let mut best : (Int32, Double, Int32)? = None
  let mut dist = 0.0
  for i, s in self.snaps {
    let k = match self.period {
      Some(p) => carousel_round((offset - s) / p)
      None => 0.0
    }
    let at = s + k * self.period.unwrap_or(0.0)
    let d = (at - offset).abs()
    if best is None || d < dist {
      best = Some((i, at, k.to_int()))
      dist = d
    }
  }
  best
}

///|
/// The stop nearest `offset` and where it rests (in any period of a
/// seamless loop).
pub fn CarouselTrack::nearest_at(
  self : CarouselTrack,
  offset : Double,
) -> (Int32, Double)? {
  self.nearest_k(offset).map(n => (self.first_at(n.0), n.1))
}

///|
/// The period the rest nearest `offset` is in (`0`: the middle one, or not
/// seamless).
pub fn CarouselTrack::cycle_of(self : CarouselTrack, offset : Double) -> Int32 {
  match self.nearest_k(offset) {
    Some((_, _, k)) => k
    None => 0
  }
}

///|
/// Where slide `index` rests nearest `from` (any period of a seamless loop):
/// ahead of `from` when `dir > 0`, behind it when `dir < 0`.
pub fn CarouselTrack::rest_toward(
  self : CarouselTrack,
  index : Int32,
  from : Double,
  dir : Int32,
) -> Double? {
  guard self.snaps.get(index) is Some(s) else { return None }
  match self.period {
    None => Some(s)
    Some(p) => {
      let mut at = s + p * carousel_round((from - s) / p)
      if dir > 0 && at < from - CAROUSEL_EPSILON {
        at = at + p
      } else if dir < 0 && at > from + CAROUSEL_EPSILON {
        at = at - p
      }
      Some(at)
    }
  }
}

///|
/// What slide `index`'s translation adds while the track rests at `offset`:
/// the whole periods that put it in the period nearest the viewport's
/// center (`0` unless the loop is seamless).
pub fn CarouselTrack::shift(
  self : CarouselTrack,
  index : Int32,
  offset : Double,
) -> Double {
  match (self.period, self.slides.get(index)) {
    (Some(p), Some((start, len))) =>
      p *
      carousel_round((offset + self.viewport / 2.0 - (start + len / 2.0)) / p)
    _ => 0.0
  }
}

///|
/// The first slide that rests where slide `index` does.
pub fn CarouselTrack::first_at(self : CarouselTrack, index : Int32) -> Int32 {
  match self.snaps.get(index) {
    None => index
    Some(at) => {
      for j, s in self.snaps {
        if (s - at).abs() <= CAROUSEL_EPSILON {
          return j
        }
      }
      index
    }
  }
}

///|
/// Slide `index`'s rest offset, once the step is known.
pub fn CarouselTrack::rest(self : CarouselTrack, index : Int32) -> Double? {
  self.snaps.get(index)
}

///|
/// The stop `from` moves to `forward` or back: the next or previous slide
/// with a rest of its own (the first of those that share one), around the
/// ends while `looping`; `None` at an end. One slide at a time while the
/// step is unknown.
pub fn CarouselTrack::step_from(
  self : CarouselTrack,
  count : Int32,
  from : Int32,
  forward : Bool,
  looping : Bool,
) -> Int32? {
  if count <= 0 {
    return None
  }
  let snaps = self.snaps
  if snaps.length() != count {
    let wrap = looping && count > 1
    return if forward {
      if from + 1 < count {
        Some(from + 1)
      } else if wrap {
        Some(0)
      } else {
        None
      }
    } else if from > 0 {
      Some(from - 1)
    } else if wrap {
      Some(count - 1)
    } else {
      None
    }
  }
  let cur = if from < 0 { 0 } else if from >= count { count - 1 } else { from }
  let at = snaps[cur]
  let wrap = looping &&
    snaps.iter().any(s => (s - snaps[0]).abs() > CAROUSEL_EPSILON)
  if forward {
    for j, s in snaps {
      if s > at + CAROUSEL_EPSILON {
        return Some(j)
      }
    }
    if wrap {
      Some(0)
    } else {
      None
    }
  } else {
    for j = count - 1; j >= 0; j = j - 1 {
      if snaps[j] < at - CAROUSEL_EPSILON {
        return Some(self.first_at(j))
      }
    }
    if wrap {
      Some(self.first_at(count - 1))
    } else {
      None
    }
  }
}

///|
/// The last stop: the first of the slides that rest where the last does.
pub fn CarouselTrack::last_stop(self : CarouselTrack, count : Int32) -> Int32? {
  if count <= 0 {
    None
  } else if self.snaps.length() == count {
    Some(self.first_at(count - 1))
  } else {
    Some(count - 1)
  }
}

///|
/// The stop nearest `offset`.
pub fn CarouselTrack::nearest(self : CarouselTrack, offset : Double) -> Int32? {
  self.nearest_at(offset).map(n => n.0)
}

///|
/// An offset no slide rests at: the track is placed again.
const CAROUSEL_NOWHERE : Double = -1.0e9

///|
/// Where a drag released at `offset` with `velocity` (points per second,
/// positive toward later slides) rests, having started on slide `start`:
/// the nearest stop, or one stop on from `start` for a fling that did not
/// pass half a slide. A drag goes around the ends only across the seam of
/// a seamless loop.
pub fn CarouselTrack::release(
  self : CarouselTrack,
  count : Int32,
  start : Int32,
  offset : Double,
  velocity : Double,
) -> Int32? {
  self.release_at(count, start, offset, velocity).map(r => r.0)
}

///|
/// `release`'s stop and the offset it rests at (in the period the drag
/// reached, or the next one across the seam).
pub fn CarouselTrack::release_at(
  self : CarouselTrack,
  count : Int32,
  start : Int32,
  offset : Double,
  velocity : Double,
) -> (Int32, Double)? {
  match self.nearest_at(offset) {
    None => None
    Some((i, at)) => {
      let from = self.first_at(start)
      if i == from && velocity.abs() >= CAROUSEL_FLING {
        let forward = velocity > 0.0
        match self.step_from(count, from, forward, self.period is Some(_)) {
          Some(j) =>
            match self.rest_toward(j, offset, if forward { 1 } else { -1 }) {
              Some(to) => Some((j, to))
              None => Some((i, at))
            }
          None => Some((i, at))
        }
      } else {
        Some((i, at))
      }
    }
  }
}

///|
/// `offset` held to `[0, max]`, the overshoot rubber-banded (unbounded in a
/// seamless loop).
pub fn CarouselTrack::rubber(self : CarouselTrack, offset : Double) -> Double {
  if self.snaps.length() == 0 || self.period is Some(_) {
    offset
  } else if offset < 0.0 {
    offset * CAROUSEL_RUBBER
  } else if offset > self.max {
    self.max + (offset - self.max) * CAROUSEL_RUBBER
  } else {
    offset
  }
}

///|
#derive(Eq, Debug)
pub(all) enum CarouselEvent {
  /// The user moved to another slide (`index`).
  Change(Int32)
  /// The user started dragging the track.
  DragStart
  /// The track the user dragged was let go.
  DragEnd
}

///|
pub fn CarouselEvent::to_emitted(self : CarouselEvent) -> EmittedEvent {
  match self {
    Change(i) => EmittedEvent::change_number(i.to_double())
    DragStart => EmittedEvent::named("drag_start")
    DragEnd => EmittedEvent::named("drag_end")
  }
}

///|
pub(all) struct Carousel {
  mark : Unit
}

///|
pub fn Carousel::new() -> Carousel {
  { mark: (), }
}

///|
pub fn Carousel::component_spec() -> ComponentSpec {
  {
    name: "element::Carousel",
    js_name: "Carousel",
    props: [
      PropSpec::value("index", optional=true, ty=Number),
      PropSpec::value("default_index", optional=true, ty=Number),
      PropSpec::value("axis", optional=true, ty=Text),
      PropSpec::value("looping", optional=true, ty=Bool),
      PropSpec::value("slide_size", optional=true, ty=Number),
      PropSpec::value("slides_per_view", optional=true, ty=Number),
      PropSpec::value("gap", optional=true, ty=Number),
      PropSpec::value("pagination", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("previous_accessibility_label", optional=true, ty=Text),
      PropSpec::value("next_accessibility_label", optional=true, ty=Text),
      PropSpec::value("pagination_accessibility_label", optional=true, ty=Text),
      PropSpec::value("content_class", optional=true, ty=StyleClass),
      PropSpec::value("slide_class", optional=true, ty=StyleClass),
      PropSpec::value("previous_class", optional=true, ty=StyleClass),
      PropSpec::value("next_class", optional=true, ty=StyleClass),
      PropSpec::value("pagination_class", optional=true, ty=StyleClass),
      PropSpec::value("dot_class", optional=true, ty=StyleClass),
      PropSpec::value("indicator_class", optional=true, ty=StyleClass),
      PropSpec::slot("children"),
      PropSpec::slot("previous"),
      PropSpec::slot("next"),
    ],
    events: [
      EventSpec::new("change", payload=Number),
      EventSpec::new("drag_start"),
      EventSpec::new("drag_end"),
    ],
  }
}

///|
/// `index` held to `0..count-1` (0 with no slide).
pub fn Carousel::clamp_index(index : Double, count : Int32) -> Int32 {
  if index != index || index < 0.0 || count <= 0 {
    0
  } else {
    let i = index.to_int()
    if i > count - 1 {
      count - 1
    } else {
      i
    }
  }
}

///|
/// What the parts of a carousel share.
priv struct CarouselCtl {
  cx : Scope
  axis : Prop[String?]
  looping : Prop[Bool]
  gap : Prop[Double]
  controlled : Prop[Double?]
  slide_size : Prop[Double?]
  per_view : Prop[Double]
  /// The guest's slides (`children_each`).
  mut list : ChildList?
  /// The slide parts, by index.
  slides : Map[Int32, Element]
  /// Each slide part's laid-out start and length along the axis
  /// (`on_layout`), and a version bumped as they change.
  frames : Map[Int32, (Double, Double)]
  frames_v : @reactive.Signal[Int32]
  /// The pagination dots, by index, and a version bumped once they mount.
  dots : Map[Int32, Element]
  dots_v : @reactive.Signal[Int32]
  /// The index while the app passes none (not held to the slides: they
  /// come after the view).
  own : @reactive.Signal[Int32]
  /// The slide a swipe rested on, shown until the app answers.
  pending : @reactive.Signal[Int32?]
  /// The viewport part's laid-out size `(width, height)` (`on_layout`).
  viewport : @reactive.Signal[(Double, Double)]
  /// While the step is unknown: how far back the track's layout inset
  /// moves it, in viewports (the slide shown over `slides_per_view`).
  pct : @reactive.Signal[Double]
  /// The axis the track was last placed on.
  mut placed_vertical : Bool
  /// The track part, translated by minus the offset.
  mut track_el : Element?
  /// The offset the track rests at or springs to.
  mut at : Double
  /// The slide the track last went to, and how many slides there were.
  mut placed : Int32?
  mut placed_count : Int32
  /// Which way a control or a key asked to go around the ends (forward:
  /// past the last), until the track goes to the slide asked for.
  mut wrap : Bool?
  /// The user drags the track (from the first move to the release).
  mut dragging : Bool
  /// The offset at the drag's start and the drag so far.
  mut drag_base : Double
  mut drag : Double
  /// The app's answer to a swipe came while the user dragged again.
  mut answered_in_drag : Bool
  /// Wheel paging: the scroll along the axis since the last step, whether
  /// this scroll already stepped (until it ends or pauses), and the pause.
  mut wheel_acc : Double
  mut wheel_stepped : Bool
  mut wheel_quiet : Timer?
  /// The user moved it without an app `index`: `default_index` no longer
  /// sets its own index.
  mut moved : Bool
}

///|
/// How many slides there are: the guest's children (tracked).
fn CarouselCtl::count(self : CarouselCtl) -> Int32 {
  match self.list {
    Some(list) => list.count()
    None => 0
  }
}

///|
fn CarouselCtl::count_now(self : CarouselCtl) -> Int32 {
  self.now(() => self.count())
}

///|
/// The slides follow each other vertically (tracked).
fn CarouselCtl::vertical(self : CarouselCtl) -> Bool {
  self.axis.get() == Some("vertical")
}

///|
fn CarouselCtl::vertical_now(self : CarouselCtl) -> Bool {
  self.axis.peek() == Some("vertical")
}

///|
/// The gap between the slides, in points (tracked).
fn CarouselCtl::gap(self : CarouselCtl) -> Double {
  let g = self.gap.get()
  if g != g || g < 0.0 {
    0.0
  } else {
    g
  }
}

///|
/// Slides per view, at least 1 (tracked).
fn CarouselCtl::per_view(self : CarouselCtl) -> Double {
  let per = self.per_view.get()
  if per != per || per < 1.0 {
    1.0
  } else {
    per
  }
}

///|
/// The viewport's laid-out length along the axis (`0`: not laid out).
fn CarouselCtl::viewport_len(self : CarouselCtl) -> Double {
  let (w, h) = self.viewport.get()
  if self.vertical() {
    h
  } else {
    w
  }
}

///|
/// The step between the slides' starts (0: unknown) and the viewport.
fn CarouselCtl::metrics(self : CarouselCtl) -> (Double, Double) {
  let per = self.per_view()
  let gap = self.gap()
  let viewport = self.viewport_len()
  let step = match self.slide_size.get() {
    Some(s) if s > 0.0 => s
    _ => if viewport > 0.0 { (viewport + gap) / per } else { 0.0 }
  }
  let view = if viewport > 0.0 { viewport } else { per * step - gap }
  (step, view)
}

///|
/// A slide part's length along the axis (tracked): `slide_size`, else its
/// share of the laid-out viewport, else (before layout) that fraction of
/// the viewport in the percent window.
fn CarouselCtl::slide_len(self : CarouselCtl) -> Double {
  match self.slide_size.get() {
    Some(s) if s > 0.0 => s
    _ => {
      let per = self.per_view()
      let gap = self.gap()
      let viewport = self.viewport_len()
      if viewport > 0.0 {
        ((viewport + gap) / per - gap).max(0.0)
      } else {
        @spec.PERCENT_BASE.to_double() + @spec.PERCENT_SCALE.to_double() / per
      }
    }
  }
}

///|
/// The track (tracked): from the slides' laid-out frames once each has
/// one, else from the step.
fn CarouselCtl::track(self : CarouselCtl) -> CarouselTrack {
  let count = self.count()
  let looping = self.looping.get()
  let (step, view) = self.metrics()
  ignore(self.frames_v.get())
  let frames = []
  for i in 0..<count {
    match self.frames.get(i) {
      Some(f) => frames.push(f)
      None => break
    }
  }
  if count > 0 && frames.length() == count {
    CarouselTrack::from_frames(frames, self.viewport_len(), looping~)
  } else {
    CarouselTrack::new(count, step, self.gap(), view, looping~)
  }
}

///|
/// The slide shown (tracked).
fn CarouselCtl::shown(self : CarouselCtl) -> Int32 {
  let count = self.count()
  match self.pending.get() {
    Some(i) => Carousel::clamp_index(i.to_double(), count)
    None =>
      match self.controlled.get() {
        Some(v) => Carousel::clamp_index(v, count)
        None => Carousel::clamp_index(self.own.get().to_double(), count)
      }
  }
}

///|
fn[T] CarouselCtl::now(self : CarouselCtl, f : () -> T) -> T {
  self.cx.graph.untrack(f)
}

///|
/// The app's `index`, held to the slides (untracked).
fn CarouselCtl::kept(self : CarouselCtl) -> Int32? {
  let count = self.count_now()
  self.controlled.peek().map(v => Carousel::clamp_index(v, count))
}

///|
fn CarouselCtl::emit(self : CarouselCtl, e : CarouselEvent) -> Unit {
  self.cx.emit_event(e.to_emitted())
}

///|
/// The user asked for slide `index` (a control, a key, a dot, a method):
/// it shows at once without an app `index`, else when the app passes it.
fn CarouselCtl::go(self : CarouselCtl, index : Int32) -> Unit {
  let count = self.count_now()
  if count <= 0 {
    return
  }
  let index = Carousel::clamp_index(index.to_double(), count)
  if index == self.now(() => self.shown()) {
    self.wrap = None
    return
  }
  if self.controlled.peek() is None {
    self.moved = true
    ignore(self.own.set(index))
  }
  self.emit(Change(index))
}

///|
/// The stop a control moves to from the slide shown (tracked).
fn CarouselCtl::step_shown(self : CarouselCtl, forward : Bool) -> Int32? {
  self
  .track()
  .step_from(self.count(), self.shown(), forward, self.looping.get())
}

///|
fn CarouselCtl::go_step(self : CarouselCtl, forward : Bool) -> Unit {
  let from = self.now(() => self.shown())
  match self.now(() => self.step_shown(forward)) {
    Some(i) => {
      let wrapped = if forward { i <= from } else { i >= from }
      self.wrap = if wrapped { Some(forward) } else { None }
      self.go(i)
    }
    None => ()
  }
}

///|
/// A key while the carousel or one of its parts has the focus: `true` when
/// it is one of the carousel's.
fn CarouselCtl::key(self : CarouselCtl, key : String) -> Bool {
  let (back, ahead) = if self.vertical_now() {
    ("ArrowUp", "ArrowDown")
  } else {
    ("ArrowLeft", "ArrowRight")
  }
  if key == back {
    self.go_step(false)
  } else if key == ahead {
    self.go_step(true)
  } else if key == "Home" {
    self.go(0)
  } else if key == "End" {
    match self.now(() => self.track().last_stop(self.count())) {
      Some(i) => self.go(i)
      None => ()
    }
  } else {
    return false
  }
  true
}

///|
/// Where the track is now (its live translation, minus).
fn CarouselCtl::live(self : CarouselCtl, el : Element) -> Double {
  let (x, y) = el.translation()
  if self.vertical_now() {
    -y
  } else {
    -x
  }
}

///|
/// The offset the slides are placed for: where the track rests, or the
/// middle of the way a spring in flight goes.
fn CarouselCtl::ref_offset(self : CarouselCtl) -> Double {
  match self.track_el {
    Some(el) if el.motion_springing() => (self.live(el) + self.at) / 2.0
    _ => self.at
  }
}

///|
/// Translates each slide part into the period nearest the viewport's
/// center for a track at `offset` (none unless the loop is seamless).
fn CarouselCtl::shift_slides(
  self : CarouselCtl,
  track : CarouselTrack,
  offset : Double,
) -> Unit {
  let vertical = self.vertical_now()
  for i, el in self.slides {
    let s = track.shift(i, offset)
    let want = if vertical { (0.0, s) } else { (s, 0.0) }
    if el.translation() != want {
      el.set_translate(want.0, want.1)
    }
  }
}

///|
/// Moves the track back `d` along the axis at once, and the slides with it
/// into their nearest periods: nothing moves on screen.
fn CarouselCtl::recenter_by(
  self : CarouselCtl,
  track : CarouselTrack,
  d : Double,
) -> Unit {
  guard d != 0.0 && self.track_el is Some(el) else { return }
  let live = self.live(el) - d
  if self.vertical_now() {
    el.set_translate(0.0, -live)
  } else {
    el.set_translate(-live, 0.0)
  }
  self.at = self.at - d
  self.drag_base = self.drag_base - d
  self.shift_slides(track, live)
}

///|
/// Moves the track to `offset`, springing with `velocity` when `animated`.
fn CarouselCtl::move_to(
  self : CarouselCtl,
  offset : Double,
  animated : Bool,
  velocity : Double,
) -> Unit {
  self.at = offset
  guard self.track_el is Some(el) else { return }
  // A spring places the slides for the middle of its way.
  let track = self.now(() => self.track())
  let live = self.live(el)
  self.shift_slides(
    track,
    if animated {
      (live + offset) / 2.0
    } else {
      offset
    },
  )
  let (x, y, vx, vy) = if self.vertical_now() {
    (0.0, -offset, 0.0, -velocity)
  } else {
    (-offset, 0.0, -velocity, 0.0)
  }
  if animated {
    // Jumps under reduced motion.
    self.cx.spring_translate(el, x, y, vx, vy)
  } else {
    el.set_translate(x, y)
  }
}

///|
/// Puts the track on slide `index`: springing when it moves to another
/// slide (across the seam of a seamless loop when it goes around the ends),
/// at once when the slides moved (a new step keeps the slide).
fn CarouselCtl::place(
  self : CarouselCtl,
  index : Int32,
  track : CarouselTrack,
) -> Unit {
  if self.dragging {
    return
  }
  // Slides that came or went move it at once (the first slides to the
  // slide shown, without a spring through the others).
  let count = self.count_now()
  let same_slides = self.placed_count == count
  self.placed_count = count
  if count == 0 {
    self.placed = None
    return
  }
  let from = self.placed
  self.placed = Some(index)
  let wrap = self.wrap
  self.wrap = None
  match track.rest(index) {
    Some(rest) => {
      ignore(self.pct.set(0.0))
      let animated = same_slides && from is Some(f) && f != index
      match track.period {
        Some(p) if animated => {
          // the period the track is in, one on when it goes around
          // the ends; the track first moves back into
          // the middle period so the slide's rest there is the target.
          let n = track.snaps.length()
          let last = track.first_at(n - 1)
          let f = from.unwrap_or(index)
          let forward = f == last && index == 0 && (n > 2 || wrap == Some(true))
          let back = f == 0 && index == last && (n > 2 || wrap == Some(false))
          let turn = (if forward { 1 } else { 0 }) - (if back { 1 } else { 0 })
          let k = track.cycle_of(self.at) + turn
          self.recenter_by(track, k.to_double() * p)
          self.move_to(rest, true, 0.0)
        }
        _ => {
          // Already there (in any period of a seamless loop: a swipe that
          // rested across the seam): it stays, the slides placed again.
          let there = match track.period {
            Some(p) => {
              let d = (self.at - rest) % p
              let d = if d < 0.0 { d + p } else { d }
              d <= CAROUSEL_EPSILON || p - d <= CAROUSEL_EPSILON
            }
            None => (self.at - rest).abs() <= CAROUSEL_EPSILON
          }
          if there {
            self.shift_slides(track, self.ref_offset())
          } else {
            self.move_to(rest, animated, 0.0)
          }
        }
      }
    }
    None => {
      // The step is unknown (no `slide_size`, not laid out yet): the track's
      // layout inset moves it back by fractions of the viewport, the
      // translation by the gaps. At once: the layout does not spring.
      let per = self.now(() => self.per_view())
      let gap = self.now(() => self.gap())
      ignore(self.pct.set(index.to_double() / per))
      self.move_to(index.to_double() * gap / per, false, 0.0)
    }
  }
}

///|
/// A layout inset that moves a part back by `fraction` of its parent
/// (`0.5`: half), in the signed percent window of the inset props.
fn carousel_back_inset(fraction : Double) -> Double {
  if fraction > 0.0 {
    -(@spec.PERCENT_BASE.to_double() +
    fraction * @spec.PERCENT_SCALE.to_double())
  } else {
    0.0
  }
}

///|
/// Keeps the layout props `f` returns on `el` (its own layout, under the
/// app's class), sending them again when they change after mount.
fn carousel_bind_layout(
  el : Element,
  f : () -> Array[(Int32, Double)],
) -> Element {
  el.bind(() => {
    let mut changed = false
    for p in f() {
      let (prop, v) = p
      match el.base_layout.search_by(e => e.0 == prop) {
        Some(i) =>
          if el.base_layout[i].1 != v {
            el.base_layout[i] = (prop, v)
            changed = true
          }
        None => {
          el.base_layout.push((prop, v))
          changed = true
        }
      }
    }
    if changed && el.id > 0 {
      el.send(SetBaseLayout(id=el.id, props=el.base_layout.copy()))
    }
    el.writes += 1
  })
  el
}

///|
/// The drag rested on slide `index` at `rest`: it shows, and the app hears
/// of it.
fn CarouselCtl::settled(
  self : CarouselCtl,
  index : Int32,
  rest : Double,
  velocity : Double,
) -> Unit {
  self.placed = Some(index)
  self.move_to(rest, true, velocity)
  let controlled = self.kept()
  if self.answered_in_drag {
    self.answered_in_drag = false
    if controlled == Some(index) {
      ignore(self.pending.set(None))
      return
    }
  } else if index == self.now(() => self.shown()) {
    return
  }
  if controlled is Some(_) {
    ignore(self.pending.set(Some(index)))
  } else {
    self.moved = true
    ignore(self.own.set(index))
  }
  self.emit(Change(index))
  if controlled is Some(_) {
    // Let go of the swipe's slide once the app has handled its change: an
    // app that followed shows it as its `index` already.
    ignore(
      self.cx.after_answer_in_root(() => {
        if self.dragging {
          self.answered_in_drag = true
        } else {
          ignore(self.pending.set(None))
        }
      }),
    )
  }
}

///|
/// A pan sample on the track.
fn CarouselCtl::pan(self : CarouselCtl, sample : PanSample) -> Unit {
  let along = if self.vertical_now() { sample.dy } else { sample.dx }
  match sample.phase {
    "down" => {
      // On the slide shown, then from where the track is (a spring in
      // flight stops under the finger), in the middle period of a loop.
      let track = self.now(() => self.track())
      self.place(self.now(() => self.shown()), track)
      match self.track_el {
        Some(el) => {
          let (x, y) = el.translation()
          el.set_translate(x, y)
          self.at = self.live(el)
          match track.period {
            Some(p) =>
              self.recenter_by(track, track.cycle_of(self.at).to_double() * p)
            None => ()
          }
        }
        None => ()
      }
      self.drag_base = self.at
      self.drag = 0.0
    }
    "move" => {
      self.drag = self.drag + along
      if !self.dragging {
        self.dragging = true
        self.emit(DragStart)
      }
      let track = self.now(() => self.track())
      self.move_to(track.rubber(self.drag_base - self.drag), false, 0.0)
    }
    "up" | "cancel" => {
      if !self.dragging {
        return
      }
      self.dragging = false
      self.emit(DragEnd)
      let velocity = -(if self.vertical_now() {
          sample.velocity_y
        } else {
          sample.velocity_x
        })
      let track = self.now(() => self.track())
      let count = self.count_now()
      let start = self.now(() => self.shown())
      let target = if sample.phase == "up" {
        track.release_at(count, start, self.at, velocity)
      } else {
        let i = track.first_at(start)
        track.rest_toward(i, self.at, 0).map(to => (i, to))
      }
      match target {
        Some((i, rest)) => self.settled(i, rest, velocity)
        None => ()
      }
    }
    _ => ()
  }
}

///|
/// How far a touchpad scroll goes along the axis before it steps one slide.
const CAROUSEL_WHEEL_STEP : Double = 40.0

///|
/// How long a scroll pauses before the next one may step again (ms).
const CAROUSEL_WHEEL_QUIET_MS : Double = 250.0

///|
/// The axis the carousel takes drags and scrolls along (untracked).
fn CarouselCtl::axis_name(self : CarouselCtl) -> String {
  if self.vertical_now() {
    "vertical"
  } else {
    "horizontal"
  }
}

///|
/// A wheel or touchpad scroll along the axis (`Element::on_wheel`): one
/// slide per scroll, forward for a scroll toward the end. A touchpad's steps
/// once it went `CAROUSEL_WHEEL_STEP` along; a mouse wheel's first notch
/// steps. The scroll then steps no more until it ends (a new touchpad
/// gesture begins) or pauses `CAROUSEL_WHEEL_QUIET_MS`; the glide after the
/// fingers left never steps.
fn CarouselCtl::wheel(self : CarouselCtl, sample : WheelSample) -> Unit {
  if self.dragging {
    return
  }
  if sample.phase == "began" {
    self.wheel_acc = 0.0
    self.wheel_stepped = false
  }
  match self.wheel_quiet {
    Some(t) => t.cancel()
    None => ()
  }
  self.wheel_quiet = Some(
    self.cx.set_timeout(CAROUSEL_WHEEL_QUIET_MS, () => {
      self.wheel_quiet = None
      self.wheel_acc = 0.0
      self.wheel_stepped = false
    }),
  )
  if sample.phase != "momentum" && !self.wheel_stepped {
    let along = if self.vertical_now() { sample.dy } else { sample.dx }
    self.wheel_acc = self.wheel_acc + along
    let reach = if sample.precise { CAROUSEL_WHEEL_STEP } else { 0.0 }
    if self.wheel_acc.abs() > reach {
      self.wheel_stepped = true
      self.go_step(self.wheel_acc > 0.0)
      self.wheel_acc = 0.0
    }
  }
  if sample.phase == "ended" {
    self.wheel_acc = 0.0
    self.wheel_stepped = false
  }
}

///|
/// A part that moves the keyboard focus to `root` when it turns disabled
/// while it has it (next on the last slide), so the focus stays in the
/// carousel and the keys keep working.
fn CarouselCtl::keep_focus(
  self : CarouselCtl,
  el : Element,
  root : Element,
  disabled : () -> Bool,
) -> Element {
  let focused : Ref[Bool] = { val: false, }
  ignore(
    self.cx.graph.render_effect(() => {
      if disabled() && focused.val {
        root.take_focus()
      }
    }),
  )
  el.on_focus(() => focused.val = true).on_blur(() => focused.val = false)
}

///|
/// The previous or next control.
fn CarouselCtl::control(
  self : CarouselCtl,
  root : Element,
  props : Props,
  name : String,
  forward : Bool,
) -> Element {
  let none = () => self.step_shown(forward) is None
  let class = props.style_id("\{name}_class")
  let el = Element::new(self.cx)
    .role(@core.AX_ROLE_BUTTON)
    .optional_accessibility_label(
      props.string_prop("\{name}_accessibility_label"),
    )
    .style(() => class.get())
    .disabled(none)
    .on_press(() => self.go_step(forward))
    .slot(name)
  self.keep_focus(el, root, none)
}

///|
/// The slide part of child `at`: a group named
/// by its place, sized along the axis, reporting where it is laid out.
fn CarouselCtl::slide(
  self : CarouselCtl,
  at : ChildAt,
  class : Prop[Int32],
) -> Element {
  let g = self.cx.graph
  let i = at.index()
  let el = Element::new(self.cx)
    .role(@core.AX_ROLE_GROUP)
    .accessibility_label(() => "\{i + 1} of \{at.count()}")
    .style(() => class.get())
    .focusable(() => false)
    .layout(@core.PROP_SHRINK, 0.0)
    .layout_follows(@core.PROP_WIDTH, () => {
      if self.vertical() {
        None
      } else {
        Some(self.slide_len())
      }
    })
    .layout_follows(@core.PROP_HEIGHT, () => {
      if self.vertical() {
        Some(self.slide_len())
      } else {
        None
      }
    })
    .on_layout(frame => {
      let f = if self.vertical_now() {
        (frame.y, frame.height)
      } else {
        (frame.x, frame.width)
      }
      if self.frames.get(i) != Some(f) {
        self.frames[i] = f
        ignore(self.frames_v.update(n => n + 1))
      }
    })
  self.slides[i] = el
  g.on_cleanup(() => {
    match self.slides.get(i) {
      Some(s) if physical_equal(s, el) => {
        self.slides.remove(i)
        self.frames.remove(i)
      }
      _ => ()
    }
  })
  el
}

///|
/// The pagination: one dot per slide, selected while its slide shows, and
/// an indicator part that follows the dot of the slide shown.
fn CarouselCtl::pagination(
  self : CarouselCtl,
  root : Element,
  props : Props,
) -> Element {
  let g = self.cx.graph
  let shown = props.bool("pagination")
  let class = props.style_id("pagination_class")
  let dot_class = props.style_id("dot_class")
  let indicator_class = props.style_id("indicator_class")
  let el = Element::new(self.cx)
    .role(@core.AX_ROLE_GROUP)
    .optional_accessibility_label(
      props.string_prop("pagination_accessibility_label"),
    )
    .style(() => class.get())
    .focusable(() => false)
    .hidden(() => !shown.get())
  el
  .region()
  .each(
    self.cx,
    () => Array::makei(self.count(), i => i),
    key=i => i.to_string(),
    row=(item, _) => {
      let i = self.now(item)
      let dot = Element::new(self.cx)
        .role(@core.AX_ROLE_BUTTON)
        .style(() => dot_class.get())
        .accessibility_label_value("\{i + 1}")
        .selected(() => self.shown() == i)
        .on_press(() => self.go(i))
      self.dots[i] = dot
      g.on_cleanup(() => {
        match self.dots.get(i) {
          Some(d) if physical_equal(d, dot) => self.dots.remove(i)
          _ => ()
        }
      })
      self.keep_focus(dot, root, () => false)
    },
  )
  // The dots mount inside `each`: the indicator finds them after it.
  ignore(
    g.render_effect(() => {
      ignore(self.count())
      g.untrack(() => ignore(self.dots_v.update(n => n + 1)))
    }),
  )
  let target = () => {
    ignore(self.dots_v.get())
    match self.dots.get(self.shown()) {
      Some(d) if indicator_class.get() != NO_STYLE => d.id
      _ => 0
    }
  }
  el.child(
    Element::new(self.cx)
    .layout(@core.PROP_POS_TYPE, @spec.ENUMS_POS_TYPE_ABSOLUTE.to_double())
    .focusable(() => false)
    .accessibility_hidden(() => true)
    .style(() => indicator_class.get())
    .hidden(() => target() <= 0)
    .follow(target, transition=!self.now(() => self.cx.reduce_motion())),
  )
}

///|
pub fn Carousel::view(props : Props, cx : Scope) -> Element {
  let g = cx.graph
  let controlled = props.number_prop("index")
  // Held to the slides as they come; followed until the user moves it (the
  // guest's props land after the view runs).
  let default_index = props.number_or_prop("default_index", 0.0)
  let initial = () => {
    let d = default_index.get()
    if d != d || d < 0.0 {
      0
    } else {
      d.to_int()
    }
  }
  let ctl : CarouselCtl = {
    cx,
    axis: props.string_prop("axis"),
    looping: props.bool("looping"),
    gap: props.number_or_prop("gap", 0.0),
    controlled,
    slide_size: props.number_prop("slide_size"),
    per_view: props.number_or_prop("slides_per_view", 1.0),
    list: None,
    slides: {},
    frames: {},
    frames_v: g.signal(0),
    dots: {},
    dots_v: g.signal(0),
    own: g.signal(g.untrack(initial)),
    pending: g.signal(None),
    viewport: g.signal((0.0, 0.0)),
    pct: g.signal(0.0),
    placed_vertical: false,
    track_el: None,
    at: 0.0,
    placed: None,
    placed_count: 0,
    wrap: None,
    dragging: false,
    drag_base: 0.0,
    drag: 0.0,
    answered_in_drag: false,
    wheel_acc: 0.0,
    wheel_stepped: false,
    wheel_quiet: None,
    moved: false,
  }
  ignore(
    g.render_effect(() => {
      let d = initial()
      g.untrack(() => if !ctl.moved { ignore(ctl.own.set(d)) })
    }),
  )
  // The app's next `index` ends the wait for its answer.
  ignore(
    g.render_effect(() => {
      ignore(controlled.get())
      g.untrack(() => ignore(ctl.pending.set(None)))
    }),
  )
  let row = @spec.ENUMS_FLEX_DIR_ROW.to_double()
  let col = @spec.ENUMS_FLEX_DIR_COL.to_double()
  let slide_class = props.style_id("slide_class")
  // The slides along the axis, `gap` apart; moved back by the inset while
  // the step is unknown, else by the translation.
  let track = carousel_bind_layout(Element::new(cx).focusable(() => false), () => {
      let vertical = ctl.vertical()
      let back = carousel_back_inset(ctl.pct.get())
      [
        (@core.PROP_FLEX_DIR, if vertical { col } else { row }),
        (@core.PROP_GAP, ctl.gap()),
        (@core.PROP_INSET_L, if vertical { 0.0 } else { back }),
        (@core.PROP_INSET_T, if vertical { back } else { 0.0 }),
      ]
    })
    .on_pan_sample(sample => ctl.pan(sample))
    // A drag is the track's once it passed the slop along the axis; one
    // across it is the scroll view's around the carousel.
    .pan_claim(() => ctl.axis_name())
    // Each guest child in a slide part of its own.
    .children_each(cx, at => ctl.slide(at, slide_class))
  ctl.list = cx.child_list("children")
  ctl.track_el = Some(track)
  let content_class = props.style_id("content_class")
  let viewport = carousel_bind_layout(
    Element::new(cx)
    .focusable(() => false)
    .style(() => content_class.get())
    .layout(@core.PROP_OVERFLOW, @spec.ENUMS_OVERFLOW_HIDDEN.to_double())
    // Its laid-out length is the step's base; the track follows at once.
    .on_layout(frame => {
      let (w, h) = ctl.viewport.peek()
      if (frame.width - w).abs() > CAROUSEL_EPSILON ||
        (frame.height - h).abs() > CAROUSEL_EPSILON {
        ignore(ctl.viewport.set((frame.width, frame.height)))
      }
    })
    // The wheel and the touchpad along the axis page it.
    .on_wheel(sample => ctl.wheel(sample), axis=() => ctl.axis_name()),
    () => [(@core.PROP_FLEX_DIR, if ctl.vertical() { row } else { col })],
  ).child(track)
  // The track follows the slide shown as it changes (springing) and as
  // the slides move (at once).
  ignore(
    g.render_effect(() => {
      let index = ctl.shown()
      let t = ctl.track()
      let vertical = ctl.vertical()
      g.untrack(() => {
        if vertical != ctl.placed_vertical {
          // Another axis: put the track on it at once.
          ctl.placed_vertical = vertical
          ctl.placed = None
          ctl.at = CAROUSEL_NOWHERE
        }
        ctl.place(index, t)
      })
    }),
  )
  let root = Element::new(cx)
    .role(@core.AX_ROLE_REGION)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .value(() => Some(Number(ctl.shown().to_double())))
    // A horizontal carousel runs from the right in a right-to-left layout.
    .on_key_down(key => {
      ctl.key(if ctl.vertical_now() { key } else { cx.directed(key) })
    })
  cx.register_method("next", _ => {
    ctl.go_step(true)
    None
  })
  cx.register_method("previous", _ => {
    ctl.go_step(false)
    None
  })
  cx.register_method("scroll_to", args => {
    match method_number(args, 0) {
      Some(i) if i == i => ctl.go(Carousel::clamp_index(i, ctl.count_now()))
      _ => ()
    }
    None
  })
  root
  .child(viewport)
  .child(ctl.control(root, props, "previous", false))
  .child(ctl.control(root, props, "next", true))
  .child(ctl.pagination(root, props))
}

///|
pub fn Carousel::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Carousel::new())
}

///|
pub impl Component for Carousel with fn spec() -> ComponentSpec {
  Carousel::component_spec()
}

///|
pub impl Component for Carousel with fn view(props : Props, cx : Scope) -> Element {
  Carousel::view(props, cx)
}
