///|
/// `Calendar`: a month's days to pick a date or a range of dates from, with
/// no look of its own.
/// - **The value** is a `CalendarDate`: one date, or with `range` a start
/// an end (JSON: an ISO date, `[start, end]`, `null`). A press on a day
/// selects it: with `range` the first press starts a range and the second
/// ends it (an earlier day starts it again). `change` reports a complete
/// value only; a half range shows until it completes.
/// - **Views**: the days of `number_of_months` months side by side, the
/// twelve months of the shown year (the month toggle) or a page of twenty
/// years of `year_range` (the year toggle); picking a month or a year goes
/// back to the days. Previous and Next turn the month, or the page
/// years.
/// - **Disabled dates** (`disabled_matcher`): days of the week, before
/// an interval, inside a range, or the app's JS function of an ISO
/// date, asked once per shown date through the host (`ask_js`).
/// - **The keys**: the days are one stop of Tab, on the selected day, else
/// today, else the first; the arrows move a day or a week, Home and End to
/// the week's ends, Page Up and Down a month (`Shift+` a year), Return
/// Space select. Moving past the shown months turns them.
/// - **Items** take the app's `item_class`: `selected:` on the selected date
/// every day of the range, the shown month and year and the open view's
/// toggle; `disabled:` on what takes no press; `focus:` on the day with
/// the keyboard; and on the days `data-range-start`, `data-range-end`
/// `data-range-middle` (a complete range's days), `data-today`
/// `data-outside` (the days of the months around). An item shows its
/// number, Previous / Next `‹` / `›`.
/// - **Layout**: the months share the body and the weekdays, days, months
/// years share their rows equally (`flex-1`); the app's classes take
/// that back.

///|
/// How many years a page of the year view shows.
const CALENDAR_YEARS_PER_PAGE : Int32 = 20

///|
const CALENDAR_MONTHS_PER_ROW : Int32 = 3

///|
const CALENDAR_YEARS_PER_ROW : Int32 = 5

///|
/// The most weeks a month shows: its grid has this many rows, those it does
/// not use hidden, so a turn changes what the cells show and makes none.
const CALENDAR_WEEKS : Int32 = 6

///|
/// The fewest weeks a month shows.
const CALENDAR_MIN_WEEKS : Int32 = 4

///|
const CALENDAR_CELLS : Int32 = 42

///|
/// Which view the calendar shows.
#derive(Eq)
priv enum CalendarMode {
  Days
  Months
  Years
}

///|
/// What a calendar's grid takes besides its value: the props a `Calendar`
/// has, or those a `DatePicker` passes on.
pub(all) struct CalendarConfig {
  /// How many months show side by side, at least 1.
  number_of_months : Prop[Int32]
  /// The day the weeks start on, `0` Sunday to `6` Saturday.
  first_day_of_week : Prop[Int32]
  /// The dates that cannot be picked.
  disabled_matcher : Prop[DateMatcher?]
  /// The years the year view pages through, `[start, end)` (default: fifty
  /// years before this one to fifty after).
  year_range : Prop[(Int32, Int32)?]
  previous_accessibility_label : Prop[String?]
  next_accessibility_label : Prop[String?]
  /// Previous, the toggles (or the months' titles) and Next, in a row.
  header_class : Prop[Int32]
  /// The months side by side, or the month or year view's rows.
  body_class : Prop[Int32]
  /// Each month of the day view: its weekdays and weeks.
  month_class : Prop[Int32]
  /// Each row: the weekdays, a week, a row of months or years.
  row_class : Prop[Int32]
  /// Each item.
  item_class : Prop[Int32]
  /// The app set `render_item`: every item (Previous, Next, the toggles or
  /// titles, the weekdays, the days, the months and years of their views)
  /// shows its render of the item (`CalendarDay`, `kind` saying which)
  /// instead of its number or glyph: month and weekday names are the app's.
  render_item : Prop[Bool]
}

///|
pub fn CalendarConfig::default() -> CalendarConfig {
  {
    number_of_months: Prop::value(1),
    first_day_of_week: Prop::value(0),
    disabled_matcher: Prop::value(None),
    year_range: Prop::value(None),
    previous_accessibility_label: Prop::value(None),
    next_accessibility_label: Prop::value(None),
    header_class: Prop::value(NO_STYLE),
    body_class: Prop::value(NO_STYLE),
    month_class: Prop::value(NO_STYLE),
    row_class: Prop::value(NO_STYLE),
    item_class: Prop::value(NO_STYLE),
    render_item: Prop::value(false),
  }
}

///|
/// What the app's `render_item` gets of a day cell.
const CALENDAR_DAY_TS_DECL : String = "export type CalendarItemKind = \"previous\" | \"monthToggle\" | \"yearToggle\" | \"next\" | \"weekday\" | \"day\" | \"month\" | \"year\";\nexport type CalendarDay = { kind: CalendarItemKind; value: number; year: number; month: number; today: boolean; outside: boolean; date?: string; day?: number; selected?: boolean; disabled?: boolean; rangeStart?: boolean; rangeEnd?: boolean; rangeMiddle?: boolean };"

///|
pub(all) struct CalendarProps {
  /// The app's value (controlled) when `Some`; `None` keeps the calendar's
  /// own, from `default_value`.
  value : Prop[CalendarDate?]
  /// The value at first, while `value` is not set.
  default_value : Prop[CalendarDate]
  /// Pick a range: the first press starts it, the second ends it.
  range : Prop[Bool]
  config : CalendarConfig
}

///|
pub fn CalendarProps::default() -> CalendarProps {
  {
    value: Prop::value(None),
    default_value: Prop::value(Single(None)),
    range: Prop::value(false),
    config: CalendarConfig::default(),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum CalendarEvent {
  /// The user picked a complete value: a day, or a range's end.
  Change(CalendarDate)
}

///|
pub fn CalendarEvent::name(self : CalendarEvent) -> String {
  match self {
    Change(_) => "change"
  }
}

///|
pub fn CalendarEvent::emitted(self : CalendarEvent) -> EmittedEvent {
  match self {
    Change(v) => EmittedEvent::named_json("change", v.to_json())
  }
}

///|
pub(all) struct Calendar {
  mark : Unit
}

///|
pub fn Calendar::new() -> Calendar {
  { mark: (), }
}

///|
/// The spec props of a calendar's grid (`CalendarConfig`).
pub fn calendar_config_specs() -> Array[PropSpec] {
  [
    PropSpec::value("number_of_months", optional=true, ty=Number),
    PropSpec::value("first_day_of_week", optional=true, ty=Number),
    PropSpec::value(
      "disabled_matcher",
      optional=true,
      ty=Structured(ts=date_matcher_ts),
    ),
    PropSpec::value(
      "year_range",
      optional=true,
      ty=Structured(ts="[number, number]"),
    ),
    PropSpec::value("previous_accessibility_label", optional=true, ty=Text),
    PropSpec::value("next_accessibility_label", optional=true, ty=Text),
    PropSpec::value("header_class", optional=true, ty=StyleClass),
    PropSpec::value("body_class", optional=true, ty=StyleClass),
    PropSpec::value("month_class", optional=true, ty=StyleClass),
    PropSpec::value("row_class", optional=true, ty=StyleClass),
    PropSpec::value("item_class", optional=true, ty=StyleClass),
    PropSpec::renderer("render_item", ts="CalendarDay"),
  ]
}

///|
pub fn Calendar::component_spec() -> ComponentSpec {
  let props = [
    PropSpec::value("value", optional=true, ty=Structured(ts=calendar_value_ts)),
    PropSpec::value(
      "default_value",
      optional=true,
      ty=Structured(ts=calendar_value_ts),
    ),
    PropSpec::value("range", optional=true, ty=Bool),
  ]
  props.append(calendar_config_specs())
  {
    name: "element::Calendar",
    js_name: "Calendar",
    props,
    events: [EventSpec::new("change", payload=Structured(ts=calendar_value_ts))],
  }
}

///|
/// Gregorian leap year: divisible by 4, except centuries not divisible by 400.
pub fn calendar_is_leap(year : Int32) -> Bool {
  year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
}

///|
/// Days in `month` (1–12) of `year`. Invalid month → 0.
pub fn calendar_days_in_month(year : Int32, month : Int32) -> Int32 {
  match month {
    1 | 3 | 5 | 7 | 8 | 10 | 12 => 31
    4 | 6 | 9 | 11 => 30
    2 => if calendar_is_leap(year) { 29 } else { 28 }
    _ => 0
  }
}

///|
fn calendar_parse_int(text : String) -> Int32? {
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
fn calendar_pad2(n : Int32) -> String {
  if n < 10 {
    "0\{n}"
  } else {
    "\{n}"
  }
}

///|
/// Parse `"YYYY-MM-DD"` to `(year, month, day)`. Invalid → `None`.
pub fn calendar_parse(text : String) -> (Int32, Int32, Int32)? {
  let s = text.trim(chars=" ").to_owned()
  if s.length() != 10 {
    return None
  }
  if s.code_unit_at(4).to_int() != '-'.to_int() ||
    s.code_unit_at(7).to_int() != '-'.to_int() {
    return None
  }
  let y = match calendar_parse_int(s.clamped_view(end=4).to_owned()) {
    Some(v) => v
    None => return None
  }
  let m = match calendar_parse_int(s.clamped_view(start=5, end=7).to_owned()) {
    Some(v) => v
    None => return None
  }
  let d = match calendar_parse_int(s.clamped_view(start=8).to_owned()) {
    Some(v) => v
    None => return None
  }
  if m < 1 || m > 12 {
    return None
  }
  let dim = calendar_days_in_month(y, m)
  if d < 1 || d > dim {
    return None
  }
  Some((y, m, d))
}

///|
/// Format `(year, month, day)` as `"YYYY-MM-DD"`.
pub fn calendar_format(year : Int32, month : Int32, day : Int32) -> String {
  "\{year}-\{calendar_pad2(month)}-\{calendar_pad2(day)}"
}

///|
/// A calendar's state:
/// what it shows and the value as the user left it.
pub struct CalendarGrid {
  priv config : CalendarConfig
  priv cx : Scope
  /// The value shown: the app's or the own one, and a half range the user
  /// started.
  priv shown : @reactive.Signal[CalendarDate]
  priv mode : @reactive.Signal[CalendarMode]
  /// The first shown month (its first day).
  priv page : @reactive.Signal[CalDate]
  /// The first year of the shown page of years.
  priv year_page : @reactive.Signal[Int32]
  priv today : CalDate?
  /// The day the keyboard is on while the days have the focus.
  priv cursor : @reactive.Signal[CalDate?]
  /// The day to give the focus to once it shows.
  priv focus_to : @reactive.Signal[CalDate?]
  /// The cell with the keyboard focus (month offset × 42 + place), or -1.
  priv mut focused_cell : Int32
  /// A day asked for the focus while another has it: the other's blur is
  /// the keyboard moving, not leaving the days.
  priv mut moving : Bool
  /// The day cells of each shown month, 42 each.
  priv mut cells : Array[Array[Element]]
  /// Told a complete value the user picked.
  priv changed : (CalendarDate) -> Unit
  /// The shown dates the app's JS matcher said are disabled (of the dates
  /// it was asked about), read after `js_answered`.
  priv js_disabled : Set[CalDate]
  /// Bumped when `js_disabled` takes answers.
  priv js_answered : @reactive.Signal[Int32]
  /// The stop of Tab spread over signals by day (`is_stop`): a move notifies
  /// the readers of its two days, not every cell.
  priv stop_lit : Array[@reactive.Signal[Int32?]]
}

///|
/// How many signals the days' stop is spread over: more than the days of
/// the months a calendar shows.
const CALENDAR_STOP_LIT : Int32 = 96

///|
/// Whether `day` is the days' stop of Tab (tracked through its own signal).
fn CalendarGrid::is_stop(self : CalendarGrid, day : CalDate) -> Bool {
  let n = day.days()
  let at = (n % CALENDAR_STOP_LIT + CALENDAR_STOP_LIT) % CALENDAR_STOP_LIT
  self.stop_lit[at].get() == Some(n)
}

///|
/// A grid showing `value` (tracked: a value the app sets turns the page to
/// it), reporting complete picks to `changed`.
pub fn CalendarGrid::new(
  config : CalendarConfig,
  cx : Scope,
  value : () -> CalendarDate,
  changed : (CalendarDate) -> Unit,
) -> CalendarGrid {
  let g = cx.graph
  let today = cx.today()
  let start = g.untrack(value)
  let anchor = match start.start() {
    Some(d) => d
    None =>
      match today {
        Some(t) => t
        None => { year: 2026, month: 1, day: 1, }
      }
  }
  let grid : CalendarGrid = {
    config,
    cx,
    shown: g.signal(start),
    mode: g.signal(Days),
    page: g.signal(anchor.first_of_month()),
    year_page: g.signal(0),
    today,
    cursor: g.signal(None),
    focus_to: g.signal(None),
    focused_cell: -1,
    moving: false,
    cells: [],
    changed,
    js_disabled: Set([]),
    js_answered: g.signal(0),
    stop_lit: Array::makei(CALENDAR_STOP_LIT, _ => g.signal(None)),
  }
  // The stop's day, lit in its signal and put out in the last one's.
  let lit : Ref[Int32?] = Ref(None)
  ignore(
    g.render_effect(() => {
      let n = grid.stop().days()
      g.untrack(() => {
        let slot = (d : Int32) => {
          (d % CALENDAR_STOP_LIT + CALENDAR_STOP_LIT) % CALENDAR_STOP_LIT
        }
        match lit.val {
          Some(was) if was != n => ignore(grid.stop_lit[slot(was)].set(None))
          _ => ()
        }
        lit.val = Some(n)
        ignore(grid.stop_lit[slot(n)].set(Some(n)))
      })
    }),
  )
  grid.ask_js()
  let first = Ref(true)
  ignore(
    g.render_effect(() => {
      let date = value()
      if first.val {
        first.val = false
        return
      }
      g.untrack(() => grid.show(date))
    }),
  )
  grid
}

///|
/// Shows `date` as the value and turns to its month.
pub fn CalendarGrid::show(self : CalendarGrid, date : CalendarDate) -> Unit {
  ignore(self.shown.set(date))
  match date.start() {
    Some(start) => ignore(self.page.set(start.first_of_month()))
    None => ()
  }
}

///|
/// The value shown (tracked).
pub fn CalendarGrid::shown(self : CalendarGrid) -> CalendarDate {
  self.shown.get()
}

///|
fn CalendarGrid::months(self : CalendarGrid) -> Int32 {
  self.config.number_of_months.get().max(1)
}

///|
fn CalendarGrid::first_day(self : CalendarGrid) -> Int32 {
  (self.config.first_day_of_week.get() % 7 + 7) % 7
}

///|
fn CalendarGrid::years(self : CalendarGrid) -> (Int32, Int32) {
  match self.config.year_range.get() {
    Some(r) => r
    None => {
      let year = match self.today {
        Some(t) => t.year
        None => self.page.peek().year
      }
      (year - 50, year + 50)
    }
  }
}

///|
/// Whether `date` cannot be picked (tracked).
pub fn CalendarGrid::disabled(self : CalendarGrid, date : CalDate) -> Bool {
  match self.config.disabled_matcher.get() {
    None => false
    Some(Guest(_)) => {
      ignore(self.js_answered.get())
      self.js_disabled.contains(date)
    }
    Some(m) => m.matched(date)
  }
}

///|
/// Asks the app's JS matcher about the shown days it was not asked about
/// yet (`Scope::call_guest`): a turn of the months asks only the days that
/// came. The function is pure, so its answers stay while it does; a new
/// function is asked again, and its first answers replace the last one's.
fn CalendarGrid::ask_js(self : CalendarGrid) -> Unit {
  let g = self.cx.graph
  ignore(
    g.render_effect(() => {
      guard self.config.disabled_matcher.get() is Some(Guest(_)) else {
        self.js_disabled.clear()
        return
      }
      // What this function was asked, and whether it answered yet.
      let asked : Set[CalDate] = Set([])
      let fresh = Ref(true)
      // Its answers come in even once the months turned on.
      let owner = g.current_owner()
      ignore(
        g.render_effect(() => {
          let page = self.page.get()
          let months = self.months()
          let first = self.first_day()
          let days : Array[CalDate] = []
          for m in 0..<months {
            for week in calendar_weeks(page.add_months(m), first) {
              for d in week {
                if !asked.contains(d) {
                  asked.add(d)
                  days.push(d)
                }
              }
            }
          }
          if days.length() == 0 {
            return
          }
          let left = Ref(days.length())
          let disabled : Array[CalDate] = []
          let ask = () => {
            for d in days {
              self.cx.call_guest("disabled_matcher", [Json::string(d.iso())], answer => {
                if answer is Some(True) {
                  disabled.push(d)
                }
                left.val -= 1
                if left.val > 0 {
                  return
                }
                let cleared = fresh.val && self.js_disabled.length() > 0
                if fresh.val {
                  fresh.val = false
                  self.js_disabled.clear()
                }
                if cleared || disabled.length() > 0 {
                  for d in disabled {
                    self.js_disabled.add(d)
                  }
                  ignore(self.js_answered.set(self.js_answered.peek() + 1))
                }
              })
            }
          }
          g.untrack(() => {
            match owner {
              Some(o) => g.run_with_owner(o, ask)
              None => ask()
            }
          })
        }),
      )
    }),
  )
}

///|
/// The user picked `day`: the new value, reported once complete
/// (`CalendarState::activate_date`).
pub fn CalendarGrid::pick(self : CalendarGrid, day : CalDate) -> Unit {
  if self.cx.graph.untrack(() => self.disabled(day)) {
    return
  }
  let next = self.shown.peek().picked(day)
  self.show(next)
  if next.is_complete() {
    (self.changed)(next)
  }
}

///|
/// The day shows: its month is one of the shown months.
fn CalendarGrid::shows(self : CalendarGrid, day : CalDate) -> Bool {
  let first = self.page.peek()
  let last = first.add_months(self.cx.graph.untrack(() => self.months()))
  day >= first && day < last
}

///|
/// The day the days' stop of Tab is on: the keyboard's, else the selected
/// one shown, else today, else the first shown (tracked).
pub fn CalendarGrid::stop(self : CalendarGrid) -> CalDate {
  match self.cursor.get() {
    Some(d) => return d
    None => ()
  }
  let page = self.page.get()
  let last = page.add_months(self.months())
  let shown = (d : CalDate) => d >= page && d < last
  match self.shown.get().start() {
    Some(d) if shown(d) => return d
    _ => ()
  }
  match self.today {
    Some(t) if shown(t) => t
    _ => page
  }
}

///|
/// Puts the keyboard on the days' stop (a date picker's popup opening).
pub fn CalendarGrid::focus_days(self : CalendarGrid) -> Unit {
  ignore(self.focus_to.set(Some(self.cx.graph.untrack(() => self.stop()))))
}

///|
/// Moves the keyboard to `day`, turning the months to it.
fn CalendarGrid::move_to(self : CalendarGrid, day : CalDate) -> Unit {
  self.cx.graph.batch(() => {
    if !self.shows(day) {
      let first = self.page.peek()
      let month = day.first_of_month()
      let months = self.cx.graph.untrack(() => self.months())
      ignore(
        self.page.set(
          if day < first {
            month
          } else {
            month.add_months(-(months - 1))
          },
        ),
      )
    }
    ignore(self.cursor.set(Some(day)))
    ignore(self.focus_to.set(Some(day)))
  })
}

///|
/// The cell showing `day` as a day of its own month, if one does.
fn CalendarGrid::cell_of(
  self : CalendarGrid,
  day : CalDate,
) -> (Int32, Element)? {
  let page = self.page.peek()
  let first_day = self.cx.graph.untrack(() => self.first_day())
  for m, cells in self.cells {
    let month = page.add_months(m)
    if day.year != month.year || day.month != month.month {
      continue
    }
    let at = day.days() - calendar_first_shown(month, first_day).days()
    if at >= 0 && at < cells.length() {
      return Some((m * CALENDAR_CELLS + at, cells[at]))
    }
  }
  None
}

///|
/// A day key: `true` when it moved or picked.
fn CalendarGrid::key(self : CalendarGrid, key : String) -> Bool {
  let first_day = self.cx.graph.untrack(() => self.first_day())
  let from = self.cx.graph.untrack(() => self.stop())
  let back = (from.weekday() + 7 - first_day) % 7
  // Weeks run from the right in a right-to-left layout.
  let target = match self.cx.directed(key) {
    "ArrowLeft" => from.add_days(-1)
    "ArrowRight" => from.add_days(1)
    "ArrowUp" => from.add_days(-7)
    "ArrowDown" => from.add_days(7)
    "Home" => from.add_days(-back)
    "End" => from.add_days(6 - back)
    "PageUp" => from.add_months(-1)
    "PageDown" => from.add_months(1)
    "Shift+PageUp" => from.add_months(-12)
    "Shift+PageDown" => from.add_months(12)
    "Enter" | " " | "Space" => {
      self.pick(from)
      return true
    }
    _ => return false
  }
  self.move_to(target)
  true
}

///|
/// An item of the calendar: a button the app styles with `item_class`.
fn CalendarGrid::item(self : CalendarGrid) -> Element {
  let config = self.config
  Element::new(self.cx)
  .role(@core.AX_ROLE_BUTTON)
  .style(() => config.item_class.get())
}

///|
/// What the app's `render_item` gets of an item:
/// its `kind` (`previous`, `monthToggle`, `yearToggle`, `next`, `weekday`
/// `day`, `month`, `year`), its number `value` (the day of the month, the
/// month, the year, the weekday from `0` Sunday; `0` for Previous
/// Next), the `year` and `month` it belongs to (a day's are those of the
/// month whose weeks show it; `0` where none), `today` and `outside`.
fn calendar_entry(
  kind : String,
  value : Int32,
  year~ : Int32 = 0,
  month~ : Int32 = 0,
) -> Map[String, Json] {
  {
    "kind": Json::string(kind),
    "value": Json::number(value.to_double()),
    "year": Json::number(year.to_double()),
    "month": Json::number(month.to_double()),
    "today": Json::boolean(false),
    "outside": Json::boolean(false),
  }
}

///|
/// `el` shows `text`, or the app's `render_item` of it (key `key`, entry
/// `entry`) while the app has one and `shown` holds (an item in a hidden
/// row is not drawn).
fn CalendarGrid::drawn(
  self : CalendarGrid,
  el : Element,
  key : String,
  text : () -> String,
  entry : () -> Map[String, Json],
  shown? : () -> Bool,
) -> Element {
  let custom = () => self.config.render_item.get()
  let on = match shown {
    Some(f) => () => custom() && f()
    None => custom
  }
  el
  .text(() => if custom() { "" } else { text() })
  .render_child(self.cx, prop="render_item", key~, on~, value=() => {
    Json::object(entry())
  })
}

///|
/// A row of the calendar (`row_class`).
fn CalendarGrid::row(self : CalendarGrid) -> Element {
  let config = self.config
  Element::new(self.cx).flex_row().style(() => config.row_class.get())
}

///|
/// Previous or Next.
fn CalendarGrid::nav(self : CalendarGrid, previous : Bool) -> Element {
  let config = self.config
  let disabled = () => {
    match self.mode.get() {
      Days => false
      Months => true
      Years => {
        let (start, end) = self.years()
        let page = self.year_page.get()
        if previous {
          page <= start
        } else {
          page + CALENDAR_YEARS_PER_PAGE >= end
        }
      }
    }
  }
  let label = if previous {
    config.previous_accessibility_label
  } else {
    config.next_accessibility_label
  }
  let glyph = if previous { "‹" } else { "›" }
  let kind = if previous { "previous" } else { "next" }
  // The label the app gives shows, else the
  // glyph.
  self
  .drawn(
    self.item().disabled(disabled),
    kind,
    () => label.get().unwrap_or(glyph),
    () => calendar_entry(kind, 0),
  )
  .accessibility_label(() => label.get().unwrap_or(glyph))
  .on_press(() => {
    let forward = !previous
    match self.mode.peek() {
      Days =>
        ignore(
          self.page.update(p => p.add_months(if forward { 1 } else { -1 })),
        )
      _ =>
        ignore(
          self.year_page.update(p => {
            p +
            (if forward {
              CALENDAR_YEARS_PER_PAGE
            } else {
              -CALENDAR_YEARS_PER_PAGE
            })
          }),
        )
    }
  })
}

///|
/// The month or the year toggle of a one-month calendar.
fn CalendarGrid::toggle(self : CalendarGrid, month : Bool) -> Element {
  let opens = if month { Months } else { Years }
  self
  .drawn(
    self.item().selected(() => self.mode.get() == opens),
    if month {
      "month-toggle"
    } else {
      "year-toggle"
    },
    () => {
      let page = self.page.get()
      (if month { page.month } else { page.year }).to_string()
    },
    () => {
      let page = self.page.get()
      if month {
        calendar_entry(
          "monthToggle",
          page.month,
          year=page.year,
          month=page.month,
        )
      } else {
        calendar_entry("yearToggle", page.year, year=page.year)
      }
    },
  )
  .on_press(() => {
    let next = if self.mode.peek() == opens { Days } else { opens }
    if next == Years {
      // The page of years with the shown one.
      let (start, end) = self.years()
      let year = self.page.peek().year.clamp(min=start, max=end - 1)
      ignore(
        self.year_page.set(
          start +
          (year - start) / CALENDAR_YEARS_PER_PAGE * CALENDAR_YEARS_PER_PAGE,
        ),
      )
    }
    ignore(self.mode.set(next))
  })
}

///|
/// The title of month `offset` of a calendar of several: a month toggle
/// that takes no press.
fn CalendarGrid::title(self : CalendarGrid, offset : Int32) -> Element {
  self.drawn(
    self.item().disabled(() => true),
    "title-\{offset}",
    () => {
      let page = self.page.get().add_months(offset)
      "\{page.month} \{page.year}"
    },
    () => {
      let page = self.page.get().add_months(offset)
      calendar_entry(
        "monthToggle",
        page.month,
        year=page.year,
        month=page.month,
      )
    },
  )
}

///|
/// A month of the month view (`at` its number), or the year at place `at`
/// of the year view's page.
fn CalendarGrid::picker_item(
  self : CalendarGrid,
  month : Bool,
  at : Int32,
  shown? : () -> Bool,
) -> Element {
  let value = () => if month { at } else { self.year_page.get() + at }
  let el = self
    .item()
    .flex_1()
    .selected(() => {
      let page = self.page.get()
      if month {
        page.month == value()
      } else {
        page.year == value()
      }
    })
  self
  .drawn(
    el,
    if month {
      "month-\{at}"
    } else {
      "year-\{at}"
    },
    () => value().to_string(),
    () => {
      let v = value()
      if month {
        calendar_entry("month", v, year=self.page.get().year, month=v)
      } else {
        calendar_entry("year", v, year=v)
      }
    },
    shown?,
  )
  .on_press(() => {
    let v = self.cx.graph.untrack(value)
    ignore(
      self.page.update(p => {
        let (year, mon) = if month { (p.year, v) } else { (v, p.month) }
        { year, month: mon, day: 1, }
      }),
    )
    ignore(self.mode.set(Days))
  })
}

///|
/// `items` in rows of `per_row` (the month view), a short last row keeping
/// the others' columns.
fn CalendarGrid::rows(
  self : CalendarGrid,
  items : Array[Element],
  per_row : Int32,
) -> Element {
  let config = self.config
  let body = Element::new(self.cx).style(() => config.body_class.get())
  let mut i = 0
  while i < items.length() {
    let row = self.row()
    for j in 0..<per_row {
      ignore(
        row.child(
          if i + j < items.length() {
            items[i + j]
          } else {
            Element::new(self.cx).flex_1()
          },
        ),
      )
    }
    ignore(body.child(row))
    i = i + per_row
  }
  body
}

///|
/// The year view: a page of years in rows of five, each place showing the
/// year it holds on the page; places past the last year are empty, and rows
/// of them go.
fn CalendarGrid::year_view(self : CalendarGrid) -> Element {
  let config = self.config
  let holds = (at : Int32) => self.year_page.get() + at < self.years().1
  let body = Element::new(self.cx).style(() => config.body_class.get())
  for r in 0..<(CALENDAR_YEARS_PER_PAGE / CALENDAR_YEARS_PER_ROW) {
    let first = r * CALENDAR_YEARS_PER_ROW
    let row = self.row()
    if r > 0 {
      ignore(row.hidden(() => !holds(first)))
    }
    for at in first..<(first + CALENDAR_YEARS_PER_ROW) {
      ignore(
        row.child(
          self
          .picker_item(false, at, shown=() => holds(at))
          .hidden(() => !holds(at)),
        ),
      )
      ignore(row.child(Element::new(self.cx).flex_1().hidden(() => holds(at))))
    }
    ignore(body.child(row))
  }
  body
}

///|
/// The weekday at place `at` of a month's weekdays: its number, `0`
/// Sunday, which the app's `item_class` or labels show.
fn CalendarGrid::weekday(
  self : CalendarGrid,
  offset : Int32,
  at : Int32,
) -> Element {
  let day = () => (self.first_day() + at) % 7
  // The app draws the weekday's name with `render_item` (`kind`
  // `weekday`).
  self.drawn(
    self.item().flex_1().disabled(() => true),
    "weekday-\{offset}-\{at}",
    () => day().to_string(),
    () => calendar_entry("weekday", day()),
  )
}

///|
/// The day cell at place `at` of month `offset`'s grid: the date at that
/// place of the month's weeks, whichever month shows.
fn CalendarGrid::day(
  self : CalendarGrid,
  offset : Int32,
  at : Int32,
) -> Element {
  let g = self.cx.graph
  let id = offset * CALENDAR_CELLS + at
  let page = g.memo(() => self.page.get().add_months(offset))
  let date = g.memo(() => {
    calendar_first_shown(page.get(), self.first_day()).add_days(at)
  })
  // Not a day of the month around it, which that month shows as its own.
  let own = () => {
    let d = date.get()
    let p = page.get()
    d.month == p.month && d.year == p.year
  }
  let marks = g.memo(() => self.shown.get().marks(date.get()))
  let disabled = () => self.disabled(date.get())
  // The app's `render_item` of the day in place of its number: the cell
  // keeps its key as the months turn, and the day it gets changes. Not
  // drawn while its week is hidden.
  let week = at / 7
  self
  .drawn(
    self.item().flex_1().disabled(disabled).selected(() => marks.get().selected),
    "day:\{id}",
    () => date.get().day.to_string(),
    () => {
      let d = date.get()
      let p = page.get()
      let m = marks.get()
      let o = calendar_entry("day", d.day, year=p.year, month=p.month)
      o["date"] = Json::string(d.iso())
      o["day"] = Json::number(d.day.to_double())
      o["today"] = Json::boolean(self.today == Some(d))
      o["outside"] = Json::boolean(!own())
      o["selected"] = Json::boolean(m.selected)
      o["disabled"] = Json::boolean(disabled())
      o["rangeStart"] = Json::boolean(m.start)
      o["rangeEnd"] = Json::boolean(m.end)
      o["rangeMiddle"] = Json::boolean(m.middle)
      o
    },
    shown=() => week < calendar_week_count(page.get(), self.first_day()),
  )
  // Screen readers hear the whole date.
  .accessibility_label(() => date.get().iso())
  .data("range-start", () => marks.get().start)
  .data("range-end", () => marks.get().end)
  .data("range-middle", () => marks.get().middle)
  .data("today", () => self.today == Some(date.get()))
  .data("outside", () => !own())
  .focusable(() => own() && self.is_stop(date.get()) && !disabled())
  .on_focus(() => {
    self.moving = false
    self.focused_cell = id
    ignore(self.cursor.set(Some(date.get())))
  })
  .on_blur(() => {
    if self.focused_cell != id {
      // Another day has the focus already.
      return
    }
    self.focused_cell = -1
    if self.moving {
      // The keyboard moves to another day, whose focus comes next.
      self.moving = false
      return
    }
    ignore(self.cursor.set(None))
  })
  // Return and Space pick once per press (a held key does not flip a range
  // between its start and end); the moves repeat.
  .on_key("enter", () => self.pick(g.untrack(() => self.stop())), repeat=false)
  .on_key("space", () => self.pick(g.untrack(() => self.stop())), repeat=false)
  .on_key_down(key => self.key(key))
  .on_press(() => self.pick(g.untrack(() => date.get())))
}

///|
/// Month `offset` of the day view: the weekdays over six rows of cells,
/// the rows past the month's weeks hidden. A turn of the months changes the
/// dates the cells show: it makes and drops no part.
fn CalendarGrid::month(self : CalendarGrid, offset : Int32) -> Element {
  let config = self.config
  let count = () => {
    calendar_week_count(self.page.get().add_months(offset), self.first_day())
  }
  let weekdays = self.row()
  for at in 0..<7 {
    ignore(weekdays.child(self.weekday(offset, at)))
  }
  let month = Element::new(self.cx)
    .flex_1()
    .style(() => config.month_class.get())
    .child(weekdays)
  let cells : Array[Element] = []
  for w in 0..<CALENDAR_WEEKS {
    let week = self.row()
    if w >= CALENDAR_MIN_WEEKS {
      ignore(week.hidden(() => w >= count()))
    }
    for d in 0..<7 {
      let cell = self.day(offset, w * 7 + d)
      cells.push(cell)
      ignore(week.child(cell))
    }
    ignore(month.child(week))
  }
  self.cells.push(cells)
  month
}

///|
/// The header and the body of the calendar.
pub fn CalendarGrid::view(self : CalendarGrid) -> Array[Element] {
  let g = self.cx.graph
  let config = self.config
  let header = Element::new(self.cx)
    .flex_row()
    .items_center()
    .justify_between()
    .style(() => config.header_class.get())
    .child(self.nav(true))
  let middle = header.region()
  // The toggles of one month, or each month's title.
  ignore(
    g.render_effect(() => {
      let months = self.months()
      g.untrack(() => {
        middle.set(
          if months == 1 {
            [self.toggle(true), self.toggle(false)]
          } else {
            Array::makei(months, m => self.title(m))
          },
        )
      })
    }),
  )
  ignore(header.child(self.nav(false)))
  let body_host = Element::new(self.cx).flex_col()
  let body = body_host.region()
  // Made again only when the view or the number of months changes: a turn
  // of the months or of the years changes what the items show.
  ignore(
    g.render_effect(() => {
      let mode = self.mode.get()
      let months = self.months()
      g.untrack(() => {
        self.cells = []
        let made = match mode {
          Days => {
            let row = Element::new(self.cx)
              .flex_row()
              .style(() => config.body_class.get())
            for m in 0..<months {
              ignore(row.child(self.month(m)))
            }
            row
          }
          Months =>
            self.rows(
              Array::makei(12, m => self.picker_item(true, m + 1)),
              CALENDAR_MONTHS_PER_ROW,
            )
          Years => self.year_view()
        }
        body.set([made])
      })
    }),
  )
  // The keyboard comes to the day it moved to once that day shows.
  ignore(
    g.render_effect(() => {
      match self.focus_to.get() {
        None => ()
        Some(day) =>
          g.untrack(() => {
            ignore(self.focus_to.set(None))
            match self.cell_of(day) {
              // Only a move of the focus to another day that takes it: the
              // blur that comes first keeps the keyboard's day.
              Some((id, cell)) if id != self.focused_cell && !cell.disabled => {
                if self.focused_cell >= 0 {
                  self.moving = true
                }
                cell.take_focus()
              }
              _ => ()
            }
          })
      }
    }),
  )
  [header, body_host]
}

///|
/// Runs once: the calendar's own value (from `default_value`), the grid,
/// and its parts.
pub fn Calendar::view(props : CalendarProps, cx : Scope) -> Element {
  let g = cx.graph
  let own = g.signal(props.default_value.peek().shaped(props.range.peek()))
  let value = () => {
    let v = match props.value.get() {
      Some(v) => v
      None => own.get()
    }
    v.shaped(props.range.get())
  }
  let changed = (next : CalendarDate) => {
    if props.value.peek() is None {
      ignore(own.set(next))
    }
    cx.emit_event(CalendarEvent::Change(next).emitted())
  }
  let grid = CalendarGrid::new(props.config, cx, value, changed)
  let root = Element::new(cx).flex_col()
  for part in grid.view() {
    ignore(root.child(part))
  }
  root
}

///|
/// A structured prop decoded by `decode`; `None` when unset or not one.
fn[T] calendar_json_prop(
  props : Props,
  name : String,
  decode : (Json) -> Result[T, String],
) -> Prop[T?] {
  props
  .json(name)
  .map(j => {
    match j {
      None => None
      Some(j) =>
        match decode(j) {
          Ok(v) => Some(v)
          Err(_) => None
        }
    }
  })
}

///|
fn calendar_year_range(j : Json) -> Result[(Int32, Int32), String] {
  match j {
    [Number(a, ..), Number(b, ..)] if a == a.floor() && b == b.floor() && a < b =>
      Ok((a.to_int(), b.to_int()))
    _ => Err("expected `[start, end]`, two years, the end after the start")
  }
}

///|
/// The grid props of a component's held props (`calendar_config_specs`).
pub fn calendar_config_of(props : Props) -> CalendarConfig {
  {
    number_of_months: props
    .number_prop("number_of_months")
    .map(n => {
      match n {
        Some(n) => n.to_int()
        None => 1
      }
    }),
    first_day_of_week: props
    .number_prop("first_day_of_week")
    .map(n => {
      match n {
        Some(n) => n.to_int()
        None => 0
      }
    }),
    disabled_matcher: calendar_json_prop(
      props,
      "disabled_matcher",
      DateMatcher::from_json,
    ),
    year_range: calendar_json_prop(props, "year_range", calendar_year_range),
    previous_accessibility_label: props.string_prop(
      "previous_accessibility_label",
    ),
    next_accessibility_label: props.string_prop("next_accessibility_label"),
    header_class: props.style_id("header_class"),
    body_class: props.style_id("body_class"),
    month_class: props.style_id("month_class"),
    row_class: props.style_id("row_class"),
    item_class: props.style_id("item_class"),
    render_item: props.bool("render_item"),
  }
}

///|
pub fn Calendar::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Calendar::new())
}

///|
pub impl Component for Calendar with fn spec() -> ComponentSpec {
  Calendar::component_spec()
}

///|
pub impl Component for Calendar with fn view(props : Props, cx : Scope) -> Element {
  Calendar::view(
    {
      value: calendar_json_prop(props, "value", CalendarDate::from_json),
      default_value: calendar_json_prop(
        props,
        "default_value",
        CalendarDate::from_json,
      ).map(v => v.unwrap_or(Single(None))),
      range: props.bool("range"),
      config: calendar_config_of(props),
    },
    cx,
  )
}
