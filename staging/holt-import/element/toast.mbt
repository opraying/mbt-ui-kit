///|
/// `Toast` / `ToastStack`: viewport-edge notices.
/// `Toast` is the unstyled semantic root of one notice (`role` alert, the
/// screen reader reads `accessibilityLabel` as it shows). Its look follows
/// its lifecycle as data attributes over the app's `class`:
/// `transitionStatus` (`"starting"`, the default, `"present"`, `"ending"`
/// as a toast manager reports it) shows `data-starting` in its first
/// display frame only (`Scope::next_frame`; never under reduced motion), so
/// `data-starting:` classes are the look its `transition-*` enters from
/// `data-ending` while ending (its exit look), and `data-swiping` while a
/// pointer drags it (`data-swiping:transition-none`: it follows at once).
/// A drag toward `swipeDirection` (default: the stack's, from its placement
/// (`ToastStack::swipe_direction`), else `"right"`; `"left"`, `"up"`
/// `"down"`, anything else: no swipe) moves it once the pointer went 10 pt
/// that way, more along it than across (a press on its content stays a
/// press below that); a release past `swipeThreshold` (default 50) or a
/// flick (500 pt/s that way) springs it out past its own size and reports
/// `dismiss_request("swipe")`, short of it it springs back. Not while
/// ending or disabled.
/// Beyond: a press (or Return / Space) reports
/// `dismiss_request("press")`, and `timeout` ms after it shows (unset
/// ≤ 0: stays) `dismiss_request("timeout")`. The timeout holds while the
/// pointer is over it, while the keyboard focus is in it, while `paused`
/// (an expanded stack) or disabled, and resumes with the time left; a
/// changed `timeout` starts over.
/// `ToastStack` places its toasts at a viewport edge (`OverlayKind::Toast`)
/// Escape reports `dismiss("cancel")`. As stack, it lays its
/// children (the toasts, oldest first) out one by one
/// (`Element::children_each`): each in an item part (`item_class`) laid
/// over the others from the anchored edge (the bottom unless `placement` is
/// `"top"`), the newest at the edge (`data-front`). Collapsed, the items are
/// `collapsed_peek` (14) apart and only the newest `collapsed_visible` (3)
/// show; expanded (the pointer on the stack: `expanded_change`, which the
/// app passes on as the toasts' `paused`), they are a list `expanded_gap`
/// (14) apart (`data-expanded`). The items measure their toasts
/// (`on_layout`) and spring to their places; the stack is as tall as the
/// items collapsed or expanded, and as wide as `popup_class` makes it.

///|
pub(all) struct Toast {
  mark : Unit
}

///|
pub fn Toast::new() -> Toast {
  { mark: (), }
}

///|
const TOAST_STATUS_TS : String = "\"starting\" | \"present\" | \"ending\""

///|
const TOAST_DISMISS_TS : String = "\"swipe\" | \"press\" | \"timeout\""

///|
pub fn Toast::component_spec() -> ComponentSpec {
  {
    name: "element::Toast",
    js_name: "Toast",
    props: [
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value(
        "transition_status",
        optional=true,
        ty=Structured(ts=TOAST_STATUS_TS),
      ),
      PropSpec::value("swipe_direction", optional=true, ty=Text),
      PropSpec::value("swipe_threshold", optional=true, ty=Number),
      PropSpec::value("timeout", optional=true, ty=Number),
      PropSpec::value("paused", optional=true, ty=Bool),
      PropSpec::slot("children"),
    ],
    events: [
      EventSpec::new("dismiss_request", payload=Structured(ts=TOAST_DISMISS_TS)),
    ],
  }
}

///|
/// How far the pointer goes toward the swipe before the toast follows it.
const TOAST_SWIPE_SLOP : Double = 10.0

///|
/// A release this fast toward the swipe (points per second) dismisses it
/// short of the threshold.
const TOAST_FLICK : Double = 500.0

///|
fn toast_dismiss_request(reason : String) -> EmittedEvent {
  EmittedEvent::named_json("dismiss_request", Json::string(reason))
}

///|
/// Signed distance along `dir` for one pan sample. Unknown / empty `dir`
/// yields 0 (swipe off).
fn toast_swipe_offset(dir : String, distance : Double) -> (Double, Double) {
  match dir {
    "left" => (-distance, 0.0)
    "right" => (distance, 0.0)
    "up" => (0.0, -distance)
    "down" => (0.0, distance)
    _ => (0.0, 0.0)
  }
}

///|
fn toast_swipe_along(dir : String, dx : Double, dy : Double) -> Double {
  match dir {
    "right" => dx
    "left" => -dx
    "down" => dy
    "up" => -dy
    _ => 0.0
  }
}

///|
/// The movement across the swipe's axis.
fn toast_swipe_across(dir : String, dx : Double, dy : Double) -> Double {
  match dir {
    "left" | "right" => dy
    "up" | "down" => dx
    _ => 0.0
  }
}

///|
fn toast_swipe_enabled(dir : String) -> Bool {
  match dir {
    "left" | "right" | "up" | "down" => true
    _ => false
  }
}

///|
pub fn Toast::view(props : Props, cx : Scope) -> Element {
  let g = cx.graph
  let disabled = props.bool("disabled")
  let status = props
    .json("transition_status")
    .map(j => {
      match j {
        Some(String(s)) => s
        _ => "starting"
      }
    })
  let swipe_direction = props.text_prop("swipe_direction")
  let swipe_threshold = props.number_or_prop("swipe_threshold", 50.0)
  let timeout = props.number_prop("timeout")
  let paused = props.bool("paused")
  let hovered = g.signal(false)
  let focused = g.signal(false)
  // Past its first display frame (at once under reduced motion): the
  // `starting` look is the frame it enters from.
  let entered = g.signal(g.untrack(() => cx.reduce_motion()))
  if !entered.peek() {
    ignore(cx.next_frame(() => ignore(entered.set(true))))
  }
  let swiping = g.signal(false)
  let countdown = Countdown::new(cx, () => {
    cx.emit_event(toast_dismiss_request("timeout"))
  })
  let last_timeout : Ref[Double?] = { val: None, }
  ignore(
    g.render_effect(() => {
      let ms = timeout.get()
      let hold = paused.get() ||
        hovered.get() ||
        focused.get() ||
        disabled.get()
      if ms != last_timeout.val {
        last_timeout.val = ms
        countdown.reset(ms.unwrap_or(0.0))
      }
      if hold {
        countdown.pause()
      } else {
        countdown.resume_countdown()
      }
    }),
  )
  // Unset: the way the stack it is in swipes (from its placement), else
  // right.
  let stack = cx.use_context(toast_stack_ctx)
  let direction = () => {
    match swipe_direction.peek() {
      Some(s) => s
      None =>
        match g.untrack(stack) {
          Some(ctx) => g.untrack(ctx.swipe)
          None => "right"
        }
    }
  }
  // The screen reader reads the label as the toast shows (once: the app's
  // props land after the view runs).
  let label = props.string_prop("accessibilityLabel")
  let told = Ref(false)
  ignore(
    g.render_effect(() => {
      match label.get() {
        Some(s) if !told.val && s.length() > 0 => {
          told.val = true
          cx.announce(s)
        }
        _ => ()
      }
    }),
  )
  let el = Element::new(cx)
    .role(@core.AX_ROLE_ALERT)
    .optional_accessibility_label(label)
    .disabled(() => disabled.get())
    .focusable(() => !disabled.get())
    .data("starting", () => status.get() == "starting" && !entered.get())
    .data("ending", () => status.get() == "ending")
    .data("swiping", () => swiping.get())
    .on_press(() => {
      if disabled.peek() {
        return
      }
      cx.emit_event(toast_dismiss_request("press"))
    })
    .on_hover_in(() => ignore(hovered.set(true)))
    .on_hover_out(() => ignore(hovered.set(false)))
    .on_focus_within(inside => ignore(focused.set(inside)))
    .slot("children")
  // The pointer's way since it went down, and the toast's laid-out size.
  let moved_x = Ref(0.0)
  let moved_y = Ref(0.0)
  let size = Ref((0.0, 0.0))
  ignore(
    el.on_pan_sample(sample => {
      if sample.width > 0.0 || sample.height > 0.0 {
        size.val = (sample.width, sample.height)
      }
      let dir = direction()
      match sample.phase {
        "down" => {
          moved_x.val = 0.0
          moved_y.val = 0.0
          ignore(swiping.set(false))
        }
        "move" => {
          moved_x.val += sample.dx
          moved_y.val += sample.dy
          if !swiping.peek() {
            // It follows once the pointer went far enough its way, more
            // along than across; not while ending or disabled.
            let along = toast_swipe_along(dir, moved_x.val, moved_y.val)
            let across = toast_swipe_across(dir, moved_x.val, moved_y.val)
            if toast_swipe_enabled(dir) &&
              !disabled.peek() &&
              status.peek() != "ending" &&
              along >= TOAST_SWIPE_SLOP &&
              along.abs() > across.abs() {
              ignore(swiping.set(true))
            }
          }
          if swiping.peek() {
            let along = toast_swipe_along(dir, moved_x.val, moved_y.val)
            let (tx, ty) = toast_swipe_offset(dir, along.max(0.0))
            el.set_translate(tx, ty)
          }
        }
        "up" => {
          if !swiping.peek() {
            return
          }
          ignore(swiping.set(false))
          let distance = toast_swipe_along(dir, moved_x.val, moved_y.val)
          let speed = toast_swipe_along(
            dir,
            sample.velocity_x,
            sample.velocity_y,
          )
          if distance >= swipe_threshold.peek() || speed >= TOAST_FLICK {
            // Out past its own size, where it stays.
            let (w, h) = size.val
            let span = match dir {
              "left" | "right" => w
              _ => h
            }
            let (tx, ty) = toast_swipe_offset(dir, span.max(distance) + 16.0)
            let (vx, vy) = toast_swipe_offset(dir, speed.max(0.0))
            cx.spring_translate(el, tx, ty, vx, vy)
            cx.emit_event(toast_dismiss_request("swipe"))
          } else {
            let (vx, vy) = toast_swipe_offset(dir, speed)
            cx.spring_translate(el, 0.0, 0.0, vx, vy)
          }
        }
        _ => ()
      }
    }),
  )
  el
}

///|
pub fn Toast::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Toast::new())
}

///|
pub impl Component for Toast with fn spec() -> ComponentSpec {
  Toast::component_spec()
}

///|
pub impl Component for Toast with fn view(props : Props, cx : Scope) -> Element {
  Toast::view(props, cx)
}

///|
pub(all) struct ToastStack {
  mark : Unit
}

///|
pub fn ToastStack::new() -> ToastStack {
  { mark: (), }
}

///|
pub fn ToastStack::component_spec() -> ComponentSpec {
  {
    name: "element::ToastStack",
    js_name: "ToastStack",
    props: [
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("placement", optional=true, ty=Text),
      PropSpec::value("align", optional=true, ty=Text),
      PropSpec::value("offset", optional=true, ty=Number),
      PropSpec::value("margin", optional=true, ty=Number),
      PropSpec::value("close_on_escape", optional=true, ty=Bool),
      PropSpec::value("collapsed_peek", optional=true, ty=Number),
      PropSpec::value("expanded_gap", optional=true, ty=Number),
      PropSpec::value("collapsed_visible", optional=true, ty=Number),
      PropSpec::value("popup_class", optional=true, ty=StyleClass),
      PropSpec::value("item_class", optional=true, ty=StyleClass),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [
      EventSpec::new("dismiss", payload=Text),
      EventSpec::new("change", payload=Bool),
      EventSpec::new("expanded_change", payload=Bool),
    ],
  }
}

///|
/// What a `Toast` finds of the stack it is in: the way its swipe goes when
/// it sets none.
priv struct ToastStackCtx {
  swipe : () -> String
}

///|
let toast_stack_ctx : TreeContext[ToastStackCtx] = TreeContext::new()

///|
/// The swipe that dismisses a toast of a stack at `placement` aligned
/// `align`: toward the side it is aligned to, else toward the edge it sits
/// at (Sonner's position-derived swipe).
pub fn ToastStack::swipe_direction(
  placement : String,
  align : String,
) -> String {
  match align {
    "start" => "left"
    "end" => "right"
    _ => if placement == "top" { "up" } else { "down" }
  }
}

///|
/// The stack's height collapsed and expanded for toasts `heights` tall
/// (oldest first), layers `peek` apart collapsed and `gap` apart expanded.
pub fn ToastStack::heights(
  heights : Array[Double],
  gap : Double,
  peek : Double,
) -> (Double, Double) {
  let n = heights.length()
  if n == 0 {
    return (0.0, 0.0)
  }
  let mut expanded = gap * (n - 1).to_double()
  for h in heights {
    expanded = expanded + h
  }
  let mut collapsed = heights[n - 1] + peek * (n - 1).to_double()
  for i, h in heights {
    collapsed = collapsed.max(h + peek * (n - 1 - i).to_double())
  }
  (collapsed, expanded)
}

///|
/// How far toast `index` of `heights` is from the anchored edge, collapsed
/// expanded: the newest is at the edge.
pub fn ToastStack::distance(
  heights : Array[Double],
  index : Int32,
  gap : Double,
  peek : Double,
) -> (Double, Double) {
  let n = heights.length()
  let rank = (n - 1 - index).max(0).to_double()
  let mut newer = 0.0
  for j in (index + 1)..<n {
    newer = newer + heights[j]
  }
  (peek * rank, newer + gap * rank)
}

///|
fn toast_text_or(p : Prop[String?], default : String) -> () -> String {
  () => {
    match p.get() {
      Some(s) => s
      None => default
    }
  }
}

///|
fn toast_number_or(p : Prop[Double?], default : Double) -> () -> Double {
  () => {
    match p.get() {
      Some(n) => n
      None => default
    }
  }
}

///|
pub fn ToastStack::view(props : Props, cx : Scope) -> Element {
  let open_prop = props.bool_opt("open")
  let shown = () => {
    match open_prop.get() {
      Some(v) => v
      // Default open while mounted — guest hides by unmounting / open=false.
      None => true
    }
  }
  let close_on_escape = props.bool("close_on_escape", default=true)
  let g = cx.graph
  let placement = toast_text_or(props.text_prop("placement"), "bottom")
  let align = toast_text_or(props.text_prop("align"), "center")
  let bottom = () => placement() != "top"
  let peek = props.number_or_prop("collapsed_peek", 14.0)
  let gap = props.number_or_prop("expanded_gap", 14.0)
  let visible = props.number_or_prop("collapsed_visible", 3.0)
  let item_class = props.style_id("item_class")
  cx.provide(toast_stack_ctx, {
    swipe: () => ToastStack::swipe_direction(placement(), align()),
  })
  // Expanded while the pointer is on it.
  let hovered = g.signal(false)
  let expanded = () => hovered.get()
  let was = Ref(false)
  ignore(
    g.render_effect(() => {
      let now = expanded()
      g.untrack(() => {
        if was.val != now {
          was.val = now
          cx.emit_event({
            name: "expanded_change",
            checked: Some(now),
            number: None,
            string: None,
            json: None,
          })
        }
      })
    }),
  )
  // Each item's measured height, by index, and a version.
  let heights : Map[Int32, Double] = Map([])
  let heights_v = g.signal(0)
  let measured = (n : Int32) => {
    ignore(heights_v.get())
    Array::makei(n, j => heights.get(j).unwrap_or(0.0))
  }
  // The item each toast was last in: a toast moved to another item (one
  // before it went) starts where it was.
  let holder : Map[Int32, Element] = Map([])
  // Where the items were before this change of the toasts moved some
  // (by item id), for the items that took their toasts: the items' effects
  // run in no set order.
  let before : Map[Int32, (Double, Double)] = Map([])
  let round = Ref(-1)
  let panel = Element::new(cx)
    .role(@core.AX_ROLE_GROUP)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .style(() => props.style_id("popup_class").get())
    .focusable(() => false)
    .on_hover_in(() => ignore(hovered.set(true)))
    .on_hover_out(() => ignore(hovered.set(false)))
  // The toasts, oldest first, each in an item laid over the others
  // the anchored edge.
  ignore(
    panel.children_each(cx, at => {
      let i = at.index()
      let shown = () => {
        let n = at.count()
        let rank = n - 1 - i
        let keep = visible.get()
        let keep = if keep != keep || keep < 1.0 { 1 } else { keep.to_int() }
        expanded() || rank < keep
      }
      let el = Element::new(cx)
        .focusable(() => false)
        .style(() => item_class.get())
        .layout(@core.PROP_POS_TYPE, @spec.ENUMS_POS_TYPE_ABSOLUTE.to_double())
        .layout(@core.PROP_INSET_L, 0.0)
        .layout(@core.PROP_INSET_R, 0.0)
        .layout_follows(@core.PROP_INSET_T, () => {
          if bottom() {
            None
          } else {
            Some(0.0)
          }
        })
        .layout_follows(@core.PROP_INSET_B, () => {
          if bottom() {
            Some(0.0)
          } else {
            None
          }
        })
        .data("front", () => at.is_last())
        .data("expanded", expanded)
        // Past `collapsed_visible` while collapsed: out of sight.
        .hidden(() => !shown())
        .on_layout(frame => {
          let h = frame.height
          if h > 0.0 && heights.get(i) != Some(h) {
            heights[i] = h
            ignore(heights_v.update(v => v + 1))
          }
        })
      let first = Ref(true)
      ignore(
        g.render_effect(() => {
          let n = at.count()
          let open = expanded()
          let (collapsed, full) = ToastStack::distance(
            measured(n),
            i,
            gap.get(),
            peek.get(),
          )
          let d = if open { full } else { collapsed }
          let ty = if bottom() { -d } else { d }
          g.untrack(() => {
            if round.val != n {
              round.val = n
              before.clear()
            }
            match cx.child_list("children") {
              Some(list) =>
                match list.children().get(i) {
                  Some(kid) => {
                    match holder.get(kid) {
                      Some(prev) if !physical_equal(prev, el) => {
                        let (x, y) = match before.get(prev.id) {
                          Some(p) => p
                          None => prev.translation()
                        }
                        if !before.contains(el.id) {
                          before[el.id] = el.translation()
                        }
                        el.set_translate(x, y)
                        first.val = false
                      }
                      _ => ()
                    }
                    holder[kid] = el
                  }
                  None => ()
                }
              None => ()
            }
            if first.val {
              first.val = false
              el.set_translate(0.0, ty)
            } else {
              // At once under reduced motion.
              cx.spring_translate(el, 0.0, ty, 0.0, 0.0)
            }
          })
        }),
      )
      g.on_cleanup(() => {
        for kid, h in holder {
          if physical_equal(h, el) {
            holder.remove(kid)
            break
          }
        }
        heights.remove(i)
      })
      el
    }),
  )
  // The stack's height, collapsed or expanded.
  ignore(
    panel.layout_follows(@core.PROP_HEIGHT, () => {
      let n = match cx.child_list("children") {
        Some(list) => list.count()
        None => 0
      }
      let (collapsed, full) = ToastStack::heights(
        measured(n),
        gap.get(),
        peek.get(),
      )
      Some(if expanded() { full } else { collapsed })
    }),
  )
  let layer = Element::new(cx).focusable(() => false).child(panel)
  // Root stays in the tree but contributes no flow; host lifts `layer`.
  let root = Element::new(cx).focusable(() => false).child(layer)
  ignore(
    cx.overlay(
      Toast,
      layer~,
      popup=panel,
      open=shown,
      placement~,
      align~,
      offset=toast_number_or(props.number_prop("offset"), 8.0),
      margin=toast_number_or(props.number_prop("margin"), 12.0),
      close_on_escape=() => close_on_escape.get(),
      close_on_outside=() => false,
      on_dismiss=reason => {
        match reason {
          Cancel =>
            if close_on_escape.peek() {
              cx.emit_event(
                EmittedEvent::named_string("dismiss", reason.name()),
              )
            }
          _ => ()
        }
      },
      lifecycle=false,
    ),
  )
  root
}

///|
pub fn ToastStack::register(reg : Registry) -> Result[Unit, String] {
  reg.register(ToastStack::new())
}

///|
pub impl Component for ToastStack with fn spec() -> ComponentSpec {
  ToastStack::component_spec()
}

///|
pub impl Component for ToastStack with fn view(props : Props, cx : Scope) -> Element {
  ToastStack::view(props, cx)
}
