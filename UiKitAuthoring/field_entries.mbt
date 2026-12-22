///|
/// Stateful field entries (P6a batch 1, continued): `NumberInput`,
/// `SecureField`, and `OtpInput`, migrated from `UiKitReactive` as
/// typed registry entries following the `Switch` pilot shape (§3.2/§3.4).
/// The numeric helpers below are local copies of the `UiKitReactive`
/// field-input utilities (same semantics): this kernel package must not
/// import `UiKitReactive`.

///|
/// Clamp a numeric value within optional `[min, max]` bounds.
fn clamp_value(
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
fn parse_value_text(raw : String) -> Double? {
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
fn format_value_text(v : Double) -> String {
  let rounded = v.round()
  if (v - rounded).abs() < 0.000001 {
    "\{rounded.to_int()}"
  } else {
    let scaled = (v * 100.0).round() / 100.0
    "\{scaled}"
  }
}

///|
/// `NumberInput` props: caller-owned `value` signal, optional clamp
/// bounds, step, and disabled state.
pub(all) struct NumberInputProps {
  value : @Ui.Bind[Double]?
  initial : Double
  min : Double?
  max : Double?
  step : Double
  label : String
  disabled : Bool
  on_change : ((Double, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let number_input_props_key : @Ui.SlotKey[NumberInputProps] = @Ui.SlotKey::new()

///|
fn number_input_props_eq(a : NumberInputProps, b : NumberInputProps) -> Bool {
  same_bind(a.value, b.value) &&
  a.initial == b.initial &&
  a.min == b.min &&
  a.max == b.max &&
  a.step == b.step &&
  a.label == b.label &&
  a.disabled == b.disabled &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
/// The single change funnel: clamp, set the bound state, fire the
/// latest `on_change`; returns the clamped value now held. Mirrors
/// `stepper_apply`'s firing rule (see `segmented_stepper.mbt`).
fn number_apply(
  props_of : () -> NumberInputProps,
  internal : @Reactive.Signal[Double],
  raw : Double,
  source : @spec.ActionSource,
  fire_same~ : Bool,
) -> Double {
  let p = props_of()
  let state = bound(p.value, internal)
  let clamped = clamp_value(raw, min=p.min, max=p.max)
  if clamped == state.peek() && !fire_same {
    return clamped
  }
  state.set(clamped)
  match p.on_change {
    Some(cb) => cb(clamped, source)
    None => ()
  }
  clamped
}

///|
fn number_agent_hooks(
  props_of : () -> NumberInputProps,
  internal : @Reactive.Signal[Double],
) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      Map([
        ("value", Json::number(bound(p.value, internal).peek())),
        ("disabled", Json::boolean(p.disabled)),
      ])
    },
    invoke=fn(action, payload, source) {
      match action {
        "increment" => {
          let p = props_of()
          if p.disabled {
            Denied("NumberInput is disabled")
          } else {
            let eff = if p.step > 0.0 { p.step } else { 1.0 }
            let now = number_apply(
              props_of,
              internal,
              bound(p.value, internal).peek() + eff,
              source,
              fire_same=true,
            )
            Ok(Json::number(now))
          }
        }
        "decrement" => {
          let p = props_of()
          if p.disabled {
            Denied("NumberInput is disabled")
          } else {
            let eff = if p.step > 0.0 { p.step } else { 1.0 }
            let now = number_apply(
              props_of,
              internal,
              bound(p.value, internal).peek() - eff,
              source,
              fire_same=true,
            )
            Ok(Json::number(now))
          }
        }
        "set_value" => {
          let target : Double? = match payload {
            Number(n, ..) => Some(n)
            _ => None
          }
          match target {
            Some(v) =>
              if props_of().disabled {
                Denied("NumberInput is disabled")
              } else {
                let now = number_apply(
                  props_of,
                  internal,
                  v,
                  source,
                  fire_same=false,
                )
                Ok(Json::number(now))
              }
            None =>
              InvalidAction(
                "set_value expects a number payload for NumberInput",
              )
          }
        }
        _ => InvalidAction("unsupported NumberInput action: " + action)
      }
    },
  )
}

///|
fn number_input_setup(
  _env : KitEnv,
  props_of : () -> NumberInputProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, NumberInputProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal = @Reactive.Graph::default_graph().signal(props_of().initial)
  registrar.register(number_agent_hooks(props_of, internal))
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let control_cls = if p.disabled {
      @skin.part_class(
        design,
        "stepper.control",
        extra="flex-row items-center w-[148px] min-w-[148px] h-9 rounded-(--radius-control) border border-input bg-field shrink-0 opacity-40 shadow-(--shadow-raised)",
      )
    } else {
      @skin.part_class(
        design,
        "stepper.control",
        extra="flex-row items-center w-[148px] min-w-[148px] h-9 rounded-(--radius-control) border border-input bg-field shrink-0 shadow-(--shadow-raised) focus-within:border-primary focus-within:shadow-(--shadow-field-focus)",
      )
    }
    let now = bound(p.value, internal).get()
    let btn_cls = fn(at_end : Bool) {
      @skin.part_class(
        design,
        "stepper.button",
        extra="w-[34px] h-full shrink-0 bg-card hover:bg-hover items-center justify-center tabindex-[-1] \{at_limit(at_end)}",
      )
    }
    let dec = slot_el(
        "ui:row_button",
        "number-button",
        btn_cls(p.min is Some(m) && now <= m),
        role="button",
        disabled=p.disabled,
        testid="\{p.id}-dec",
      )
      .attr("aria-label", "Decrement")
      .on_ex("click", fn(_) {
        let cur = props_of()
        let eff = if cur.step > 0.0 { cur.step } else { 1.0 }
        ignore(
          number_apply(
            props_of,
            internal,
            bound(cur.value, internal).peek() - eff,
            @spec.ActionSource::User,
            fire_same=true,
          ),
        )
        None
      })
      .children([glyph_view(Minus, color=env.palette().label)])
    let inc = slot_el(
        "ui:row_button",
        "number-button",
        btn_cls(p.max is Some(m) && now >= m),
        role="button",
        disabled=p.disabled,
        testid="\{p.id}-inc",
      )
      .attr("aria-label", "Increment")
      .on_ex("click", fn(_) {
        let cur = props_of()
        let eff = if cur.step > 0.0 { cur.step } else { 1.0 }
        ignore(
          number_apply(
            props_of,
            internal,
            bound(cur.value, internal).peek() + eff,
            @spec.ActionSource::User,
            fire_same=true,
          ),
        )
        None
      })
      .children([glyph_view(Plus, color=env.palette().label)])
    let mut inp = with_identity(
        @Ui.ViewBuilder::make("ui:text_field"),
        "\{p.id}-input",
      )
      .attr("role", "textbox")
      .prop_str("value", format_value_text(bound(p.value, internal).peek()))
      .attr("placeholder", "0")
      .prop_str("placeholder", "0")
      .prop_str(
        "class", "flex-1 min-w-0 h-full px-2 bg-field text-sm font-medium tabular-nums text-foreground text-center",
      )
    if p.disabled {
      inp = inp.prop_bool("disabled", true).attr("aria-disabled", "true")
    } else {
      inp = inp
        .on_ex("keydown", fn(ev) {
          let by = match ev.key() {
            "ArrowUp" => 1.0
            "ArrowDown" => -1.0
            _ => return None
          }
          let cur = props_of()
          let eff = if cur.step > 0.0 { cur.step } else { 1.0 }
          ignore(
            number_apply(
              props_of,
              internal,
              bound(cur.value, internal).peek() + by * eff,
              @spec.ActionSource::User,
              fire_same=false,
            ),
          )
          None
        })
        .on_ex("input", fn(ev) {
          match parse_value_text(ev.value()) {
            Some(n) =>
              ignore(
                number_apply(
                  props_of,
                  internal,
                  n,
                  @spec.ActionSource::User,
                  fire_same=true,
                ),
              )
            None => ()
          }
          None
        })
    }
    inp = inp.dyn_attr("ui_prop:value", fn() {
      format_value_text(bound(props_of().value, internal).get())
    })
    let control = slot_el(
      "ui:hstack",
      "number-control",
      control_cls,
      role="spinbutton",
    ).children([
      dec,
      comp_col(class="w-px h-full shrink-0 bg-border"),
      inp.to_node(),
      comp_col(class="w-px h-full shrink-0 bg-border"),
      inc,
    ])
    if p.label == "" {
      comp_row(
        id=eff_testid(p.id, p.testid),
        class="items-center w-fit shrink-0",
        children=[control],
      )
    } else {
      comp_col(id=eff_testid(p.id, p.testid), class="gap-1.5 w-fit min-w-0", children=[
        text_el(p.label, class="text-[12px] font-semibold text-foreground"),
        comp_row(class="items-center shrink-0", children=[control]),
      ])
    }
  }
}

///|
/// `NumberInput` setup (System): a native text field plus the native stepper

///|
/// The `NumberInput` component definition (Styled).
pub fn number_input_def() -> ComponentDef[NumberInputProps] {
  define_component_with_key(
    @spec.number_input_spec(),
    number_input_setup,
    number_input_props_key,
    props_eq=number_input_props_eq,
    cache_view=true,
  )
}

///|
/// Thin mount function for `NumberInput` (the codegen shape, §4).
pub fn[Msg, R] number_input(
  value? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  min~ : Double? = None,
  max~ : Double? = None,
  step~ : Double = 1.0,
  label~ : String = "",
  disabled~ : Bool = false,
  on_change? : (Double) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-number-input" } else { testid }
  let props : NumberInputProps = {
    value,
    initial,
    min,
    max,
    step,
    label,
    disabled,
    on_change: match on_change {
      Some(cb) => Some(fn(v, _src) { cb(v) })
      None => None
    },
    id,
    testid,
  }
  mount_registered("NumberInput", number_input_props_key, props, key?)
}

///|
/// `SecureField` props: caller-owned `value` signal; `revealed` is an
/// optional caller-owned visibility signal (an internal one is created
/// in setup when absent, as in the `UiKitReactive` original).
pub(all) struct SecureFieldProps {
  value : @Ui.Bind[String]?
  initial : String
  label : String
  placeholder : String
  disabled : Bool
  revealed : @Ui.Bind[Bool]?
  initial_revealed : Bool
  on_change : ((String, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let secure_field_props_key : @Ui.SlotKey[SecureFieldProps] = @Ui.SlotKey::new()

///|
fn secure_field_props_eq(a : SecureFieldProps, b : SecureFieldProps) -> Bool {
  same_bind(a.value, b.value) &&
  a.initial == b.initial &&
  same_bind(a.revealed, b.revealed) &&
  a.initial_revealed == b.initial_revealed &&
  a.label == b.label &&
  a.placeholder == b.placeholder &&
  a.disabled == b.disabled &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn secure_apply(
  props_of : () -> SecureFieldProps,
  internal_val : @Reactive.Signal[String],
  next : String,
  source : @spec.ActionSource,
) -> String {
  let p = props_of()
  bound(p.value, internal_val).set(next)
  match p.on_change {
    Some(cb) => cb(next, source)
    None => ()
  }
  next
}

///|
fn secure_agent_hooks(
  props_of : () -> SecureFieldProps,
  internal_val : @Reactive.Signal[String],
  internal : @Reactive.Signal[Bool],
) -> AgentHooks {
  let eff_rev = fn() -> Bound[Bool] { bound(props_of().revealed, internal) }
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      Map([
        ("value", Json::string(bound(p.value, internal_val).peek())),
        ("revealed", Json::boolean(eff_rev().peek())),
        ("disabled", Json::boolean(p.disabled)),
      ])
    },
    invoke=fn(action, payload, source) {
      match action {
        "toggle_visibility" => {
          let sig = eff_rev()
          let now = !sig.peek()
          ignore(sig.set(now))
          Ok(Json::boolean(now))
        }
        "set_value" => {
          let target : String? = match payload {
            String(s) => Some(s)
            _ => None
          }
          match target {
            Some(v) =>
              if props_of().disabled {
                Denied("SecureField is disabled")
              } else {
                Ok(
                  Json::string(secure_apply(props_of, internal_val, v, source)),
                )
              }
            None =>
              InvalidAction(
                "set_value expects a string payload for SecureField",
              )
          }
        }
        _ => InvalidAction("unsupported SecureField action: " + action)
      }
    },
  )
}

///|
fn secure_field_setup_for(
  props_of : () -> SecureFieldProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, SecureFieldProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal_val = @Reactive.Graph::default_graph().signal(props_of().initial)
  let internal_rev = @Reactive.Graph::default_graph().signal(
    props_of().initial_revealed,
  )
  registrar.register(secure_agent_hooks(props_of, internal_val, internal_rev))
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let rev_sig = bound(p.revealed, internal_rev)
    let revealed_now = rev_sig.get()
    let mut inp = slot_el(
        "ui:text_field",
        "secure-field",
        @skin.part_class(design, "input.root", extra="flex-1 min-w-0"),
        role="textbox",
        disabled=p.disabled,
        testid="\{p.id}-input",
      )
      .prop_str("value", bound(p.value, internal_val).peek())
      .attr("placeholder", p.placeholder)
      .prop_str("placeholder", p.placeholder)
      .attr("data-revealed", if revealed_now { "true" } else { "false" })
      .attr("type", if revealed_now { "text" } else { "password" })
      .prop_bool("__secure", !revealed_now)
      .dyn_attr("ui_prop:value", fn() {
        bound(props_of().value, internal_val).get()
      })
    if !p.disabled {
      inp = inp.on_ex("input", fn(ev) {
        ignore(
          secure_apply(
            props_of,
            internal_val,
            ev.value(),
            @spec.ActionSource::User,
          ),
        )
        None
      })
    }
    let toggle : @Ui.ViewNode[Silent, @Ui.NoEnv] = slot_el(
        "ui:row_button",
        "secure-toggle",
        @skin.part_class(
          design,
          "button.root.secondary.md",
          extra="px-3 shrink-0",
        ),
        role="button",
        disabled=p.disabled,
        testid="\{p.id}-toggle",
      )
      .attr("aria-label", "Toggle password visibility")
      .on_ex("click", fn(_) {
        let cur = props_of()
        let sig = bound(cur.revealed, internal_rev)
        ignore(sig.set(!sig.peek()))
        None
      })
      .children([
        dyn_text_el(
          fn() {
            let cur = props_of()
            let sig = bound(cur.revealed, internal_rev)
            if sig.get() {
              "Hide"
            } else {
              "Show"
            }
          },
          class=@skin.part_class(design, "button.label.secondary"),
        ),
      ])
    let row_cls = if p.disabled {
      "w-full items-center gap-2 opacity-40"
    } else {
      "w-full items-center gap-2"
    }
    let field_row = comp_row(class=row_cls, children=[inp.to_node(), toggle])
    if p.label == "" {
      comp_col(
        id=eff_testid(p.id, p.testid),
        class="w-full max-w-[320px] gap-1.5",
        children=[field_row],
      )
    } else {
      comp_col(
        id=eff_testid(p.id, p.testid),
        class="w-full max-w-[320px] gap-1.5",
        children=[
          text_el(p.label, class="text-[12px] font-semibold text-foreground"),
          field_row,
        ],
      )
    }
  }
}

///|
/// `SecureField` setup (Styled): the skin-classed text field carrier plus a
/// skin-drawn reveal toggle.
fn secure_field_setup(
  _env : KitEnv,
  props_of : () -> SecureFieldProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, SecureFieldProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  secure_field_setup_for(props_of, registrar)
}

///|
/// The `SecureField` component definition (Styled).
pub fn secure_field_def() -> ComponentDef[SecureFieldProps] {
  define_component_with_key(
    @spec.secure_field_spec(),
    secure_field_setup,
    secure_field_props_key,
    props_eq=secure_field_props_eq,
    cache_view=true,
  )
}

///|
/// Thin mount function for `SecureField` (the codegen shape, §4).
pub fn[Msg, R] secure_field(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  label~ : String = "",
  placeholder~ : String = "Enter password...",
  disabled~ : Bool = false,
  revealed? : @Ui.Bind[Bool],
  initial_revealed~ : Bool = false,
  on_change? : (String) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-secure-field" } else { testid }
  let props : SecureFieldProps = {
    value,
    initial,
    label,
    placeholder,
    disabled,
    revealed,
    initial_revealed,
    on_change: match on_change {
      Some(cb) => Some(fn(v, _src) { cb(v) })
      None => None
    },
    id,
    testid,
  }
  mount_registered("SecureField", secure_field_props_key, props, key?)
}

///|
/// `OtpInput` props (internalizes `@behaviors.OtpState`, exposes `Bind[String]`).
pub(all) struct OtpInputProps {
  value : @Ui.Bind[String]?
  initial : String
  length : Int32
  alphanumeric : Bool
  label : String
  autofocus : Bool
  on_change : ((String) -> Unit)?
  on_complete : ((String, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let otp_input_props_key : @Ui.SlotKey[OtpInputProps] = @Ui.SlotKey::new()

///|
fn otp_input_props_eq(a : OtpInputProps, b : OtpInputProps) -> Bool {
  same_bind(a.value, b.value) &&
  a.initial == b.initial &&
  a.length == b.length &&
  a.alphanumeric == b.alphanumeric &&
  a.label == b.label &&
  a.autofocus == b.autofocus &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn otp_input_setup(
  _env : KitEnv,
  props_of : () -> OtpInputProps,
  _registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, OtpInputProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let internal = graph.signal(props_of().initial)
  let focused = graph.signal(false)
  // The characters of a code, as many as there are places.
  let read = fn(raw : String) -> String {
    let p = props_of()
    let st = @behaviors.OtpState::new(
      length=p.length,
      alphanumeric=p.alphanumeric,
    )
    ignore(st.input_at(0, raw))
    st.value()
  }
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let length = p.length.max(1)
    let code = read(bound(p.value, internal).get())
    let chars = code.to_array()
    let at = chars.length().min(length - 1)
    let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for i in 0..<length {
      let here = focused.get() && i == at
      let text = match chars.get(i) {
        Some(c) => c.to_string()
        None => ""
      }
      let inside : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = if text.is_empty() {
        if here {
          [
            @Ui.ViewBuilder::make("ui:vstack")
            .attr("data-slot", "otp-caret")
            .prop_str("class", @skin.part_class(design, "otp.caret"))
            .to_node(),
          ]
        } else {
          []
        }
      } else {
        [text_el(text, class=@skin.part_class(design, "otp.text"))]
      }
      kids.push(
        slot_el(
          "ui:vstack",
          "otp-slot",
          @skin.part_class(
            design,
            "otp.slot",
            extra=if here { "border-primary ring-1 ring-ring" } else { "" },
          ),
          state=if here {
            "active"
          } else if text.is_empty() {
            "empty"
          } else {
            "filled"
          },
          testid="\{p.id}-slot-\{i}",
        )
        .attr("aria-hidden", "true")
        .children(inside),
      )
    }
    // One field over the places takes the keys: typing, pasting, deleting and
    // what the system fills in go on as in any other field. Its own text is
    // not seen, and so small that a press lands behind it.
    kids.push(
      slot_el(
        "ui:text_field",
        "otp-input",
        "absolute inset-0 w-full h-full px-0 border-0 bg-transparent shadow-none text-[1px] opacity-[0.02]",
        role="textbox",
        testid="\{p.id}-input",
      )
      .attr("aria-label", p.label)
      .attr("autocomplete", "one-time-code")
      .attr("inputmode", if p.alphanumeric { "text" } else { "numeric" })
      .prop_bool("autofocus", p.autofocus)
      .attr("value", code)
      .prop_str("value", code)
      .on_ex("focus", fn(_) {
        ignore(focused.set(true))
        None
      })
      .on_ex("blur", fn(_) {
        ignore(focused.set(false))
        None
      })
      .on_ex("input", fn(ev) {
        let cur = props_of()
        let sig = bound(cur.value, internal)
        let before = read(sig.peek())
        let next = read(ev.value())
        if next == before {
          return None
        }
        sig.set(next)
        match cur.on_change {
          Some(cb) => cb(next)
          None => ()
        }
        if next.length() == cur.length.max(1) {
          match cur.on_complete {
            Some(cb) => cb(next, @spec.ActionSource::User)
            None => ()
          }
        }
        None
      })
      .to_node(),
    )
    comp_row(
      id=eff_testid(p.id, p.testid),
      class="relative items-center gap-2 w-fit",
      children=kids,
    )
  }
}

///|
pub fn otp_input_def() -> ComponentDef[OtpInputProps] {
  define_component_with_key(
    @spec.otp_input_spec(),
    otp_input_setup,
    otp_input_props_key,
    props_eq=otp_input_props_eq,
    cache_view=true,
  )
}

///|
/// Thin mount function for `OtpInput` (the codegen shape, §4).
pub fn[Msg, R] otp_input(
  value? : @Ui.Bind[String],
  initial~ : String = "",
  length~ : Int32 = 6,
  alphanumeric~ : Bool = false,
  label~ : String = "One-time code",
  autofocus~ : Bool = false,
  on_change? : (String) -> Unit,
  on_complete? : (String) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-otp" } else { testid }
  let props : OtpInputProps = {
    value,
    initial,
    length,
    alphanumeric,
    label,
    autofocus,
    on_change,
    on_complete: match on_complete {
      Some(cb) => Some(fn(v, _src) { cb(v) })
      None => None
    },
    id,
    testid,
  }
  mount_registered("OtpInput", otp_input_props_key, props, key?)
}
