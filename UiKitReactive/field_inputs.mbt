///|
/// Styled specialized field inputs: `secure_field` (password + show/hide toggle)
/// and `number_input` (stepper buttons, min/max clamping, step) (`holt/ui/components`).

///|
/// Clamp a numeric value within optional `[min, max]` bounds.
pub fn clamp_number(
  v : Double,
  min~ : Double? = None,
  max~ : Double? = None,
) -> Double {
  let lo = match min {
    Some(m) => if v < m { m } else { v }
    None => v
  }
  match max {
    Some(m) => if lo > m { m } else { lo }
    None => lo
  }
}

///|
/// Parse a trimmed decimal number string (optional leading `-`, digits, optional `.`).
pub fn parse_number_text(raw : String) -> Double? {
  let s = raw.trim().to_owned()
  if s == "" {
    return None
  }
  let mut neg = false
  let mut idx = 0
  let chars = s.to_array()
  if chars[0] == '-' {
    neg = true
    idx = 1
  } else if chars[0] == '+' {
    idx = 1
  }
  if idx >= chars.length() {
    return None
  }
  let mut int_part = 0.0
  let mut frac_part = 0.0
  let mut frac_scale = 0.1
  let mut seen_dot = false
  let mut seen_digit = false
  while idx < chars.length() {
    let ch = chars[idx]
    if ch == '.' {
      if seen_dot {
        return None
      }
      seen_dot = true
    } else if ch >= '0' && ch <= '9' {
      seen_digit = true
      let d = (ch.to_int() - '0'.to_int()).to_double()
      if seen_dot {
        frac_part = frac_part + d * frac_scale
        frac_scale = frac_scale * 0.1
      } else {
        int_part = int_part * 10.0 + d
      }
    } else {
      return None
    }
    idx += 1
  }
  if !seen_digit {
    return None
  }
  let total = int_part + frac_part
  Some(if neg { -total } else { total })
}

///|
/// Format a numeric value cleanly (integer form when whole, otherwise 2-decimal rounded).
pub fn format_number_text(v : Double) -> String {
  let rounded = v.round()
  if (v - rounded).abs() < 0.000001 {
    "\{rounded.to_int()}"
  } else {
    let scaled = (v * 100.0).round() / 100.0
    "\{scaled}"
  }
}

///|
/// Password input with a built-in Show / Hide visibility toggle.
pub fn[Msg, R] secure_field(
  value : @Reactive.Signal[String],
  label~ : String = "",
  placeholder~ : String = "Enter password...",
  disabled~ : Bool = false,
  revealed~ : @Reactive.Signal[Bool]? = None,
  on_change~ : ((String) -> Unit)? = None,
  id~ : String = "kit-secure-field",
) -> @Ui.ViewNode[Msg, R] {
  let build = fn(rev_sig : @Reactive.Signal[Bool]) -> @Ui.ViewNode[Msg, R] {
    let mut inp_b = comp_with_identity(
        @Ui.ViewBuilder::make("ui:text_field"),
        id + "-input",
        None,
        None,
      )
      .attr("role", "textbox")
      .prop_str("value", value.peek())
      .prop_str("placeholder", placeholder)
      .attr("placeholder", placeholder)
      .prop_str("class", part_class("input.root", extra="flex-1 min-w-0"))
      .dyn_attr("ui_prop:value", fn() { value.get() })
      .dyn_attr("data-revealed", fn() {
        if rev_sig.get() {
          "true"
        } else {
          "false"
        }
      })
      .dyn_attr("type", fn() { if rev_sig.get() { "text" } else { "password" } })
    if disabled {
      inp_b = inp_b.prop_bool("disabled", true).attr("aria-disabled", "true")
    } else {
      inp_b = inp_b.on_ex("input", fn(ev) {
        let v = ev.value()
        ignore(value.set(v))
        match on_change {
          Some(cb) => cb(v)
          None => ()
        }
        None
      })
    }
    let toggle_btn = comp_pressable(
      id=id + "-toggle",
      class=part_class(
        "button.root.secondary.sm",
        extra="h-[32px] px-2.5 shrink-0",
      ),
      disabled~,
      accessibility_label=Some("Toggle password visibility"),
      on_click=Some(fn() { ignore(rev_sig.set(!rev_sig.peek())) }),
      children=[
        comp_dyn_text(
          fn() { if rev_sig.get() { "Hide" } else { "Show" } },
          class="text-[12px] font-semibold text-foreground",
        ),
      ],
    )
    let row_cls = if disabled {
      "w-full items-center gap-2 opacity-40"
    } else {
      "w-full items-center gap-2"
    }
    let field_row = comp_row(class=row_cls, children=[
      inp_b.to_node(),
      toggle_btn,
    ])
    if label == "" {
      comp_col(id~, class="w-full max-w-[320px] gap-1", children=[field_row])
    } else {
      comp_col(id~, class="w-full max-w-[320px] gap-1", children=[
        comp_text(label, class="text-[12px] font-semibold text-foreground"),
        field_row,
      ])
    }
  }
  match revealed {
    Some(s) => build(s)
    None =>
      reactive_scoped(key="secure-field:" + id, fn() {
        build(owned_signal(false))
      })
  }
}

///|
/// Numeric input with decrement/increment stepper buttons, editable text entry,
/// configurable `step`, and `[min, max]` clamping.
pub fn[Msg, R] number_input(
  value : @Reactive.Signal[Double],
  min~ : Double? = None,
  max~ : Double? = None,
  step~ : Double = 1.0,
  label~ : String = "",
  disabled~ : Bool = false,
  on_change~ : ((Double) -> Unit)? = None,
  id~ : String = "kit-number-input",
) -> @Ui.ViewNode[Msg, R] {
  let eff_step = if step > 0.0 { step } else { 1.0 }
  let apply = fn(raw : Double) {
    let clamped = clamp_number(raw, min~, max~)
    ignore(value.set(clamped))
    match on_change {
      Some(cb) => cb(clamped)
      None => ()
    }
  }
  let dec = fn() { apply(value.peek() - eff_step) }
  let inc = fn() { apply(value.peek() + eff_step) }
  let control_cls = part_class(
    "stepper.control",
    extra=if disabled {
      "flex-row items-center w-[148px] min-w-[148px] h-[32px] rounded-(--radius-control) border border-input bg-field self-start shrink-0 opacity-40 shadow-(--shadow-raised)"
    } else {
      "flex-row items-center w-[148px] min-w-[148px] h-[32px] rounded-(--radius-control) border border-input bg-field self-start shrink-0 shadow-(--shadow-raised)"
    },
  )
  let control = comp_row(class=control_cls, role="spinbutton", children=[
    comp_pressable(
      id=id + "-dec",
      class=part_class(
        "stepper.button",
        extra="w-[32px] h-[32px] shrink-0 bg-card hover:bg-hover items-center justify-center",
      ),
      disabled~,
      accessibility_label=Some("Decrement"),
      on_click=Some(dec),
      children=[comp_text("-", class="text-[12px] font-bold text-foreground")],
    ),
    comp_box(class="w-[1px] h-[32px] shrink-0 bg-border"),
    comp_input(
      value=format_number_text(value.peek()),
      placeholder="0",
      class="w-[80px] h-[32px] shrink-0 px-2 bg-field text-[13px] font-mono font-semibold text-foreground text-center",
      disabled~,
      on_input=Some(fn(txt) {
        match parse_number_text(txt) {
          Some(n) => apply(n)
          None => ()
        }
      }),
      value_fn=Some(fn() { format_number_text(value.get()) }),
      id=id + "-input",
    ),
    comp_box(class="w-[1px] h-[32px] shrink-0 bg-border"),
    comp_pressable(
      id=id + "-inc",
      class=part_class(
        "stepper.button",
        extra="w-[32px] h-[32px] shrink-0 bg-card hover:bg-hover items-center justify-center",
      ),
      disabled~,
      accessibility_label=Some("Increment"),
      on_click=Some(inc),
      children=[comp_text("+", class="text-[12px] font-bold text-foreground")],
    ),
  ])
  if label == "" {
    comp_row(id~, class="items-center self-start shrink-0", children=[control])
  } else {
    comp_col(id~, class="gap-1.5 self-start min-w-0", children=[
      comp_text(label, class="text-[12px] font-semibold text-foreground"),
      comp_row(class="items-center shrink-0", children=[control]),
    ])
  }
}
