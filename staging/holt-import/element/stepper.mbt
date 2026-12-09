///|
/// Minimal Stepper: optional controlled `value`, `default_value` → `own`,
/// `min` / `max` / `step`, `disabled`, typed `Change(number)`. Named parts
/// `decrement` / `increment` (like Checkbox `indicator`) own presses:
/// decrement → `shown - step`, increment → `shown + step`, both held to the
/// shared `NumericRange` (`numeric.mbt`) with no float noise. Keys: arrows
/// step, Page Up / Page Down move ten steps, Home / End go to `min` / `max`;
/// screen readers get the value text and `increment` / `decrement`.
/// `decrement_class` / `increment_class` style the parts. Controlled: press
/// emits only; the app writes `value` back.

///|
pub(all) struct StepperProps {
  /// App-controlled value when set (`Some`). `None` ⇒ uncontrolled `own`.
  value : Prop[Double?]
  /// Seed for `own` (read once, when the view runs).
  default_value : Prop[Double]
  /// Inclusive lower bound (default 0).
  min : Prop[Double]
  /// Inclusive upper bound (default 100); below `min` is treated as `min`.
  max : Prop[Double]
  /// Part-press delta (default 1); non-positive is treated as 1.
  step : Prop[Double]
  disabled : Prop[Bool]
  /// Style id of the decrement part (`decrementClass`).
  decrement_class : Prop[Int32]
  /// Style id of the increment part (`incrementClass`).
  increment_class : Prop[Int32]
  /// VoiceOver label.
  accessibility_label : Prop[String?]
}

///|
pub fn StepperProps::default() -> StepperProps {
  {
    value: Prop::value(None),
    default_value: Prop::value(0.0),
    min: Prop::value(0.0),
    max: Prop::value(100.0),
    step: Prop::value(1.0),
    disabled: Prop::value(false),
    decrement_class: Prop::value(NO_STYLE),
    increment_class: Prop::value(NO_STYLE),
    accessibility_label: Prop::value(None),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum StepperEvent {
  Change(Double)
}

///|
pub fn StepperEvent::name(self : StepperEvent) -> String {
  match self {
    Change(_) => "change"
  }
}

///|
pub fn StepperEvent::number(self : StepperEvent) -> Double {
  match self {
    Change(v) => v
  }
}

///|
pub(all) struct Stepper {
  mark : Unit
}

///|
pub fn Stepper::new() -> Stepper {
  { mark: (), }
}

///|
pub fn Stepper::component_spec() -> ComponentSpec {
  {
    name: "element::Stepper",
    js_name: "Stepper",
    props: [
      PropSpec::value("value", optional=true, ty=Number),
      PropSpec::value("default_value", optional=true, ty=Number),
      PropSpec::value("min", optional=true, ty=Number),
      PropSpec::value("max", optional=true, ty=Number),
      PropSpec::value("step", optional=true, ty=Number),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("decrement_class", optional=true, ty=StyleClass),
      PropSpec::value("increment_class", optional=true, ty=StyleClass),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("decrement"),
      PropSpec::slot("increment"),
    ],
    events: [EventSpec::new("change", payload=Number)],
  }
}

///|
/// The range a stepper holds its value to (`numeric.mbt`): `max` below
/// `min` is `min`, a non-positive step is 1.
pub fn Stepper::range(
  min : Double,
  max : Double,
  step : Double,
) -> NumericRange {
  NumericRange::new(min, max, Stepper::effective_step(step), Linear)
}

///|
/// Hold `v` to `[lo, hi]` (`NaN` → `lo`; `hi < lo` → `lo`).
pub fn Stepper::clamp(v : Double, lo : Double, hi : Double) -> Double {
  NumericRange::new(lo, hi, 0.0, Linear).clamp(v)
}

///|
/// Positive finite step, else `1`.
pub fn Stepper::effective_step(step : Double) -> Double {
  if step > 0.0 && !step.is_inf() {
    step
  } else {
    1.0
  }
}

///|
/// `Ctl`: the controlled prop and the instance's own value.
pub struct StepperCtl {
  props : StepperProps
  own : @reactive.Signal[Double]
}

///|
/// The value shown: controlled when set, else `own` (tracked).
pub fn StepperCtl::shown(self : StepperCtl) -> Double {
  match self.props.value.get() {
    Some(v) => v
    None => self.own.get()
  }
}

///|
/// `Ctl::request`: `None` when disabled; else always `Change(next)`
/// `own.set(next)` only when uncontrolled.
pub fn StepperCtl::request(self : StepperCtl, next : Double) -> StepperEvent? {
  if self.props.disabled.peek() {
    return None
  }
  if self.props.value.peek() is None {
    ignore(self.own.set(next))
  }
  Some(Change(next))
}

///|
/// Steps Page Up / Page Down move (as NumberInput's).
const STEPPER_PAGE_STEPS : Double = 10.0

///|
/// `shown` moved by `steps` steps (negative: down), held to the range. A
/// stepper adds its step to the value as it is (the platforms' steppers do
/// not snap to a grid), with no float noise (`0.1 + 0.2` is `0.3`).
pub fn Stepper::step_by(
  shown : Double,
  min : Double,
  max : Double,
  step : Double,
  steps : Double,
) -> Double {
  let range = Stepper::range(min, max, step)
  range.clamp(
    numeric_offset(range.clamp(shown), numeric_steps(range.step(), steps)),
  )
}

///|
/// Increment part press: bump `shown` by `step`, clamped.
pub fn Stepper::press_next(
  shown : Double,
  min : Double,
  max : Double,
  step : Double,
) -> Double {
  Stepper::step_by(shown, min, max, step, 1.0)
}

///|
/// Decrement part press: drop `shown` by `step`, clamped.
pub fn Stepper::press_prev(
  shown : Double,
  min : Double,
  max : Double,
  step : Double,
) -> Double {
  Stepper::step_by(shown, min, max, step, -1.0)
}

///|
fn Stepper::emit_change(ctl : StepperCtl, cx : Scope, next : Double) -> Unit {
  match ctl.request(next) {
    Some(Change(n)) => cx.emit_event(EmittedEvent::change_number(n))
    None => ()
  }
}

///|
/// Runs once: seeds `own`, binds the shown value and `disabled`. Decrement
/// and increment parts own presses (root has none).
pub fn Stepper::view(props : StepperProps, cx : Scope) -> Element {
  let ctl : StepperCtl = {
    props,
    own: cx.graph.signal(props.default_value.peek()),
  }
  let disabled = () => props.disabled.get()
  // Up (positive) or down by `steps` steps from the value shown.
  let nudge = (steps : Double) => {
    Stepper::emit_change(
      ctl,
      cx,
      Stepper::step_by(
        ctl.shown(),
        props.min.peek(),
        props.max.peek(),
        props.step.peek(),
        steps,
      ),
    )
  }
  let part = (
    style : Prop[Int32],
    slot : String,
    next : (Double, Double, Double, Double) -> Double,
  ) => {
    Element::new(cx)
    .disabled(disabled)
    .style(() => style.get())
    .on_press(() => {
      Stepper::emit_change(
        ctl,
        cx,
        next(ctl.shown(), props.min.peek(), props.max.peek(), props.step.peek()),
      )
    })
    .slot(slot)
  }
  Element::new(cx)
  .role(@core.AX_ROLE_ADJUSTABLE)
  .optional_accessibility_label(props.accessibility_label)
  .disabled(disabled)
  .value(() => Some(Number(ctl.shown())))
  .range(() => {
    let r = Stepper::range(props.min.get(), props.max.get(), props.step.get())
    (r.min(), r.max())
  })
  .accessibility_value_text(() => number_text(ctl.shown()))
  // VoiceOver's adjust gestures step like the parts.
  .accessibility_action("increment", () => nudge(1.0))
  .accessibility_action("decrement", () => nudge(-1.0))
  .on_key_down(key => {
    let range = Stepper::range(
      props.min.peek(),
      props.max.peek(),
      props.step.peek(),
    )
    match key {
      "ArrowRight" | "ArrowUp" => nudge(1.0)
      "ArrowLeft" | "ArrowDown" => nudge(-1.0)
      "PageUp" => nudge(STEPPER_PAGE_STEPS)
      "PageDown" => nudge(-STEPPER_PAGE_STEPS)
      "Home" => Stepper::emit_change(ctl, cx, range.min())
      "End" => Stepper::emit_change(ctl, cx, range.max())
      _ => return false
    }
    true
  })
  .child(part(props.decrement_class, "decrement", Stepper::press_prev))
  .child(part(props.increment_class, "increment", Stepper::press_next))
}

///|
pub fn Stepper::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Stepper::new())
}

///|
pub impl Component for Stepper with fn spec() -> ComponentSpec {
  Stepper::component_spec()
}

///|
pub impl Component for Stepper with fn view(props : Props, cx : Scope) -> Element {
  Stepper::view(
    {
      value: props.number_prop("value"),
      default_value: props.number_or_prop("default_value", 0.0),
      min: props.number_or_prop("min", 0.0),
      max: props.number_or_prop("max", 100.0),
      step: props.number_or_prop("step", 1.0),
      disabled: props.bool("disabled"),
      decrement_class: props.style_id("decrement_class"),
      increment_class: props.style_id("increment_class"),
      accessibility_label: props.string_prop("accessibilityLabel"),
    },
    cx,
  )
}
