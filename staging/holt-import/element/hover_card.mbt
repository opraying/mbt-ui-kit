///|
/// `HoverCard`: a preview of what its trigger points at (a profile, a
/// link, a quote), shown in an overlay while the pointer rests on the
/// trigger, with no look of its own.
/// Slots: `children` is the trigger (it keeps its own role, presses
/// look), `content` the card. On the desktops the card opens once the
/// pointer rested on the trigger for `open_delay` ms (default 600: the
/// host's hint rest, `on_hint`) or the keyboard focus came into the trigger
/// (`on_focus_within`, after the same delay); it stays open while the
/// pointer is on the trigger or the card, or the focus is in either
/// closes `close_delay` ms (default 300) after the pointer left both
/// the focus is in neither, which leaves time to move from one to the
/// other. Escape and a press outside the trigger and the card close it at
/// once. On a touch device (`Scope::is_desktop`
/// false at creation) a press on the trigger opens and closes it. A delay
/// past 2^31 - 1 ms never ends: the card then opens (or closes) only when
/// the app says so. The card takes the pointer and presses (its links
/// buttons work) and keeps no focus of its own.
/// `open` controls it (the app follows `open_change(open)`, reason
/// `"hover"`, `"focus"`, `"triggerPress"`, `"pressOutside"`, `"cancel"`), else it keeps its own
/// state from `default_open`; `disabled` keeps it closed. The presence
/// reports `open` / `close` after the enter / exit transitions
/// (`data-starting:` / `data-ending:` on the card), and each placement is
/// reported as `position`. Hover and focus changes go through the
/// component's timers, so what they report reaches the app in order.

///|
pub const HOVER_CARD_OPEN_DELAY : Double = 600.0

///|
pub const HOVER_CARD_CLOSE_DELAY : Double = 300.0

///|
/// The longest a timer waits (2^31 - 1 ms, as the web's `setTimeout`): a
/// longer delay never ends.
const LONGEST_DELAY_MS : Double = 2147483647.0

///|
pub(all) struct HoverCard {
  mark : Unit
}

///|
pub fn HoverCard::new() -> HoverCard {
  { mark: (), }
}

///|
pub fn HoverCard::component_spec() -> ComponentSpec {
  {
    name: "element::HoverCard",
    js_name: "HoverCard",
    props: [
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("open_delay", optional=true, ty=Number),
      PropSpec::value("close_delay", optional=true, ty=Number),
      ..overlay_place_props("bottom"),
      PropSpec::value("popup_class", optional=true, ty=StyleClass),
      PropSpec::slot("content"),
      PropSpec::slot("children"),
    ],
    events: [..overlay_events(), overlay_position_spec()],
  }
}

///|
/// Where the pointer and the keyboard focus are: the card closes once
/// none of them holds it.
priv struct HoverOver {
  mut trigger : Bool
  mut card : Bool
  mut focus_trigger : Bool
  mut focus_card : Bool
}

///|
fn HoverOver::holds(self : HoverOver) -> Bool {
  self.trigger || self.card || self.focus_trigger || self.focus_card
}

///|
pub fn HoverCard::view(props : Props, cx : Scope) -> Element {
  let open = OpenState::new(
    cx,
    props.bool_opt("open"),
    props.bool("default_open"),
  )
  // The trigger may be a toolbar's item; the card's buttons are not.
  cx.leave_bar()
  let disabled = props.bool("disabled")
  let open_delay = number_or(
    props.number_prop("open_delay"),
    HOVER_CARD_OPEN_DELAY,
  )
  let close_delay = number_or(
    props.number_prop("close_delay"),
    HOVER_CARD_CLOSE_DELAY,
  )
  let over : HoverOver = {
    trigger: false,
    card: false,
    focus_trigger: false,
    focus_card: false,
  }
  // The one pending open or close: a new one replaces it.
  let pending : Ref[Timer?] = { val: None, }
  let stop = () => {
    match pending.val {
      Some(t) => t.cancel()
      None => ()
    }
    pending.val = None
  }
  let change = (next : Bool, reason : OpenChangeReason) => {
    if next && disabled.peek() {
      return
    }
    open.request(cx, next, reason)
  }
  // Opens (or closes) after its delay unless something else happens
  // first; closing waits for the pointer and the focus to be away.
  let after_delay = (next : Bool, reason : OpenChangeReason) => {
    stop()
    if open.peek() == next {
      return
    }
    let ms = if next { open_delay() } else { close_delay() }
    if ms > LONGEST_DELAY_MS {
      return
    }
    let wait = if ms > 0.0 { ms } else { 0.0 }
    pending.val = Some(
      cx.set_timeout(wait, () => {
        pending.val = None
        if !next && over.holds() {
          return
        }
        change(next, reason)
      }),
    )
  }
  // At once: Escape, a press outside, a press on a touch screen, the
  // host's hint.
  let at_once = (next : Bool, reason : OpenChangeReason) => {
    stop()
    change(next, reason)
  }
  let leave = (reason : OpenChangeReason) => {
    if !over.holds() {
      after_delay(false, reason)
    }
  }
  let shown = () => open.get() && !disabled.get()
  let desktop = cx.is_desktop()
  let card = Element::new(cx)
    .role(@core.AX_ROLE_GROUP)
    .style(() => props.style_id("popup_class").get())
    .focusable(() => false)
    .press_boundary()
    .on_hover_in(() => {
      over.card = true
      // Reached in time: it stays open.
      if open.peek() {
        stop()
      }
    })
    .on_hover_out(() => {
      over.card = false
      leave(Hover)
    })
    .on_focus_within(inside => {
      over.focus_card = inside
      if !inside {
        leave(Focus)
      } else if open.peek() {
        stop()
      }
    })
    .slot("content")
  let layer = Element::new(cx).focusable(() => false).child(card)
  let root = Element::new(cx)
    .slot("children")
    .on_focus_within(inside => {
      if !desktop {
        return
      }
      over.focus_trigger = inside
      if inside {
        after_delay(true, Focus)
      } else {
        leave(Focus)
      }
    })
    .child(layer)
  if !desktop {
    // No pointer to rest: a press opens and closes it.
    ignore(
      root
      .expanded(() => open.get())
      .on_press(() => at_once(!open.peek(), TriggerPress))
      .focusable(() => false),
    )
  }
  ignore(
    cx.overlay(
      Hint,
      layer~,
      popup=card,
      anchor=root,
      open=shown,
      placement=text_or(props.text_prop("placement"), "bottom"),
      align=text_or(props.text_prop("align"), "center"),
      offset=number_or(props.number_prop("offset"), 4.0),
      margin=number_or(props.number_prop("margin"), 4.0),
      close_on_escape=() => true,
      // A press outside the trigger and the card (the host's, from a hint
      // that asks for it) closes it at once.
      close_on_outside=() => true,
      on_dismiss=reason => if open.peek() { at_once(false, reason) },
      on_hint=on => {
        if !desktop {
          return
        }
        over.trigger = on
        if !on {
          leave(Hover)
        } else if open_delay() <= LONGEST_DELAY_MS {
          // The host waited `open_delay` with the pointer resting.
          at_once(true, Hover)
        }
      },
      hint_delay=() => {
        let ms = open_delay()
        if ms > 0.0 {
          ms
        } else {
          0.0
        }
      },
      on_position=p => cx.emit_event(overlay_position_event(p)),
    ),
  )
  root
}

///|
pub fn HoverCard::register(reg : Registry) -> Result[Unit, String] {
  reg.register(HoverCard::new())
}

///|
pub impl Component for HoverCard with fn spec() -> ComponentSpec {
  HoverCard::component_spec()
}

///|
pub impl Component for HoverCard with fn view(props : Props, cx : Scope) -> Element {
  HoverCard::view(props, cx)
}
