///|
/// Pilot component: `Switch` (Styled impl only), following the controlled /
/// uncontrolled pattern of spec §3.2. The internal signal for the
/// uncontrolled case is created once in setup (inside the instance owner),
/// never in render (§4 N9).

///|
/// Props of the pilot `Switch`. `checked` is the controlled signal;
/// `default_checked` seeds the internal signal used when `checked` is
/// absent. `on_change` is the single callback channel (§3.4).
pub(all) struct SwitchProps {
  checked : @Reactive.Signal[Bool]?
  default_checked : Bool
  on_change : ((Bool, @spec.ActionSource) -> Unit)?
  disabled : Bool
  testid : String
}

///|
/// The one static props key for `Switch` (the codegen shape: a
/// module-level `pub let` per component). `switch_def` packs/unpacks
/// through this key, and so does the thin `switch` mount function.
pub let switch_props_key : @Ui.SlotKey[SwitchProps] = @Ui.SlotKey::new()

///|
/// `Switch` props equality: `Signal` by physical identity, config by `==`,
/// callback excluded (spec §3.2 generation rule).
fn switch_props_eq(a : SwitchProps, b : SwitchProps) -> Bool {
  let checked_eq = match (a.checked, b.checked) {
    (Some(x), Some(y)) => physical_equal(x, y)
    (None, None) => true
    _ => false
  }
  checked_eq &&
  a.default_checked == b.default_checked &&
  a.disabled == b.disabled &&
  a.testid == b.testid
}

///|
/// `Switch` setup (Styled): creates the uncontrolled internal signal once,
/// then renders track+thumb via `slot_el` with classes from the current
/// env design. The click handler reads the latest props through
/// `props_of()` at invocation time (never a render-captured copy).
fn switch_setup(
  _env : KitEnv,
  props_of : () -> SwitchProps,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, SwitchProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let initial = props_of()
  let internal = @Reactive.Graph::default_graph().signal(
    initial.default_checked,
  )
  fn(_h, env2, _props) {
    let p = props_of()
    let design = env2.design.get()
    let effective = p.checked.unwrap_or(internal)
    let cur = effective.get()
    let state = if cur { "checked" } else { "unchecked" }
    let tid = if p.testid.is_empty() { None } else { Some(p.testid) }
    let track_cls = @recipes.part_class(design, "switch.track") +
      (if cur { " justify-end" } else { " justify-start" })
    let thumb_cls = @recipes.part_class(design, "switch.thumb")
    let mut b = slot_el(
      "ui:row_button",
      "switch-track",
      track_cls,
      role="switch",
      state~,
      disabled=p.disabled,
      checked=cur,
      testid?=tid,
    ).attr("aria-checked", if cur { "true" } else { "false" })
    if !p.disabled {
      b = b.on_ex("click", fn(_) {
        let latest = props_of()
        if !latest.disabled {
          let eff = latest.checked.unwrap_or(internal)
          let next = !eff.peek()
          match latest.checked {
            Some(_) => ()
            None => ignore(internal.set(next))
          }
          match latest.on_change {
            Some(cb) => cb(next, @spec.ActionSource::User)
            None => ()
          }
        }
        None
      })
    }
    b.children([
      slot_el("ui:vstack", "switch-thumb", thumb_cls, state~, checked=cur).to_node(),
    ])
  }
}

///|
/// The `Switch` component definition (Styled impl only in P1).
pub fn switch_def() -> ComponentDef[SwitchProps] {
  define_component_with_key(
    @spec.switch_spec(),
    switch_setup,
    switch_props_key,
    impls=[Styled],
    props_eq=switch_props_eq,
  )
}

///|
/// A registry containing the builtin pilot components (P1: just `Switch`).
pub fn builtin_registry() -> ComponentRegistry {
  let registry = ComponentRegistry::new()
  match registry.add(switch_def()) {
    Ok(_) => ()
    Err(_) =>
      abort("UiKitAuthoring: builtin_registry failed to register Switch")
  }
  registry
}

///|
/// A `KitEnv` over `builtin_registry()` with fresh signals/agent registry.
pub fn builtin_env(design : @tw.DesignSystemSpec) -> KitEnv {
  KitEnv::new(design, builtin_registry(), @spec.AgentRegistry::new())
}

///|
/// Thin mount function for `Switch` (the codegen shape, §4): assembles
/// `SwitchProps` from labelled arguments and mounts the registered entry.
/// Reads the env (and thus the registry + binding) from `kit_env_slot`.
pub fn[PProps, Msg, R] switch(
  h : @Ui.ViewCtx[PProps],
  checked? : @Reactive.Signal[Bool],
  default_checked~ : Bool = false,
  on_change? : (Bool, @spec.ActionSource) -> Unit,
  disabled~ : Bool = false,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let props : SwitchProps = {
    checked,
    default_checked,
    on_change,
    disabled,
    testid,
  }
  let cannot_render = "Switch cannot render"
  match h.read_shared(kit_env_slot) {
    Some(env_ref) =>
      match env_ref.env() {
        Some(env) =>
          match env.registry.get("Switch") {
            Some(entry) =>
              mount_component(h, entry, switch_props_key, props, key?)
            None =>
              diagnostic_node(
                h,
                "UiKitAuthoring: Switch not registered in KitEnv.registry; " +
                cannot_render,
              )
          }
        None =>
          diagnostic_node(
            h,
            "UiKitAuthoring: KitEnv provider present but empty; " +
            cannot_render,
          )
      }
    None =>
      diagnostic_node(
        h,
        "UiKitAuthoring: no KitEnv provided (bind kit_env_share at the " +
        "application root); " +
        cannot_render,
      )
  }
}
