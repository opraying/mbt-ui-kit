///|
/// Headless calendar date (`CalDate`) and time (`TimeOfDay`) models with
/// Gregorian leap-year math, weekday calculation, 6x7 month grid, and ISO formatting.

///|
#derive(Eq, Debug)
pub(all) struct CalDate {
  year : Int32
  month : Int32
  day : Int32
}

///|
pub fn is_leap_year(year : Int32) -> Bool {
  (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
}

///|
pub fn days_in_month(year : Int32, month : Int32) -> Int32 {
  match month {
    1 | 3 | 5 | 7 | 8 | 10 | 12 => 31
    4 | 6 | 9 | 11 => 30
    2 => if is_leap_year(year) { 29 } else { 28 }
    _ => 30
  }
}

///|
pub fn CalDate::new(year : Int32, month : Int32, day : Int32) -> CalDate {
  let m = month.max(1).min(12)
  let max_d = days_in_month(year, m)
  let d = day.max(1).min(max_d)
  { year, month: m, day: d, }
}

///|
/// Day of week: 0 = Sunday, 1 = Monday, ..., 6 = Saturday (Sakamoto's algorithm).
pub fn CalDate::weekday(self : CalDate) -> Int32 {
  let t = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4]
  let mut y = self.year
  if self.month < 3 {
    y -= 1
  }
  let raw = (y + y / 4 - y / 100 + y / 400 + t[self.month - 1] + self.day) % 7
  (raw + 7) % 7
}

///|
pub fn CalDate::add_months(self : CalDate, delta : Int32) -> CalDate {
  let total_m = self.year * 12 + (self.month - 1) + delta
  let mut ny = total_m / 12
  let mut nm = total_m % 12
  if nm < 0 {
    nm += 12
    ny -= 1
  }
  CalDate::new(ny, nm + 1, self.day)
}

///|
pub fn CalDate::add_days(self : CalDate, delta : Int32) -> CalDate {
  let mut y = self.year
  let mut m = self.month
  let mut d = self.day + delta
  while d > days_in_month(y, m) {
    d -= days_in_month(y, m)
    m += 1
    if m > 12 {
      m = 1
      y += 1
    }
  }
  while d < 1 {
    m -= 1
    if m < 1 {
      m = 12
      y -= 1
    }
    d += days_in_month(y, m)
  }
  { year: y, month: m, day: d, }
}

///|
pub fn CalDate::compare(self : CalDate, other : CalDate) -> Int32 {
  if self.year != other.year {
    self.year.compare(other.year)
  } else if self.month != other.month {
    self.month.compare(other.month)
  } else {
    self.day.compare(other.day)
  }
}

///|
fn pad2(n : Int32) -> String {
  if n < 10 {
    "0\{n}"
  } else {
    "\{n}"
  }
}

///|
fn pad4(n : Int32) -> String {
  if n < 10 {
    "000\{n}"
  } else if n < 100 {
    "00\{n}"
  } else if n < 1000 {
    "0\{n}"
  } else {
    "\{n}"
  }
}

///|
pub fn CalDate::format_iso(self : CalDate) -> String {
  "\{pad4(self.year)}-\{pad2(self.month)}-\{pad2(self.day)}"
}

///|
fn parse_uint_digits(s : String) -> Int32? {
  if s == "" {
    return None
  }
  let mut acc = 0
  for c in s {
    if c >= '0' && c <= '9' {
      acc = acc * 10 + (c.to_int() - '0'.to_int())
    } else {
      return None
    }
  }
  Some(acc)
}

///|
pub fn CalDate::parse_iso(raw : String) -> CalDate? {
  let parts : Array[String] = []
  for p in raw.trim().to_owned().split("-") {
    parts.push(p.to_owned())
  }
  if parts.length() != 3 {
    return None
  }
  match
    (
      parse_uint_digits(parts[0]),
      parse_uint_digits(parts[1]),
      parse_uint_digits(parts[2]),
    ) {
    (Some(y), Some(m), Some(d)) if m >= 1 &&
      m <= 12 &&
      d >= 1 &&
      d <= days_in_month(y, m) => Some({ year: y, month: m, day: d, })
    _ => None
  }
}

///|
/// Build a 42-slot (6x7) calendar month grid (`week_starts_on` = 0 Sun .. 6 Sat).
pub fn month_grid(
  year : Int32,
  month : Int32,
  week_starts_on~ : Int32 = 0,
) -> Array[CalDate?] {
  let m = month.max(1).min(12)
  let first = CalDate::new(year, m, 1)
  let lead = ((first.weekday() - week_starts_on) % 7 + 7) % 7
  let total = days_in_month(year, m)
  let out : Array[CalDate?] = Array::make(42, None)
  for d in 1..<=total {
    let idx = lead + d - 1
    if idx >= 0 && idx < 42 {
      out[idx] = Some({ year, month: m, day: d, })
    }
  }
  out
}

///|
#derive(Eq, Debug)
pub(all) struct TimeOfDay {
  hour : Int32
  minute : Int32
  second : Int32
}

///|
pub fn TimeOfDay::new(
  hour : Int32,
  minute : Int32,
  second~ : Int32 = 0,
) -> TimeOfDay {
  {
    hour: hour.max(0).min(23),
    minute: minute.max(0).min(59),
    second: second.max(0).min(59),
  }
}

///|
pub fn TimeOfDay::step_hour(self : TimeOfDay, delta : Int32) -> TimeOfDay {
  let h = ((self.hour + delta) % 24 + 24) % 24
  { ..self, hour: h, }
}

///|
pub fn TimeOfDay::step_minute(self : TimeOfDay, delta : Int32) -> TimeOfDay {
  let total = self.hour * 60 + self.minute + delta
  let wrapped = (total % 1440 + 1440) % 1440
  { ..self, hour: wrapped / 60, minute: wrapped % 60, }
}

///|
pub fn TimeOfDay::format_24h(
  self : TimeOfDay,
  with_seconds~ : Bool = false,
) -> String {
  if with_seconds {
    "\{pad2(self.hour)}:\{pad2(self.minute)}:\{pad2(self.second)}"
  } else {
    "\{pad2(self.hour)}:\{pad2(self.minute)}"
  }
}

///|
pub fn TimeOfDay::format_12h(self : TimeOfDay) -> String {
  let am = self.hour < 12
  let h12 = if self.hour % 12 == 0 { 12 } else { self.hour % 12 }
  let suf = if am { "AM" } else { "PM" }
  "\{pad2(h12)}:\{pad2(self.minute)} \{suf}"
}
