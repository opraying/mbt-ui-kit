///|
/// `TimeField`: a time of day edited a segment at a time (the hour, the
/// minute, the second, AM / PM), with no look of its own.
/// - **The editing rules** (`SegmentEditor`): one segment is selected; Up
/// Down step it and wrap within it (no carry into the next unit); Left
/// Right move between the segments; digits are typed with a two-digit
/// buffer that moves to the next segment once no further digit could fit
/// `a` / `p` set AM / PM; Backspace and Delete reset the segment.
/// - **The field** is one stop of the keyboard focus that takes the keys
/// the segments are its parts. A press on a segment selects it; on the
/// selected AM / PM it switches them.
/// - **The value** is `value` and `change(value)`, `"HH:MM"`
/// `"HH:MM:SS"` (24-hour, whatever the field shows), or the field's own
/// `default_value`. A value the app sets shows unless it is the
/// user's change coming back.
/// - **Parts**: each segment takes `segment_class` (`focus:` on the
/// selected one while the field has the focus, `disabled:` with the
/// field), each `:` between them `separator_class`.

///|
/// The smallest unit a time field edits.
#derive(Eq, Debug)
pub(all) enum TimePrecision {
  /// Hours and minutes, `09:30`.
  Minute
  /// Hours, minutes and seconds, `09:30:15`.
  Second
}

///|
/// `"second"` is `Second`, anything else `Minute`.
pub fn TimePrecision::of_text(text : String) -> TimePrecision {
  if text == "second" {
    Second
  } else {
    Minute
  }
}

///|
const TIME_PRECISION_TS : String = "\"minute\" | \"second\""

///|
/// How a time field counts the hours (the Unicode `hourCycle` values).
#derive(Eq, Debug)
pub(all) enum HourCycle {
  /// `00` to `23`.
  H23
  /// `12` to `11`, with an AM / PM segment.
  H12
}

///|
/// `"h12"` is `H12`, anything else `H23`.
pub fn HourCycle::of_text(text : String) -> HourCycle {
  if text == "h12" {
    H12
  } else {
    H23
  }
}

///|
const HOUR_CYCLE_TS : String = "\"h23\" | \"h12\""

///|
/// One segment of a time field.
#derive(Eq, Debug)
pub(all) enum TimeSegment {
  Hour
  Minute
  Second
  /// AM or PM, with `H12`.
  Period
}

///|
/// The segment's name in `render_segment`'s entry: `"hour"`, `"minute"`,
/// `"second"`, `"period"`.
pub fn TimeSegment::name(self : TimeSegment) -> String {
  match self {
    Hour => "hour"
    Minute => "minute"
    Second => "second"
    Period => "period"
  }
}

///|
/// What `render_segment` draws a segment from: which segment, its value (the hour on the
/// field's clock, the minute, the second; `0` AM, `1` PM) and its label.
const TIME_FIELD_SEGMENT_TS_DECL : String = "export type TimeFieldSegmentEntry = { segment: \"hour\" | \"minute\" | \"second\" | \"period\"; value: number; label: string };"

///|
/// A time of day.
#derive(Eq, Compare, Hash, Debug)
pub(all) struct TimeOfDay {
  hour : Int32
  minute : Int32
  second : Int32
}

///|
pub fn TimeOfDay::midnight() -> TimeOfDay {
  { hour: 0, minute: 0, second: 0, }
}

///|
/// A valid time, else `None`.
pub fn TimeOfDay::new(
  hour : Int32,
  minute : Int32,
  second : Int32,
) -> TimeOfDay? {
  if hour < 0 ||
    hour > 23 ||
    minute < 0 ||
    minute > 59 ||
    second < 0 ||
    second > 59 {
    return None
  }
  Some({ hour, minute, second, })
}

///|
fn time_pad2(n : Int32) -> String {
  if n < 10 {
    "0\{n}"
  } else {
    "\{n}"
  }
}

///|
fn time_parse_int(text : StringView) -> Int32? {
  if text.length() == 0 {
    return None
  }
  let mut acc = 0
  for c in text {
    let code = c.to_int()
    if code < 48 || code > 57 {
      return None
    }
    acc = acc * 10 + (code - 48)
  }
  Some(acc)
}

///|
/// `"HH:MM"` or `"HH:MM:SS"` (24-hour), else `None`.
pub fn TimeOfDay::parse(text : String) -> TimeOfDay? {
  let s = text.trim(chars=" ")
  let len = s.length()
  if len != 5 && len != 8 {
    return None
  }
  if s.code_unit_at(2) != ':' {
    return None
  }
  if len == 8 && s.code_unit_at(5) != ':' {
    return None
  }
  let h = time_parse_int(s.clamped_view(end=2))
  let m = time_parse_int(s.clamped_view(start=3, end=5))
  let sec = if len == 8 {
    time_parse_int(s.clamped_view(start=6))
  } else {
    Some(0)
  }
  match (h, m, sec) {
    (Some(h), Some(m), Some(sec)) => TimeOfDay::new(h, m, sec)
    _ => None
  }
}

///|
/// Without the parts finer than `precision`.
pub fn TimeOfDay::truncate(
  self : TimeOfDay,
  precision : TimePrecision,
) -> TimeOfDay {
  match precision {
    Minute => { ..self, second: 0, }
    Second => self
  }
}

///|
/// `"HH:MM"`, with the seconds at `Second` (what the guest gets).
pub fn TimeOfDay::text(self : TimeOfDay, precision : TimePrecision) -> String {
  match precision {
    Minute => "\{time_pad2(self.hour)}:\{time_pad2(self.minute)}"
    Second =>
      "\{time_pad2(self.hour)}:\{time_pad2(self.minute)}:\{time_pad2(self.second)}"
  }
}

///|
/// The time as the field shows it: 24-hour, or `09:30 AM` on `H12`.
pub fn TimeOfDay::shown(
  self : TimeOfDay,
  precision : TimePrecision,
  cycle : HourCycle,
) -> String {
  match cycle {
    H23 => self.text(precision)
    H12 => {
      let clock = { ..self, hour: (self.hour + 11) % 12 + 1, }
      let period = if self.hour < 12 { "AM" } else { "PM" }
      "\{clock.text(precision)} \{period}"
    }
  }
}

///|
/// `"HH:MM"`, or `"HH:MM:SS"` when it has seconds.
pub fn TimeOfDay::to_string(self : TimeOfDay) -> String {
  self.text(if self.second == 0 { Minute } else { Second })
}

///|
/// The editing rules of a time field
/// apart from the focus. Edits make a new editor (`edit`).
#derive(Eq, Debug)
pub struct SegmentEditor {
  mut time : TimeOfDay
  mut precision : TimePrecision
  mut hour_cycle : HourCycle
  mut segment : TimeSegment
  /// The first digit typed into the selected segment, awaiting a second.
  mut pending : Int32?
}

///|
pub fn SegmentEditor::new(
  time : TimeOfDay,
  precision : TimePrecision,
  hour_cycle : HourCycle,
) -> SegmentEditor {
  {
    time: time.truncate(precision),
    precision,
    hour_cycle,
    segment: Hour,
    pending: None,
  }
}

///|
pub fn SegmentEditor::time(self : SegmentEditor) -> TimeOfDay {
  self.time
}

///|
pub fn SegmentEditor::segment(self : SegmentEditor) -> TimeSegment {
  self.segment
}

///|
/// A copy to edit.
fn SegmentEditor::copy(self : SegmentEditor) -> SegmentEditor {
  { ..self, }
}

///|
/// The segments shown, in reading order.
pub fn SegmentEditor::segments(self : SegmentEditor) -> Array[TimeSegment] {
  match (self.precision, self.hour_cycle) {
    (Minute, H23) => [Hour, Minute]
    (Second, H23) => [Hour, Minute, Second]
    (Minute, H12) => [Hour, Minute, Period]
    (Second, H12) => [Hour, Minute, Second, Period]
  }
}

///|
/// The range a segment's shown value takes, inclusive.
fn SegmentEditor::bounds(
  self : SegmentEditor,
  segment : TimeSegment,
) -> (Int32, Int32) {
  match (segment, self.hour_cycle) {
    (Hour, H23) => (0, 23)
    (Hour, H12) => (1, 12)
    (Minute, _) | (Second, _) => (0, 59)
    (Period, _) => (0, 1)
  }
}

///|
/// A segment's shown value: the hour on the cycle, `0` AM and `1` PM.
pub fn SegmentEditor::value(
  self : SegmentEditor,
  segment : TimeSegment,
) -> Int32 {
  let hour = self.time.hour
  match (segment, self.hour_cycle) {
    (Hour, H23) => hour
    (Hour, H12) => (hour + 11) % 12 + 1
    (Minute, _) => self.time.minute
    (Second, _) => self.time.second
    (Period, _) => hour / 12
  }
}

///|
/// What a segment shows: two digits, or `AM` / `PM`.
pub fn SegmentEditor::label(
  self : SegmentEditor,
  segment : TimeSegment,
) -> String {
  match segment {
    Period => if self.value(segment) == 0 { "AM" } else { "PM" }
    _ => time_pad2(self.value(segment))
  }
}

///|
fn SegmentEditor::with_value(
  self : SegmentEditor,
  segment : TimeSegment,
  value : Int32,
) -> TimeOfDay {
  let time = self.time
  let pm_offset = time.hour / 12 * 12
  match (segment, self.hour_cycle) {
    (Hour, H23) => { ..time, hour: value, }
    // 12 AM is midnight and 12 PM is noon.
    (Hour, H12) => { ..time, hour: value % 12 + pm_offset, }
    (Minute, _) => { ..time, minute: value, }
    (Second, _) => { ..time, second: value, }
    (Period, _) => { ..time, hour: time.hour % 12 + value * 12, }
  }
}

///|
pub fn SegmentEditor::set_format(
  self : SegmentEditor,
  precision : TimePrecision,
  hour_cycle : HourCycle,
) -> Unit {
  self.precision = precision
  self.hour_cycle = hour_cycle
  self.time = self.time.truncate(precision)
  if !self.segments().contains(self.segment) {
    self.segment = Hour
  }
  self.pending = None
}

///|
/// Shows `time`; a half-typed segment stays when it is the same.
pub fn SegmentEditor::set_time(self : SegmentEditor, time : TimeOfDay) -> Bool {
  let time = time.truncate(self.precision)
  if self.time == time {
    return false
  }
  self.time = time
  self.pending = None
  true
}

///|
pub fn SegmentEditor::select_segment(
  self : SegmentEditor,
  segment : TimeSegment,
) -> Bool {
  if !self.segments().contains(segment) {
    return false
  }
  self.segment = segment
  self.pending = None
  true
}

///|
/// Moves the selection by `offset`; `false` at either end.
pub fn SegmentEditor::move_segment(
  self : SegmentEditor,
  offset : Int32,
) -> Bool {
  let segments = self.segments()
  let at = match segments.search(self.segment) {
    Some(i) => i
    None => 0
  }
  let next = at + offset
  if next < 0 || next >= segments.length() {
    return false
  }
  self.select_segment(segments[next])
}

///|
fn SegmentEditor::replace_segment(self : SegmentEditor, value : Int32) -> Bool {
  let time = self.with_value(self.segment, value)
  let changed = time != self.time
  self.time = time
  changed
}

///|
/// Steps the selected segment by `delta`, wrapping within it.
pub fn SegmentEditor::step(self : SegmentEditor, delta : Int32) -> Bool {
  self.pending = None
  let (lo, hi) = self.bounds(self.segment)
  let span = hi - lo + 1
  let v = ((self.value(self.segment) - lo + delta) % span + span) % span
  self.replace_segment(v + lo)
}

///|
/// A digit typed into the selected segment.
pub fn SegmentEditor::input_digit(self : SegmentEditor, digit : Int32) -> Bool {
  if self.segment == Period {
    return false
  }
  let (lo, hi) = self.bounds(self.segment)
  let first = self.pending
  self.pending = None
  let (value, complete) = match first {
    Some(first) if first * 10 + digit >= lo && first * 10 + digit <= hi =>
      (first * 10 + digit, true)
    // The two digits make no valid value: the new one starts over.
    _ => (digit, digit * 10 > hi)
  }
  if !complete {
    self.pending = Some(digit)
  }
  let changed = self.replace_segment(value)
  if complete {
    ignore(self.move_segment(1))
  }
  changed
}

///|
/// `a` or `p` typed into the AM / PM segment.
pub fn SegmentEditor::input_period(self : SegmentEditor, pm : Bool) -> Bool {
  if self.segment != Period {
    return false
  }
  self.replace_segment(if pm { 1 } else { 0 })
}

///|
/// Resets the selected segment: zero, or `12` / AM on a 12-hour clock.
pub fn SegmentEditor::clear_segment(self : SegmentEditor) -> Bool {
  self.pending = None
  self.replace_segment(0)
}

///|
/// What a time field takes: the props of a `TimeField`, or those a
/// `DatePicker` passes on.
pub(all) struct TimeFieldConfig {
  precision : Prop[TimePrecision]
  hour_cycle : Prop[HourCycle]
  disabled : Prop[Bool]
  accessibility_label : Prop[String?]
  /// Each segment: `focus:` on the selected one while the field has the
  /// focus, `disabled:` with the field.
  segment_class : Prop[Int32]
  /// Each `:` between the numbers.
  separator_class : Prop[Int32]
  /// The app set `render_segment`: each segment shows the app's render of
  /// its entry (`TimeFieldSegmentEntry`) instead of its label.
  render_segment : Prop[Bool]
}

///|
pub fn TimeFieldConfig::default() -> TimeFieldConfig {
  {
    precision: Prop::value(Minute),
    hour_cycle: Prop::value(H23),
    disabled: Prop::value(false),
    accessibility_label: Prop::value(None),
    segment_class: Prop::value(NO_STYLE),
    separator_class: Prop::value(NO_STYLE),
    render_segment: Prop::value(false),
  }
}

///|
/// How many reported times the field waits to see come back as `value`.
const TIME_FIELD_ECHOES : Int32 = 16

///|
fn time_digit_key(key : String) -> Int32? {
  if key.length() != 1 {
    return None
  }
  let c = key.code_unit_at(0).to_int()
  if c >= 48 && c <= 57 {
    Some(c - 48)
  } else {
    None
  }
}

///|
/// Makes `field` a time field: one stop of the
/// keyboard focus taking the keys, its segments and separators as its
/// children, showing `time` (tracked: the app's) and reporting the user's
/// edits to `changed`.
pub fn time_field_into(
  field : Element,
  cx : Scope,
  config : TimeFieldConfig,
  time : () -> TimeOfDay,
  changed : (TimeOfDay) -> Unit,
) -> Element {
  let g = cx.graph
  let editor = g.signal(
    SegmentEditor::new(
      g.untrack(time),
      config.precision.peek(),
      config.hour_cycle.peek(),
    ),
  )
  let focused = g.signal(false)
  // The times reported, oldest first, until they come back as `time`.
  let echoes : Array[TimeOfDay] = []
  ignore(
    g.render_effect(() => {
      let precision = config.precision.get()
      let cycle = config.hour_cycle.get()
      g.untrack(() => {
        let e = editor.peek().copy()
        e.set_format(precision, cycle)
        ignore(editor.set(e))
      })
    }),
  )
  // A time the app sets shows unless it is the user's own coming back.
  ignore(
    g.render_effect(() => {
      let t = time()
      g.untrack(() => {
        match echoes.search(t) {
          Some(at) => {
            for _ in 0..<=at {
              ignore(echoes.remove(0))
            }
            return
          }
          None => echoes.clear()
        }
        let e = editor.peek().copy()
        if e.set_time(t) {
          ignore(editor.set(e))
        }
      })
    }),
  )
  // Applies an edit, reporting it when it changed the time.
  let edit = (f : (SegmentEditor) -> Bool) => {
    if config.disabled.peek() {
      return false
    }
    let e = editor.peek().copy()
    let did = f(e)
    ignore(editor.set(e))
    if did {
      if echoes.length() == TIME_FIELD_ECHOES {
        ignore(echoes.remove(0))
      }
      echoes.push(e.time)
      changed(e.time)
    }
    true
  }
  // Whether the selected segment is the last one (`last`) or the first.
  let at_end = (last : Bool) => {
    let e = editor.peek()
    let segments = e.segments()
    let edge = if last { segments.last() } else { segments.get(0) }
    edge == Some(e.segment)
  }
  let custom = () => config.render_segment.get()
  let segment_part = (segment : TimeSegment) => {
    // What the segment shows, apart from its state: a move between the
    // segments or the focus does not render it again.
    let entry = g.memo(() => {
      let e = editor.get()
      (e.value(segment), e.label(segment))
    })
    Element::new(cx)
    .focusable(() => false)
    .style(() => config.segment_class.get())
    .disabled(() => config.disabled.get())
    .highlighted(() => focused.get() && editor.get().segment == segment)
    .text(() => if custom() { "" } else { entry.get().1 })
    .render_child(
      cx,
      prop="render_segment",
      key="segment-\{segment.name()}",
      on=custom,
      value=() => {
        let (value, label) = entry.get()
        {
          "segment": Json::string(segment.name()),
          "value": Json::number(value.to_double()),
          "label": Json::string(label),
        }
      },
    )
    .on_press(() => {
      if config.disabled.peek() {
        return
      }
      let e = editor.peek()
      if focused.peek() && e.segment == segment && segment == Period {
        ignore(edit(e => e.input_period(e.value(Period) == 0)))
      } else {
        let e = e.copy()
        ignore(e.select_segment(segment))
        ignore(editor.set(e))
      }
      field.take_focus()
    })
  }
  ignore(
    field
    .optional_accessibility_label(config.accessibility_label)
    .disabled(() => config.disabled.get())
    .focusable(() => !config.disabled.get())
    .value(() => {
      let e = editor.get()
      Some(String(e.time.shown(e.precision, e.hour_cycle)))
    })
    .on_focus(() => ignore(focused.set(true)))
    .on_blur(() => ignore(focused.set(false)))
    // Steps and segment moves repeat while held.
    .on_key("up", () => ignore(edit(e => e.step(1))), when_=Always)
    .on_key("down", () => ignore(edit(e => e.step(-1))), when_=Always)
    .on_key(
      "left",
      () => ignore(edit(e => e.move_segment(-1) && false)),
      when_=Always,
    )
    .on_key(
      "right",
      () => ignore(edit(e => e.move_segment(1) && false)),
      when_=Always,
    )
    // Tab walks the segments and leaves the field from the last one
    // (Shift+Tab from the first): unbound there, so the focus moves on.
    .on_key(
      "tab",
      () => ignore(edit(e => e.move_segment(1) && false)),
      when_=Always,
      repeat=false,
      active=() => !at_end(true),
    )
    .on_key(
      "shift+tab",
      () => ignore(edit(e => e.move_segment(-1) && false)),
      when_=Always,
      repeat=false,
      active=() => !at_end(false),
    )
    .on_key_down(key => {
      if config.disabled.peek() {
        return false
      }
      match time_digit_key(key) {
        Some(d) => edit(e => e.input_digit(d))
        None =>
          match key {
            "Backspace" | "Delete" => edit(e => e.clear_segment())
            "a" | "A" | "p" | "P" =>
              edit(e => e.input_period(key == "p" || key == "P"))
            _ => false
          }
      }
    }),
  )
  // The segments change with the precision and the hour cycle only: an
  // edit updates their texts, it makes no parts.
  let segments = field.region()
  let list = g.memo(() => editor.get().segments())
  ignore(
    g.render_effect(() => {
      let list = list.get()
      g.untrack(() => {
        let out : Array[Element] = []
        for i, segment in list {
          if i > 0 && segment != Period {
            out.push(
              Element::new(cx)
              .focusable(() => false)
              .style(() => config.separator_class.get())
              .disabled(() => config.disabled.get())
              .text(() => ":"),
            )
          }
          out.push(segment_part(segment))
        }
        segments.set(out)
      })
    }),
  )
  field
}

///|
pub(all) struct TimeFieldProps {
  /// The app's time (controlled) when `Some`; `None` keeps the field's own.
  value : Prop[TimeOfDay?]
  /// The time at first, while `value` is not set.
  default_value : Prop[TimeOfDay]
  config : TimeFieldConfig
}

///|
pub fn TimeFieldProps::default() -> TimeFieldProps {
  {
    value: Prop::value(None),
    default_value: Prop::value(TimeOfDay::midnight()),
    config: TimeFieldConfig::default(),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum TimeFieldEvent {
  /// The user changed the time.
  Change(TimeOfDay)
}

///|
pub fn TimeFieldEvent::name(self : TimeFieldEvent) -> String {
  match self {
    Change(_) => "change"
  }
}

///|
pub fn TimeFieldEvent::emitted(self : TimeFieldEvent) -> EmittedEvent {
  match self {
    Change(t) => EmittedEvent::change_string(t.to_string())
  }
}

///|
pub(all) struct TimeField {
  mark : Unit
}

///|
pub fn TimeField::new() -> TimeField {
  { mark: (), }
}

///|
/// The spec props of a time field (`TimeFieldConfig`) besides its
/// precision and `disabled`; `label` names its accessibility label.
fn time_field_config_specs(label~ : String) -> Array[PropSpec] {
  [
    PropSpec::value(
      "hour_cycle",
      optional=true,
      ty=Structured(ts=HOUR_CYCLE_TS),
    ),
    PropSpec::value(label, optional=true, ty=Text),
    PropSpec::value("segment_class", optional=true, ty=StyleClass),
    PropSpec::value("separator_class", optional=true, ty=StyleClass),
    PropSpec::renderer("render_segment", ts="TimeFieldSegmentEntry"),
  ]
}

///|
pub fn TimeField::component_spec() -> ComponentSpec {
  {
    name: "element::TimeField",
    js_name: "TimeField",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("default_value", optional=true, ty=Text),
      PropSpec::value(
        "precision",
        optional=true,
        ty=Structured(ts=TIME_PRECISION_TS),
      ),
      PropSpec::value("disabled", optional=true, ty=Bool),
      ..time_field_config_specs(label="accessibilityLabel"),
    ],
    events: [EventSpec::new("change", payload=Text)],
  }
}

///|
/// Runs once: the field's own time (from `default_value`) and its parts.
pub fn TimeField::view(props : TimeFieldProps, cx : Scope) -> Element {
  let own = cx.graph.signal(props.default_value.peek())
  let time = () => {
    match props.value.get() {
      Some(t) => t
      None => own.get()
    }
  }
  let changed = (t : TimeOfDay) => {
    if props.value.peek() is None {
      ignore(own.set(t))
    }
    cx.emit_event(TimeFieldEvent::Change(t).emitted())
  }
  time_field_into(
    Element::new(cx).role(@core.AX_ROLE_TEXT).flex_row(),
    cx,
    props.config,
    time,
    changed,
  )
}

///|
/// A time prop: `None` when unset or not a time.
fn time_prop(props : Props, name : String) -> Prop[TimeOfDay?] {
  props
  .text_prop(name)
  .map(t => {
    match t {
      Some(t) => TimeOfDay::parse(t)
      None => None
    }
  })
}

///|
/// The time field props of a component's held props.
fn time_field_config_of(
  props : Props,
  precision~ : Prop[TimePrecision],
  label~ : String,
) -> TimeFieldConfig {
  {
    precision,
    hour_cycle: props
    .text_prop("hour_cycle")
    .map(t => HourCycle::of_text(t.unwrap_or(""))),
    disabled: props.bool("disabled"),
    accessibility_label: props.string_prop(label),
    segment_class: props.style_id("segment_class"),
    separator_class: props.style_id("separator_class"),
    render_segment: props.bool("render_segment"),
  }
}

///|
pub fn TimeField::register(reg : Registry) -> Result[Unit, String] {
  reg.register(TimeField::new())
}

///|
pub impl Component for TimeField with fn spec() -> ComponentSpec {
  TimeField::component_spec()
}

///|
pub impl Component for TimeField with fn view(props : Props, cx : Scope) -> Element {
  TimeField::view(
    {
      value: time_prop(props, "value"),
      default_value: time_prop(props, "default_value").map(t => {
        t.unwrap_or(TimeOfDay::midnight())
      }),
      config: time_field_config_of(
        props,
        precision=props
          .text_prop("precision")
          .map(t => TimePrecision::of_text(t.unwrap_or(""))),
        label="accessibilityLabel",
      ),
    },
    cx,
  )
}
