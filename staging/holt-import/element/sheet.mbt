///|
/// `Sheet`: a panel at an edge of the window over a backdrop, with no look of its own. Top / bottom stretch the width
/// left / right the height. It slides in from its edge as it opens and out
/// as it closes while its backdrop fades in and out (`SheetMotion`, at
/// once under reduced motion): color the backdrop with its background.
/// Escape (`close_on_escape`) and a press on the backdrop
/// (`close_on_backdrop_press`) close it, both default true; with
/// `close_on_swipe` (default false) a bottom sheet follows a downward drag
/// closes on a release past 30% of its height (`swipe_distance` before
/// it is laid out) or a flick of 800 points per second, else springs back.
/// Every attempt to close reports `cancel`, whether or not it closes. The
/// keyboard focus stays in the panel while open and goes back on close.

///|
pub(all) struct Sheet {
  mark : Unit
}

///|
pub fn Sheet::new() -> Sheet {
  { mark: (), }
}

///|
pub fn Sheet::component_spec() -> ComponentSpec {
  {
    name: "element::Sheet",
    js_name: "Sheet",
    props: [
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("side", optional=true, ty=Text),
      PropSpec::value("close_on_escape", optional=true, ty=Bool),
      PropSpec::value("close_on_backdrop_press", optional=true, ty=Bool),
      PropSpec::value("close_on_swipe", optional=true, ty=Bool),
      PropSpec::value("swipe_distance", optional=true, ty=Number),
      PropSpec::value("margin", optional=true, ty=Number),
      PropSpec::value("panel_class", optional=true, ty=StyleClass),
      PropSpec::value("backdrop_class", optional=true, ty=StyleClass),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [..overlay_events(), EventSpec::new("cancel", payload=Void)],
  }
}

///|
fn sheet_side(p : Prop[String?]) -> () -> String {
  () => {
    match p.get() {
      Some(s) => s
      None => "bottom"
    }
  }
}

///|
fn sheet_margin(p : Prop[Double?]) -> () -> Double {
  () => {
    match p.get() {
      Some(n) => n
      None => 0.0
    }
  }
}

///|
pub fn Sheet::view(props : Props, cx : Scope) -> Element {
  let open = OpenState::new(
    cx,
    props.bool_opt("open"),
    props.bool("default_open"),
  )
  let close_on_escape = props.bool("close_on_escape", default=true)
  let close_on_backdrop = props.bool("close_on_backdrop_press", default=true)
  let close_on_swipe = props.bool("close_on_swipe", default=false)
  let swipe_distance = props.number_or_prop("swipe_distance", 80.0)
  let side = props.text_prop("side")
  let edge = () => {
    match side.get() {
      Some(s) => s
      None => "bottom"
    }
  }
  let panel = Element::new(cx)
    .role(@core.AX_ROLE_DIALOG)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .style(() => props.style_id("panel_class").get())
    .focusable(() => false)
    .press_boundary()
    .slot("children")
  let backdrop = Element::new(cx)
    .style(() => props.style_id("backdrop_class").get())
    .focusable(() => false)
  let motion = SheetMotion::new(cx, panel, backdrop~, side=edge, open=() => {
    open.get()
  })
  // The user tries to close it: `cancel` always, then the close when
  // `allowed`.
  let attempt = (reason : OpenChangeReason, allowed : Bool) => {
    cx.emit_event(EmittedEvent::named("cancel"))
    if allowed {
      open.request(cx, false, reason)
    }
  }
  // A drag of a bottom sheet (`close_on_swipe`), from the moment it is
  // settled (not while it comes in or goes).
  let drag_y : Ref[Double] = { val: 0.0, }
  let dragging = Ref(false)
  ignore(
    panel.on_pan_sample(sample => {
      match sample.phase {
        "down" => {
          dragging.val = open.peek() &&
            close_on_swipe.peek() &&
            side.peek().unwrap_or("bottom") == "bottom" &&
            !motion.moving()
          drag_y.val = 0.0
        }
        "move" if dragging.val => {
          // Not past its place upward.
          drag_y.val = (drag_y.val + sample.dy).max(0.0)
          panel.set_translate(0.0, drag_y.val)
        }
        "up" | "cancel" if dragging.val => {
          dragging.val = false
          // Laid out: 30% of its height; before that, `swipe_distance`.
          let height = if sample.height > 0.0 {
            sample.height
          } else {
            match motion.size() {
              Some((_, h)) => h
              None => 0.0
            }
          }
          let limit = if height > 0.0 {
            height * 0.3
          } else {
            swipe_distance.peek()
          }
          let flicked = sample.velocity_y >= 800.0
          let dismiss = sample.phase == "up" &&
            drag_y.val > 0.0 &&
            (drag_y.val >= limit || flicked)
          if dismiss {
            motion.fling(sample.velocity_y)
            attempt(Swipe, true)
          }
          // Still open (not far enough, or the app keeps it open): back
          // to its place.
          if open.peek() {
            cx.spring_translate(panel, 0.0, 0.0, 0.0, sample.velocity_y)
          }
          drag_y.val = 0.0
        }
        _ => ()
      }
    }),
  )
  let layer = Element::new(cx).focusable(() => false).child(panel)
  let root = Element::new(cx)
    .focusable(() => false)
    .child(backdrop)
    .child(layer)
  ignore(
    cx.overlay(
      Sheet,
      layer~,
      popup=panel,
      backdrop~,
      open=() => open.get(),
      placement=sheet_side(side),
      align=() => "center",
      offset=() => 0.0,
      margin=sheet_margin(props.number_prop("margin")),
      // Escape always reaches it (`cancel`); `close_on_escape` decides.
      close_on_escape=() => true,
      close_on_outside=() => close_on_backdrop.get(),
      on_dismiss=reason => {
        let allowed = match reason {
          Cancel => close_on_escape.peek()
          _ => close_on_backdrop.peek()
        }
        attempt(reason, allowed)
      },
      initial_focus=panel,
      motion_ms=() => motion.exit_ms(),
    ),
  )
  root
}

///|
pub fn Sheet::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Sheet::new())
}

///|
pub impl Component for Sheet with fn spec() -> ComponentSpec {
  Sheet::component_spec()
}

///|
pub impl Component for Sheet with fn view(props : Props, cx : Scope) -> Element {
  Sheet::view(props, cx)
}
