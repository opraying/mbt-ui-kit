///|
/// `AlertDialog`: the platform's alert
/// not a styled panel; it has no look and no parts of its own.
/// While `open` (or its own state from `defaultOpen`) it asks the host to
/// show an alert with `title`, `description` and `actions`
/// (`{ id, label, role? }`, `role` `"default"`, `"cancel"`
/// `"destructive"`: the platform places and draws each by its role).
/// `presentation` `"actionSheet"` asks for a sheet of actions where the
/// platform has one. The user's answer comes back from the host
/// (`ComponentSurface::answer_alert`): a chosen action reports
/// `action(id)` and `open_change(false, "select")`; closing it without one
/// (Escape, a press outside, which `closeOnEscape` / `closeOnBackdropPress`
/// allow: default false for an alert, true for an action sheet) reports
/// `action(null)` and `open_change(false, "cancel")`. `open` / `close`
/// follow the platform's alert being shown. Setting `open` false while it
/// shows takes it down without an answer. With no actions it shows
/// nothing.
/// The mechanism is `Scope::show_alert`: a request the host takes after the
/// flush (`ComponentSurface::take_alerts`) and hands to
/// `PlatformBackend::show_alert`, answered by its index.

///|
/// What an alert's button means.
#derive(Eq, Debug)
pub(all) enum AlertRole {
  /// A regular action.
  RegularAction
  /// Closes without doing anything (Escape takes it).
  CancelAction
  /// Destroys or deletes something.
  DestructiveAction
}

///|
/// The ordinal the backends read (`0` regular, `1` cancel, `2`
/// destructive).
pub fn AlertRole::ordinal(self : AlertRole) -> Int32 {
  match self {
    RegularAction => 0
    CancelAction => 1
    DestructiveAction => 2
  }
}

///|
/// One button of a platform alert.
#derive(Eq, Debug)
pub(all) struct AlertButton {
  label : String
  role : AlertRole
}

///|
/// A platform alert a view asked for (`Scope::show_alert`).
#derive(Eq, Debug)
pub(all) struct AlertRequest {
  /// What the answer names (`ComponentSurface::answer_alert`).
  id : Int32
  title : String
  message : String
  buttons : Array[AlertButton]
  /// A sheet of actions rather than an alert, where the platform has one.
  sheet : Bool
  /// Escape and a press outside close it without an answer.
  cancelable : Bool
}

///|
/// The alerts asked for and taken down since the host last looked
/// (`HostBook::alerts`).
pub struct AlertBook {
  priv requests : Array[AlertRequest]
  priv dismissed : Array[Int32]
}

///|
pub fn AlertBook::new() -> AlertBook {
  { requests: [], dismissed: [], }
}

///|
/// Shows a platform alert; `on_answer` gets the chosen button's index, or
/// `None` when it closed without one. The answer runs under the owner
/// current now, batched and untracked (disposing that owner drops it and
/// takes the alert down). Returns the alert's id (`Scope::dismiss_alert`).
pub fn Scope::show_alert(
  self : Scope,
  title~ : String,
  message~ : String,
  buttons~ : Array[AlertButton],
  sheet~ : Bool = false,
  cancelable~ : Bool = false,
  on_answer : (Int32?) -> Unit,
) -> Int32 {
  let book = self.host.timers
  book.next_id += 1
  let id = book.next_id
  let g = self.graph
  let owner = self.timer_owner()
  book.calls[id] = (answer : Json?) => {
    let index = match answer {
      Some(Number(n, ..)) if n >= 0.0 => Some(n.to_int())
      _ => None
    }
    let body = () => g.batch(() => g.untrack(() => on_answer(index)))
    match owner {
      Some(o) => if o.is_live() { g.run_with_owner(o, body) }
      None => body()
    }
  }
  let alerts = self.host.alerts
  let drop = () => {
    if book.calls.contains(id) {
      book.calls.remove(id)
      alerts.dismissed.push(id)
    }
  }
  match g.current_owner() {
    Some(_) => g.on_cleanup(drop)
    None =>
      match self.owner {
        Some(o) if o.is_live() => g.run_with_owner(o, () => g.on_cleanup(drop))
        _ => ()
      }
  }
  alerts.requests.push({ id, title, message, buttons, sheet, cancelable, })
  id
}

///|
/// Takes alert `id` down without an answer (`on_answer` does not run).
pub fn Scope::dismiss_alert(self : Scope, id : Int32) -> Unit {
  let book = self.host.timers
  if book.calls.contains(id) {
    book.calls.remove(id)
    self.host.alerts.dismissed.push(id)
  }
}

///|
/// Takes the alerts asked for since the last call, to show; one asked for
/// and taken down meanwhile is left out.
pub fn ComponentSurface::take_alerts(
  self : ComponentSurface,
) -> Array[AlertRequest] {
  let alerts = self.registry.host.alerts
  let out = alerts.requests.filter(r => !alerts.dismissed.contains(r.id))
  alerts.requests.clear()
  out
}

///|
/// Takes the ids of the alerts to take down since the last call.
pub fn ComponentSurface::take_alert_dismissals(
  self : ComponentSurface,
) -> Array[Int32] {
  let alerts = self.registry.host.alerts
  let out = alerts.dismissed.copy()
  alerts.dismissed.clear()
  out
}

///|
/// The user answered alert `id`: button `index`, or `-1` for none. Runs
/// its `on_answer` once; what that emits is routed (`take_routed_events`).
/// False for an alert no longer waiting.
pub fn ComponentSurface::answer_alert(
  self : ComponentSurface,
  id : Int32,
  index : Int32,
) -> Bool {
  self.answer_call(
    id,
    if index >= 0 {
      Some(Json::number(index.to_double()))
    } else {
      None
    },
  )
}

///|
/// The TypeScript type of `actions`.
pub const ALERT_ACTIONS_TS : String = "{ id: string; label: string; role?: \"default\" | \"cancel\" | \"destructive\" }[]"

///|
/// One action of an `AlertDialog`: what `action` reports, and its button.
priv struct AlertAction {
  id : String
  button : AlertButton
}

///|
fn alert_actions_of_json(j : Json?) -> Array[AlertAction] {
  let out : Array[AlertAction] = []
  guard j is Some(Array(items)) else { return out }
  for item in items {
    guard item is Object(o) else { continue }
    let text = (k : String) => {
      match o.get(k) {
        Some(String(s)) => s
        _ => ""
      }
    }
    let role = match text("role") {
      "cancel" => CancelAction
      "destructive" => DestructiveAction
      _ => RegularAction
    }
    let label = text("label")
    let id = text("id")
    out.push({ id, button: { label, role, }, })
  }
  out
}

///|
pub(all) struct AlertDialog {
  mark : Unit
}

///|
pub fn AlertDialog::new() -> AlertDialog {
  { mark: (), }
}

///|
pub fn AlertDialog::component_spec() -> ComponentSpec {
  {
    name: "element::AlertDialog",
    js_name: "AlertDialog",
    props: [
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("title", optional=true, ty=Text),
      PropSpec::value("description", optional=true, ty=Text),
      PropSpec::value(
        "actions",
        optional=true,
        ty=Structured(ts=ALERT_ACTIONS_TS),
      ),
      PropSpec::value("presentation", optional=true, ty=Text),
      PropSpec::value("close_on_escape", optional=true, ty=Bool),
      PropSpec::value("close_on_backdrop_press", optional=true, ty=Bool),
    ],
    events: [
      EventSpec::new("action", payload=Structured(ts="string | null")),
      ..overlay_events(),
    ],
  }
}

///|
pub fn AlertDialog::view(props : Props, cx : Scope) -> Element {
  let g = cx.graph
  let open = OpenState::new(
    cx,
    props.bool_opt("open"),
    props.bool("default_open"),
  )
  let title = props.text_prop("title")
  let description = props.text_prop("description")
  let actions = props.json("actions").map(alert_actions_of_json)
  let presentation = props.text_prop("presentation")
  let close_on_escape = props.bool_opt("close_on_escape")
  let close_on_backdrop = props.bool_opt("close_on_backdrop_press")
  // The platform alert while it shows.
  let shown : Ref[Int32?] = Ref(None)
  let emit = (ev : EmittedEvent) => cx.emit_event(ev)
  // `open` / `close` from a timer tick, never inside the change that
  // caused them (as an overlay's presence).
  let later = (name : String) => {
    ignore(cx.set_timeout_in_root(0.0, () => emit(EmittedEvent::named(name))))
  }
  let present = () => {
    let acts = actions.peek()
    if acts.length() == 0 {
      return
    }
    let sheet = presentation.peek() == Some("actionSheet")
    let cancelable = close_on_escape.peek().unwrap_or(sheet) ||
      close_on_backdrop.peek().unwrap_or(sheet)
    let me : Ref[Int32] = Ref(0)
    me.val = cx.in_root(() => {
      cx.show_alert(
        title=title.peek().unwrap_or(""),
        message=description.peek().unwrap_or(""),
        buttons=acts.map(a => a.button),
        sheet~,
        cancelable~,
        index => {
          if shown.val != Some(me.val) {
            return
          }
          shown.val = None
          match index {
            Some(i) if i < acts.length() => {
              emit(EmittedEvent::named_json("action", Json::string(acts[i].id)))
              ignore(open.request_with(false, Select, emit))
            }
            _ => {
              emit(EmittedEvent::named_json("action", Json::null()))
              ignore(open.request_with(false, Cancel, emit))
            }
          }
          later("close")
        },
      )
    })
    shown.val = Some(me.val)
    later("open")
  }
  ignore(
    g.render_effect(() => {
      let want = open.get()
      g.untrack(() => {
        match (want, shown.val) {
          (true, None) => present()
          (false, Some(id)) => {
            // The app closed it: down without an answer.
            shown.val = None
            cx.dismiss_alert(id)
            later("close")
          }
          _ => ()
        }
      })
    }),
  )
  Element::new(cx).focusable(() => false).hidden(() => true)
}

///|
pub fn AlertDialog::register(reg : Registry) -> Result[Unit, String] {
  reg.register(AlertDialog::new())
}

///|
pub impl Component for AlertDialog with fn spec() -> ComponentSpec {
  AlertDialog::component_spec()
}

///|
pub impl Component for AlertDialog with fn view(props : Props, cx : Scope) -> Element {
  AlertDialog::view(props, cx)
}
