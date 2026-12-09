///|
/// `NumberInput`: a number typed in a field or stepped with buttons
/// keys, with no look of its own.
/// - **The value** is `value` (controlled: once the app passes a number it
/// owns the value, its `null` an empty field) or the input's own
/// `default_value` (followed until the user edits). `change(number |
/// null)` reports each number the field reads as (typing, a step, a screen
/// reader's increment); while the user types it may be outside `min`
/// `max`, and leaving the field or Return holds it to them and reports
/// that. `submit(number | null)` on Return, `focus` / `blur` with the field.
/// - **The field** is a native input part: it keeps a text that is a number
/// on the way to one (`-`, `1.`), other keyboards' digits, signs
/// decimal comma made ASCII; any other edit is put back. It shows the
/// app's value unless that is the number it holds already (what the user
/// types stays: `1.`, `0.50`).
/// - **Steps** (`step`, default 1; Page Up / Page Down ten) move the text
/// keeping its decimals, the step's and a bound's, held to `min` / `max`
/// at a bound a step does nothing. Keys are WAI-ARIA's spin button keys
/// repeating while held and firing while the field edits; Home / End stay
/// the field's.
/// - **Parts**: the `decrement` button, the `prefix` slot, the field, the
/// `suffix` slot and the `increment` button; with `controls_right` the
/// field between the slots and a `controls` column with the increment over
/// the decrement. Buttons are no focus stop and hidden from screen
/// readers, disabled where a step does nothing; on the desktops a press
/// moves the focus to the field.
/// - **Accessibility**: the root is the spin button (label, the number
/// the field's text as the value text, `increment` / `decrement`).

///|
const NUMBER_INPUT_VALUE_TS : String = "number | null"

///|
/// Steps Page Up / Page Down move.
const NUMBER_INPUT_PAGE_STEPS : Double = 10.0

///|
pub(all) struct NumberInputProps {
  /// The value (controlled) once the app passes a number; its `None` after
  /// that is an empty field.
  value : Prop[Double?]
  /// The value at first while `value` is not set (default none: an empty
  /// field). Followed until the user edits.
  default_value : Prop[Double?]
  /// The smallest value when set. Steps stop at it; a typed value below it
  /// is held to it when the field is left or Return is pressed.
  min : Prop[Double?]
  /// The largest value when set; one below `min` is `min`.
  max : Prop[Double?]
  /// How far a step goes (default 1); one that is not a positive number is 1.
  step : Prop[Double]
  /// No typing, steps or focus.
  disabled : Prop[Bool]
  /// The text can be selected and copied but not changed, by typing or by
  /// steps; the buttons are disabled.
  read_only : Prop[Bool]
  /// Shown while the field is empty.
  placeholder : Prop[String?]
  /// What screen readers say for the input.
  accessibility_label : Prop[String?]
  /// Both buttons right of the field in the `controls` part (read once).
  controls_right : Prop[Bool]
  input_class : Prop[Int32]
  decrement_class : Prop[Int32]
  increment_class : Prop[Int32]
  controls_class : Prop[Int32]
}

///|
pub fn NumberInputProps::default() -> NumberInputProps {
  {
    value: Prop::value(None),
    default_value: Prop::value(None),
    min: Prop::value(None),
    max: Prop::value(None),
    step: Prop::value(1.0),
    disabled: Prop::value(false),
    read_only: Prop::value(false),
    placeholder: Prop::value(None),
    accessibility_label: Prop::value(None),
    controls_right: Prop::value(false),
    input_class: Prop::value(NO_STYLE),
    decrement_class: Prop::value(NO_STYLE),
    increment_class: Prop::value(NO_STYLE),
    controls_class: Prop::value(NO_STYLE),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum NumberInputEvent {
  /// The number the field reads as changed (`None`: empty, `-`).
  Change(Double?)
  /// Return in the field: its value, held to `min` / `max`.
  Submit(Double?)
  Focus
  Blur
}

///|
pub fn NumberInputEvent::name(self : NumberInputEvent) -> String {
  match self {
    Change(_) => "change"
    Submit(_) => "submit"
    Focus => "focus"
    Blur => "blur"
  }
}

///|
/// The event's number (`None` for an empty field, `focus` and `blur`).
pub fn NumberInputEvent::number(self : NumberInputEvent) -> Double? {
  match self {
    Change(v) | Submit(v) => v
    Focus | Blur => None
  }
}

///|
/// The event as the guest gets it: `change` / `submit` carry a number or
/// `null`.
pub fn NumberInputEvent::emitted(self : NumberInputEvent) -> EmittedEvent {
  let name = self.name()
  match self {
    Focus => EmittedEvent::focus()
    Blur => EmittedEvent::blur()
    Change(Some(n)) | Submit(Some(n)) =>
      { name, checked: None, number: Some(n), string: None, json: None, }
    Change(None) | Submit(None) => EmittedEvent::named_json(name, Json::null())
  }
}

///|
pub(all) struct NumberInput {
  mark : Unit
}

///|
pub fn NumberInput::new() -> NumberInput {
  { mark: (), }
}

///|
pub fn NumberInput::component_spec() -> ComponentSpec {
  {
    name: "element::NumberInput",
    js_name: "NumberInput",
    props: [
      PropSpec::value("value", optional=true, ty=Number),
      PropSpec::value("default_value", optional=true, ty=Number),
      PropSpec::value("min", optional=true, ty=Number),
      PropSpec::value("max", optional=true, ty=Number),
      PropSpec::value("step", optional=true, ty=Number),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("readonly", optional=true, ty=Bool),
      PropSpec::value("placeholder", optional=true, ty=Text),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("controls_right", optional=true, ty=Bool),
      PropSpec::value("input_class", optional=true, ty=StyleClass),
      PropSpec::value("decrement_class", optional=true, ty=StyleClass),
      PropSpec::value("increment_class", optional=true, ty=StyleClass),
      PropSpec::value("controls_class", optional=true, ty=StyleClass),
      PropSpec::slot("decrement"),
      PropSpec::slot("increment"),
      PropSpec::slot("prefix"),
      PropSpec::slot("suffix"),
    ],
    events: [
      EventSpec::new("change", payload=Structured(ts=NUMBER_INPUT_VALUE_TS)),
      EventSpec::new("submit", payload=Structured(ts=NUMBER_INPUT_VALUE_TS)),
      EventSpec::new("focus", payload=Void),
      EventSpec::new("blur", payload=Void),
    ],
  }
}

///|
/// `min` and `max`, each a finite number or none, `max` not below `min`.
pub fn NumberInput::bounds(min : Double?, max : Double?) -> (Double?, Double?) {
  let finite = (v : Double?) => {
    match v {
      Some(x) if !x.is_nan() && !x.is_inf() => Some(x)
      _ => None
    }
  }
  let min = finite(min)
  let max = match (min, finite(max)) {
    (Some(lo), Some(hi)) if hi < lo => Some(lo)
    (_, hi) => hi
  }
  (min, max)
}

///|
/// Positive finite step, else `1`.
pub fn NumberInput::effective_step(step : Double) -> Double {
  if step > 0.0 && !step.is_inf() {
    step
  } else {
    1.0
  }
}

///|
/// `Ctl`: what the input's parts and listeners share.
pub struct NumberInputCtl {
  props : NumberInputProps
  /// What the field shows (its text binding's last text).
  text : @reactive.Signal[String]
  /// Moves on each time the field is to get `text` again (an edit taken
  /// back to the text it had).
  priv rev : @reactive.Signal[Int32]
  /// The number the field holds: the last it reported, or the app's.
  priv mut held : Double?
  /// The app passed a number as `value`: it owns the value from then on.
  priv mut controlled : Bool
  /// The user edited or stepped: `default_value` is no longer followed.
  priv mut touched : Bool
  /// A step's text, shown once the app's value follows the step.
  priv mut pending : (Double, String)?
  priv mut focused : Bool
  priv cx : Scope
}

///|
fn NumberInputCtl::emit(self : NumberInputCtl, ev : NumberInputEvent) -> Unit {
  self.cx.emit_event(ev.emitted())
}

///|
/// `min` and `max` (tracked).
fn NumberInputCtl::bounds(self : NumberInputCtl) -> (Double?, Double?) {
  NumberInput::bounds(self.props.min.get(), self.props.max.get())
}

///|
/// The step `steps` steps make (tracked).
fn NumberInputCtl::step_size(self : NumberInputCtl, steps : Double) -> Double {
  numeric_steps(NumberInput::effective_step(self.props.step.get()), steps)
}

///|
/// The number the field reads as (tracked).
pub fn NumberInputCtl::shown(self : NumberInputCtl) -> Double? {
  parse_number(self.text.get())
}

///|
/// The field shows `text`, sent to it even when it is the text the field's
/// binding sent last (the field holds the user's edit by now).
fn NumberInputCtl::show(self : NumberInputCtl, text : String) -> Unit {
  ignore(self.text.set(text))
  ignore(self.rev.set(self.rev.peek() + 1))
}

///|
/// Reports `n` when it is not the number the field holds.
fn NumberInputCtl::report(self : NumberInputCtl, n : Double?) -> Unit {
  if self.held != n {
    self.held = n
    self.emit(Change(n))
  }
}

///|
/// Whether a step up (`up`) by `steps` steps can change the value
/// (tracked): from the numbers, as `step` decides.
pub fn NumberInputCtl::can_step(
  self : NumberInputCtl,
  up : Bool,
  steps : Double,
) -> Bool {
  if self.props.disabled.get() || self.props.read_only.get() {
    return false
  }
  let (min, max) = self.bounds()
  numeric_can_step_text(self.text.get(), up, self.step_size(steps), min, max)
}

///|
/// The field's text changed: kept when it is a number or on the way to one
/// (other keyboards' digits and signs made ASCII), else the field goes back
/// to its text.
fn NumberInputCtl::edit(self : NumberInputCtl, typed : String) -> Unit {
  let before = self.text.peek()
  if self.props.read_only.peek() {
    self.show(before)
    return
  }
  let normalized = normalize_number_text(typed)
  if !is_number_text(normalized) {
    self.show(before)
    return
  }
  self.touched = true
  self.pending = None
  self.show(normalized)
  self.report(parse_number(normalized))
}

///|
/// A key, a button or a screen reader's step up (`up`) by `steps` steps.
/// The app that owns the value hears it and moves the field by setting its
/// value; else the field moves at once.
pub fn NumberInputCtl::step(
  self : NumberInputCtl,
  up : Bool,
  steps : Double,
) -> Unit {
  if self.props.disabled.peek() || self.props.read_only.peek() {
    return
  }
  let (min, max) = self.bounds()
  guard numeric_step_text(self.text.peek(), up, self.step_size(steps), min, max)
    is Some(next) else {
    return
  }
  self.touched = true
  let n = parse_number(next)
  if self.controlled {
    if n is Some(v) {
      self.pending = Some((v, next))
    }
    self.emit(Change(n))
  } else {
    self.show(next)
    self.report(n)
  }
}

///|
/// The field was left or Return pressed: a value out of range is held to
/// `min` / `max` and reported, and the field shows the app's value (an edit
/// the app did not take goes); a text that reads as no number stays.
/// Returns the number committed, held to the range.
pub fn NumberInputCtl::commit(self : NumberInputCtl) -> Double? {
  let text = self.text.peek()
  let typed = parse_number(text)
  let (min, max) = self.bounds()
  let held = typed.map(v => numeric_clamp_to(v, min, max))
  if held is Some(_) {
    self.report(held)
  }
  self.pending = None
  if self.controlled {
    let value = match self.props.value.peek() {
      Some(v) if !v.is_nan() && !v.is_inf() => Some(v)
      _ => None
    }
    self.held = value
    if typed != value {
      self.show(
        match value {
          Some(v) => number_text(v)
          None => ""
        },
      )
    }
  } else {
    match (typed, held) {
      (Some(t), Some(h)) if t != h => self.show(number_text(h))
      _ => ()
    }
  }
  held
}

///|
/// The app set `value`: the field shows it, unless it is the number the
/// field holds (what the user is typing stays: `1.`, `0.50`).
fn NumberInputCtl::follow(self : NumberInputCtl, value : Double?) -> Unit {
  if value is Some(_) {
    self.controlled = true
  }
  if !self.controlled || self.held == value {
    return
  }
  self.held = value
  let shown = match (self.pending, value) {
    (Some((n, text)), Some(v)) if n == v => text
    _ =>
      match value {
        Some(v) => number_text(v)
        None => ""
      }
  }
  self.pending = None
  self.show(shown)
}

///|
/// `default_value` changed while the app does not own the value and the
/// user has not edited: the field shows it.
fn NumberInputCtl::seed(self : NumberInputCtl, value : Double?) -> Unit {
  if self.controlled || self.touched || self.held == value {
    return
  }
  self.held = value
  self.show(
    match value {
      Some(v) => number_text(v)
      None => ""
    },
  )
}

///|
/// A finite number or none.
fn number_input_finite(v : Double?) -> Double? {
  match v {
    Some(x) if !x.is_nan() && !x.is_inf() => Some(x)
    _ => None
  }
}

///|
/// Runs once: the field between the buttons and the slots, the keys, the
/// screen readers' value and actions.
pub fn NumberInput::view(props : NumberInputProps, cx : Scope) -> Element {
  let g = cx.graph
  let initial = number_input_finite(props.value.peek())
  let controlled = initial is Some(_)
  let start = if controlled {
    initial
  } else {
    number_input_finite(props.default_value.peek())
  }
  let ctl : NumberInputCtl = {
    props,
    text: g.signal(
      match start {
        Some(v) => number_text(v)
        None => ""
      },
    ),
    rev: g.signal(0),
    held: start,
    controlled,
    touched: false,
    pending: None,
    focused: false,
    cx,
  }
  // The app's value, and the default while it owns none.
  ignore(
    g.render_effect(() => {
      let value = number_input_finite(props.value.get())
      g.untrack(() => ctl.follow(value))
    }),
  )
  ignore(
    g.render_effect(() => {
      let value = number_input_finite(props.default_value.get())
      g.untrack(() => ctl.seed(value))
    }),
  )
  let disabled = () => props.disabled.get()
  let submit = () => {
    let v = ctl.commit()
    ctl.emit(Submit(v))
  }
  let field = Element::input(cx)
    .style(() => props.input_class.get())
    .on_focus(() => {
      ctl.focused = true
      ctl.emit(Focus)
    })
    .on_blur(() => {
      ctl.focused = false
      ignore(ctl.commit())
      ctl.emit(Blur)
    })
    .disabled(disabled)
    .focusable(() => !disabled())
    .input_option(AutoCorrect(false))
    // Read-only: selectable and focusable, not editable.
    .input_option_with(() => ReadOnly(props.read_only.get()))
    // Up / Down step, they do not move the caret.
    .input_option(NavigationKeys(true))
    // Phones' decimal pads have no minus sign.
    .keyboard_type(() => {
      match ctl.bounds().0 {
        Some(lo) if lo >= 0.0 => @core.INPUT_KEYBOARD_DECIMAL
        _ => @core.INPUT_KEYBOARD_NUMERIC
      }
    })
    .placeholder(() => props.placeholder.get().unwrap_or(""))
    .text(() => {
      ignore(ctl.rev.get())
      ctl.text.get()
    })
    .on_change_text(text => ctl.edit(text))
  ignore(field.on_submit(_ => submit()))
  // The buttons step the field from wherever the focus is and never take
  // it; on the desktops a press moves the focus to the field, on touch
  // screens it leaves it (no keyboard comes up). Screen readers step the
  // root, so the buttons are hidden from them.
  let button = (up : Bool) => {
    let (class, slot) = if up {
      (props.increment_class, "increment")
    } else {
      (props.decrement_class, "decrement")
    }
    Element::new(cx)
    .style(() => class.get())
    .disabled(() => !ctl.can_step(up, 1.0))
    .on_press(() => {
      ctl.step(up, 1.0)
      if cx.is_desktop() && !ctl.focused {
        field.take_focus()
      }
    })
    .focusable(() => false)
    .accessibility_hidden(() => true)
    .slot(slot)
  }
  let root = Element::new(cx)
    .role(@core.AX_ROLE_SPINBUTTON)
    .optional_accessibility_label(props.accessibility_label)
    .disabled(disabled)
    .value(() => ctl.shown().map(n => Number(n)))
    .accessibility_value_text(() => ctl.text.get())
    .accessibility_action("increment", () => ctl.step(true, 1.0))
    .accessibility_action("decrement", () => ctl.step(false, 1.0))
    // WAI-ARIA's spin button keys, repeating while held, fire while the
    // field edits. Return is the field's
    // submit (`on_submit`), as; typing, Backspace, Home / End
    // paste are the field's too.
    .on_key("up", () => ctl.step(true, 1.0), when_=Always)
    .on_key("down", () => ctl.step(false, 1.0), when_=Always)
    .on_key(
      "pageup",
      () => ctl.step(true, NUMBER_INPUT_PAGE_STEPS),
      when_=Always,
    )
    .on_key(
      "pagedown",
      () => ctl.step(false, NUMBER_INPUT_PAGE_STEPS),
      when_=Always,
    )
  if props.controls_right.peek() {
    root
    .slot("prefix")
    .child(field)
    .slot("suffix")
    .child(
      Element::new(cx)
      .style(() => props.controls_class.get())
      .disabled(disabled)
      .child(button(true))
      .child(button(false)),
    )
  } else {
    root
    .child(button(false))
    .slot("prefix")
    .child(field)
    .slot("suffix")
    .child(button(true))
  }
}

///|
pub fn NumberInput::register(reg : Registry) -> Result[Unit, String] {
  reg.register(NumberInput::new())
}

///|
pub impl Component for NumberInput with fn spec() -> ComponentSpec {
  NumberInput::component_spec()
}

///|
pub impl Component for NumberInput with fn view(props : Props, cx : Scope) -> Element {
  NumberInput::view(
    {
      value: props.number_prop("value"),
      default_value: props.number_prop("default_value"),
      min: props.number_prop("min"),
      max: props.number_prop("max"),
      step: props.number_or_prop("step", 1.0),
      disabled: props.bool("disabled"),
      read_only: props.bool("readonly"),
      placeholder: props.string_prop("placeholder"),
      accessibility_label: props.string_prop("accessibilityLabel"),
      controls_right: props.bool("controls_right"),
      input_class: props.style_id("input_class"),
      decrement_class: props.style_id("decrement_class"),
      increment_class: props.style_id("increment_class"),
      controls_class: props.style_id("controls_class"),
    },
    cx,
  )
}
