///|
/// `DatePicker`: a date, a range of dates or a date and time picked from a
/// calendar in a popup at the app's `trigger`, with no look of its own.
/// - **The value** is a `DateTime`: a date or a date and time, with `range`
/// a start and an end (JSON: `"2026-10-28"`, `"2026-10-28T09:30"`
/// `[start, end]`, `null`). `value` controls it, else the picker keeps its
/// own from `default_value`; `change(value)` reports the user's edits
/// dates without `time_precision`, dates and times with it.
/// - **The trigger** is the app's `trigger` slot in a part that is a
/// `combobox` for screen readers (expanded while open, its value the
/// value in `date_format`) and a stop of the keyboard focus: a press
/// Return opens and closes the popup, Delete and Backspace clear the
/// value while it is closed.
/// - **The popup** (a `Popup` overlay at the trigger) holds the presets
/// beside the calendar (`CalendarGrid`, every grid prop of `Calendar`
/// passes on) and, with `time_precision` and no `range`, a time field
/// under it. Opening puts the keyboard on the calendar's days. Picking a
/// complete date sets the value and closes the popup; while it edits the
/// time it stays open, and a press on the selected day again closes it.
/// A preset sets its value and closes. Escape and a press outside close
/// it (`dismiss`), and the keyboard goes back to the trigger unless the
/// press was outside.
/// - **`cleanable`**: a clear button (the `clear_button` slot), a sibling
/// the trigger while there is a value, clears it
/// (`change(null)`).

///|
/// A date and the time of day on it.
#derive(Eq, Compare, Hash, Debug)
pub(all) struct DateAt {
  date : CalDate
  time : TimeOfDay
}

///|
/// A date picker's value: a date and time, or a range's start and end
/// (either `None` while unset).
#derive(Eq, Debug)
pub(all) enum DateTime {
  Single(DateAt?)
  Range(DateAt?, DateAt?)
}

///|
const DATE_PICKER_VALUE_TS : String = "string | [string | null, string | null] | null"

///|
const DATE_PRESETS_TS : String = "{ label: string; value: string | [string | null, string | null] | null }[]"

///|
/// The single date and time, or a range's start.
pub fn DateTime::start(self : DateTime) -> DateAt? {
  match self {
    Single(v) | Range(v, _) => v
  }
}

///|
/// A range's end.
pub fn DateTime::end(self : DateTime) -> DateAt? {
  match self {
    Range(_, v) => v
    Single(_) => None
  }
}

///|
/// The dates of this value.
pub fn DateTime::date(self : DateTime) -> CalendarDate {
  let day = (v : DateAt?) => v.map(v => v.date)
  match self {
    Single(v) => Single(day(v))
    Range(a, b) => Range(day(a), day(b))
  }
}

///|
/// `date` at the times `start` and `end`.
pub fn DateTime::of(
  date : CalendarDate,
  start : TimeOfDay,
  end : TimeOfDay,
) -> DateTime {
  let at = (d : CalDate?, t : TimeOfDay) => d.map(d => { date: d, time: t, })
  match date {
    Single(d) => Single(at(d, start))
    Range(a, b) => Range(at(a, start), at(b, end))
  }
}

///|
/// `fmt` with `%Y`, `%m`, `%d`, `%H`, `%I`, `%M`, `%S`, `%p` and `%%`
/// replaced (the `chrono` fields a date picker uses).
pub fn DateAt::format(self : DateAt, fmt : String) -> String {
  let out = StringBuilder()
  let mut escape = false
  for c in fmt {
    if !escape {
      if c == '%' {
        escape = true
      } else {
        out.write_char(c)
      }
      continue
    }
    escape = false
    let d = self.date
    let t = self.time
    match c {
      'Y' => out.write_string(d.year.to_string())
      'm' => out.write_string(time_pad2(d.month))
      'd' => out.write_string(time_pad2(d.day))
      'H' => out.write_string(time_pad2(t.hour))
      'I' => out.write_string(time_pad2((t.hour + 11) % 12 + 1))
      'M' => out.write_string(time_pad2(t.minute))
      'S' => out.write_string(time_pad2(t.second))
      'p' => out.write_string(if t.hour < 12 { "AM" } else { "PM" })
      '%' => out.write_char('%')
      _ => {
        out.write_char('%')
        out.write_char(c)
      }
    }
  }
  out.to_string()
}

///|
/// A complete value in `fmt`, a range's ends joined by ` - `.
pub fn DateTime::format(self : DateTime, fmt : String) -> String? {
  match self {
    Single(Some(v)) => Some(v.format(fmt))
    Range(Some(a), Some(b)) => Some("\{a.format(fmt)} - \{b.format(fmt)}")
    _ => None
  }
}

///|
/// An ISO date, or a date and time (`2026-10-28T09:30[:15]`, a space for
/// the `T` too): `None` for neither.
pub fn DateAt::parse(text : String) -> DateAt? {
  let text = text.trim(chars=" ").to_owned()
  let mut split = -1
  for i, c in text {
    if c == 'T' || c == ' ' {
      split = i
      break
    }
  }
  if split < 0 {
    return CalDate::parse(text).map(d => {
      date: d,
      time: TimeOfDay::midnight(),
    })
  }
  let date = CalDate::parse(text.clamped_view(end=split).to_owned())
  let time = TimeOfDay::parse(text.clamped_view(start=split + 1).to_owned())
  match (date, time) {
    (Some(date), Some(time)) => Some({ date, time, })
    _ => None
  }
}

///|
/// `self` as the guest gets it: an ISO date, or with `precision` a date
/// and time.
pub fn DateAt::text(self : DateAt, precision : TimePrecision?) -> String {
  match precision {
    None => self.date.iso()
    Some(p) => "\{self.date.iso()}T\{self.time.text(p)}"
  }
}

///|
fn date_at_of_json(j : Json) -> Result[DateAt?, String] {
  match j {
    Null => Ok(None)
    String(s) =>
      match DateAt::parse(s) {
        Some(v) => Ok(Some(v))
        None =>
          Err(
            "expected an ISO date (`2026-10-28`), a date and time (`2026-10-28T09:30`) or null",
          )
      }
    _ =>
      Err(
        "expected an ISO date (`2026-10-28`), a date and time (`2026-10-28T09:30`) or null",
      )
  }
}

///|
/// The value the guest passes: a string, `[start, end]` or `null`.
pub fn DateTime::from_json(j : Json) -> Result[DateTime, String] {
  match j {
    [a, b] =>
      match (date_at_of_json(a), date_at_of_json(b)) {
        (Ok(a), Ok(b)) => Ok(Range(a, b))
        (Err(e), _) | (_, Err(e)) => Err(e)
      }
    Array(_) => Err("expected `[start, end]`")
    j => date_at_of_json(j).map(v => Single(v))
  }
}

///|
/// The value as the guest gets it, its times at `precision` (dates alone
/// without one).
pub fn DateTime::to_json(self : DateTime, precision : TimePrecision?) -> Json {
  let one = (v : DateAt?) => {
    match v {
      Some(v) => Json::string(v.text(precision))
      None => Json::null()
    }
  }
  match self {
    Single(v) => one(v)
    Range(a, b) => [one(a), one(b)]
  }
}

///|
/// The value as given: its times to the second when any is not midnight.
pub fn DateTime::to_json_as_given(self : DateTime) -> Json {
  let timed = (v : DateAt?) => v is Some(v) && v.time != TimeOfDay::midnight()
  self.to_json(
    if timed(self.start()) || timed(self.end()) {
      Some(Second)
    } else {
      None
    },
  )
}

///|
/// A preset of a date picker's popup: a button that sets the value.
#derive(Eq, Debug)
pub(all) struct DatePreset {
  label : String
  value : DateTime
}

///|
fn date_presets_of_json(j : Json) -> Result[Array[DatePreset], String] {
  guard j is Array(items) else { return Err("expected presets") }
  let out = []
  for item in items {
    match item {
      { "label": String(label), "value": value, .. } =>
        match DateTime::from_json(value) {
          Ok(value) => out.push(DatePreset::{ label, value, })
          Err(e) => return Err(e)
        }
      _ => return Err("expected `{ label, value }`")
    }
  }
  Ok(out)
}

///|
/// The format screen readers hear the value in by default.
fn date_picker_display_format(
  precision : TimePrecision?,
  cycle : HourCycle,
) -> String {
  match (precision, cycle) {
    (None, _) => "%Y/%m/%d"
    (Some(Minute), H23) => "%Y/%m/%d %H:%M"
    (Some(Second), H23) => "%Y/%m/%d %H:%M:%S"
    (Some(Minute), H12) => "%Y/%m/%d %I:%M %p"
    (Some(Second), H12) => "%Y/%m/%d %I:%M:%S %p"
  }
}

///|
pub(all) struct DatePickerProps {
  /// The app's value (controlled) when `Some`; `None` keeps the picker's
  /// own, from `default_value`.
  value : Prop[DateTime?]
  default_value : Prop[DateTime]
  range : Prop[Bool]
  open : Prop[Bool?]
  default_open : Prop[Bool]
  disabled : Prop[Bool]
  accessibility_label : Prop[String?]
  /// How screen readers hear the value (default `%Y/%m/%d` and the time at
  /// `time_precision`).
  date_format : Prop[String?]
  /// Edit the time of day too, down to this: a time field under the
  /// calendar of a single date.
  time_precision : Prop[TimePrecision?]
  hour_cycle : Prop[HourCycle]
  /// The time a date gets before the user sets one (default `00:00`).
  default_time : Prop[TimeOfDay?]
  cleanable : Prop[Bool]
  presets : Prop[Array[DatePreset]]
  placement : Prop[String?]
  align : Prop[String?]
  offset : Prop[Double?]
  margin : Prop[Double?]
  popup_class : Prop[Int32]
  backdrop_class : Prop[Int32]
  /// The popup's content: the presets beside the calendar and the time.
  content_class : Prop[Int32]
  presets_class : Prop[Int32]
  preset_class : Prop[Int32]
  calendar_class : Prop[Int32]
  /// The time's row: the `time_label` slot at the start, the field at the
  /// end.
  time_class : Prop[Int32]
  time_field_class : Prop[Int32]
  time_accessibility_label : Prop[String?]
  segment_class : Prop[Int32]
  separator_class : Prop[Int32]
  /// The app set `render_segment` (the time field's segments).
  render_segment : Prop[Bool]
  clear_button_class : Prop[Int32]
  clear_button_accessibility_label : Prop[String?]
  calendar : CalendarConfig
}

///|
pub fn DatePickerProps::default() -> DatePickerProps {
  {
    value: Prop::value(None),
    default_value: Prop::value(Single(None)),
    range: Prop::value(false),
    open: Prop::value(None),
    default_open: Prop::value(false),
    disabled: Prop::value(false),
    accessibility_label: Prop::value(None),
    date_format: Prop::value(None),
    time_precision: Prop::value(None),
    hour_cycle: Prop::value(H23),
    default_time: Prop::value(None),
    cleanable: Prop::value(false),
    presets: Prop::value([]),
    placement: Prop::value(None),
    align: Prop::value(None),
    offset: Prop::value(None),
    margin: Prop::value(None),
    popup_class: Prop::value(NO_STYLE),
    backdrop_class: Prop::value(NO_STYLE),
    content_class: Prop::value(NO_STYLE),
    presets_class: Prop::value(NO_STYLE),
    preset_class: Prop::value(NO_STYLE),
    calendar_class: Prop::value(NO_STYLE),
    time_class: Prop::value(NO_STYLE),
    time_field_class: Prop::value(NO_STYLE),
    time_accessibility_label: Prop::value(None),
    segment_class: Prop::value(NO_STYLE),
    separator_class: Prop::value(NO_STYLE),
    render_segment: Prop::value(false),
    clear_button_class: Prop::value(NO_STYLE),
    clear_button_accessibility_label: Prop::value(None),
    calendar: CalendarConfig::default(),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum DatePickerEvent {
  /// The user changed the value, its times at the precision.
  Change(DateTime, TimePrecision?)
}

///|
pub fn DatePickerEvent::emitted(self : DatePickerEvent) -> EmittedEvent {
  match self {
    Change(v, p) => EmittedEvent::named_json("change", v.to_json(p))
  }
}

///|
pub(all) struct DatePicker {
  mark : Unit
}

///|
pub fn DatePicker::new() -> DatePicker {
  { mark: (), }
}

///|
pub fn DatePicker::component_spec() -> ComponentSpec {
  let value = Structured(ts=DATE_PICKER_VALUE_TS)
  let props = [
    PropSpec::value("value", optional=true, ty=value),
    PropSpec::value("default_value", optional=true, ty=value),
    PropSpec::value("range", optional=true, ty=Bool),
    PropSpec::value("open", optional=true, ty=Bool),
    PropSpec::value("default_open", optional=true, ty=Bool),
    PropSpec::value("disabled", optional=true, ty=Bool),
    PropSpec::value("accessibilityLabel", optional=true, ty=Text),
    PropSpec::value("date_format", optional=true, ty=Text),
    PropSpec::value(
      "time_precision",
      optional=true,
      ty=Structured(ts=TIME_PRECISION_TS),
    ),
    PropSpec::value("default_time", optional=true, ty=Text),
    PropSpec::value("cleanable", optional=true, ty=Bool),
    PropSpec::value("presets", optional=true, ty=Structured(ts=DATE_PRESETS_TS)),
    ..overlay_place_props("bottom"),
    PropSpec::value("popup_class", optional=true, ty=StyleClass),
    PropSpec::value("backdrop_class", optional=true, ty=StyleClass),
    PropSpec::value("content_class", optional=true, ty=StyleClass),
    PropSpec::value("presets_class", optional=true, ty=StyleClass),
    PropSpec::value("preset_class", optional=true, ty=StyleClass),
    PropSpec::value("calendar_class", optional=true, ty=StyleClass),
    PropSpec::value("time_class", optional=true, ty=StyleClass),
    PropSpec::value("time_field_class", optional=true, ty=StyleClass),
    ..time_field_config_specs(label="time_accessibility_label"),
    PropSpec::value("clear_button_class", optional=true, ty=StyleClass),
    PropSpec::value("clear_button_accessibility_label", optional=true, ty=Text),
    PropSpec::slot("trigger"),
    PropSpec::slot("time_label"),
    PropSpec::slot("clear_button"),
  ]
  props.append(calendar_config_specs())
  {
    name: "element::DatePicker",
    js_name: "DatePicker",
    props,
    events: [EventSpec::new("change", payload=value), ..overlay_events()],
  }
}

///|
/// Runs once: the picker's own value and open state, the trigger, the
/// clear button and the popup with its calendar, presets and time field.
pub fn DatePicker::view(props : DatePickerProps, cx : Scope) -> Element {
  let g = cx.graph
  let open = OpenState::new(cx, props.open, props.default_open)
  let own = g.signal(props.default_value.peek())
  let current = g.memo(() => {
    match props.value.get() {
      Some(v) => v
      None => own.get()
    }
  })
  let default_time = () => {
    match props.default_time.get() {
      Some(t) => t
      None => TimeOfDay::midnight()
    }
  }
  // The times of the start and end, as the user left them: the value's
  // own, else the default. A time the user set that the value does not
  // hold (no day picked yet, or the app keeps its value) shows until the
  // value changes: derived, not copied by an effect.
  let edited : @reactive.Signal[(DateTime, TimeOfDay, TimeOfDay)?] = g.signal(
    None,
  )
  let times = g.memo(() => {
    let v = current.get()
    match edited.get() {
      Some((at, start, end)) if at == v => return (start, end)
      _ => ()
    }
    let start = match v.start() {
      Some(v) => v.time
      None => default_time()
    }
    let end = match v.end() {
      Some(v) => v.time
      None => start
    }
    (start, end)
  })
  let set_times = (start : TimeOfDay, end : TimeOfDay) => {
    ignore(edited.set(Some((g.untrack(() => current.get()), start, end))))
  }
  let date = g.memo(() => current.get().date().shaped(props.range.get()))
  // The popup edits the time: a single date with a precision.
  let edits_time = () => {
    props.time_precision.get() is Some(_) && !props.range.get()
  }
  let trigger_ref : Ref[Element?] = Ref(None)
  let change = (next : Bool, reason : OpenChangeReason) => {
    if next && props.disabled.peek() {
      return
    }
    if open.request_with(next, reason, ev => cx.emit_event(ev)) &&
      !next &&
      reason != PressOutside {
      // The keyboard goes back to the trigger.
      match trigger_ref.val {
        Some(t) => t.take_focus()
        None => ()
      }
    }
  }
  let report = (next : DateTime) => {
    if props.value.peek() is None {
      ignore(own.set(next))
    }
    cx.emit_event(
      DatePickerEvent::Change(next, props.time_precision.peek()).emitted(),
    )
  }
  let with_times = (d : CalendarDate) => {
    let (start, end) = g.untrack(() => times.get())
    DateTime::of(d, start, end)
  }
  let clear = () => {
    let t = g.untrack(default_time)
    set_times(t, t)
    let none = CalendarDate::Single(None).shaped(props.range.peek())
    report(DateTime::of(none, t, t))
    change(false, Select)
  }

  // The calendar: a pick reports the value at its times.
  let picked = (d : CalendarDate) => {
    // While the popup edits the time it stays open; a press on the
    // selected day again confirms it.
    if g.untrack(edits_time) {
      if d == g.untrack(() => date.get()) {
        change(false, Select)
        return
      }
      report(with_times(d))
      return
    }
    report(with_times(d))
    change(false, Select)
  }
  let grid = CalendarGrid::new(props.calendar, cx, () => date.get(), picked)
  let calendar = Element::new(cx)
    .flex_col()
    .style(() => props.calendar_class.get())
  for part in grid.view() {
    ignore(calendar.child(part))
  }

  // The presets: a button each, made again when they change.
  let presets = Element::new(cx)
    .flex_col()
    .style(() => props.presets_class.get())
    .hidden(() => props.presets.get().is_empty())
  let preset_rows = presets.region()
  ignore(
    g.render_effect(() => {
      let list = props.presets.get()
      g.untrack(() => {
        preset_rows.set(
          list.map(p => {
            Element::new(cx)
            .role(@core.AX_ROLE_BUTTON)
            .accessibility_label(() => p.label)
            // Not a stop of Tab.
            .focusable(() => false)
            .style(() => props.preset_class.get())
            .text(() => p.label)
            .on_press(() => {
              let fallback = g.untrack(default_time)
              let v = p.value
              set_times(
                v.start().map(v => v.time).unwrap_or(fallback),
                v.end().map(v => v.time).unwrap_or(fallback),
              )
              report(v)
              change(false, Select)
            })
          }),
        )
      })
    }),
  )

  // The time: a field under the calendar while it edits the time.
  let time_config : TimeFieldConfig = {
    precision: props.time_precision.map(p => p.unwrap_or(Minute)),
    hour_cycle: props.hour_cycle,
    disabled: props.disabled,
    accessibility_label: props.time_accessibility_label,
    segment_class: props.segment_class,
    separator_class: props.separator_class,
    render_segment: props.render_segment,
  }
  let field = time_field_into(
    Element::new(cx)
    .role(@core.AX_ROLE_TEXT)
    .flex_row()
    .style(() => props.time_field_class.get()),
    cx,
    time_config,
    () => times.get().0,
    t => {
      set_times(t, g.untrack(() => times.get()).1)
      let d = g.untrack(() => date.get())
      if d.is_complete() {
        report(with_times(d))
      }
    },
  )
  let time = Element::new(cx)
    .flex_row()
    .items_center()
    .justify_between()
    .style(() => props.time_class.get())
    .hidden(() => !edits_time())
    .child(Element::new(cx).focusable(() => false).slot("time_label"))
    .child(field)

  let content = Element::new(cx)
    .flex_row()
    .style(() => props.content_class.get())
    .child(presets)
    .child(Element::new(cx).flex_col().child(calendar).child(time))
  let popup = Element::new(cx)
    .role(@core.AX_ROLE_DIALOG)
    .style(() => props.popup_class.get())
    .focusable(() => false)
    .press_boundary()
    .child(content)
  let layer = Element::new(cx).focusable(() => false).child(popup)
  let backdrop = Element::new(cx)
    .style(() => props.backdrop_class.get())
    .focusable(() => false)

  let trigger = Element::new(cx)
    .role(@core.AX_ROLE_COMBOBOX)
    .optional_accessibility_label(props.accessibility_label)
    .disabled(() => props.disabled.get())
    .focusable(() => !props.disabled.get())
    .expanded(() => open.get())
    .value(() => {
      let format = match props.date_format.get() {
        Some(f) => f
        None =>
          date_picker_display_format(
            props.time_precision.get(),
            props.hour_cycle.get(),
          )
      }
      let (start, end) = times.get()
      DateTime::of(date.get(), start, end).format(format).map(s => String(s))
    })
    .on_press(() => change(!open.peek(), TriggerPress))
    // Delete and Backspace clear the value while the popup is closed.
    .on_key_down(key => {
      match key {
        "Delete" | "Backspace" if !props.disabled.peek() && !open.peek() => {
          clear()
          true
        }
        _ => false
      }
    })
    .slot("trigger")
  trigger_ref.val = Some(trigger)
  let clear_button = Element::new(cx)
    .role(@core.AX_ROLE_BUTTON)
    .optional_accessibility_label(props.clear_button_accessibility_label)
    .focusable(() => false)
    .disabled(() => props.disabled.get())
    .style(() => props.clear_button_class.get())
    .hidden(() => !props.cleanable.get() || date.get().start() is None)
    .on_press(() => if !props.disabled.peek() { clear() })
    .slot("clear_button")

  // Each opening shows the value's month and puts the keyboard on the days.
  let was_open = Ref(false)
  ignore(
    g.render_effect(() => {
      let now = open.get()
      if now == was_open.val {
        return
      }
      was_open.val = now
      if now {
        g.untrack(() => {
          grid.show(g.untrack(() => date.get()))
          grid.focus_days()
        })
      }
    }),
  )
  ignore(
    cx.overlay(
      Popup,
      layer~,
      popup~,
      backdrop~,
      anchor=trigger,
      open=() => open.get(),
      placement=text_or(props.placement, "bottom"),
      align=text_or(props.align, "start"),
      offset=number_or(props.offset, 4.0),
      margin=number_or(props.margin, 4.0),
      match_width=true,
      on_dismiss=reason => change(false, reason),
    ),
  )
  Element::new(cx)
  .child(trigger)
  .child(clear_button)
  .child(backdrop)
  .child(layer)
}

///|
pub fn DatePicker::register(reg : Registry) -> Result[Unit, String] {
  reg.register(DatePicker::new())
}

///|
pub impl Component for DatePicker with fn spec() -> ComponentSpec {
  DatePicker::component_spec()
}

///|
pub impl Component for DatePicker with fn view(props : Props, cx : Scope) -> Element {
  let time_precision = props
    .text_prop("time_precision")
    .map(t => t.map(TimePrecision::of_text))
  let config = time_field_config_of(
    props,
    precision=time_precision.map(p => p.unwrap_or(Minute)),
    label="time_accessibility_label",
  )
  DatePicker::view(
    {
      value: calendar_json_prop(props, "value", DateTime::from_json),
      default_value: calendar_json_prop(
        props,
        "default_value",
        DateTime::from_json,
      ).map(v => v.unwrap_or(Single(None))),
      range: props.bool("range"),
      open: props.bool_opt("open"),
      default_open: props.bool("default_open"),
      disabled: props.bool("disabled"),
      accessibility_label: props.string_prop("accessibilityLabel"),
      date_format: props.string_prop("date_format"),
      time_precision,
      hour_cycle: config.hour_cycle,
      default_time: time_prop(props, "default_time"),
      cleanable: props.bool("cleanable"),
      presets: calendar_json_prop(props, "presets", date_presets_of_json).map(p => {
        p.unwrap_or([])
      }),
      placement: props.text_prop("placement"),
      align: props.text_prop("align"),
      offset: props.number_prop("offset"),
      margin: props.number_prop("margin"),
      popup_class: props.style_id("popup_class"),
      backdrop_class: props.style_id("backdrop_class"),
      content_class: props.style_id("content_class"),
      presets_class: props.style_id("presets_class"),
      preset_class: props.style_id("preset_class"),
      calendar_class: props.style_id("calendar_class"),
      time_class: props.style_id("time_class"),
      time_field_class: props.style_id("time_field_class"),
      time_accessibility_label: config.accessibility_label,
      segment_class: config.segment_class,
      separator_class: config.separator_class,
      render_segment: config.render_segment,
      clear_button_class: props.style_id("clear_button_class"),
      clear_button_accessibility_label: props.string_prop(
        "clear_button_accessibility_label",
      ),
      calendar: calendar_config_of(props),
    },
    cx,
  )
}
