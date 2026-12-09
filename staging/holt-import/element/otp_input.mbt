///|
/// `OtpInput`: a fixed-length numeric one-time code (an SMS code, an
/// authenticator's), entered into cells, with no look of its own.
/// One native text field over the cells owns the keyboard: the platform's
/// typing, input methods, paste and the text field screen readers know.
/// It asks for the number keyboard and one-time-code autofill, is a secure
/// field while `masked`, and keeps its caret at the end (a selection it
/// reports elsewhere is set back). The cells are parts that show the code.
/// - **Edits** are read from what the field reports (`OtpInput::diff`): the
/// characters it lost at its end are removed from the code (Backspace
/// removes the last digit), the digits it gained are added at the end
/// while the code is shorter than `length` (full-width digits as ASCII
/// ones, anything else dropped), and text bringing `length` digits
/// more at once (a paste, an autofilled code) replaces the code with its
/// first `length` (`OtpInput::edit`).
/// - **Edits build on the code as the user typed it**: a controlled
/// `value` comes back a JS turn after `change`, maybe after the next key
/// the codes the input reported coming back are not set again
/// (`OtpInput::echoed`), a `value` the app sets otherwise is.
/// - **The field holds the code**: what the edit dropped (a letter, a digit
/// past `length`) is taken out of the field's text again.
/// - **The cells**: the one that takes the next digit (`min(len, length -
/// 1)`) is `focus:` while the field has the focus, with a caret part
/// while it is empty that blinks (500 ms, held for 300 ms after an edit).

///|
/// How long the caret shows and hides while it blinks (ms).
const OTP_BLINK : Double = 500.0

///|
/// How long the caret holds after an edit before it blinks again (ms).
const OTP_BLINK_PAUSE : Double = 300.0

///|
/// What a filled cell shows while `masked`.
const OTP_MASK : String = "\u{2022}"

///|
/// How many reported codes the input waits to see come back as `value`.
const OTP_ECHOES : Int32 = 16

///|
pub(all) struct OtpInput {
  mark : Unit
}

///|
pub fn OtpInput::new() -> OtpInput {
  { mark: (), }
}

///|
pub fn OtpInput::component_spec() -> ComponentSpec {
  {
    name: "element::OtpInput",
    js_name: "OtpInput",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("default_value", optional=true, ty=Text),
      PropSpec::value("length", optional=true, ty=Number),
      PropSpec::value("masked", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("groups", optional=true, ty=Number),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("cell_class", optional=true, ty=StyleClass),
      PropSpec::value("group_class", optional=true, ty=StyleClass),
      PropSpec::value("caret_class", optional=true, ty=StyleClass),
      PropSpec::value("field_class", optional=true, ty=StyleClass),
    ],
    events: [
      EventSpec::new("change", payload=Text),
      EventSpec::new("complete", payload=Structured(ts="{ value: string }")),
      EventSpec::new("focus", payload=Void),
      EventSpec::new("blur", payload=Void),
    ],
  }
}

///|
/// `length` as a cell count: whole, at least 0 (`NaN` is 0).
pub fn OtpInput::cell_count(v : Double) -> Int32 {
  if v != v || v < 0.0 {
    0
  } else {
    v.to_int()
  }
}

///|
/// How many groups `requested` splits `length` cells into: at least one, at most
/// one per cell.
pub fn OtpInput::group_count(length : Int32, requested : Int32) -> Int32 {
  let r = if requested < 1 { 1 } else { requested }
  let most = if length < 1 { 1 } else { length }
  if r > most {
    most
  } else {
    r
  }
}

///|
/// The groups of `length` cells split into `requested` as evenly as they
/// go: `(first cell, cell count)` each.
pub fn OtpInput::groups_of(
  length : Int32,
  requested : Int32,
) -> Array[(Int32, Int32)] {
  let n = OtpInput::group_count(length, requested)
  let per = (length + n - 1) / n
  let per = if per < 1 { 1 } else { per }
  let out = []
  for start = 0; start < length; start = start + per {
    let count = if start + per > length { length - start } else { per }
    out.push((start, count))
  }
  out
}

///|
/// `c` as an ASCII digit: itself, or a full-width digit's (`０`–`９`, an
/// East Asian input method's).
pub fn OtpInput::digit(c : Char) -> Char? {
  if c >= '0' && c <= '9' {
    return Some(c)
  }
  let n = c.to_int() - '０'.to_int()
  if n >= 0 && n <= 9 {
    ('0'.to_int() + n).to_char()
  } else {
    None
  }
}

///|
fn otp_chars(s : String) -> Array[Char] {
  let out = []
  for c in s {
    out.push(c)
  }
  out
}

///|
fn otp_string(chars : ArrayView[Char]) -> String {
  let sb = StringBuilder()
  for c in chars {
    sb.write_char(c)
  }
  sb.to_string()
}

///|
/// What the field lost at its end (characters) and what it gained, from
/// `before` to `after`.
pub fn OtpInput::diff(before : String, after : String) -> (Int32, String) {
  let a = otp_chars(before)
  let b = otp_chars(after)
  let mut prefix = 0
  while prefix < a.length() && prefix < b.length() && a[prefix] == b[prefix] {
    prefix = prefix + 1
  }
  (a.length() - prefix, otp_string(b[prefix:]))
}

///|
/// The code after an edit of `shown` that removed `deleted` characters at
/// its end and inserted `inserted`: its digits appended while the code is
/// shorter than `length`, or, `length` of them at once, the code replaced
/// by the first `length`.
pub fn OtpInput::edit(
  shown : String,
  deleted : Int32,
  inserted : String,
  length : Int32,
) -> String {
  let digits = otp_chars(inserted).filter_map(OtpInput::digit)
  if length > 0 && digits.length() >= length {
    return otp_string(digits[:length])
  }
  let chars = otp_chars(shown)
  let keep = chars.length() - deleted
  let chars = chars[:if keep < 0 { 0 } else { keep }].to_owned()
  for d in digits {
    if chars.length() >= length {
      break
    }
    chars.push(d)
  }
  otp_string(chars[:])
}

///|
/// Takes `value` out of `echoes`, the codes the input reported and has not
/// seen come back, with those reported before it: whether it is one of
/// them (the app took the user's change, maybe a key or more behind).
pub fn OtpInput::echoed(echoes : Array[String], value : String) -> Bool {
  for at, e in echoes {
    if e == value {
      for _ in 0..<=at {
        ignore(echoes.remove(0))
      }
      return true
    }
  }
  false
}

///|
/// Runs once: the code, the field, the groups of cells, the caret.
pub fn OtpInput::view(props : Props, cx : Scope) -> Element {
  let g = cx.graph
  let value = props.text_prop("value")
  let length = props.number_or_prop("length", 6.0).map(OtpInput::cell_count)
  let masked = props.bool("masked")
  let disabled = props.bool("disabled")
  let groups = props
    .number_or_prop("groups", 1.0)
    .map(v => if v != v { 1 } else { v.to_int() })
  let cell_class = props.style_id("cell_class")
  let group_class = props.style_id("group_class")
  let caret_class = props.style_id("caret_class")
  let own = g.signal(props.text_prop("default_value").peek().unwrap_or(""))
  let code = () => {
    match value.get() {
      Some(v) => v
      None => own.get()
    }
  }
  let chars = g.memo(() => otp_chars(code()))
  // What the field holds, as far as the input knows; `field_rev` moves on
  // each time it is set, so the field gets it even when the input's last
  // word was the same text (a dropped letter taken out again).
  let field = Ref(g.untrack(code))
  let field_rev = g.signal(0)
  let set_field = (text : String) => {
    field.val = text
    ignore(field_rev.set(field_rev.peek() + 1))
  }
  // The code as the user edited it: what the next edit applies to.
  let typed = Ref(field.val)
  // The codes reported and not yet seen come back as `value`.
  let echoes : Array[String] = []
  let focused = g.signal(false)
  // The caret's blinking: shown, and the timer that hides and shows it.
  let caret_on = g.signal(true)
  let blink : Ref[Timer?] = Ref(None)
  let blink_stop = () => {
    match blink.val {
      Some(t) => t.cancel()
      None => ()
    }
    blink.val = None
  }
  // Shows the caret, then blinks it after `hold`: hidden for `OTP_BLINK`,
  // shown for `OTP_BLINK`, and so on. Under reduced motion it stays shown.
  let blink_start = (hold : Double) => {
    blink_stop()
    ignore(caret_on.set(true))
    if cx.host.reduce_motion() {
      return
    }
    blink.val = Some(
      cx.set_timeout(hold, () => {
        ignore(caret_on.set(false))
        blink.val = Some(
          cx.set_interval(OTP_BLINK, () => {
            ignore(caret_on.set(!caret_on.peek()))
          }),
        )
      }),
    )
  }

  // A code the app sets (or the own one) is the code edits apply to and
  // the field's text, unless it is a change the user made coming back.
  ignore(
    g.render_effect(() => {
      let v = code()
      g.untrack(() => {
        if OtpInput::echoed(echoes, v) {
          return
        }
        echoes.clear()
        typed.val = v
        if field.val != v {
          set_field(v)
        }
      })
    }),
  )

  // The field, once built: edits put its caret back at the end.
  let field_el : Ref[Element?] = Ref(None)
  let caret_to_end = () => {
    match field_el.val {
      Some(el) => el.select_range(field.val.length(), field.val.length())
      None => ()
    }
  }
  let changed = (text : String) => {
    let n = length.peek()
    let (deleted, inserted) = OtpInput::diff(field.val, text)
    let shown = typed.val
    let next = OtpInput::edit(shown, deleted, inserted, n)
    if next != shown {
      typed.val = next
      if echoes.length() == OTP_ECHOES {
        ignore(echoes.remove(0))
      }
      echoes.push(next)
      if value.peek() is None {
        ignore(own.set(next))
      }
      if focused.peek() {
        blink_start(OTP_BLINK_PAUSE)
      }
      cx.emit_event(EmittedEvent::change_string(next))
      if otp_chars(next).length() == n {
        cx.emit_event(
          EmittedEvent::named_json("complete", { "value": Json::string(next) }),
        )
      }
    }
    // The field shows `text` now; when the edit dropped part of it, the
    // binding sends the code back, the caret at its end.
    set_field(next)
    if next != text {
      caret_to_end()
    }
  }

  // The cell that takes the next digit.
  let active = () => {
    let last = length.get() - 1
    let len = chars.get().length()
    if last < 0 {
      0
    } else if len < last {
      len
    } else {
      last
    }
  }
  let cell = (ix : Int32) => {
    let digit = () => chars.get().get(ix)
    Element::new(cx)
    .focused(() => focused.get() && !disabled.get() && active() == ix)
    .disabled(() => disabled.get())
    .style(() => cell_class.get())
    .text(() => {
      match digit() {
        Some(_) if masked.get() => OTP_MASK
        Some(c) => c.to_string()
        None => ""
      }
    })
    .child(
      Element::new(cx)
      .style(() => caret_class.get())
      .hidden(() => {
        !(focused.get() && caret_on.get() && digit() is None && active() == ix)
      }),
    )
  }

  let root = Element::new(cx).disabled(() => disabled.get())
  root
  .region()
  .each(
    cx,
    () => OtpInput::groups_of(length.get(), groups.get()),
    key=grp => "\{grp.0}:\{grp.1}",
    row=(grp, _) => {
      let (start, count) = g.untrack(grp)
      // The field tells screen readers the code; the cells repeat it.
      let el = Element::new(cx)
        .disabled(() => disabled.get())
        .style(() => group_class.get())
        .accessibility_hidden(() => true)
      for ix in start..<(start + count) {
        ignore(el.child(cell(ix)))
      }
      el
    },
  )
  let input = Element::input(cx)
    .layout(@core.PROP_POS_TYPE, @spec.ENUMS_POS_TYPE_ABSOLUTE.to_double())
    .layout(@core.PROP_INSET_T, 0.0)
    .layout(@core.PROP_INSET_R, 0.0)
    .layout(@core.PROP_INSET_B, 0.0)
    .layout(@core.PROP_INSET_L, 0.0)
    .layout(@core.PROP_PADDING_T, 0.0)
    .layout(@core.PROP_PADDING_R, 0.0)
    .layout(@core.PROP_PADDING_B, 0.0)
    .layout(@core.PROP_PADDING_L, 0.0)
    .style(() => props.style_id("field_class").get())
    .role(@core.AX_ROLE_TEXT)
    .disabled(() => disabled.get())
    .focusable(() => !disabled.get())
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .input_option(CaretHidden(true))
    .input_option(AutoCorrect(false))
    .auto_capitalize(@core.INPUT_CAPS_NONE)
    .keyboard_type(() => @core.INPUT_KEYBOARD_NUMBER)
    .auto_fill(@core.INPUT_FILL_ONE_TIME_CODE)
    // Screen readers do not read a masked code.
    .secure(() => masked.get())
    .text(() => {
      ignore(field_rev.get())
      field.val
    })
    .on_change_text(changed)
    // The caret stays at the end: nothing is edited in the middle.
    .on_selection_change((start, end) => {
      let at = field.val.length()
      if start != at || end != at {
        caret_to_end()
      }
    })
    .on_focus(() => {
      ignore(focused.set(true))
      blink_start(OTP_BLINK)
      cx.emit_event(EmittedEvent::focus())
    })
    .on_blur(() => {
      ignore(focused.set(false))
      blink_stop()
      cx.emit_event(EmittedEvent::blur())
    })
  field_el.val = Some(input)
  ignore(root.child(input))
  cx.register_method("focus", _ => {
    if !disabled.peek() {
      input.take_focus()
    }
    None
  })
  root
}

///|
pub fn OtpInput::register(reg : Registry) -> Result[Unit, String] {
  reg.register(OtpInput::new())
}

///|
pub impl Component for OtpInput with fn spec() -> ComponentSpec {
  OtpInput::component_spec()
}

///|
pub impl Component for OtpInput with fn view(props : Props, cx : Scope) -> Element {
  OtpInput::view(props, cx)
}
