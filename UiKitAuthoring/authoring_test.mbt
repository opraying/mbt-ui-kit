///|
/// P1 verification gates (Component Authoring Spec §3.8/§8):
/// ① static host mounts via `child_on`+`relax` into an app `Msg` and a click
///   reaches the app callback; ② props updates keep the same instance
///   (internal state preserved, latest callback, Signal-instance swap
///   retracks); ③ `kit_env_share` propagation (model env swap, design signal
///   mutation, subtree override); agent snapshot presence + disposal.
/// Gate ⑤ (content slot) is deferred pending the parallel `opraying/ui`
/// `on_emit`-refresh + `forget_env` fixes (see `pack_content`).

///|
pub enum AppMsg {
  Bump
  SwapChecked
  SetEnv(KitEnvRef)
}

///|
pub struct PanelModel {
  env_ref : KitEnvRef
  sig : @Reactive.Signal[Bool]
}

///|
pub struct AppModel {
  env_ref : KitEnvRef
  checked_sig : @Reactive.Signal[Bool]
  alt_sig : @Reactive.Signal[Bool]
  use_alt : Bool
  controlled : Bool
  count : Int32
  last_change : Ref[Bool?]
  tags : Ref[Array[String]]
  panel : @Ui.UiComp[Unit, PanelModel, Unit, @Ui.NoEnv]?
}

///|
fn app_model(
  env_ref : KitEnvRef,
  checked_sig : @Reactive.Signal[Bool],
  alt_sig : @Reactive.Signal[Bool],
) -> AppModel {
  {
    env_ref,
    checked_sig,
    alt_sig,
    use_alt: false,
    controlled: true,
    count: 0,
    last_change: Ref(None),
    tags: Ref([]),
    panel: None,
  }
}

///|
fn make_app_comp(
  init_model : AppModel,
  share~ : Bool = true,
) -> @Ui.UiComp[Unit, AppModel, AppMsg, @Ui.NoEnv] {
  let shares : Array[@Ui.SharedBinding[AppModel, AppMsg]] = if share {
    [kit_env_share(fn(m : AppModel) { Some(m.env_ref) })]
  } else {
    []
  }
  @Ui.UiComp::make(
    "AuthoringTestApp",
    init=fn(ctx) { ctx.set(init_model) },
    update=fn(ctx, msg) {
      match msg {
        Bump => ctx.set({ ..ctx.model(), count: ctx.model().count + 1, })
        SwapChecked => ctx.set({ ..ctx.model(), use_alt: true, })
        SetEnv(r) => ctx.set({ ..ctx.model(), env_ref: r, })
      }
    },
    shares~,
    view=fn(h, model) {
      let active = if model.use_alt { model.alt_sig } else { model.checked_sig }
      let kids : Array[@Ui.ViewNode[AppMsg, @Ui.NoEnv]] = [
        h.text("count=\{model.count}"),
      ]
      if model.controlled {
        kids.push(
          switch(
            h,
            checked?=Some(active),
            on_change=fn(next, _) {
              model.last_change.val = Some(next)
              model.tags.val.push("v\{model.count}")
              ignore(active.set(next))
            },
            testid="sw",
          ),
        )
      } else {
        kids.push(
          switch(
            h,
            default_checked=false,
            on_change=fn(next, _) {
              model.last_change.val = Some(next)
              model.tags.val.push("v\{model.count}")
            },
            testid="sw",
          ),
        )
      }
      match model.panel {
        Some(panel) => kids.push(h.child(panel, ()))
        None => ()
      }
      h.el("ui:vstack").children(kids)
    },
  )
}

///|
fn make_panel(
  env_ref : KitEnvRef,
  sig : @Reactive.Signal[Bool],
) -> @Ui.UiComp[Unit, PanelModel, Unit, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "Panel",
    init=fn(ctx) { ctx.set({ env_ref, sig, }) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    shares=[kit_env_share(fn(m : PanelModel) { Some(m.env_ref) })],
    view=fn(h, model) {
      switch(
        h,
        checked?=Some(model.sig),
        on_change=fn(next, _) { ignore(model.sig.set(next)) },
        testid="panel-switch",
      )
    },
  )
}

///|
fn custom_design(name : String, track : String) -> @tw.DesignSystemSpec {
  @recipes.kit_design_system(@recipes.KitPreset::Default).extend_spec(
    name~,
    parts_patch=Map([("switch.track", track)]),
  )
}

///|
test "registry: builtin Switch registered once, duplicate and missing impl are Result errors (gate ③ validation)" {
  let registry = builtin_registry()
  assert_eq(registry.names(), ["Switch"])
  assert_eq(registry.specs().length(), 1)
  assert_true(registry.get("Switch").is_some())
  // Slot part keys resolve against the Default design (spec §3.6).
  let design = @recipes.kit_design_system(@recipes.KitPreset::Default)
  for slot in registry.specs()[0].slots {
    assert_true(!@recipes.part_class(design, slot.part_key).is_empty())
  }
  assert_eq(registry.add(switch_def()), Err(DuplicateName("Switch")))
  let env = KitEnv::new(design, registry, @spec.AgentRegistry::new())
  assert_eq(env.binding_of("Switch"), Styled)
  match env.with_binding("Switch", System) {
    Err(e) => assert_eq(e, MissingImpl("Switch", System))
    Ok(_) => abort("expected MissingImpl for System Switch")
  }
  match env.with_binding("Switch", Styled) {
    Ok(_) => ()
    Err(_) => abort("expected Ok for Styled Switch")
  }
  match env.with_binding("Nope", Styled) {
    Err(e) => assert_eq(e, UnknownComponent("Nope"))
    Ok(_) => abort("expected UnknownComponent")
  }
  let bad = { ..env, binding: BindingPolicy::system(), }
  assert_eq(bad.validate_bindings(), Err(MissingImpl("Switch", System)))
}

///|
test "binding policy: default plus per-name override, KitEnvRef physical Eq/Show" {
  let policy = BindingPolicy::styled().with_override("Switch", System)
  assert_eq(policy.binding_of("Switch"), System)
  assert_eq(policy.binding_of("Button"), Styled)
  let env = builtin_env(@recipes.kit_design_system(@recipes.KitPreset::Default))
  let a = KitEnvRef::new(env)
  let b = KitEnvRef::new(env)
  assert_true(a == a)
  assert_false(a == b)
  assert_true("\{a}".contains("KitEnvRef(Some)"))
  assert_true("\{KitEnvRef::empty()}".contains("KitEnvRef(None)"))
}

///|
async test "gate 1+2: click reaches app callback; controlled Signal swap retracks (old signal dead)" {
  let sig_a = @Reactive.Signal::new(false)
  let sig_b = @Reactive.Signal::new(true)
  let env = builtin_env(@recipes.kit_design_system(@recipes.KitPreset::Default))
  let model = app_model(KitEnvRef::new(env), sig_a, sig_b)
  let root = @UiTesting.mount_test_root(make_app_comp(model), ())
  root.settle()
  assert_true(root.html().contains("data-state=\"unchecked\""))
  root.fire(@UiTesting.Locator::test_id("sw"), "click")
  root.settle()
  assert_eq(model.last_change.val, Some(true))
  assert_true(sig_a.peek())
  assert_true(root.html().contains("data-state=\"checked\""))
  // Swap the controlled Signal instance; state follows the new signal.
  root.send(AppMsg::SwapChecked)
  root.settle()
  assert_true(root.html().contains("data-state=\"checked\""))
  // The old signal is no longer tracked...
  ignore(sig_a.set(false))
  root.settle()
  assert_true(root.html().contains("data-state=\"checked\""))
  // ...and the new one is.
  ignore(sig_b.set(false))
  root.settle()
  assert_true(root.html().contains("data-state=\"unchecked\""))
  root.dispose()
}

///|
async test "gate 2: uncontrolled internal state survives props updates; latest callback wins" {
  let sig = @Reactive.Signal::new(false)
  let env = builtin_env(@recipes.kit_design_system(@recipes.KitPreset::Default))
  let model = { ..app_model(KitEnvRef::new(env), sig, sig), controlled: false, }
  let root = @UiTesting.mount_test_root(make_app_comp(model), ())
  root.settle()
  assert_true(root.html().contains("data-state=\"unchecked\""))
  root.fire(@UiTesting.Locator::test_id("sw"), "click")
  root.settle()
  assert_eq(model.last_change.val, Some(true))
  assert_true(root.html().contains("data-state=\"checked\""))
  let agent_ids_before = env.agents.snapshot().map(fn(s) { s.id })
  // Props update (parent re-render with a fresh on_change closure): same
  // host instance, internal state preserved, agent id stable.
  root.send(AppMsg::Bump)
  root.send(AppMsg::Bump)
  root.settle()
  assert_true(root.text().contains("count=2"))
  assert_true(root.html().contains("data-state=\"checked\""))
  assert_eq(env.agents.snapshot().map(fn(s) { s.id }), agent_ids_before)
  // Latest callback (rendered at count=2) is the one invoked now.
  root.fire(@UiTesting.Locator::test_id("sw"), "click")
  root.settle()
  assert_eq(model.last_change.val, Some(false))
  assert_eq(model.tags.val, ["v0", "v2"])
  assert_true(root.html().contains("data-state=\"unchecked\""))
  root.dispose()
}

///|
async test "gate 3: kit_env_share propagation — model env swap and design Signal mutation" {
  let sig = @Reactive.Signal::new(false)
  let env = builtin_env(@recipes.kit_design_system(@recipes.KitPreset::Default))
  let model = app_model(KitEnvRef::new(env), sig, sig)
  let root = @UiTesting.mount_test_root(make_app_comp(model), ())
  root.settle()
  assert_false(root.html().contains("track-marker-dark"))
  // Design Signal mutation (same KitEnv object): effect re-render picks it up.
  ignore(
    env.design.set(custom_design("authoring-test-dark", "track-marker-dark")),
  )
  root.settle()
  assert_true(root.html().contains("track-marker-dark"))
  // Env swap through the app model + share sync: descendants see the new env.
  // (Derived envs share the registry/host identity, as with_binding does.)
  let env2 = {
    ..env,
    design: @Reactive.Signal::new_with(
      custom_design("authoring-test-light", "track-marker-light"),
      same=fn(a, b) { a.name == b.name },
    ),
  }
  root.send(AppMsg::SetEnv(KitEnvRef::new(env2)))
  root.settle()
  assert_true(root.html().contains("track-marker-light"))
  root.dispose()
}

///|
async test "gate 3: subtree kit_env_share override shadows the root env" {
  let root_sig = @Reactive.Signal::new(false)
  let panel_sig = @Reactive.Signal::new(true)
  let env = builtin_env(@recipes.kit_design_system(@recipes.KitPreset::Default))
  let panel_env = builtin_env(
    custom_design("authoring-panel", "track-marker-panel"),
  )
  let model = {
    ..app_model(KitEnvRef::new(env), root_sig, root_sig),
    panel: Some(make_panel(KitEnvRef::new(panel_env), panel_sig)),
  }
  let root = @UiTesting.mount_test_root(make_app_comp(model), ())
  root.settle()
  let html = root.html()
  assert_true(html.contains("track-marker-panel"))
  assert_true(html.contains("panel-switch"))
  assert_true(html.contains("data-state=\"checked\""))
  assert_true(html.contains("data-state=\"unchecked\""))
  root.dispose()
}

///|
async test "agent: snapshot present on first view, id without realization segment, unregistered on dispose" {
  let sig = @Reactive.Signal::new(false)
  let env = builtin_env(@recipes.kit_design_system(@recipes.KitPreset::Default))
  let model = app_model(KitEnvRef::new(env), sig, sig)
  let root = @UiTesting.mount_test_root(make_app_comp(model), ())
  root.settle()
  let snaps = env.agents.snapshot()
  assert_eq(snaps.length(), 1)
  assert_eq(snaps[0].component, "Switch")
  assert_eq(snaps[0].role, "switch")
  assert_true(snaps[0].id.contains("Switch"))
  assert_false(snaps[0].id.contains("Styled"))
  assert_false(snaps[0].id.contains("System"))
  assert_true(snaps[0].actions.contains("toggle"))
  root.dispose()
  assert_eq(env.agents.snapshot().length(), 0)
}

///|
test "missing env: diagnostic node instead of a crash" {
  let sig = @Reactive.Signal::new(false)
  let model = app_model(KitEnvRef::empty(), sig, sig)
  let root = @UiTesting.mount_test_root(make_app_comp(model, share=false), ())
  let html = root.html()
  assert_true(html.contains("data-kit-diagnostic"))
  assert_true(html.contains("no KitEnv provided"))
  root.dispose()
}
