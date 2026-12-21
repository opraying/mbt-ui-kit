///|
test "P4c catalog: core registry = typed pilots + bag entries, all from the spec catalog" {
  let reg = @UiKitComponents.catalog_registry()
  let names = reg.names()
  assert_eq(names[:3].to_owned(), ["Button", "Switch", "Dialog"])
  assert_eq(names.length(), 73)
  for n in names {
    assert_true(
      @spec.all_component_specs().search_by(fn(s) { s.js_name == n }) is Some(_),
    )
  }
  // Bag entries are Styled; the dual ones also declare System.
  let dual = ["Slider", "Progress", "Input", "Select", "GlassCard"]
  for d in @UiKitComponents.catalog_bag_defs() {
    let expected : Array[@UiKitAuthoring.Realization] = if dual.contains(
        d.spec().js_name,
      ) {
      [Styled, System]
    } else {
      [Styled]
    }
    assert_eq(d.declared_impls(), expected)
  }
}

///|
pub enum BagAppMsg {
  Set(@spec.PropBag)
}

///|
pub struct BagAppModel {
  env_ref : @UiKitAuthoring.KitEnvRef
  bag : @spec.PropBag
  log : Ref[Array[String]]
}

///|
fn bag_app(
  name : String,
  init_model : BagAppModel,
) -> @Ui.UiComp[Unit, BagAppModel, BagAppMsg, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "BagApp",
    init=fn(ctx) { ctx.set(init_model) },
    update=fn(ctx, msg) {
      match msg {
        Set(b) => ctx.set({ ..ctx.model(), bag: b, })
      }
    },
    shares=[
      @UiKitAuthoring.kit_env_share(fn(m : BagAppModel) { Some(m.env_ref) }),
    ],
    view=fn(h, model) {
      let log = model.log
      let entry = match model.env_ref.env() {
        Some(env) => env.registry.get(name).unwrap()
        None => abort("no env")
      }
      h
      .el("ui:vstack")
      .children([
        @UiKitAuthoring.mount_bag(
          entry,
          @UiKitAuthoring.BagProps::new(
            model.bag,
            emit=fn(ev, args) {
              log.val.push("emit:" + ev + @debug.to_string(args))
            },
            sync=fn(k, v) {
              log.val.push("sync:" + k + "=" + @debug.to_string(v))
            },
            refresh=fn() { log.val.push("refresh") },
          ),
        ),
      ])
    },
  )
}

///|
async test "P4c bag entry: Chip click and agent toggle share one channel (sync, emit, refresh)" {
  let env = @UiKitComponents.catalog_env(@skins.default_skin())
  let model : BagAppModel = {
    env_ref: @UiKitAuthoring.KitEnvRef::new(env),
    bag: @spec.PropBag::of([
      ("label", Str("Notify")),
      ("selected", Bool(false)),
      ("testid", Str("cb")),
    ]),
    log: Ref([]),
  }
  let root = @UiTesting.mount_test_root(bag_app("Chip", model), ())
  root.settle()
  assert_true(root.text().contains("Notify"))
  root.fire(@UiTesting.Locator::test_id("cb"), "click")
  root.settle()
  assert_eq(model.log.val, [
    "sync:selected=Bool(true)", "emit:press[]", "emit:change[Bool(true)]", "refresh",
  ])
  model.log.val.clear()
  let snap = env.agents.snapshot()[0]
  assert_eq(snap.component, "Chip")
  assert_eq(snap.state.get("label"), Some(Json::string("Notify")))
  assert_eq(env.agents.act(snap.id, "toggle"), Ok(Json::string("true")))
  assert_eq(model.log.val, [
    "sync:selected=Bool(true)", "emit:change[Bool(true)]", "refresh",
  ])
  // Owner applies the state; the same instance re-renders with it.
  model.log.val.clear()
  root.send(BagAppMsg::Set(model.bag.set("selected", Bool(true))))
  root.settle()
  assert_eq(env.agents.act(snap.id, "toggle"), Ok(Json::string("false")))
  assert_eq(env.agents.snapshot().map(fn(s) { s.id }), [snap.id])
  root.dispose()
}

///|
async test "P4c bag entry: Input typing syncs and emits without refresh" {
  let env = @UiKitComponents.catalog_env(@skins.default_skin())
  let model : BagAppModel = {
    env_ref: @UiKitAuthoring.KitEnvRef::new(env),
    bag: @spec.PropBag::of([("value", Str("a")), ("testid", Str("in"))]),
    log: Ref([]),
  }
  let root = @UiTesting.mount_test_root(bag_app("Input", model), ())
  root.settle()
  root.fire_value(@UiTesting.Locator::test_id("in"), "input", "ab")
  root.settle()
  assert_eq(model.log.val, ["sync:value=Str(\"ab\")", "emit:input[Str(\"ab\")]"])
  root.dispose()
}

///|
pub struct ThinAppModel {
  checked : Bool
  log : Ref[Array[String]]
}

///|
fn thin_app(
  init_model : ThinAppModel,
  env : @UiKitAuthoring.KitEnv?,
) -> @Ui.UiComp[Unit, ThinAppModel, Bool, @Ui.NoEnv] {
  let env_ref = env.map(@UiKitAuthoring.KitEnvRef::new)
  @Ui.UiComp::make(
    "ThinApp",
    init=fn(ctx) { ctx.set(init_model) },
    update=fn(ctx, next) { ctx.set({ ..ctx.model(), checked: next, }) },
    shares=match env_ref {
      Some(r) =>
        [@UiKitAuthoring.kit_env_share(fn(_m : ThinAppModel) { Some(r) })]
      None => []
    },
    view=fn(h, model) {
      let log = model.log
      h
      .el("ui:vstack")
      .children([
        @UiKitComponents.checkbox(
          initial=model.checked,
          label="Wi-Fi",
          on_change=fn(v) { log.val.push("change:" + v.to_string()) },
          testid="thin-cb",
        ),
        @UiKitComponents.tabs(
          items=[
            @UiKitComponents.Item::new("a", label="Alpha"),
            @UiKitComponents.Item::new("b", label="Beta"),
          ],
          initial="a",
          on_change=fn(id) { log.val.push("select:" + id) },
          testid="thin-tabs",
        ),
        @UiKitComponents.button(
          "Go",
          on_press=fn(_) { log.val.push("press") },
          testid="thin-btn",
        ),
      ])
    },
  )
}

///|
async test "P4b thin functions: prefix-free facade mounts catalog entries with typed callbacks (no provider)" {
  let model : ThinAppModel = { checked: false, log: Ref([]), }
  let root = @UiTesting.mount_test_root(thin_app(model, None), ())
  root.settle()
  assert_true(root.text().contains("Wi-Fi"))
  assert_true(root.text().contains("Beta"))
  root.fire(@UiTesting.Locator::test_id("thin-cb"), "click")
  root.fire(@UiTesting.Locator::test_id("thin-btn"), "click")
  root.settle()
  assert_eq(model.log.val, ["change:true", "press"])
  root.dispose()
}

///|
async test "P4b thin functions: with a catalog env every instance is an agent with one channel" {
  let env = @UiKitComponents.catalog_env(@skins.default_skin())
  let model : ThinAppModel = { checked: false, log: Ref([]), }
  let root = @UiTesting.mount_test_root(thin_app(model, Some(env)), ())
  root.settle()
  let comps = env.agents.snapshot().map(fn(s) { s.component })
  assert_eq(comps, ["Checkbox", "Tabs", "Button"])
  let tabs = env.agents.snapshot()[1]
  assert_eq(
    env.agents.act(tabs.id, "select", payload=Json::string("b")),
    Ok(Json::string("b")),
  )
  root.dispose()
}

///|
pub struct PerfModel {
  checked : Array[Bool]
}

///|
fn perf_app(n : Int32) -> @Ui.UiComp[Unit, PerfModel, (Int32, Bool), @Ui.NoEnv] {
  @Ui.UiComp::make(
    "PerfApp",
    init=fn(ctx) { ctx.set({ checked: Array::make(n, false), }) },
    update=fn(ctx, msg) {
      let next = ctx.model().checked.copy()
      if msg.0 >= 0 {
        next[msg.0] = msg.1
      }
      ctx.set({ checked: next, })
    },
    view=fn(h, model) {
      let rows : Array[@Ui.ViewNode[(Int32, Bool), @Ui.NoEnv]] = []
      for i, c in model.checked {
        rows.push(@UiKitComponents.chip("Row \{i}", selected=c, key="row-\{i}"))
      }
      h.el("ui:vstack").children(rows)
    },
  )
}

///|
async test "P5 perf baseline: one setup per instance; a props change re-renders only that instance" {
  let n = 50
  let s0 = @UiKitAuthoring.bag_setup_count()
  let r0 = @UiKitAuthoring.bag_render_count()
  let root = @UiTesting.mount_test_root(perf_app(n), ())
  root.settle()
  // Baseline (0.7.23): one setup per instance; single render per
  // instance at mount (sync via in_view_sync, no redundant Tick).
  assert_eq(@UiKitAuthoring.bag_setup_count() - s0, n)
  assert_eq(@UiKitAuthoring.bag_render_count() - r0, n)
  // An idle settle renders nothing.
  let rr = @UiKitAuthoring.bag_render_count()
  root.settle()
  assert_eq(@UiKitAuthoring.bag_render_count() - rr, 0)
  // One instance's props change: only that instance renders once,
  // no new setups.
  let r1 = @UiKitAuthoring.bag_render_count()
  root.send((7, true))
  root.settle()
  assert_eq(@UiKitAuthoring.bag_render_count() - r1, 1)
  assert_eq(@UiKitAuthoring.bag_setup_count() - s0, n)
  // Parent re-render with equal props: zero entry renders (props_eq short-circuit).
  let r2 = @UiKitAuthoring.bag_render_count()
  root.send((-1, false))
  root.settle()
  assert_eq(@UiKitAuthoring.bag_render_count() - r2, 0)
  root.dispose()
}

///|
async test "P1 Slider Styled: self-drawn from skin parts; press, drag, keys share one channel" {
  let env = @UiKitComponents.catalog_env(@skins.default_skin())
  let model : BagAppModel = {
    env_ref: @UiKitAuthoring.KitEnvRef::new(env),
    bag: @spec.PropBag::of([
      ("value", Num(20.0)),
      ("label", Str("Volume")),
      ("testid", Str("sl")),
    ]),
    log: Ref([]),
  }
  let root = @UiTesting.mount_test_root(bag_app("Slider", model), ())
  root.settle()
  let html = root.html()
  // Styled purity: drawn from parts, no native slider widget.
  assert_true(html.contains("slider-thumb"))
  assert_true(html.contains("slider-range"))
  assert_false(html.contains("appearance-auto"))
  let sl = @UiTesting.Locator::test_id("sl")
  // Host layout reports: 216pt track, 16pt thumb => usable 200pt.
  root.fire_value(sl, "layout", "0,0,216,24")
  root.fire_value(
    @UiTesting.Locator::attr("data-slot", value="slider-thumb"),
    "layout",
    "0,0,16,16",
  )
  root.fire_value(sl, "pointerdown", "108,12,0")
  root.settle()
  assert_eq(model.log.val, [
    "sync:value=Num(50)", "refresh", "emit:change[Num(50)]",
  ])
  model.log.val.clear()
  root.fire_value(sl, "pointermove", "200,12,1")
  root.fire_value(sl, "pointerup", "200,12,2")
  root.settle()
  assert_eq(model.log.val, [
    "sync:value=Num(96)", "refresh", "emit:change[Num(96)]",
  ])
  model.log.val.clear()
  // Hover moves without a press never change the value.
  root.fire_value(sl, "pointermove", "20,12,3")
  root.settle()
  assert_eq(model.log.val, [])
  // Uncontrolled: the instance shows its own last value; keys step from it.
  root.press_key(sl, "ArrowRight")
  root.settle()
  assert_eq(model.log.val, [
    "sync:value=Num(97)", "refresh", "emit:change[Num(97)]",
  ])
  model.log.val.clear()
  // Controlled: a new owner value wins over the local one.
  root.send(BagAppMsg::Set(model.bag.set("value", Num(10.0))))
  root.settle()
  root.press_key(sl, "Home")
  root.settle()
  assert_eq(model.log.val, [
    "sync:value=Num(0)", "refresh", "emit:change[Num(0)]",
  ])
  root.dispose()
}

///|
async test "P1 Slider System: binding selects the native widget, same channel" {
  let env = @UiKitComponents.catalog_env(@skins.default_skin())
    .with_binding("Slider", System)
    .unwrap()
  let model : BagAppModel = {
    env_ref: @UiKitAuthoring.KitEnvRef::new(env),
    bag: @spec.PropBag::of([("value", Num(20.0)), ("testid", Str("sl"))]),
    log: Ref([]),
  }
  let root = @UiTesting.mount_test_root(bag_app("Slider", model), ())
  root.settle()
  let html = root.html()
  assert_true(html.contains("appearance-auto"))
  assert_true(html.contains("accent-primary"))
  assert_false(html.contains("slider-thumb"))
  root.fire_value(@UiTesting.Locator::test_id("sl"), "change", "42")
  root.settle()
  assert_eq(model.log.val, ["sync:value=Num(42)", "emit:change[Num(42)]"])
  root.dispose()
}

///|
async test "P1 Progress: Styled is self-drawn, System is the tinted native widget" {
  let styled_env = @UiKitComponents.catalog_env(@skins.default_skin())
  let mk = fn(env) -> BagAppModel {
    {
      env_ref: @UiKitAuthoring.KitEnvRef::new(env),
      bag: @spec.PropBag::of([("value", Num(0.4)), ("testid", Str("pg"))]),
      log: Ref([]),
    }
  }
  let a = @UiTesting.mount_test_root(bag_app("Progress", mk(styled_env)), ())
  a.settle()
  let ha = a.html()
  assert_true(ha.contains("progress-indicator"))
  assert_false(ha.contains("appearance-auto"))
  a.dispose()
  let sys_env = styled_env.with_binding("Progress", System).unwrap()
  let b = @UiTesting.mount_test_root(bag_app("Progress", mk(sys_env)), ())
  b.settle()
  let hb = b.html()
  assert_true(hb.contains("appearance-auto"))
  assert_false(hb.contains("progress-indicator"))
  b.dispose()
}

///|
async test "P2 Input System: native text / search / secure field, same input channel" {
  let styled_env = @UiKitComponents.catalog_env(@skins.default_skin())
  let sys_env = styled_env.with_binding("Input", System).unwrap()
  let mk = fn(env, kind : String) -> BagAppModel {
    {
      env_ref: @UiKitAuthoring.KitEnvRef::new(env),
      bag: @spec.PropBag::of([
        ("value", Str("")),
        ("placeholder", Str("Type")),
        ("kind", Str(kind)),
        ("testid", Str("in")),
      ]),
      log: Ref([]),
    }
  }
  let a = @UiTesting.mount_test_root(
    bag_app("Input", mk(styled_env, "text")),
    (),
  )
  a.settle()
  assert_false(a.html().contains("appearance-auto"))
  a.dispose()
  let model = mk(sys_env, "text")
  let b = @UiTesting.mount_test_root(bag_app("Input", model), ())
  b.settle()
  let hb = b.html()
  assert_true(hb.contains("ui:text_field"))
  assert_true(hb.contains("appearance-auto"))
  b.fire_value(@UiTesting.Locator::test_id("in"), "input", "abc")
  b.settle()
  assert_eq(model.log.val.length(), 2)
  assert_true(model.log.val[0].has_prefix("sync:value="))
  assert_true(model.log.val[1].has_prefix("emit:input"))
  b.dispose()
  let s = @UiTesting.mount_test_root(
    bag_app("Input", mk(sys_env, "search")),
    (),
  )
  s.settle()
  assert_true(s.html().contains("ui:search_field"))
  s.dispose()
}

///|
async test "P2 Select + GlassCard System: native menu button and platform material" {
  let styled_env = @UiKitComponents.catalog_env(@skins.default_skin())
  let sys_env = styled_env
    .with_binding("Select", System)
    .unwrap()
    .with_binding("GlassCard", System)
    .unwrap()
  let sel = fn(env) -> BagAppModel {
    {
      env_ref: @UiKitAuthoring.KitEnvRef::new(env),
      bag: @spec.PropBag::of([
        (
          "options",
          Json(
            Json::array([
              Json::array([Json::string("a"), Json::string("Alpha")]),
              Json::array([Json::string("b"), Json::string("Beta")]),
            ]),
          ),
        ),
        ("value", Str("a")),
        ("testid", Str("sel")),
      ]),
      log: Ref([]),
    }
  }
  let a = @UiTesting.mount_test_root(bag_app("Select", sel(styled_env)), ())
  a.settle()
  assert_false(a.html().contains("ui:menu_button"))
  a.dispose()
  let model = sel(sys_env)
  let b = @UiTesting.mount_test_root(bag_app("Select", model), ())
  b.settle()
  let hb = b.html()
  assert_true(hb.contains("ui:menu_button"))
  assert_true(hb.contains("appearance-auto"))
  assert_true(b.text().contains("Alpha"))
  b.fire_value(@UiTesting.Locator::test_id("sel"), "select", "b")
  b.settle()
  assert_true(model.log.val.contains("emit:change[Str(\"b\")]"))
  let before = model.log.val.length()
  // Unknown values reported by a host are ignored.
  b.fire_value(@UiTesting.Locator::test_id("sel"), "select", "zzz")
  b.settle()
  assert_eq(model.log.val.length(), before)
  b.dispose()
  let glass = fn(env) -> BagAppModel {
    {
      env_ref: @UiKitAuthoring.KitEnvRef::new(env),
      bag: @spec.PropBag::of([
        ("title", Str("Now Playing")),
        ("testid", Str("gc")),
      ]),
      log: Ref([]),
    }
  }
  let g1 = @UiTesting.mount_test_root(
    bag_app("GlassCard", glass(styled_env)),
    (),
  )
  g1.settle()
  assert_false(g1.html().contains("ui:custom:glass_view"))
  g1.dispose()
  let g2 = @UiTesting.mount_test_root(bag_app("GlassCard", glass(sys_env)), ())
  g2.settle()
  assert_true(g2.html().contains("ui:custom:glass_view"))
  assert_true(g2.text().contains("Now Playing"))
  g2.dispose()
}
