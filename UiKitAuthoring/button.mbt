///|
/// Pilot component: `Button` (Styled + System impls; P2 §8). Stateless apart
/// from the press channel: `on_press` is the single callback (§3.4) shared by
/// user clicks and agent `act("press")`.

///|
/// Props of the pilot `Button`. `variant`: `"primary" | "secondary" |
/// "outline" | "ghost" | "destructive" | "danger" | "success" | "warning" |
/// "info"`; `size`: `"sm" | "md" | "lg" | "icon"`.
pub(all) struct ButtonProps {
  label : String
  variant : String
  size : String
  disabled : Bool
  /// Busy with what the press began: a turning ring in place of `leading`, and
  /// no more presses.
  loading : Bool
  leading : @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]?
  trailing : @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]?
  /// The text a click puts on the clipboard; a check mark confirms it until the
  /// pointer or the keyboard leaves the button.
  copies : String
  class : String
  on_press : ((@spec.ActionSource) -> Unit)?
  testid : String
}

///|
/// The one static props key for `Button`.
pub let button_props_key : @Ui.SlotKey[ButtonProps] = @Ui.SlotKey::new()

///|
/// `Button` props equality: config by `==`, callback/message excluded (§3.2).
fn button_props_eq(a : ButtonProps, b : ButtonProps) -> Bool {
  a.label == b.label &&
  a.variant == b.variant &&
  a.size == b.size &&
  a.disabled == b.disabled &&
  a.loading == b.loading &&
  // Views cannot be compared.
  a.leading is None &&
  b.leading is None &&
  a.trailing is None &&
  a.copies == b.copies &&
  b.trailing is None &&
  a.class == b.class &&
  a.testid == b.testid
}

///|
/// Drive one press through the single channel with the latest props.
/// Returns `false` (no callback) when disabled or loading.
fn button_press(
  props_of : () -> ButtonProps,
  source : @spec.ActionSource,
) -> Bool {
  let p = props_of()
  if p.disabled || p.loading {
    return false
  }
  match p.on_press {
    Some(cb) => cb(source)
    None => ()
  }
  true
}

///|
fn button_agent_hooks(props_of : () -> ButtonProps) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      Map([
        ("label", Json::string(p.label)),
        ("variant", Json::string(p.variant)),
        ("disabled", Json::boolean(p.disabled)),
        ("loading", Json::boolean(p.loading)),
      ])
    },
    invoke=fn(action, _payload, source) {
      match action {
        "press" =>
          if button_press(props_of, source) {
            Ok(Json::null())
          } else {
            Denied(
              if props_of().loading {
                "Button is loading"
              } else {
                "Button is disabled"
              },
            )
          }
        _ => InvalidAction("unsupported Button action: " + action)
      }
    },
  )
}

///|
/// Hover/press motion utilities applied to enabled Styled buttons (same as
/// the legacy `UiKit.button`).
let button_motion : String = "hover:[translate:var(--lift-x)_var(--lift-y)] active:[translate:var(--press-x)_var(--press-y)] active:[scale:var(--press-scale)]"

///|
/// The colour of the text on a button of this kind, for the ring.
fn button_ink(variant : String, palette : @skin.SemanticPalette) -> UInt32 {
  match variant {
    "secondary" | "outline" | "ghost" => palette.label
    _ => palette.on_accent
  }
}

///|
fn button_label_key(variant : String, size : String) -> String {
  match size {
    "sm" | "lg" | "icon" => "button.label.\{variant}.\{size}"
    _ => "button.label.\{variant}"
  }
}

///|
/// `Button` setup (Styled): `row_button` root + label from the env design's
/// `button.root.<variant>.<size>` / `button.label.*` parts.
fn button_setup(
  _env : KitEnv,
  props_of : () -> ButtonProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, ButtonProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  registrar.register(button_agent_hooks(props_of))
  let copied = @Reactive.Graph::default_graph().signal(false)
  let settle = fn() { if copied.peek() { ignore(copied.set(false)) } }
  fn(_h, env2, _props) {
    let p = props_of()
    let design = env2.design()
    let live = !p.disabled && !p.loading
    let base_extra = if live { button_motion } else { "" }
    let extra = if p.class.is_empty() {
      base_extra
    } else if base_extra.is_empty() {
      p.class
    } else {
      "\{base_extra} \{p.class}"
    }
    let root_cls = @skin.part_class_or(
      design,
      "button.root.\{p.variant}.\{p.size}",
      fallback="button.root.secondary.md",
      extra~,
    )
    let label_cls = @skin.part_class(
      design,
      button_label_key(p.variant, p.size),
    )
    let tid = if p.testid.is_empty() { None } else { Some(p.testid) }
    let mut b = slot_el(
      "ui:row_button",
      "button-root",
      root_cls,
      role="button",
      state=if p.disabled {
        "disabled"
      } else if p.loading {
        "loading"
      } else {
        "idle"
      },
      disabled=p.disabled,
      testid?=tid,
    )
    if p.loading {
      b = b.attr("aria-busy", "true")
    }
    if live {
      b = b.on_ex("click", fn(ev) {
        let text = props_of().copies
        if !text.is_empty() {
          ev.set_clipboard_text(text)
          ignore(copied.set(true))
        }
        ignore(button_press(props_of, @spec.ActionSource::User))
        None
      })
    }
    if !p.copies.is_empty() {
      b = b
        .prop_bool("hover_enabled", true)
        .on_ex("hover", fn(ev) {
          if !ev.checked() {
            settle()
          }
          None
        })
        .on_ex("blur", fn(_) {
          settle()
          None
        })
    }
    // An icon button shows its picture; the label is its name.
    let icon_only = p.size == "icon" && (p.loading || p.leading is Some(_))
    if icon_only {
      b = b.attr("aria-label", p.label)
    }
    let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    if p.loading {
      kids.push(
        spinner_view(
          color=button_ink(p.variant, env2.palette()),
          size=if p.size == "sm" { 12 } else { 14 },
        ),
      )
    } else if !p.copies.is_empty() && copied.get() {
      kids.push(glyph_view(Check, color=button_ink(p.variant, env2.palette())))
    } else if p.leading is Some(n) {
      kids.push(content_slot(n))
    }
    if icon_only {
      ()
    } else if !p.label.is_empty() {
      kids.push(
        slot_el("ui:label", "button-label", label_cls)
        .prop_str("text", p.label)
        .text_child(p.label),
      )
    }
    if p.trailing is Some(n) {
      kids.push(content_slot(n))
    }
    b.children(kids)
  }
}

///|
/// The `Button` component definition (Styled).
pub fn button_def() -> ComponentDef[ButtonProps] {
  define_component_with_key(
    @spec.button_spec(),
    button_setup,
    button_props_key,
    props_eq=button_props_eq,
    cache_view=true,
  )
}

///|
/// Thin mount function for `Button` (codegen shape, §4). `leading` and
/// `trailing` are for an icon before and after the text. With `size="icon"`
/// `leading` stands alone and `label` is what assistive technology reads.
/// `copies` is a text for the clipboard; a check mark takes the place of
/// `leading` once it is there.
pub fn[Msg, R] button(
  label : String,
  variant~ : String = "primary",
  size~ : String = "md",
  disabled~ : Bool = false,
  loading~ : Bool = false,
  leading? : @Ui.ViewNode[Msg, R],
  trailing? : @Ui.ViewNode[Msg, R],
  copies~ : String = "",
  on_press? : (@spec.ActionSource) -> Unit,
  class~ : String = "",
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let props : ButtonProps = {
    label,
    variant,
    size,
    disabled,
    loading,
    leading: leading.map(fn(n) { pack_content(n) }),
    trailing: trailing.map(fn(n) { pack_content(n) }),
    copies,
    class,
    on_press,
    testid,
  }
  mount_registered(
    "Button",
    button_props_key,
    props,
    key?,
    on_emit=content_on_emit(),
  )
}
