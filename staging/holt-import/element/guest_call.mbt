///|
/// Calls into the app's JS functions:
/// a value prop may hold a guest function (a calendar's date matcher). The
/// guest's adapter keeps the function and sends a marker in its place
/// (`{"$fn": n}`, a new `n` for each new function). A view asks it with
/// `Scope::call_guest`: the call goes out as the routed event `__call`
/// the instance's root (`{"id", "prop", "args"}`), the adapter calls the
/// function and answers with the host op `answerCall(id, json)`
/// (`ComponentSurface::answer_call`), which runs the view's `on_answer`.
/// The answer arrives in the host's turn that delivers the call (the same
/// thread runs both), never inside the view's own computation: the view
/// keeps its answers and reads them through a signal.

///|
/// The event name a guest call goes out as.
pub const GUEST_CALL_EVENT : String = "__call"

///|
/// The function marker the adapter sends for a guest function: its number,
/// new for each new function (`{"$fn": 3}` → `Some(3)`).
pub fn guest_fn_of_json(j : Json) -> Int32? {
  match j {
    Object(fields) if fields.length() == 1 =>
      match fields.get("$fn") {
        Some(Number(n, ..)) if n == n.floor() => Some(n.to_int())
        _ => None
      }
    _ => None
  }
}

///|
/// The guest function a prop value stands for (`guest_fn_of_json`).
pub fn PropValue::guest_fn(self : PropValue) -> Int32? {
  match self {
    Json(j) => guest_fn_of_json(j)
    _ => None
  }
}

///|
/// A value prop that takes a guest function (`ts`, its TypeScript type:
/// `(date: string) => boolean`). It crosses as a structured value: the
/// adapter sends the function's marker (`guest_fn_of_json`).
pub fn PropSpec::callback(name : String, ts~ : String) -> PropSpec {
  PropSpec::value(name, optional=true, ty=Structured(ts~))
}

///|
/// Calls the guest function the instance's prop `prop` holds with `args`;
/// `on_answer` gets what it returned (`None` when the prop holds no
/// function, it threw, or it returned `undefined`). The answer runs under
/// the owner current now, batched and untracked; disposing that owner drops
/// it. Before the instance is mounted the call waits for the next flush.
pub fn Scope::call_guest(
  self : Scope,
  prop : String,
  args : Array[Json],
  on_answer : (Json?) -> Unit,
) -> Unit {
  let book = self.host.timers
  book.next_id += 1
  let id = book.next_id
  let g = self.graph
  let owner = self.timer_owner()
  book.calls[id] = (answer : Json?) => {
    let body = () => g.batch(() => g.untrack(() => on_answer(answer)))
    match owner {
      Some(o) => if o.is_live() { g.run_with_owner(o, body) }
      None => body()
    }
  }
  let drop = () => book.calls.remove(id)
  match g.current_owner() {
    Some(_) => g.on_cleanup(drop)
    None =>
      match self.owner {
        Some(o) if o.is_live() => g.run_with_owner(o, () => g.on_cleanup(drop))
        _ => ()
      }
  }
  let ev = EmittedEvent::named_json(GUEST_CALL_EVENT, {
    "id": Json::number(id.to_double()),
    "prop": Json::string(prop),
    "args": Json::array(args),
  })
  let send = () => {
    if book.calls.contains(id) && self.root > 0 {
      self.groups.outbox.push((self.root, ev))
    }
  }
  if self.root > 0 {
    send()
  } else {
    ignore(self.after_flush(send))
  }
}

///|
/// Whether a guest call waits for its answer.
pub fn TimerBook::calls_pending(self : TimerBook) -> Int32 {
  self.calls.length()
}

///|
/// The guest answered call `call_id` with `value` (host op `answerCall`):
/// runs its `on_answer` once. What that emits is routed
/// (`take_routed_events`). False for a call no longer waiting (answered,
/// or its owner went).
pub fn ComponentSurface::answer_call(
  self : ComponentSurface,
  call_id : Int32,
  value : Json?,
) -> Bool {
  let book = self.registry.host.timers
  match book.calls.get(call_id) {
    None => false
    Some(f) => {
      book.calls.remove(call_id)
      ignore(
        self.routed(() => {
          f(value)
          1
        }),
      )
      true
    }
  }
}

///|
/// JSON text as a value (an answer the guest sends as text); `None` when
/// it is not JSON.
pub fn json_of_text(s : String) -> Json? {
  try @json.parse(s) catch {
    _ => None
  } noraise {
    j => Some(j)
  }
}
