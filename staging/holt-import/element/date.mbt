///|
/// Dates for `Calendar` and `DatePicker`: a day of the proleptic Gregorian calendar, the
/// weeks that show a month, a calendar's value (one date or a range), the
/// dates it does not let the user pick, and today from the host's clock.

///|
/// A day (chrono `NaiveDate`). Ordered by year, month, day.
#derive(Eq, Compare, Hash, Debug)
pub(all) struct CalDate {
  year : Int32
  /// 1 to 12.
  month : Int32
  /// 1 to the month's last day.
  day : Int32
}

///|
/// The date `year`-`month`-`day`; `None` when there is no such day.
pub fn CalDate::new(year : Int32, month : Int32, day : Int32) -> CalDate? {
  if month < 1 || month > 12 || day < 1 {
    return None
  }
  if day > calendar_days_in_month(year, month) {
    return None
  }
  Some({ year, month, day, })
}

///|
/// The date `days` days after 1970-01-01 (Howard Hinnant's
/// `civil_from_days`).
pub fn CalDate::from_days(days : Int32) -> CalDate {
  let z = days + 719468
  let era = (if z >= 0 { z } else { z - 146096 }) / 146097
  let doe = z - era * 146097
  let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
  let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
  let mp = (5 * doy + 2) / 153
  let day = doy - (153 * mp + 2) / 5 + 1
  let month = if mp < 10 { mp + 3 } else { mp - 9 }
  let year = yoe + era * 400 + (if month <= 2 { 1 } else { 0 })
  { year, month, day, }
}

///|
/// Days from 1970-01-01 to the date (`days_from_civil`).
pub fn CalDate::days(self : CalDate) -> Int32 {
  let y = self.year - (if self.month <= 2 { 1 } else { 0 })
  let era = (if y >= 0 { y } else { y - 399 }) / 400
  let yoe = y - era * 400
  let mp = if self.month > 2 { self.month - 3 } else { self.month + 9 }
  let doy = (153 * mp + 2) / 5 + self.day - 1
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
  era * 146097 + doe - 719468
}

///|
/// The day of the week, `0` Sunday to `6` Saturday.
pub fn CalDate::weekday(self : CalDate) -> Int32 {
  // 1970-01-01 was a Thursday.
  ((self.days() % 7 + 7) % 7 + 4) % 7
}

///|
pub fn CalDate::add_days(self : CalDate, n : Int32) -> CalDate {
  CalDate::from_days(self.days() + n)
}

///|
/// `n` months on (back for negative `n`), the day kept or, past the
/// month's last day, that last day (chrono `checked_add_months`).
pub fn CalDate::add_months(self : CalDate, n : Int32) -> CalDate {
  let index = self.year * 12 + (self.month - 1) + n
  let year = if index >= 0 { index / 12 } else { (index - 11) / 12 }
  let month = index - year * 12 + 1
  let day = self.day.min(calendar_days_in_month(year, month))
  { year, month, day, }
}

///|
/// The first day of the date's month.
pub fn CalDate::first_of_month(self : CalDate) -> CalDate {
  { ..self, day: 1, }
}

///|
/// The ISO date (`2026-10-28`).
pub fn CalDate::iso(self : CalDate) -> String {
  calendar_format(self.year, self.month, self.day)
}

///|
/// An ISO date (`2026-10-28`, spaces around allowed); `None` otherwise.
pub fn CalDate::parse(text : String) -> CalDate? {
  match calendar_parse(text) {
    Some((y, m, d)) => Some({ year: y, month: m, day: d, })
    None => None
  }
}

///|
/// The local date at wall time `ms` (since the Unix epoch) in a time zone
/// `offset_s` seconds east of UTC.
pub fn CalDate::at_wall(ms : Double, offset_s : Double) -> CalDate {
  let local_s = ms / 1000.0 + offset_s
  CalDate::from_days((local_s / 86400.0).floor().to_int())
}

///|
/// The first day the weeks of `month` (any day of it) show, the weeks
/// starting on `first_day` (`0` Sunday).
pub fn calendar_first_shown(month : CalDate, first_day : Int32) -> CalDate {
  let first = month.first_of_month()
  let offset = (first.weekday() + 7 - first_day % 7) % 7
  first.add_days(-offset)
}

///|
/// How many weeks show `month`, starting on `first_day`: four to six.
pub fn calendar_week_count(month : CalDate, first_day : Int32) -> Int32 {
  let next = month.first_of_month().add_months(1)
  (next.days() - calendar_first_shown(month, first_day).days() + 6) / 7
}

///|
/// The weeks that show `month`, starting on `first_day`: whole weeks, the
/// days of the months around it filling the first and the last.
pub fn calendar_weeks(
  month : CalDate,
  first_day : Int32,
) -> Array[Array[CalDate]] {
  let start = calendar_first_shown(month, first_day)
  Array::makei(calendar_week_count(month, first_day), w => {
    Array::makei(7, d => start.add_days(w * 7 + d))
  })
}

///|
/// A calendar's value: one date, or a range's start
/// end, each inclusive. JSON: an ISO date, `[start, end]` for a range
/// (either `null` while unset), `null` for none.
#derive(Eq, Debug)
pub(all) enum CalendarDate {
  Single(CalDate?)
  Range(CalDate?, CalDate?)
}

///|
/// The TypeScript type of a `CalendarDate`.
pub let calendar_value_ts : String = "string | [string | null, string | null] | null"

///|
fn cal_date_of_json(j : Json) -> Result[CalDate?, String] {
  match j {
    Null => Ok(None)
    String(s) =>
      match CalDate::parse(s) {
        Some(d) => Ok(Some(d))
        None => Err("expected an ISO date (`2026-10-28`) or null")
      }
    _ => Err("expected an ISO date (`2026-10-28`) or null")
  }
}

///|
fn cal_date_json(d : CalDate?) -> Json {
  match d {
    Some(d) => Json::string(d.iso())
    None => Json::null()
  }
}

///|
/// A value from its JSON (`calendar_value_ts`).
pub fn CalendarDate::from_json(j : Json) -> Result[CalendarDate, String] {
  match j {
    Array(items) =>
      if items.length() != 2 {
        Err("expected `[start, end]`")
      } else {
        match (cal_date_of_json(items[0]), cal_date_of_json(items[1])) {
          (Ok(a), Ok(b)) => Ok(Range(a, b))
          (Err(e), _) | (_, Err(e)) => Err(e)
        }
      }
    _ =>
      match cal_date_of_json(j) {
        Ok(d) => Ok(Single(d))
        Err(e) => Err(e)
      }
  }
}

///|
pub fn CalendarDate::to_json(self : CalendarDate) -> Json {
  match self {
    Single(d) => cal_date_json(d)
    Range(a, b) => Json::array([cal_date_json(a), cal_date_json(b)])
  }
}

///|
/// The single date, or a range's start.
pub fn CalendarDate::start(self : CalendarDate) -> CalDate? {
  match self {
    Single(d) | Range(d, _) => d
  }
}

///|
/// A range's end.
pub fn CalendarDate::end(self : CalendarDate) -> CalDate? {
  match self {
    Range(_, d) => d
    Single(_) => None
  }
}

///|
/// The value is whole: the single date, or both ends of a range.
pub fn CalendarDate::is_complete(self : CalendarDate) -> Bool {
  match self {
    Single(Some(_)) | Range(Some(_), Some(_)) => true
    _ => false
  }
}

///|
/// The same dates as a single date (`range` false: a range's start) or as
/// a range (a single date its start).
pub fn CalendarDate::shaped(self : CalendarDate, range : Bool) -> CalendarDate {
  match (self, range) {
    (Single(d), true) => Range(d, None)
    (Range(d, _), false) => Single(d)
    (v, _) => v
  }
}

///|
/// The value once `day` is picked:
/// a range starts at it, or ends at it from an earlier start.
pub fn CalendarDate::picked(self : CalendarDate, day : CalDate) -> CalendarDate {
  match self {
    Single(_) => Single(Some(day))
    Range(Some(start), None) if day >= start => Range(Some(start), Some(day))
    Range(_, _) => Range(Some(day), None)
  }
}

///|
/// What the value makes of a day: `selected` for the
/// date, every day of a complete range, a half range's start; `start`
/// `end` and `middle` for a complete range's days.
#derive(Eq, Debug)
pub(all) struct CalendarMarks {
  selected : Bool
  start : Bool
  end : Bool
  middle : Bool
}

///|
pub fn CalendarDate::marks(self : CalendarDate, day : CalDate) -> CalendarMarks {
  match self {
    Single(v) =>
      { selected: v == Some(day), start: false, end: false, middle: false, }
    Range(Some(a), Some(b)) => {
      let inside = day >= a && day <= b
      let start = day == a
      let end = day == b
      { selected: inside, start, end, middle: inside && !start && !end, }
    }
    Range(a, _) =>
      { selected: a == Some(day), start: false, end: false, middle: false, }
  }
}

///|
/// The dates a calendar does not let the user pick.
/// JSON: days of the week (`[0, 6]`, Sunday 0), `{ before, after }` (the
/// days before `before` and after `after`), or `{ from, to }` (the days
/// `from` to `to`, inclusive; an unset end is open), or the app's JS
/// function of an ISO date (the adapter's marker, `guest_fn_of_json`).
pub(all) enum DateMatcher {
  DayOfWeek(Array[Int32])
  Interval(before~ : CalDate?, after~ : CalDate?)
  Within(from~ : CalDate?, to~ : CalDate?)
  /// A MoonBit function (a MoonBit app's own rule).
  Custom((CalDate) -> Bool)
  /// The app's JS function number `n`, asked through the host
  /// (`Scope::call_guest`): a calendar keeps its answers per shown date.
  Guest(Int32)
}

///|
pub let date_matcher_ts : String = "number[] | { before?: string | null; after?: string | null } | { from?: string | null; to?: string | null } | ((date: string) => boolean)"

///|
/// Whether `date` cannot be picked.
pub fn DateMatcher::matched(self : DateMatcher, date : CalDate) -> Bool {
  match self {
    DayOfWeek(days) => days.contains(date.weekday())
    Interval(before~, after~) =>
      (before is Some(x) && date < x) || (after is Some(x) && date > x)
    Within(from~, to~) =>
      !(from is Some(x) && date < x) && !(to is Some(x) && date > x)
    Custom(f) => f(date)
    // Answered later, through the host (`CalendarGrid::disabled`).
    Guest(_) => false
  }
}

///|
/// A matcher from its JSON (`date_matcher_ts`).
pub fn DateMatcher::from_json(j : Json) -> Result[DateMatcher, String] {
  match j {
    Array(items) => {
      let days : Array[Int32] = []
      for item in items {
        match item {
          Number(n, ..) if n >= 0.0 && n < 7.0 && n == n.floor() =>
            days.push(n.to_int())
          _ => return Err("expected days of the week, 0 (Sunday) to 6")
        }
      }
      Ok(DayOfWeek(days))
    }
    Object(_) if guest_fn_of_json(j) is Some(n) => Ok(Guest(n))
    Object(fields) => {
      let date = (key : String) => {
        match fields.get(key) {
          None => Ok(None)
          Some(v) => cal_date_of_json(v)
        }
      }
      match (date("from"), date("to")) {
        (Ok(None), Ok(None)) =>
          match (date("before"), date("after")) {
            (Ok(before), Ok(after)) => Ok(Interval(before~, after~))
            (Err(e), _) | (_, Err(e)) => Err(e)
          }
        (Ok(from), Ok(to)) => Ok(Within(from~, to~))
        (Err(e), _) | (_, Err(e)) => Err(e)
      }
    }
    _ => Err("expected a `DateMatcher`")
  }
}

///|
/// Today where the app runs, from the host's wall clock and time zone
/// (`ComponentSurface::set_wall_clock`); `None` without one.
pub fn Scope::today(self : Scope) -> CalDate? {
  match self.host.wall {
    Some(w) => {
      let ms = (w.0)()
      if ms <= 0.0 {
        None
      } else {
        Some(CalDate::at_wall(ms, (w.1)(ms)))
      }
    }
    None => None
  }
}

///|
/// Components read the wall clock (ms since the Unix epoch) and the local
/// time zone's offset at a wall time (seconds east of UTC) from now on.
pub fn ComponentSurface::set_wall_clock(
  self : ComponentSurface,
  wall : () -> Double,
  offset : (Double) -> Double,
) -> Unit {
  self.registry.host.wall = Some((wall, offset))
}
