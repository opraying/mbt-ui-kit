///|
/// Timers a view starts: a
/// callback that runs once after a delay or every period, while the owner
/// that started it lives. The host drives the book's clock
/// (`ComponentSurface::tick_timers`) and sleeps until the next deadline
/// (`ComponentSurface::timer_wait_ms`); nothing keeps the display clock
/// running for a timer.
/// The book also keeps the work that waits for a point of the host's turn
/// rather than a time:
/// the next display frame (`Scope::next_frame`), the host applying the next
/// batch of tree ops (`Scope::after_flush`), and the guest having heard the
/// events emitted so far (`Scope::after_answer`). And the calls into the
/// guest's functions waiting for their answers (`Scope::call_guest`).

///|
priv struct TimerEntry {
  id : Int32
  mut at : Double
  /// 0 ⇒ runs once.
  period : Double
  run : () -> Unit
  mut live : Bool
}

///|
/// The point of the host's turn a job waits for.
#derive(Eq)
priv enum JobPoint {
  Frame
  Flush
  Answer
}

///|
priv struct Job {
  id : Int32
  point : JobPoint
  run : () -> Unit
  mut live : Bool
  /// An `Answer` job whose events reached the guest
  /// (`TimerBook::arm_answer_jobs`): it runs after the guest's next turn.
  mut armed : Bool
}

///|
/// Pending timers and the clock they run on, shared by a registry's
/// instances (`HostBook::timers`).
pub struct TimerBook {
  priv entries : Array[TimerEntry]
  priv jobs : Array[Job]
  /// Guest calls waiting for an answer, by call id (`Scope::call_guest`).
  priv calls : Map[Int32, (Json?) -> Unit]
  priv mut next_id : Int32
  /// Last time the book saw (ms), from `clock` or the last tick.
  priv mut now : Double
  priv mut clock : (() -> Double)?
}

///|
pub fn TimerBook::new() -> TimerBook {
  { entries: [], jobs: [], calls: {}, next_id: 0, now: 0.0, clock: None, }
}

///|
/// A started timer. `cancel` stops it; a fired one-shot is already stopped.
pub struct Timer {
  priv book : TimerBook
  priv id : Int32
}

///|
/// Stops the timer. Cancelling twice or after it ran does nothing.
pub fn Timer::cancel(self : Timer) -> Unit {
  for e in self.book.entries {
    if e.id == self.id {
      e.live = false
    }
  }
  for j in self.book.jobs {
    if j.id == self.id {
      j.live = false
    }
  }
}

///|
/// Whether the timer will still run.
pub fn Timer::pending(self : Timer) -> Bool {
  for e in self.book.entries {
    if e.id == self.id {
      return e.live
    }
  }
  for j in self.book.jobs {
    if j.id == self.id {
      return j.live
    }
  }
  false
}

///|
/// The book reads time from `f` (ms) from now on, so a timer started
/// between ticks counts from the real time, not the last tick.
pub fn TimerBook::set_clock(self : TimerBook, f : () -> Double) -> Unit {
  self.clock = Some(f)
}

///|
/// Current time in ms: the clock if set, else the last tick.
pub fn TimerBook::now(self : TimerBook) -> Double {
  match self.clock {
    Some(f) => {
      let t = f()
      if t > self.now {
        self.now = t
      }
    }
    None => ()
  }
  self.now
}

///|
fn TimerBook::start(
  self : TimerBook,
  delay : Double,
  period : Double,
  run : () -> Unit,
) -> Timer {
  self.next_id += 1
  let id = self.next_id
  let wait = if delay > 0.0 { delay } else { 0.0 }
  self.entries.push({ id, at: self.now() + wait, period, run, live: true, })
  { book: self, id, }
}

///|
/// Runs every timer due at `now_ms`, oldest deadline first; a timer started
/// by one that runs waits for the next tick. An interval runs at most once
/// per tick (late wakes do not pile up runs). Returns how many ran.
pub fn TimerBook::tick(self : TimerBook, now_ms : Double) -> Int32 {
  if now_ms > self.now {
    self.now = now_ms
  }
  let now = self.now
  let due = self.entries.filter(e => e.live && e.at <= now)
  due.sort_by((a, b) => a.at.compare(b.at))
  let mut ran = 0
  for e in due {
    if !e.live {
      continue
    }
    if e.period > 0.0 {
      let next = e.at + e.period
      e.at = if next > now { next } else { now + e.period }
    } else {
      e.live = false
    }
    ran += 1
    (e.run)()
  }
  self.prune()
  ran
}

///|
fn TimerBook::prune(self : TimerBook) -> Unit {
  let keep = self.entries.filter(e => e.live)
  self.entries.clear()
  self.entries.append(keep)
}

///|
/// Milliseconds until the next live timer is due from `now_ms` (0 when one
/// is already due), or `None` with no timer pending.
pub fn TimerBook::wait_ms(self : TimerBook, now_ms : Double) -> Double? {
  let mut best : Double? = None
  for e in self.entries {
    if !e.live {
      continue
    }
    let d = e.at - now_ms
    let d = if d < 0.0 { 0.0 } else { d }
    best = match best {
      Some(b) if b <= d => Some(b)
      _ => Some(d)
    }
  }
  best
}

///|
/// Number of live timers.
pub fn TimerBook::pending(self : TimerBook) -> Int32 {
  let mut n = 0
  for e in self.entries {
    if e.live {
      n += 1
    }
  }
  n
}

///|
/// Stops every timer (the registry is going away).
pub fn TimerBook::clear(self : TimerBook) -> Unit {
  for e in self.entries {
    e.live = false
  }
  self.entries.clear()
  for j in self.jobs {
    j.live = false
  }
  self.jobs.clear()
  self.calls.clear()
}

///|
/// The callback a scope's timer runs: under the owner that started it
/// (gone ⇒ the timer is already cancelled), batched and untracked, like a
/// listener.
fn Scope::timer_run(self : Scope, f : () -> Unit) -> () -> Unit {
  let g = self.graph
  let owner = self.timer_owner()
  () => {
    let body = () => g.batch(() => g.untrack(f))
    match owner {
      Some(o) => if o.is_live() { g.run_with_owner(o, body) }
      None => body()
    }
  }
}

///|
/// The owner a timer started now belongs to: the current one, else (in a
/// listener) the scope's instance root.
fn Scope::timer_owner(self : Scope) -> @reactive.Owner? {
  match self.graph.current_owner() {
    Some(o) => Some(o)
    None => self.owner
  }
}

///|
/// Cancels `t` when the owner it belongs to is disposed.
fn Scope::own_timer(self : Scope, t : Timer) -> Unit {
  let g = self.graph
  match g.current_owner() {
    Some(_) => g.on_cleanup(() => t.cancel())
    None =>
      match self.owner {
        Some(o) if o.is_live() =>
          g.run_with_owner(o, () => g.on_cleanup(() => t.cancel()))
        Some(_) => t.cancel()
        None => ()
      }
  }
}

///|
/// Runs `f` once after `delay_ms` (TS `setTimeout`), while the owner that
/// is current now lives: disposing it cancels the timer. A delay ≤ 0 runs
/// at the next tick, not now.
pub fn Scope::set_timeout(
  self : Scope,
  delay_ms : Double,
  f : () -> Unit,
) -> Timer {
  let t = self.host.timers.start(delay_ms, 0.0, self.timer_run(f))
  self.own_timer(t)
  t
}

///|
/// Runs `f` every `period_ms` (TS `setInterval`, at least 1 ms), while the
/// current owner lives.
pub fn Scope::set_interval(
  self : Scope,
  period_ms : Double,
  f : () -> Unit,
) -> Timer {
  let period = if period_ms < 1.0 { 1.0 } else { period_ms }
  let t = self.host.timers.start(period, period, self.timer_run(f))
  self.own_timer(t)
  t
}

///|
/// The book's clock (ms), what timers count from.
pub fn Scope::now_ms(self : Scope) -> Double {
  self.host.timers.now()
}

///|
/// Timers read the host's clock (ms) from now on.
pub fn ComponentSurface::set_clock(
  self : ComponentSurface,
  f : () -> Double,
) -> Unit {
  self.registry.host.timers.set_clock(f)
}

///|
/// Runs the timers due at `now_ms`. What they emit is queued as routed
/// events of their instance's root (`take_routed_events`), since no host
/// call is waiting for it. True when one ran: the host flushes `take_ops`.
pub fn ComponentSurface::tick_timers(
  self : ComponentSurface,
  now_ms : Double,
) -> Bool {
  let book = self.registry.host.timers
  match book.wait_ms(now_ms) {
    Some(w) if w <= 0.0 => ()
    _ => {
      ignore(book.tick(now_ms))
      return false
    }
  }
  self.routed(() => book.tick(now_ms))
}

///|
/// Earliest scheduled timer delay relative to `now_ms`, in milliseconds.
pub fn ComponentSurface::next_timer_wait_ms(
  self : ComponentSurface,
  now_ms : Double,
) -> Double? {
  self.timer_wait_ms(now_ms)
}

///|
/// Runs `run` (deferred work: timers, jobs, guest answers) and queues what
/// the instances emit meanwhile as routed events of their roots
/// (`take_routed_events`), since no host call is waiting for it. True when
/// `run` ran something (it returns how many).
fn ComponentSurface::routed(self : ComponentSurface, run : () -> Int32) -> Bool {
  let marks : Array[(Int32, Instance, Int32)] = []
  for root, inst in self.nodes {
    marks.push((root, inst, inst.scope.events().length()))
  }
  let ran = run()
  for mark in marks {
    let (root, inst, before) = mark
    let evs = inst.scope.events()
    for i in before..<evs.length() {
      self.registry.groups.outbox.push((root, evs[i]))
    }
  }
  ran > 0
}

///|
fn TimerBook::queue(
  self : TimerBook,
  point : JobPoint,
  run : () -> Unit,
) -> Timer {
  self.next_id += 1
  let id = self.next_id
  self.jobs.push({ id, point, run, live: true, armed: false, })
  { book: self, id, }
}

///|
/// Runs the live jobs waiting for `point` that were queued before the call
/// (`Answer`: only the armed ones), oldest first. A job one of them queues
/// waits for the next time. Returns how many ran.
fn TimerBook::run_jobs(self : TimerBook, point : JobPoint) -> Int32 {
  let due = self.jobs.filter(j => {
    j.live && j.point == point && (point != Answer || j.armed)
  })
  for j in due {
    j.live = false
  }
  self.jobs.retain(j => j.live)
  let mut ran = 0
  for j in due {
    ran += 1
    (j.run)()
  }
  ran
}

///|
fn TimerBook::has_jobs(self : TimerBook, point : JobPoint) -> Bool {
  self.jobs.iter().any(j => j.live && j.point == point)
}

///|
/// Runs the jobs waiting for the next display frame (`Scope::next_frame`).
/// Returns how many ran.
pub fn TimerBook::run_frame_jobs(self : TimerBook) -> Int32 {
  self.run_jobs(Frame)
}

///|
/// Runs the jobs waiting for the host to apply a batch of tree ops
/// (`Scope::after_flush`). Returns how many ran.
pub fn TimerBook::run_flush_jobs(self : TimerBook) -> Int32 {
  self.run_jobs(Flush)
}

///|
/// The events emitted so far reached the guest: the `after_answer` jobs
/// queued until now run after the guest's next turn (`run_answer_jobs`).
pub fn TimerBook::arm_answer_jobs(self : TimerBook) -> Unit {
  for j in self.jobs {
    if j.point == Answer {
      j.armed = true
    }
  }
}

///|
/// Runs the armed `after_answer` jobs. Returns how many ran.
pub fn TimerBook::run_answer_jobs(self : TimerBook) -> Int32 {
  self.run_jobs(Answer)
}

///|
/// Whether a job waits for a frame, a flush, or the guest's answer.
pub fn TimerBook::jobs_pending(self : TimerBook) -> Bool {
  self.jobs.iter().any(j => j.live)
}

///|
/// A job of the scope at `point`: under the owner current now (disposing it
/// drops the job), batched and untracked, like a timer.
fn Scope::job(self : Scope, point : JobPoint, f : () -> Unit) -> Timer {
  let t = self.host.timers.queue(point, self.timer_run(f))
  self.own_timer(t)
  t
}

///|
/// Runs `f` once when the next display frame starts: after the host showed what the current turn
/// changed, so a look set now is on screen for a frame before `f` changes
/// it (a popup's starting look before it eases to the open one). The host
/// keeps frames coming while one waits.
pub fn Scope::next_frame(self : Scope, f : () -> Unit) -> Timer {
  self.job(Frame, f)
}

///|
/// Runs `f` once the host has applied the next batch of tree ops
/// (`ComponentSurface::run_after_flush`): the parts made or changed now are
/// in the host's tree, so a selection or a scroll of them lands. What `f`
/// changes goes out in a batch right after.
pub fn Scope::after_flush(self : Scope, f : () -> Unit) -> Timer {
  self.job(Flush, f)
}

///|
/// Runs `f` once the guest has heard every event emitted so far and had a
/// turn to answer them: a view that shows a value
/// its own until the app's comes back (a swipe's slide before `index`
/// follows) lets go of it here, without a frame of the app's earlier value
/// between and without guessing a delay.
pub fn Scope::after_answer(self : Scope, f : () -> Unit) -> Timer {
  self.job(Answer, f)
}

///|
/// Runs `f` under the scope's instance root rather than the current owner,
/// so what it starts outlives an effect re-running.
fn[T] Scope::in_root(self : Scope, f : () -> T) -> T {
  match self.owner {
    Some(o) if o.is_live() => self.graph.run_with_owner(o, f)
    _ => f()
  }
}

///|
/// The display frame starts: runs the `next_frame` jobs. True when one ran
/// (the host flushes `take_ops`).
pub fn ComponentSurface::step_frame(self : ComponentSurface) -> Bool {
  let book = self.registry.host.timers
  if !book.has_jobs(Frame) {
    return false
  }
  self.routed(() => book.run_frame_jobs())
}

///|
/// The host applied the ops it took (`take_ops`): runs the `after_flush`
/// jobs. True when one ran; the host takes and applies the ops again.
pub fn ComponentSurface::run_after_flush(self : ComponentSurface) -> Bool {
  let book = self.registry.host.timers
  if !book.has_jobs(Flush) {
    return false
  }
  self.routed(() => book.run_flush_jobs())
}

///|
/// The host delivered the component events emitted so far to the guest.
pub fn ComponentSurface::note_delivered(self : ComponentSurface) -> Unit {
  self.registry.host.timers.arm_answer_jobs()
}

///|
/// The guest had its turn after a delivery (`note_delivered`): runs the
/// `after_answer` jobs that were armed. True when one ran.
pub fn ComponentSurface::run_after_answer(self : ComponentSurface) -> Bool {
  let book = self.registry.host.timers
  if !book.has_jobs(Answer) {
    return false
  }
  self.routed(() => book.run_answer_jobs())
}

///|
/// Whether deferred work waits for the host's next turn: a frame, flush or
/// answer job, or a routed event (a guest call among them) not yet taken.
/// The host keeps frames coming while it does.
pub fn ComponentSurface::has_deferred(self : ComponentSurface) -> Bool {
  !self.disposed &&
  (
    self.registry.host.timers.jobs_pending() ||
    self.registry.groups.outbox.length() > 0
  )
}

///|
/// Milliseconds until the next timer from `now_ms`; `None` with none
/// pending. The host sleeps at most this long.
pub fn ComponentSurface::timer_wait_ms(
  self : ComponentSurface,
  now_ms : Double,
) -> Double? {
  self.registry.host.timers.wait_ms(now_ms)
}

///|
/// `set_timeout` under the scope's instance root rather than the current
/// owner, so an effect re-running does not cancel it.
fn Scope::set_timeout_in_root(
  self : Scope,
  delay_ms : Double,
  f : () -> Unit,
) -> Timer {
  self.in_root(() => self.set_timeout(delay_ms, f))
}

///|
/// `next_frame` under the scope's instance root (`set_timeout_in_root`).
fn Scope::next_frame_in_root(self : Scope, f : () -> Unit) -> Timer {
  self.in_root(() => self.next_frame(f))
}

///|
/// `after_answer` under the scope's instance root (`set_timeout_in_root`).
fn Scope::after_answer_in_root(self : Scope, f : () -> Unit) -> Timer {
  self.in_root(() => self.after_answer(f))
}

///|
/// A one-shot timer that can pause and resume, keeping the time left (a
/// toast's dismiss timeout that holds while hovered).
pub struct Countdown {
  priv cx : Scope
  priv fire : () -> Unit
  /// Time left in ms; < 0 ⇒ not armed (fired or stopped).
  priv mut left : Double
  priv mut started : Double
  priv mut timer : Timer?
}

///|
/// A countdown that runs `fire` when it reaches zero. Not armed until
/// `reset`.
pub fn Countdown::new(cx : Scope, fire : () -> Unit) -> Countdown {
  { cx, fire, left: -1.0, started: 0.0, timer: None, }
}

///|
/// Arms it with `ms` left, paused. `ms` ≤ 0 (or not finite) disarms it.
pub fn Countdown::reset(self : Countdown, ms : Double) -> Unit {
  self.stop()
  if ms > 0.0 && ms < 1.0e300 {
    self.left = ms
  }
}

///|
/// Counts down from the time left (nothing when not armed or running).
pub fn Countdown::resume_countdown(self : Countdown) -> Unit {
  if self.left < 0.0 || self.timer is Some(_) {
    return
  }
  self.started = self.cx.now_ms()
  self.timer = Some(
    self.cx.set_timeout_in_root(self.left, () => {
      self.timer = None
      self.left = -1.0
      (self.fire)()
    }),
  )
}

///|
/// Holds the countdown, keeping the time left.
pub fn Countdown::pause(self : Countdown) -> Unit {
  match self.timer {
    None => ()
    Some(t) => {
      t.cancel()
      self.timer = None
      let left = self.left - (self.cx.now_ms() - self.started)
      self.left = if left > 0.0 { left } else { 0.0 }
    }
  }
}

///|
/// Disarms it.
pub fn Countdown::stop(self : Countdown) -> Unit {
  match self.timer {
    Some(t) => t.cancel()
    None => ()
  }
  self.timer = None
  self.left = -1.0
}

///|
/// Whether it is counting down now.
pub fn Countdown::running(self : Countdown) -> Bool {
  self.timer is Some(_)
}

///|
/// Time left in ms (`None` when not armed).
pub fn Countdown::left(self : Countdown) -> Double? {
  if self.left < 0.0 {
    return None
  }
  match self.timer {
    Some(_) => {
      let left = self.left - (self.cx.now_ms() - self.started)
      Some(if left > 0.0 { left } else { 0.0 })
    }
    None => Some(self.left)
  }
}
