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
  on_press : ((@spec.ActionSource) -> Unit)?
  testid : String
}

///|
/// The one static props key for `Button`.
pub let button_props_key : @Ui.SlotKey[ButtonProps] = @Ui.SlotKey::new()

///|
/// `Button` props equality: config by `==`, callback excluded (§3.2).
fn button_props_eq(a : ButtonProps, b : ButtonProps) -> Bool {
  a.label == b.label &&
  a.variant == b.variant &&
  a.size == b.size &&
  a.disabled == b.disabled &&
  a.testid == b.testid
}

///|
/// Drive one press through the single channel with the latest props.
/// Returns `false` (no callback) when disabled.
fn button_press(
  props_of : () -> ButtonProps,
  source : @spec.ActionSource,
) -> Bool {
  let p = props_of()
  if p.disabled {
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
      ])
    },
    invoke=fn(action, _payload, source) {
      match action {
        "press" =>
          if button_press(props_of, source) {
            Ok(Json::null())
          } else {
            Denied("Button is disabled")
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
  fn(_h, env2, _props) {
    let p = props_of()
    let design = env2.design.get()
    let root_cls = @recipes.part_class(
      design,
      "button.root.\{p.variant}.\{p.size}",
      extra=if p.disabled { "" } else { button_motion },
    )
    let label_cls = @recipes.part_class(
      design,
      button_label_key(p.variant, p.size),
    )
    let tid = if p.testid.is_empty() { None } else { Some(p.testid) }
    let mut b = slot_el(
      "ui:row_button",
      "button-root",
      root_cls,
      role="button",
      state=if p.disabled { "disabled" } else { "idle" },
      disabled=p.disabled,
      testid?=tid,
    )
    if !p.disabled {
      b = b.on_ex("click", fn(_) {
        ignore(button_press(props_of, @spec.ActionSource::User))
        None
      })
    }
    b.children([
      slot_el("ui:label", "button-label", label_cls)
      .prop_str("text", p.label)
      .text_child(p.label),
    ])
  }
}

///|
/// Kit variant -> native bezel variant token understood by the host's
/// `ui:button` (`None` = default push button).
fn button_system_variant(variant : String) -> String? {
  match variant {
    "primary" | "success" | "info" => Some("accent")
    "destructive" | "danger" | "warning" => Some("destructive")
    "ghost" => Some("borderless")
    "secondary" | "outline" => Some("secondary")
    _ => None
  }
}

///|
/// `Button` setup (System): the native `ui:button` element (NSButton on
/// AppKit). Label, variant token and disabled travel as props; the native
/// control reports `click`, which goes through the same press channel.
fn button_system_setup(
  _env : KitEnv,
  props_of : () -> ButtonProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, ButtonProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  registrar.register(button_agent_hooks(props_of))
  fn(_h, _env2, _props) {
    let p = props_of()
    let tid = if p.testid.is_empty() { None } else { Some(p.testid) }
    let mut b = slot_el(
        "ui:button",
        "button-root",
        "",
        role="button",
        state=if p.disabled { "disabled" } else { "idle" },
        disabled=p.disabled,
        testid?=tid,
      )
      .attr("aria-label", p.label)
      .prop_str("title", p.label)
      .prop_bool("disabled", p.disabled)
    match button_system_variant(p.variant) {
      Some(v) => b = b.prop_str("variant", v)
      None => ()
    }
    if !p.disabled {
      b = b.on_ex("click", fn(_) {
        ignore(button_press(props_of, @spec.ActionSource::User))
        None
      })
    }
    b.text_child(p.label)
  }
}

///|
/// The `Button` component definition (Styled + System).
pub fn button_def() -> ComponentDef[ButtonProps] {
  define_component_with_key(
    @spec.button_spec(),
    button_setup,
    button_props_key,
    impls=[Styled, System],
    props_eq=button_props_eq,
    system_setup=button_system_setup,
  )
}

///|
/// Thin mount function for `Button` (codegen shape, §4).
pub fn[PProps, Msg, R] button(
  h : @Ui.ViewCtx[PProps],
  label : String,
  variant~ : String = "primary",
  size~ : String = "md",
  disabled~ : Bool = false,
  on_press? : (@spec.ActionSource) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let props : ButtonProps = {
    label,
    variant,
    size,
    disabled,
    on_press,
    testid,
  }
  mount_builtin(h, "Button", button_props_key, props, key?)
}
