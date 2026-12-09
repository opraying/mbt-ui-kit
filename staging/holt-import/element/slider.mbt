///|
/// `Slider`: a value, or a range of two, picked along a track, with no look
/// its own.
/// - **The value** is `value` (controlled) or the slider's own
/// `default_value`: a number, or `[start, end]` for a range with a thumb
/// each. Shown held to `min` / `max`, a range's ends in order. The user's
/// changes are `change(value)` (as often as a drag moves it)
/// `change_end(value)` once the change is done (the pointer lifted, a key
/// handled).
/// - **The rules** (`NumericRange`): steps count from `min`, `max` is always
/// reachable, `step` 0 is any value; a `logarithmic` scale spreads orders
/// magnitude evenly (with `min > 0`, else linear).
/// - **Keys** (WAI-ARIA slider): Right / Up raise by a step, Left / Down
/// lower, Page Up / Page Down move a tenth of the track (at least a step)
/// Home / End go to `min` / `max`. They move the thumb with the focus: a
/// range's start thumb while it has the focus, else the end (a single
/// value's only thumb).
/// - **Pointer**: a drag of a thumb moves it by the pointer's offset; a press
/// the track jumps the single thumb (on a range, the nearer one) to the
/// value under the pointer and a drag goes on from there. A range's thumbs
/// never cross. While a drag runs its value shows at once, before the app
/// answers. The rail is the indicator's laid-out frame (`on_layout`).
/// - **Parts**: `track` (takes the drags) › `indicator` (the rail the values
/// map onto) › `range` (from `min` to the thumb, between a range's thumbs)
/// the thumbs, each centered on its value inside a zero-size anchor
/// then the `children` slot. Each part takes its `*_class` and follows
/// `disabled`.
/// - **Accessibility**: the root is the adjustable for the end thumb (role
/// label, value, value text and range, `increment` / `decrement` actions
/// that step like the arrow keys); a range's start thumb is its own
/// adjustable (`start_accessibility_label`) and a stop of the keyboard focus.

///|
/// TS type of a slider's value.
const SLIDER_VALUE_TS : String = "number | [number, number]"

///|
const SLIDER_SCALE_TS : String = "\"linear\" | \"logarithmic\""

///|
const SLIDER_AXIS_TS : String = "\"horizontal\" | \"vertical\""

///|
/// The rail length a drag maps onto while the host has not laid the
/// indicator out yet.
pub const SLIDER_FALLBACK_LENGTH : Double = 100.0

///|
/// A slider's value (TS `number | [number, number]`): one number, or a range
/// of two with one thumb each.
#derive(Eq, Debug)
pub(all) enum SliderValue {
  /// One value, one thumb.
  Single(Double)
  /// From a start to an end, a thumb at each.
  Range(Double, Double)
}

///|
/// One of a slider's thumbs: a range's start, or the end (a single value's
/// only thumb).
#derive(Eq, Debug)
pub(all) enum SliderThumb {
  Start
  End
}

///|
pub fn SliderValue::is_range(self : SliderValue) -> Bool {
  self is Range(_, _)
}

///|
/// A range's start; a single value's value.
pub fn SliderValue::start(self : SliderValue) -> Double {
  match self {
    Single(v) | Range(v, _) => v
  }
}

///|
/// A range's end; a single value's value.
pub fn SliderValue::end(self : SliderValue) -> Double {
  match self {
    Single(v) | Range(_, v) => v
  }
}

///|
/// The value of `thumb`.
pub fn SliderValue::of(self : SliderValue, thumb : SliderThumb) -> Double {
  match thumb {
    Start => self.start()
    End => self.end()
  }
}

///|
/// The value as a slider shows it: in `range`, a range's ends in order.
pub fn SliderValue::held(
  self : SliderValue,
  range : NumericRange,
) -> SliderValue {
  match self {
    Single(v) => Single(range.clamp(v))
    Range(a, b) => {
      let a = range.clamp(a)
      let b = range.clamp(b)
      if a <= b {
        Range(a, b)
      } else {
        Range(b, a)
      }
    }
  }
}

///|
/// The value with `thumb` at `v`: a range's thumbs never cross (the start
/// stays at or before the end, the end at or after the start).
pub fn SliderValue::set(
  self : SliderValue,
  thumb : SliderThumb,
  v : Double,
) -> SliderValue {
  match (self, thumb) {
    (Single(_), _) => Single(v)
    (Range(_, end), Start) => Range(if v < end { v } else { end }, end)
    (Range(start, _), End) => Range(start, if v > start { v } else { start })
  }
}

///|
pub fn SliderValue::to_json(self : SliderValue) -> Json {
  match self {
    Single(v) => Json::number(v)
    Range(a, b) => Json::array([Json::number(a), Json::number(b)])
  }
}

///|
/// A number, or `[start, end]`.
pub fn SliderValue::from_json(j : Json) -> Result[SliderValue, String] {
  match j {
    Number(n, ..) => Ok(Single(n))
    [Number(a, ..), Number(b, ..)] => Ok(Range(a, b))
    _ => Err("expected a number or `[start, end]`")
  }
}

///|
/// The direction of a slider's track.
#derive(Eq, Debug)
pub(all) enum SliderAxis {
  /// `min` at the inline start.
  Horizontal
  /// `min` at the bottom.
  Vertical
}

///|
/// `"vertical"` is `Vertical`, anything else `Horizontal`.
pub fn SliderAxis::of_text(text : String) -> SliderAxis {
  if text == "vertical" {
    Vertical
  } else {
    Horizontal
  }
}

///|
/// A percentage length as the host's inline layout takes it (`PERCENT_BASE`
/// plus the fraction in `PERCENT_SCALE` units; `f` in `[0, 1]`).
fn slider_percent(f : Double) -> Double {
  @spec.PERCENT_BASE.to_double() +
  numeric_unit(f) * @spec.PERCENT_SCALE.to_double()
}

///|
/// Keeps the layout props `f` returns on `el` (its own layout, under the
/// app's class) and sends them again whenever they change after mount: a part
/// placed by the slider's value.
fn slider_bind_layout(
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
pub(all) struct SliderProps {
  /// The value (controlled) when set: a number, or `[start, end]`.
  value : Prop[SliderValue?]
  /// The own value until the user changes it, while `value` is not set
  /// (followed until then: the guest sets props after it makes the node).
  default_value : Prop[SliderValue]
  /// The smallest value (default 0).
  min : Prop[Double]
  /// The largest value (default 100); one below `min` is `min`.
  max : Prop[Double]
  /// The step values snap to, counted from `min` (default 1); 0: any value.
  step : Prop[Double]
  /// How values spread along the track (default linear).
  scale : Prop[NumericScale]
  /// The direction of the track (default horizontal). Followed.
  axis : Prop[SliderAxis]
  disabled : Prop[Bool]
  /// What screen readers say for the thumb (on a range, the end's).
  accessibility_label : Prop[String?]
  /// What screen readers say for a range's start thumb (default
  /// `accessibility_label`).
  start_accessibility_label : Prop[String?]
  track_class : Prop[Int32]
  indicator_class : Prop[Int32]
  range_class : Prop[Int32]
  thumb_class : Prop[Int32]
}

///|
pub fn SliderProps::default() -> SliderProps {
  {
    value: Prop::value(None),
    default_value: Prop::value(Single(0.0)),
    min: Prop::value(0.0),
    max: Prop::value(100.0),
    step: Prop::value(1.0),
    scale: Prop::value(Linear),
    axis: Prop::value(Horizontal),
    disabled: Prop::value(false),
    accessibility_label: Prop::value(None),
    start_accessibility_label: Prop::value(None),
    track_class: Prop::value(NO_STYLE),
    indicator_class: Prop::value(NO_STYLE),
    range_class: Prop::value(NO_STYLE),
    thumb_class: Prop::value(NO_STYLE),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum SliderEvent {
  /// The user changed the value (a drag, a key): the value it asks for,
  /// snapped, as many times as it changes during a drag.
  Change(SliderValue)
  /// The user's change ended (the pointer lifted, a key handled): the value
  /// it ended at, once.
  ChangeEnd(SliderValue)
}

///|
pub fn SliderEvent::name(self : SliderEvent) -> String {
  match self {
    Change(_) => "change"
    ChangeEnd(_) => "change_end"
  }
}

///|
pub fn SliderEvent::value(self : SliderEvent) -> SliderValue {
  match self {
    Change(v) | ChangeEnd(v) => v
  }
}

///|
/// The event as the guest gets it: a number for a single value, `[start,
/// end]` for a range.
pub fn SliderEvent::emitted(self : SliderEvent) -> EmittedEvent {
  let name = self.name()
  match self.value() {
    Single(v) =>
      { name, checked: None, number: Some(v), string: None, json: None, }
    Range(_, _) as v => EmittedEvent::named_json(name, v.to_json())
  }
}

///|
pub(all) struct Slider {
  mark : Unit
}

///|
pub fn Slider::new() -> Slider {
  { mark: (), }
}

///|
pub fn Slider::component_spec() -> ComponentSpec {
  {
    name: "element::Slider",
    js_name: "Slider",
    props: [
      PropSpec::value("value", optional=true, ty=Structured(ts=SLIDER_VALUE_TS)),
      PropSpec::value(
        "default_value",
        optional=true,
        ty=Structured(ts=SLIDER_VALUE_TS),
      ),
      PropSpec::value("min", optional=true, ty=Number),
      PropSpec::value("max", optional=true, ty=Number),
      PropSpec::value("step", optional=true, ty=Number),
      PropSpec::value("scale", optional=true, ty=Structured(ts=SLIDER_SCALE_TS)),
      PropSpec::value("axis", optional=true, ty=Structured(ts=SLIDER_AXIS_TS)),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("start_accessibility_label", optional=true, ty=Text),
      PropSpec::value("track_class", optional=true, ty=StyleClass),
      PropSpec::value("indicator_class", optional=true, ty=StyleClass),
      PropSpec::value("range_class", optional=true, ty=StyleClass),
      PropSpec::value("thumb_class", optional=true, ty=StyleClass),
      PropSpec::slot("children"),
    ],
    events: [
      EventSpec::new("change", payload=Structured(ts=SLIDER_VALUE_TS)),
      EventSpec::new("change_end", payload=Structured(ts=SLIDER_VALUE_TS)),
    ],
  }
}

///|
/// A pointer's drag, from the press to the release.
priv struct SliderDrag {
  /// The thumb it moves.
  mut thumb : SliderThumb
  /// Where it started along the rail, in points from the `min` end.
  mut from : Double
  /// How far it went toward `max` since, in points.
  mut offset : Double
  /// The value as the drag has it (the app may not have set it yet).
  mut value : SliderValue
  /// It set a value: the release reports its end.
  mut moved : Bool
  /// Its thumb is picked by the first move's direction (a press on the
  /// track of a range, or on a range's two thumbs at one value).
  mut undecided : Bool
}

///|
/// What the slider's parts and listeners share.
pub struct SliderCtl {
  props : SliderProps
  /// The own value once the user changed it (`None`: `default_value`).
  own : @reactive.Signal[SliderValue?]
  /// The drag's value, shown while the drag runs.
  pending : @reactive.Signal[SliderValue?]
  priv cx : Scope
  /// The indicator's (the rail's) and the track's laid-out frames, relative
  /// to the root (`on_layout`).
  priv mut rail : LayoutFrame?
  priv mut track : LayoutFrame?
  priv mut drag : SliderDrag?
  /// The thumb with the keyboard focus (`None`: the root, the end's).
  priv mut focused : SliderThumb?
}

///|
/// The range of values (tracked).
pub fn SliderCtl::range(self : SliderCtl) -> NumericRange {
  NumericRange::new(
    self.props.min.get(),
    self.props.max.get(),
    self.props.step.get(),
    self.props.scale.get(),
  )
}

///|
fn SliderCtl::range_peek(self : SliderCtl) -> NumericRange {
  self.cx.graph.untrack(() => self.range())
}

///|
/// The value shown (tracked): a drag's, else the app's, else the own one.
pub fn SliderCtl::shown(self : SliderCtl) -> SliderValue {
  let raw = match self.pending.get() {
    Some(v) => v
    None =>
      match self.props.value.get() {
        Some(v) => v
        None =>
          match self.own.get() {
            Some(v) => v
            None => self.props.default_value.get()
          }
      }
  }
  raw.held(self.range())
}

///|
/// The track's direction, now.
fn SliderCtl::axis(self : SliderCtl) -> SliderAxis {
  self.props.axis.peek()
}

///|
/// The value shown, now (untracked).
pub fn SliderCtl::current(self : SliderCtl) -> SliderValue {
  self.cx.graph.untrack(() => self.shown())
}

///|
/// Where `thumb` sits along the rail, from 0 to 1 (tracked).
pub fn SliderCtl::fraction(self : SliderCtl, thumb : SliderThumb) -> Double {
  self.range().fraction(self.shown().of(thumb))
}

///|
/// The user asks for `next`: kept when the app does not control the value,
/// and reported.
fn SliderCtl::request(self : SliderCtl, next : SliderValue) -> Unit {
  if self.props.value.peek() is None {
    ignore(self.own.set(Some(next)))
  }
  self.cx.emit_event(SliderEvent::Change(next).emitted())
}

///|
/// A key on `thumb`: a whole change, so it reports its end too. Nothing
/// when disabled or when it changes nothing. `key` is one of the slider's
/// keys (else `false`).
pub fn SliderCtl::nudge(
  self : SliderCtl,
  thumb : SliderThumb,
  key : String,
) -> Bool {
  if self.props.disabled.peek() {
    return false
  }
  let range = self.range_peek()
  let now = self.current()
  let v = now.of(thumb)
  let to = match key {
    "ArrowRight" | "ArrowUp" => range.step_by(v, 1.0)
    "ArrowLeft" | "ArrowDown" => range.step_by(v, -1.0)
    "PageUp" => range.page(v, 1.0)
    "PageDown" => range.page(v, -1.0)
    "Home" => range.min()
    "End" => range.max()
    _ => return false
  }
  let next = now.set(thumb, to)
  if next != now {
    self.request(next)
    self.cx.emit_event(SliderEvent::ChangeEnd(next).emitted())
  }
  true
}

///|
/// The rail's length along the axis: the laid-out one, else
/// `SLIDER_FALLBACK_LENGTH`.
fn SliderCtl::length(self : SliderCtl) -> Double {
  match self.rail {
    Some(r) => {
      let l = match self.axis() {
        Horizontal => r.width
        Vertical => r.height
      }
      if l > 0.0 {
        return l
      }
    }
    None => ()
  }
  SLIDER_FALLBACK_LENGTH
}

///|
/// Points from the rail's `min` end of a pointer on the track (bottom up on
/// a vertical slider); `None` before the rail and the track are laid out.
fn SliderCtl::along(self : SliderCtl, sample : PanSample) -> Double? {
  match (self.rail, self.track) {
    (Some(r), Some(_t)) if r.width > 0.0 || r.height > 0.0 => {
      let x = sample.local_x - r.x
      let y = sample.local_y - r.y
      Some(
        match self.axis() {
          Horizontal => x
          Vertical => r.height - y
        },
      )
    }
    _ => None
  }
}

///|
/// How far a sample moved toward `max` (up on a vertical slider).
fn SliderCtl::delta(self : SliderCtl, sample : PanSample) -> Double {
  match self.axis() {
    Horizontal => sample.dx
    Vertical => -sample.dy
  }
}

///|
/// A press on the track: the single thumb (on a
/// range, the nearer one) jumps to the value under the pointer, and a drag
/// goes on from there. Before layout a drag goes on from the single thumb
/// (on a range, the thumb the first move goes toward).
fn SliderCtl::press_track(self : SliderCtl, sample : PanSample) -> Unit {
  let now = self.current()
  match self.along(sample) {
    None =>
      self.drag = Some({
        thumb: End,
        from: self.cx.graph.untrack(() => self.fraction(End)) * self.length(),
        offset: 0.0,
        value: now,
        moved: false,
        undecided: now.is_range(),
      })
    Some(at) => {
      let length = self.length()
      let thumb = match now {
        Range(_, _) => {
          let (s, e) = self.cx.graph.untrack(() => {
            (self.fraction(Start), self.fraction(End))
          })
          if at < (s + e) / 2.0 * length {
            Start
          } else {
            End
          }
        }
        Single(_) => End
      }
      let range = self.range_peek()
      let v = range.snap(range.value_at(at / length))
      let next = now.set(thumb, v)
      let jumped = next != now
      self.drag = Some({
        thumb,
        from: range.fraction(next.of(thumb)) * length,
        offset: 0.0,
        value: next,
        moved: jumped,
        undecided: false,
      })
      if jumped {
        ignore(self.pending.set(Some(next)))
        self.request(next)
      }
    }
  }
}

///|
/// A press on `thumb`: a drag moves it by the pointer's offset.
fn SliderCtl::press_thumb(self : SliderCtl, thumb : SliderThumb) -> Unit {
  let now = self.current()
  self.drag = Some({
    thumb,
    from: self.cx.graph.untrack(() => self.fraction(thumb)) * self.length(),
    offset: 0.0,
    value: now,
    moved: false,
    undecided: now is Range(s, e) && s == e,
  })
}

///|
/// The drag moved `d` more points toward `max`.
fn SliderCtl::drag_by(self : SliderCtl, d : Double) -> Unit {
  guard self.drag is Some(drag) else { return }
  drag.offset = drag.offset + d
  if drag.undecided {
    if drag.offset == 0.0 {
      return
    }
    // The thumb the pointer goes toward, kept from then on: two thumbs at
    // one value never stick together.
    drag.thumb = if drag.offset < 0.0 { Start } else { End }
    let range = self.range_peek()
    drag.from = range.fraction(drag.value.of(drag.thumb)) * self.length()
    drag.undecided = false
  }
  let range = self.range_peek()
  let v = range.snap(range.value_at((drag.from + drag.offset) / self.length()))
  drag.moved = true
  let next = drag.value.set(drag.thumb, v)
  if next != drag.value {
    drag.value = next
    // Shown at once: no wait for the app's `value`.
    ignore(self.pending.set(Some(next)))
    self.request(next)
  }
}

///|
/// The pointer lifted: the change ends.
fn SliderCtl::release(self : SliderCtl) -> Unit {
  match self.drag {
    Some(drag) if drag.moved =>
      self.cx.emit_event(SliderEvent::ChangeEnd(drag.value).emitted())
    _ => ()
  }
  self.drag = None
  ignore(self.pending.set(None))
}

///|
/// A pan sample on a part: `thumb` when it is a thumb's, else the track's.
fn SliderCtl::pan(
  self : SliderCtl,
  sample : PanSample,
  thumb : SliderThumb?,
) -> Unit {
  match sample.phase {
    "down" =>
      if !self.props.disabled.peek() {
        match thumb {
          Some(t) => self.press_thumb(t)
          None => self.press_track(sample)
        }
      }
    "move" =>
      if !self.props.disabled.peek() {
        self.drag_by(self.delta(sample))
      }
    "up" => {
      let d = self.delta(sample)
      if d != 0.0 && !self.props.disabled.peek() {
        self.drag_by(d)
      }
      self.release()
    }
    _ => ()
  }
}

///|
/// The values screen readers read `thumb` against: a range's start up to
/// the end, the end from the start (tracked).
pub fn SliderCtl::ax_range(
  self : SliderCtl,
  thumb : SliderThumb,
) -> (Double, Double) {
  let range = self.range()
  match (self.shown(), thumb) {
    (Range(_, end), Start) => (range.min(), end)
    (Range(start, _), End) => (start, range.max())
    (Single(_), _) => (range.min(), range.max())
  }
}

///|
/// The range part's layout (tracked): from `min` to the thumb (between a
/// range's thumbs), percentages of the rail, across the whole rail. The same
/// four insets either way, so a changed axis leaves none behind.
fn SliderCtl::range_layout(self : SliderCtl) -> Array[(Int32, Double)] {
  let start = if self.shown().is_range() { self.fraction(Start) } else { 0.0 }
  let end = self.fraction(End)
  match self.props.axis.get() {
    Horizontal =>
      [
        (@core.PROP_INSET_T, 0.0),
        (@core.PROP_INSET_B, 0.0),
        (@core.PROP_INSET_INLINE_START, slider_percent(start)),
        (@core.PROP_INSET_INLINE_END, slider_percent(1.0 - end)),
      ]
    Vertical =>
      [
        (@core.PROP_INSET_T, slider_percent(1.0 - end)),
        (@core.PROP_INSET_B, slider_percent(start)),
        (@core.PROP_INSET_INLINE_START, 0.0),
        (@core.PROP_INSET_INLINE_END, 0.0),
      ]
  }
}

///|
/// A thumb anchor's place (tracked): at `thumb`'s value along the rail,
/// halfway across it.
fn SliderCtl::anchor_layout(
  self : SliderCtl,
  thumb : SliderThumb,
) -> Array[(Int32, Double)] {
  let f = self.fraction(thumb)
  match self.props.axis.get() {
    Horizontal =>
      [
        (@core.PROP_INSET_T, slider_percent(0.5)),
        (@core.PROP_INSET_INLINE_START, slider_percent(f)),
      ]
    Vertical =>
      [
        (@core.PROP_INSET_T, slider_percent(1.0 - f)),
        (@core.PROP_INSET_INLINE_START, slider_percent(0.5)),
      ]
  }
}

///|
/// A thumb: a zero-size anchor at its value (absolute in the indicator)
/// with the thumb centered on it.
fn Slider::thumb(ctl : SliderCtl, cx : Scope, which : SliderThumb) -> Element {
  let props = ctl.props
  let disabled = () => props.disabled.get()
  let range_only = () => ctl.shown().is_range()
  let knob = Element::new(cx)
    .layout(@core.PROP_SHRINK, 0.0)
    .style(() => props.thumb_class.get())
    .disabled(disabled)
    .on_pan_sample(sample => ctl.pan(sample, Some(which)))
  match which {
    Start =>
      ignore(
        knob
        // A range's start is its own adjustable and focus stop; the end's
        // is the root.
        .role_follows(() => {
          if range_only() {
            @core.AX_ROLE_ADJUSTABLE
          } else {
            0
          }
        })
        .accessibility_label(() => {
          match props.start_accessibility_label.get() {
            Some(s) => s
            None =>
              match props.accessibility_label.get() {
                Some(s) => s
                None => ""
              }
          }
        })
        .value(() => {
          if range_only() {
            Some(Number(ctl.shown().start()))
          } else {
            None
          }
        })
        .range(() => ctl.ax_range(Start))
        .accessibility_value_text(() => {
          if range_only() {
            ctl.range().format(ctl.shown().start())
          } else {
            ""
          }
        })
        .accessibility_action("increment", () => {
          ignore(ctl.nudge(Start, "ArrowUp"))
        })
        .accessibility_action("decrement", () => {
          ignore(ctl.nudge(Start, "ArrowDown"))
        })
        .on_focus(() => ctl.focused = Some(Start))
        .on_blur(() => if ctl.focused == Some(Start) { ctl.focused = None })
        .focusable(() => range_only() && !props.disabled.get()),
      )
    End => ()
  }
  let anchor = Element::new(cx)
    .layout(@core.PROP_POS_TYPE, @spec.ENUMS_POS_TYPE_ABSOLUTE.to_double())
    .layout(@core.PROP_WIDTH, 0.0)
    .layout(@core.PROP_HEIGHT, 0.0)
    .flex_row()
    .layout(@core.PROP_JUSTIFY, @spec.ENUMS_JUSTIFY_CENTER.to_double())
    .items_center()
    .child(knob)
  let anchor = slider_bind_layout(anchor, () => ctl.anchor_layout(which))
  match which {
    Start => anchor.hidden(() => !range_only())
    End => anchor
  }
}

///|
/// Runs once: builds track › indicator › range and thumbs, then the
/// `children` slot.
pub fn Slider::view(props : SliderProps, cx : Scope) -> Element {
  let ctl : SliderCtl = {
    props,
    own: cx.graph.signal(None),
    pending: cx.graph.signal(None),
    cx,
    rail: None,
    track: None,
    drag: None,
    focused: None,
  }
  let disabled = () => props.disabled.get()
  let range_part = Element::new(cx)
    .layout(@core.PROP_POS_TYPE, @spec.ENUMS_POS_TYPE_ABSOLUTE.to_double())
    .style(() => props.range_class.get())
    .disabled(disabled)
  let indicator = Element::new(cx)
    .flex_1()
    .flex_row()
    .items_center()
    .layout(@core.PROP_POS_TYPE, @spec.ENUMS_POS_TYPE_RELATIVE.to_double())
    .style(() => props.indicator_class.get())
    .disabled(disabled)
    .on_layout(frame => ctl.rail = Some(frame))
    .child(slider_bind_layout(range_part, () => ctl.range_layout()))
    .child(Slider::thumb(ctl, cx, Start))
    .child(Slider::thumb(ctl, cx, End))
  let track = Element::new(cx)
    .flex_row()
    .items_center()
    .flex_1()
    .style(() => props.track_class.get())
    .disabled(disabled)
    .on_layout(frame => ctl.track = Some(frame))
    // Drags on the range part and the indicator inside come here too.
    .on_pan_sample(sample => ctl.pan(sample, None))
    .child(indicator)
  Element::new(cx)
  .role(@core.AX_ROLE_ADJUSTABLE)
  .optional_accessibility_label(props.accessibility_label)
  .disabled(disabled)
  .value(() => Some(Number(ctl.shown().end())))
  .range(() => ctl.ax_range(End))
  .accessibility_value_text(() => ctl.range().format(ctl.shown().end()))
  // VoiceOver's adjust gestures step the end thumb like the arrow keys.
  .accessibility_action("increment", () => ignore(ctl.nudge(End, "ArrowUp")))
  .accessibility_action("decrement", () => ignore(ctl.nudge(End, "ArrowDown")))
  .on_key_down(key => {
    let thumb = match ctl.focused {
      Some(Start) if ctl.current().is_range() => Start
      _ => End
    }
    // A horizontal slider runs from the right in a right-to-left layout:
    // ArrowLeft steps up.
    let key = match ctl.axis() {
      Horizontal => cx.directed(key)
      _ => key
    }
    ctl.nudge(thumb, key)
  })
  .child(track)
  .slot("children")
}

///|
pub fn Slider::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Slider::new())
}

///|
/// A structured slider value prop; `None` when unset or not one.
fn slider_value_prop(props : Props, name : String) -> Prop[SliderValue?] {
  props
  .json(name)
  .map(j => {
    match j {
      Some(j) =>
        match SliderValue::from_json(j) {
          Ok(v) => Some(v)
          Err(_) => None
        }
      None => None
    }
  })
}

///|
pub impl Component for Slider with fn spec() -> ComponentSpec {
  Slider::component_spec()
}

///|
pub impl Component for Slider with fn view(props : Props, cx : Scope) -> Element {
  Slider::view(
    {
      value: slider_value_prop(props, "value"),
      default_value: slider_value_prop(props, "default_value").map(v => {
        match v {
          Some(v) => v
          None => Single(0.0)
        }
      }),
      min: props.number_or_prop("min", 0.0),
      max: props.number_or_prop("max", 100.0),
      step: props.number_or_prop("step", 1.0),
      scale: props
      .text_prop("scale")
      .map(t => {
        match t {
          Some(t) => NumericScale::of_text(t)
          None => Linear
        }
      }),
      axis: props
      .text_prop("axis")
      .map(t => {
        match t {
          Some(t) => SliderAxis::of_text(t)
          None => Horizontal
        }
      }),
      disabled: props.bool("disabled"),
      accessibility_label: props.string_prop("accessibilityLabel"),
      start_accessibility_label: props.text_prop("start_accessibility_label"),
      track_class: props.style_id("track_class"),
      indicator_class: props.style_id("indicator_class"),
      range_class: props.style_id("range_class"),
      thumb_class: props.style_id("thumb_class"),
    },
    cx,
  )
}
