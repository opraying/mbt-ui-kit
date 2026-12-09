///|
/// Styled specialized field inputs: `secure_field` (password + show/hide toggle)
/// and `number_input` (stepper buttons, min/max clamping, step) (`holt/components`).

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
pub fn secure_field(
  value : @view.Signal[String],
  label~ : String = "",
  placeholder~ : String = "Enter password...",
  disabled~ : Bool = false,
  revealed~ : @view.Signal[Bool]? = None,
  on_change~ : ((String) -> Unit)? = None,
  id~ : String = "kit-secure-field",
) -> @view.ViewNode {
  let build = fn(rev_sig : @view.Signal[Bool]) -> @view.ViewNode {
    let input_node = @view.input(
        value=value.peek(),
        placeholder~,
        class=part_class("input.root", extra="flex-1 min-w-0"),
        on_input=if disabled {
          None
        } else {
          Some(fn(v) {
            value.set(v)
            match on_change {
              Some(cb) => cb(v)
              None => ()
            }
          })
        },
        id=id + "-input",
      )
      .dyn_str_prop("value", fn() { value.get() })
      .dyn_str_prop("secure", fn() { if rev_sig.get() { "0" } else { "1" } })
      .dyn_str_prop("type", fn() {
        if rev_sig.get() {
          "text"
        } else {
          "password"
        }
      })
    let toggle_btn = @view.pressable(
      id=id + "-toggle",
      class=part_class(
        "button.root.secondary.sm",
        extra="h-[32] px-2.5 shrink-0",
      ),
      on_click=if disabled {
        None
      } else {
        Some(fn() { rev_sig.update(fn(b) { !b }) })
      },
      children=[
        @view.text_dyn(
          fn() { if rev_sig.get() { "Hide" } else { "Show" } },
          class="text-[12] font-semibold text-label",
        ),
      ],
    ).str_prop("accessibilityLabel", "Toggle password visibility")
    let row_cls = if disabled {
      "w-full items-center gap-2 opacity-40"
    } else {
      "w-full items-center gap-2"
    }
    let field_row = @view.row(class=row_cls, children=[input_node, toggle_btn])
    if label == "" {
      @view.column(id~, class="w-full max-w-[320] gap-1", children=[field_row])
    } else {
      @view.column(id~, class="w-full max-w-[320] gap-1", children=[
        @view.text(label, class="text-[12] font-semibold text-label"),
        field_row,
      ])
    }
  }
  match revealed {
    Some(s) => build(s)
    None =>
      @view.scoped(tag="secure-field:" + id, fn() {
        build(@view.create_signal(false))
      })
  }
}

///|
/// Numeric input with decrement/increment stepper buttons, editable text entry,
/// configurable `step`, and `[min, max]` clamping.
pub fn number_input(
  value : @view.Signal[Double],
  min~ : Double? = None,
  max~ : Double? = None,
  step~ : Double = 1.0,
  label~ : String = "",
  disabled~ : Bool = false,
  on_change~ : ((Double) -> Unit)? = None,
  id~ : String = "kit-number-input",
) -> @view.ViewNode {
  let eff_step = if step > 0.0 { step } else { 1.0 }
  let apply = fn(raw : Double) {
    let clamped = clamp_number(raw, min~, max~)
    value.set(clamped)
    match on_change {
      Some(cb) => cb(clamped)
      None => ()
    }
  }
  let dec = fn() { apply(value.peek() - eff_step) }
  let inc = fn() { apply(value.peek() + eff_step) }
  // Fixed intrinsic width (32+1+80+1+32) so flex cards cannot crush − / value / +.
  let control_cls = part_class(
    "stepper.control",
    extra=if disabled {
      "flex-row items-center w-[148] min-w-[148] h-[32] rounded-(--radius-control) border border-input bg-field self-start shrink-0 opacity-40 shadow-(--shadow-raised)"
    } else {
      "flex-row items-center w-[148] min-w-[148] h-[32] rounded-(--radius-control) border border-input bg-field self-start shrink-0 shadow-(--shadow-raised)"
    },
  )
  let control = @view.row(class=control_cls, children=[
    @view.pressable(
      id=id + "-dec",
      class=part_class(
        "stepper.button",
        extra="w-[32] h-[32] shrink-0 bg-surface hover:bg-hover items-center justify-center",
      ),
      on_click=if disabled { None } else { Some(dec) },
      children=[@view.text("-", class="text-[12] font-bold text-label")],
    ).str_prop("accessibilityLabel", "Decrement"),
    @view.view(class="w-[1] h-[32] shrink-0 bg-line"),
    @view.input(
      value=format_number_text(value.peek()),
      placeholder="0",
      class="w-[80] h-[32] shrink-0 px-2 bg-field text-[13] font-mono font-semibold text-label text-center",
      on_input=if disabled {
        None
      } else {
        Some(fn(txt) {
          match parse_number_text(txt) {
            Some(n) => apply(n)
            None => ()
          }
        })
      },
      id=id + "-input",
    ).dyn_str_prop("value", fn() { format_number_text(value.get()) }),
    @view.view(class="w-[1] h-[32] shrink-0 bg-line"),
    @view.pressable(
      id=id + "-inc",
      class=part_class(
        "stepper.button",
        extra="w-[32] h-[32] shrink-0 bg-surface hover:bg-hover items-center justify-center",
      ),
      on_click=if disabled { None } else { Some(inc) },
      children=[@view.text("+", class="text-[12] font-bold text-label")],
    ).str_prop("accessibilityLabel", "Increment"),
  ]).str_prop("accessibilityRole", @a11y.normalize_role("spinbutton"))
  if label == "" {
    @view.row(id~, class="items-center self-start shrink-0", children=[control])
  } else {
    // Stack label above the stepper so − / value / + are not crushed beside long copy.
    @view.column(id~, class="gap-1.5 self-start min-w-0", children=[
      @view.text(label, class="text-[12] font-semibold text-label"),
      @view.row(class="items-center shrink-0", children=[control]),
    ])
  }
}
