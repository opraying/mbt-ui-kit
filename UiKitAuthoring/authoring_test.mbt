///|
/// P1 verification gates (Component Authoring Spec §3.8/§8):
/// ① static host mounts via `child_on`+`relax` into an app `Msg` and a click
///   reaches the app callback; ② props updates keep the same instance
///   (internal state preserved, latest callback, Signal-instance swap
///   retracks); ③ `kit_env_share` propagation (model env swap, design signal
///   mutation, subtree override); agent snapshot presence + disposal.
/// Gate ④ (Switch Styled/System snapshot parity + agent `act`) and
/// gate ⑤ (`Dialog` content slot across parent re-renders, relying on
/// the `on_emit`-refresh + `forget_env` fixes in `opraying/ui@0.5.5`).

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
  last_source : Ref[String?]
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
    last_source: Ref(None),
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
            on_change=fn(next, src) {
              model.last_change.val = Some(next)
              model.last_source.val = Some(src.name())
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
            on_change=fn(next, src) {
              model.last_change.val = Some(next)
              model.last_source.val = Some(src.name())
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
  assert_eq(registry.names(), ["Switch", "Dialog"])
  assert_eq(registry.specs().length(), 2)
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
    Ok(_) => ()
    Err(_) => abort("expected Ok for System Switch (P1 System impl)")
  }
  match env.with_binding("Dialog", System) {
    Err(e) => assert_eq(e, MissingImpl("Dialog", System))
    Ok(_) => abort("expected MissingImpl for System Dialog (Styled only)")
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
  // Switch declares System (passes); Dialog is Styled-only (fails).
  assert_eq(bad.validate_bindings(), Err(MissingImpl("Dialog", System)))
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

///|
async test "gate 4: Switch snapshot identical across Styled/System bindings; element layer differs; agent act drives on_change" {
  let design = @recipes.kit_design_system(@recipes.KitPreset::Default)
  // --- Styled binding ---
  let sig_s = @Reactive.Signal::new(false)
  let env_s = builtin_env(design)
  let model_s = app_model(KitEnvRef::new(env_s), sig_s, sig_s)
  let root_s = @UiTesting.mount_test_root(make_app_comp(model_s), ())
  root_s.settle()
  let snap_s = env_s.agents.snapshot()[0]
  let html_s = root_s.html()
  assert_true(html_s.contains("switch-thumb"))
  assert_false(html_s.contains("ui:custom:switch"))
  // Agent set_checked(true) must drive the same channel as a click.
  assert_eq(
    env_s.agents.act(snap_s.id, "set_checked", payload=Json::boolean(true)),
    Ok(Json::boolean(true)),
  )
  root_s.settle()
  assert_eq(model_s.last_change.val, Some(true))
  assert_eq(model_s.last_source.val, Some("agent"))
  assert_true(sig_s.peek())
  assert_eq(env_s.agents.act(snap_s.id, "toggle"), Ok(Json::boolean(false)))
  root_s.settle()
  assert_eq(model_s.last_change.val, Some(false))
  assert_eq(model_s.last_source.val, Some("agent"))
  assert_true(env_s.agents.act(snap_s.id, "bogus") is InvalidAction(_))
  assert_true(
    env_s.agents.act(snap_s.id, "set_checked", payload=Json::string("yes"))
    is InvalidAction(_),
  )
  let snap_s2 = env_s.agents.snapshot()[0]
  root_s.dispose()
  // --- System binding (env.with_binding override) ---
  let sig_m = @Reactive.Signal::new(false)
  let env_m0 = builtin_env(design)
  let env_m = match env_m0.with_binding("Switch", System) {
    Ok(e) => e
    Err(_) => abort("expected Ok binding Switch to System")
  }
  let model_m = app_model(KitEnvRef::new(env_m), sig_m, sig_m)
  let root_m = @UiTesting.mount_test_root(make_app_comp(model_m), ())
  root_m.settle()
  let snap_m = env_m.agents.snapshot()[0]
  let html_m = root_m.html()
  assert_true(html_m.contains("ui:custom:switch"))
  assert_false(html_m.contains("switch-thumb"))
  // Snapshot above the element layer is identical across bindings
  // (id has no realization segment, so it matches too).
  assert_eq(snap_m.id, snap_s2.id)
  assert_eq(snap_m.component, snap_s2.component)
  assert_eq(snap_m.role, snap_s2.role)
  assert_eq(snap_m.label, snap_s2.label)
  assert_eq(snap_m.disabled, snap_s2.disabled)
  assert_eq(snap_m.state, snap_s2.state)
  assert_eq(snap_m.actions, snap_s2.actions)
  assert_eq(snap_m.state.get("checked"), Some(Json::boolean(false)))
  // Agent act works identically under the System realization.
  assert_eq(
    env_m.agents.act(snap_m.id, "set_checked", payload=Json::boolean(true)),
    Ok(Json::boolean(true)),
  )
  root_m.settle()
  assert_eq(model_m.last_change.val, Some(true))
  assert_eq(model_m.last_source.val, Some("agent"))
  assert_true(sig_m.peek())
  root_m.dispose()
}

///|
pub enum DialogTestMsg {
  DBump
  ContentClicked(String)
}

///|
pub struct DialogTestModel {
  env_ref : KitEnvRef
  open_sig : @Reactive.Signal[Bool]
  count : Int32
  clicks : Ref[Array[String]]
}

///|
fn make_dialog_app(
  model : DialogTestModel,
) -> @Ui.UiComp[Unit, DialogTestModel, DialogTestMsg, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "DialogTestApp",
    init=fn(ctx) { ctx.set(model) },
    update=fn(ctx, msg) {
      match msg {
        DBump => ctx.set({ ..ctx.model(), count: ctx.model().count + 1, })
        ContentClicked(tag) => {
          model.clicks.val.push(tag)
          ctx.set(ctx.model())
        }
      }
    },
    shares=[kit_env_share(fn(m : DialogTestModel) { Some(m.env_ref) })],
    view=fn(h, model) {
      // Content button captures the render-time count; after bumps the
      // freshly packed content must deliver the LATEST tag (on_emit
      // coordination refresh in opraying/ui@0.5.5). Typed with a
      // non-NoEnv phantom capability (String) to prove forget_env
      // erasure end-to-end (nesting a query/command subcomponent here
      // remains future work — the harness has no such fixture).
      let tag = "clicked-at-\{model.count}"
      let btn_inner : @Ui.ViewNode[DialogTestMsg, @Ui.NoEnv] = slot_el(
          "ui:row_button",
          "content-button",
          "",
          testid="content-btn",
        )
        .on_ex("click", fn(_) { Some(ContentClicked(tag)) })
        .to_node()
      let nested = switch(
        h,
        default_checked=false,
        on_change=fn(next, _) { model.clicks.val.push("nested:\{next}") },
        testid="nested-sw",
      )
      let content : @Ui.ViewNode[DialogTestMsg, String] = @Ui.ViewNode::fragment([
          btn_inner.relax(),
          nested.relax(),
        ],
      )
      let dlg : @Ui.ViewNode[DialogTestMsg, String] = dialog(
        h,
        content,
        open?=Some(model.open_sig),
        on_close=fn(src) { model.clicks.val.push("closed:\{src.name()}") },
        testid="dlg",
      )
      h
      .el("ui:vstack")
      .children([
        h.text("count=\{model.count}"),
        // dlg carries the content's phantom R (String); erase it at this
        // embed point (the relax direction only lifts NoEnv upward).
        dlg.forget_env(),
      ])
    },
  )
}

///|
async test "gate 5: Dialog content slot survives multiple parent re-renders; latest on_emit wins; nested component + agent close work" {
  let env = builtin_env(@recipes.kit_design_system(@recipes.KitPreset::Default))
  let model : DialogTestModel = {
    env_ref: KitEnvRef::new(env),
    open_sig: @Reactive.Signal::new(true),
    count: 0,
    clicks: Ref([]),
  }
  let root = @UiTesting.mount_test_root(make_dialog_app(model), ())
  root.settle()
  let html0 = root.html()
  assert_true(html0.contains("content-btn"))
  assert_true(html0.contains("dialog-panel"))
  assert_true(html0.contains("data-testid=\"dlg\""))
  // Multiple parent re-renders (fresh SlotKey + closures each time).
  root.send(DialogTestMsg::DBump)
  root.send(DialogTestMsg::DBump)
  root.settle()
  assert_true(root.text().contains("count=2"))
  root.fire(@UiTesting.Locator::test_id("content-btn"), "click")
  root.settle()
  assert_eq(model.clicks.val, ["clicked-at-2"])
  // A nested authoring component inside the erased content also works.
  root.fire(@UiTesting.Locator::test_id("nested-sw"), "click")
  root.settle()
  assert_eq(model.clicks.val, ["clicked-at-2", "nested:true"])
  // Agent close drives the same on_close channel (controlled: the
  // parent-owned signal is untouched, the callback observes "agent").
  let dlg = env.agents.query(component="Dialog")
  assert_eq(dlg.length(), 1)
  assert_eq(dlg[0].state.get("open"), Some(Json::boolean(true)))
  assert_eq(env.agents.act(dlg[0].id, "close"), Ok(Json::boolean(true)))
  assert_eq(model.clicks.val, ["clicked-at-2", "nested:true", "closed:agent"])
  assert_true(model.open_sig.peek())
  // Presence-lite: closing the signal removes the content entirely.
  ignore(model.open_sig.set(false))
  root.settle()
  assert_false(root.html().contains("content-btn"))
  root.dispose()
  assert_eq(env.agents.snapshot().length(), 0)
}
