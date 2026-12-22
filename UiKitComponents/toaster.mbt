///|
/// One message of a `Toaster`.
priv struct ToastEntry {
  /// One per `show`: what tells two messages apart.
  stamp : Int32
  id : String
  title : String
  body : String
  tone : String
  action : (String, () -> Unit)?
  duration_ms : Double
}

///|
impl Eq for ToastEntry with fn equal(self, other) {
  self.stamp == other.stamp
}

///|
/// The messages an app shows for a while: make one, put `toaster(it)` once
/// into the root view, and call `show` from anywhere.
pub struct Toaster {
  priv entries : @Reactive.Signal[Array[ToastEntry]]
  /// The pointer is on them: none goes away.
  priv held : @Reactive.Signal[Bool]
  priv max : Int32
  priv mut next : Int32
}

///|
/// At most `max` messages at once; the oldest makes room.
pub fn Toaster::new(max~ : Int32 = 4) -> Toaster {
  let graph = @Reactive.Graph::default_graph()
  {
    entries: graph.signal([]),
    held: graph.signal(false),
    max: max.max(1),
    next: 0,
  }
}

///|
/// Show a message and return its id. It goes away after `duration_ms`, not
/// while the pointer is on it; `0` keeps it until it is dismissed. `action` is
/// a button ("Undo") that also closes it. `id` replaces the message of that id,
/// as when an upload ends. `tone`: `info`, `success`, `warning`, `danger`.
pub fn Toaster::show(
  self : Toaster,
  title : String,
  body~ : String = "",
  tone~ : String = "",
  action? : (String, () -> Unit),
  duration_ms~ : Double = 4000.0,
  id? : String,
) -> String {
  self.next += 1
  let id = id.unwrap_or("toast-\{self.next}")
  let entry = { stamp: self.next, id, title, body, tone, action, duration_ms, }
  let next = self.entries.peek().copy()
  match next.search_by(fn(e) { e.id == id }) {
    Some(at) => next[at] = entry
    None => next.push(entry)
  }
  while next.length() > self.max {
    ignore(next.remove(0))
  }
  ignore(self.entries.set(next))
  id
}

///|
pub fn Toaster::dismiss(self : Toaster, id : String) -> Unit {
  let left = self.entries.peek().filter(fn(e) { e.id != id })
  if left.length() != self.entries.peek().length() {
    ignore(self.entries.set(left))
  }
  if left.is_empty() {
    // It went away under the pointer: nothing says that the pointer left.
    ignore(self.held.set(false))
  }
}

///|
pub fn Toaster::clear(self : Toaster) -> Unit {
  ignore(self.entries.set([]))
  ignore(self.held.set(false))
}

///|
/// Where a `Toaster` shows its messages, over everything else in the window.
/// `placement`: `top`, `bottom`, or one of them with `-start` / `-end`.
pub fn[Msg, R] toaster(
  messages : Toaster,
  placement~ : String = "bottom-end",
  testid~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let top = placement.has_prefix("top")
  @UiKitAuthoring.with_kit_env(fn(env) {
    let design = env.design()
    @Ui.reactive_dyn(key="toaster:" + testid, fn() {
      let entries = messages.entries.get().copy()
      // The newest one is at the edge.
      if top {
        entries.rev_in_place()
      }
      @UiKitAuthoring.comp_with_identity(
        @Ui.ViewBuilder::make("ui:vstack"),
        testid,
        None,
        None,
      )
      .attr("role", "region")
      .attr("aria-label", "Notifications")
      .attr("aria-live", "polite")
      .prop_str("class", @skin.part_class(design, "toaster.\{placement}"))
      .prop_str("animate_layout", entries.map(fn(e) { e.id }).join(" "))
      .prop_bool("hover_enabled", true)
      .on_ex("hover", fn(ev) {
        ignore(messages.held.set(ev.checked()))
        None
      })
      .children(
        entries.map(fn(e) { toast_card(messages, e, env, top, testid) }),
      )
    })
  })
}

///|
fn[Msg, R] toast_card(
  messages : Toaster,
  entry : ToastEntry,
  env : @UiKitAuthoring.KitEnv,
  top : Bool,
  testid : String,
) -> @Ui.ViewNode[Msg, R] {
  let design = env.design()
  let part_id = fn(name : String) {
    if testid.is_empty() {
      None
    } else {
      Some("\{testid}-\{entry.id}\{name}")
    }
  }
  let texts : Array[@Ui.ViewNode[Msg, R]] = [
    prim_styled_text(
      "toast-title",
      @skin.part_class(design, "toast.title"),
      entry.title,
    ),
  ]
  if !entry.body.is_empty() {
    texts.push(
      prim_styled_text(
        "toast-body",
        @skin.part_class(design, "toast.body"),
        entry.body,
      ),
    )
  }
  let kids : Array[@Ui.ViewNode[Msg, R]] = []
  if !entry.tone.is_empty() {
    kids.push(
      prim_styled_el(
        prim_tag_vstack,
        "toast-dot",
        "mt-1.5 " + @skin.part_class(design, "badge.dot.\{entry.tone}"),
      ).to_node(),
    )
  }
  kids.push(
    prim_styled_el(
      prim_tag_vstack,
      "toast-text",
      @skin.part_class(design, "toast.text"),
    ).children(texts),
  )
  if entry.action is Some((label, run)) {
    kids.push(
      prim_button(
        label,
        design~,
        variant="outline",
        size="sm",
        on_press_cb=fn() {
          messages.dismiss(entry.id)
          run()
        },
        testid?=part_id("-action"),
      ),
    )
  }
  kids.push(
    prim_with_click(
      prim_styled_el(
        prim_tag_row_button,
        "toast-close",
        @skin.part_class(design, "toast.close"),
        role="button",
        testid?=part_id("-close"),
      ).attr("aria-label", "Close"),
      false,
      None,
      Some(fn() { messages.dismiss(entry.id) }),
    ).children([
      @UiKitAuthoring.glyph_view(Cross, color=env.palette().muted, size=12),
    ]),
  )
  prim_styled_el(
    prim_tag_hstack,
    "toast-root",
    @skin.part_class(design, if top { "toast.cardTop" } else { "toast.card" }),
    role=if entry.tone == "danger" { "alert" } else { "status" },
    testid?=part_id(""),
    key=entry.id,
  )
  .dyn_attr("ui_prop:elapse_ms", fn() {
    (if messages.held.get() { 0.0 } else { entry.duration_ms }).to_string()
  })
  .on_ex("elapse", fn(_) {
    messages.dismiss(entry.id)
    None
  })
  .children(kids)
}
