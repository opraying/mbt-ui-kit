///|
/// P6a batch 3 & pure-Msg facade (no `ViewCtx`) verification.

///|
enum PureMsg {
  Clicked
  SlideAction
}

///|
struct PureModel {
  env_ref : @UiKitAuthoring.KitEnvRef
  clicks : Int32
  slide_clicks : Int32
  alert_open : @Reactive.Signal[Bool]
  term_lines : @Reactive.Signal[Array[@UiKitBehaviors.TerminalLine]]
  carousel_idx : @Reactive.Signal[Int32]
  scroll_y : @Reactive.Signal[Double]
  hover_open : @Reactive.Signal[Bool]
  menu_active : @Reactive.Signal[String]
  insp_expanded : @Reactive.Signal[Array[String]]
  coll_open : @Reactive.Signal[Bool]
  roller_val : @Reactive.Signal[Int32]
  log : Ref[Array[String]]
}

///|
fn pure_app_view(model : PureModel) -> @Ui.ViewNode[PureMsg, @Ui.NoEnv] {
  @Ui.ViewBuilder::make("ui:vstack").children([
    @UiKitAuthoring.button(
      "PureClick",
      on_press=fn(_) { model.log.val.push("pure-click") },
      class="extra-cls",
      testid="pure-btn",
    ),
    @UiKitAuthoring.alert_dialog(
      open=@Ui.Bind::signal(model.alert_open),
      title="Delete item?",
      description="Cannot be undone.",
      on_confirm=fn(_) { model.log.val.push("alert-confirm") },
      on_cancel=fn(_) { model.log.val.push("alert-cancel") },
      testid="ad",
    ),
    @UiKitAuthoring.terminal_view(
      lines=@Ui.Bind::signal(model.term_lines),
      on_command=fn(cmd, _) { model.log.val.push("term:" + cmd) },
      on_clear=fn(_) { model.log.val.push("term-clear") },
      testid="term",
    ),
    @UiKitAuthoring.carousel(
      [
        @UiKitAuthoring.button(
          "SlideOneAction",
          on_press=fn(_) { model.log.val.push("slide-click") },
          testid="slide-btn",
        ),
        @Ui.ViewNode::text("Slide 2"),
      ],
      active_index=@Ui.Bind::signal(model.carousel_idx),
      on_change=fn(idx, _) { model.log.val.push("car:\{idx}") },
      testid="car",
    ),
    @UiKitAuthoring.collapsing_header(
      "Inbox",
      scroll_offset=@Ui.Bind::signal(model.scroll_y),
      subtitle="All caught up",
      testid="chdr",
    ),
    @UiKitAuthoring.hover_card(
      open=@Ui.Bind::signal(model.hover_open),
      trigger=@Ui.ViewNode::text("HoverMe"),
      title="CardTitle",
      description="Details",
      testid="hc",
    ),
    @UiKitAuthoring.menu_bar(
      menus=[
        @spec.Item::new("file", label="File", children=[
          @spec.Item::new("save", label="Save", shortcut="Cmd+S"),
        ]),
      ],
      active_menu=@Ui.Bind::signal(model.menu_active),
      on_select=fn(item, _) { model.log.val.push("menu:" + item) },
      testid="mb",
    ),
    @UiKitAuthoring.object_inspector(
      @UiKitBehaviors.ObjectValue::VObj([
        ("count", @UiKitBehaviors.ObjectValue::VNum(42.0)),
      ]),
      expanded=@Ui.Bind::signal(model.insp_expanded),
      testid="insp",
    ),
    @UiKitAuthoring.collapsible(
      "Advanced",
      open=@Ui.Bind::signal(model.coll_open),
      content=@Ui.ViewNode::text("InnerSecret"),
      on_change=fn(v, _) { model.log.val.push("coll:\{v}") },
      testid="coll",
    ),
    @UiKitAuthoring.number_roller(
      value=@Ui.Bind::signal(model.roller_val),
      testid="roll",
    ),
  ])
}

///|
fn make_pure_comp(
  init_model : PureModel,
) -> @Ui.UiComp[Unit, PureModel, PureMsg, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "PureBatch3App",
    init=fn(ctx) { ctx.set(init_model) },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        Clicked => ctx.set({ ..m, clicks: m.clicks + 1, })
        SlideAction => ctx.set({ ..m, slide_clicks: m.slide_clicks + 1, })
      }
    },
    shares=[
      @UiKitAuthoring.kit_env_share(fn(m : PureModel) { Some(m.env_ref) }),
    ],
    view=fn(_h, model) { pure_app_view(model) },
  )
}

///|
fn make_pure_model(env : @UiKitAuthoring.KitEnv) -> PureModel {
  {
    env_ref: @UiKitAuthoring.KitEnvRef::new(env),
    clicks: 0,
    slide_clicks: 0,
    alert_open: @Reactive.Signal::new(false),
    term_lines: @Reactive.Signal::new([
      @UiKitBehaviors.TerminalLine::new("boot ok"),
    ]),
    carousel_idx: @Reactive.Signal::new(0),
    scroll_y: @Reactive.Signal::new(0.0),
    hover_open: @Reactive.Signal::new(false),
    menu_active: @Reactive.Signal::new(""),
    insp_expanded: @Reactive.Signal::new(["$"]),
    coll_open: @Reactive.Signal::new(false),
    roller_val: @Reactive.Signal::new(42),
    log: Ref([]),
  }
}

///|
async test "pure-Msg facade reads shared KitEnv skin, updates reactively, and forwards on_press_msg" {
  let skin1 = @skin.Skin::new(
    "skin-v1",
    base=@tw.default_design_system(),
    parts=Map([("button.root.primary.md", "custom-btn-v1")]),
    palette=@skin.family_palette(@tw.SemanticFamily::Apple),
  )
  let skin2 = @skin.Skin::new(
    "skin-v2",
    base=@tw.default_design_system(),
    parts=Map([("button.root.primary.md", "custom-btn-v2")]),
    palette=@skin.family_palette(@tw.SemanticFamily::Apple),
  )
  let _ : Array[PureMsg] = [PureMsg::Clicked, PureMsg::SlideAction]
  let env = @UiKitAuthoring.builtin_env(skin1)
  let model = make_pure_model(env)
  let root = @UiTesting.mount_test_root(make_pure_comp(model), ())
  root.settle()
  assert_true(root.html().contains("custom-btn-v1"))
  assert_true(root.html().contains("extra-cls"))

  root.fire(@UiTesting.Locator::test_id("pure-btn"), "click")
  root.fire(@UiTesting.Locator::test_id("slide-btn"), "click")
  root.settle()
  assert_true(model.log.val.contains("pure-click"))
  assert_true(model.log.val.contains("slide-click"))

  // Live skin update reaches ctx-free facade nodes without remounting.
  ignore(env.skin.set(skin2))
  root.settle()
  assert_true(root.html().contains("custom-btn-v2"))
  root.dispose()
}

///|
async test "batch3: user events & agent actions across all 9 typed entries" {
  let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
  let model = make_pure_model(env)
  let root = @UiTesting.mount_test_root(make_pure_comp(model), ())
  root.settle()

  // AlertDialog
  let ad = find_snap(env, "AlertDialog")
  assert_eq(env.agents.act(ad.id, "open"), Ok(Json::boolean(true)))
  root.settle()
  assert_true(root.text().contains("Delete item?"))
  root.fire(@UiTesting.Locator::test_id("ad-confirm"), "click")
  root.settle()
  assert_false(model.alert_open.peek())
  assert_true(model.log.val.contains("alert-confirm"))

  // TerminalView
  let term = find_snap(env, "TerminalView")
  assert_eq(
    env.agents.act(term.id, "submit_command", payload=Json::string("status")),
    Ok(Json::boolean(true)),
  )
  assert_true(model.log.val.contains("term:status"))
  root.fire(@UiTesting.Locator::test_id("term-clear"), "click")
  root.settle()
  assert_true(model.term_lines.peek().is_empty())
  assert_true(model.log.val.contains("term-clear"))

  // Carousel
  let car = find_snap(env, "Carousel")
  root.fire(@UiTesting.Locator::test_id("car-next"), "click")
  root.settle()
  assert_eq(model.carousel_idx.peek(), 1)
  assert_true(root.text().contains("Slide 2"))
  assert_eq(env.agents.act(car.id, "prev"), Ok(Json::number(0.0)))

  // HoverCard
  let hc = find_snap(env, "HoverCard")
  assert_eq(env.agents.act(hc.id, "open"), Ok(Json::boolean(true)))
  root.settle()
  assert_true(root.text().contains("CardTitle"))
  assert_eq(env.agents.act(hc.id, "close"), Ok(Json::boolean(false)))

  // MenuBar
  let mb = find_snap(env, "MenuBar")
  assert_eq(
    env.agents.act(mb.id, "open_menu", payload=Json::string("file")),
    Ok(Json::string("file")),
  )
  root.settle()
  assert_true(root.text().contains("Save"))
  assert_eq(
    env.agents.act(mb.id, "select", payload=Json::string("save")),
    Ok(Json::string("save")),
  )
  assert_true(model.log.val.contains("menu:save"))

  // ObjectInspector & Collapsible & NumberRoller
  let insp = find_snap(env, "ObjectInspector")
  assert_eq(
    env.agents.act(insp.id, "collapse", payload=Json::string("$")),
    Ok(Json::boolean(false)),
  )
  let coll = find_snap(env, "Collapsible")
  assert_eq(env.agents.act(coll.id, "toggle"), Ok(Json::boolean(true)))
  root.settle()
  assert_true(root.text().contains("InnerSecret"))
  assert_true(model.log.val.contains("coll:true"))

  let roll = find_snap(env, "NumberRoller")
  assert_eq(
    env.agents.act(roll.id, "set_value", payload=Json::number(123.0)),
    Ok(Json::number(123.0)),
  )
  assert_eq(model.roller_val.peek(), 123)
  root.dispose()
}

///|
async test "object_inspector settles without looping when passed freshly allocated VObj per view" {
  let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
  let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
  let renders = Ref(0)
  let count = @Reactive.Signal::new(0)
  let comp : @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] = @Ui.UiComp::make(
    "fresh-obj-insp",
    shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, n) { ctx.set(ctx.model() + n) },
    view=fn(_, _m) {
      renders.val += 1
      @Ui.ViewBuilder::make("ui:vstack").children([
        @UiKitAuthoring.button(
          "Bump:\{count.get()}",
          on_press=fn(_) { ignore(count.set(count.peek() + 1)) },
          testid="fresh-insp-bump",
        ),
        @UiKitAuthoring.object_inspector(
          @UiKitBehaviors.ObjectValue::VObj([
            ("version", @UiKitBehaviors.ObjectValue::VStr("0.7.20")),
          ]),
          testid="fresh-insp",
        ),
      ])
    },
  )
  let root = @UiTesting.mount_test_root(comp, ())
  root.settle()
  assert_true(root.text().contains("0.7.20"))
  let after_mount = renders.val
  assert_true(after_mount <= 6)
  root.fire(@UiTesting.Locator::test_id("fresh-insp-bump"), "click")
  root.settle()
  assert_true(root.text().contains("Bump:1"))
  assert_true(renders.val - after_mount <= 6)
  root.dispose()
}
