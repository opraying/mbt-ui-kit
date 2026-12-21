///|
async test "Phase B typed entries: Checkbox user click & agent toggle/set_checked share one channel" {
  let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
  let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
  let sig = @Reactive.Signal::new(false)
  let log : Ref[Array[Bool]] = Ref([])
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "PhaseBCheckboxApp",
    shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _ : Unit) { ctx.set(()) },
    view=fn(h, _) {
      h
      .el("ui:vstack")
      .children([
        @UiKitAuthoring.checkbox(
          checked=@Ui.Bind::signal(sig),
          label="Accept terms",
          on_change=fn(v) { log.val.push(v) },
          testid="pb-cb",
        ),
      ])
    },
  )
  let root = @UiTesting.mount_test_root(comp, ())
  root.settle()
  assert_true(root.text().contains("Accept terms"))
  root.fire(@UiTesting.Locator::test_id("pb-cb"), "click")
  root.settle()
  assert_eq(sig.peek(), true)
  assert_eq(log.val, [true])
  let snap = env.agents.snapshot().filter(fn(s) { s.component == "Checkbox" })[0]
  assert_eq(snap.state.get("checked"), Some(Json::boolean(true)))
  assert_eq(env.agents.act(snap.id, "toggle"), Ok(Json::string("false")))
  assert_eq(sig.peek(), false)
  assert_eq(
    env.agents.act(snap.id, "set_checked", payload=Json::boolean(true)),
    Ok(Json::string("true")),
  )
  assert_eq(sig.peek(), true)
  assert_eq(log.val, [true, false, true])
  root.dispose()
}

///|
async test "Phase B typed entries: Card, AspectRatioBox, Popover, Tooltip forward slots and state" {
  let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
  let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
  let pop_open = @Reactive.Signal::new(false)
  let clicked = Ref(0)
  let root = @UiTesting.mount_test_root(
    @Ui.UiComp::make(
      "PhaseBContainerHost",
      shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
      init=fn(ctx) { ctx.set(()) },
      update=fn(ctx, _ : Unit) {
        clicked.val += 1
        ctx.set(())
      },
      view=fn(h, _) {
        h
        .el("ui:vstack")
        .children([
          @UiKitAuthoring.card(
            title="Card Title",
            subtitle="Card Sub",
            children=[
              h
              .el("ui:row_button")
              .attr("data-testid", "pb-emit-btn")
              .prop_str("testid", "pb-emit-btn")
              .on_click(())
              .children([h.text("Emit")]),
            ],
            testid="pb-card",
          ),
          @UiKitAuthoring.aspect_ratio_box(
            aspect=@UiKitBehaviors.Ratio16x9,
            width=320.0,
            children=[h.text("16:9 Box")],
            testid="pb-ar",
          ),
          @UiKitAuthoring.popover(
            open=@Ui.Bind::signal(pop_open),
            trigger=h.text("Open Pop"),
            content=h.text("Pop Content"),
            testid="pb-pop",
          ),
          @UiKitAuthoring.tooltip(
            text="Helpful hint",
            initial=true,
            trigger=h.text("Hover Me"),
            testid="pb-tip",
          ),
        ])
      },
    ),
    (),
  )
  root.settle()
  assert_true(root.text().contains("Card Title"))
  assert_true(root.text().contains("Card Sub"))
  assert_true(root.text().contains("16:9 Box"))
  assert_true(root.text().contains("Helpful hint"))
  assert_false(root.text().contains("Pop Content"))
  ignore(pop_open.set(true))
  root.settle()
  assert_true(root.text().contains("Pop Content"))
  root.fire(@UiTesting.Locator::test_id("pb-emit-btn"), "click")
  root.settle()
  assert_eq(clicked.val, 1)
  root.dispose()
}

///|
async test "Phase B typed entries: RadioGroup, TextArea, ToggleGroup, Pagination, Combobox, CommandPalette, DataTable, TreeView" {
  let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
  let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
  let rg_sig = @Reactive.Signal::new("a")
  let ta_sig = @Reactive.Signal::new("init")
  let tg_sig = @Reactive.Signal::new(["bold"])
  let pg_sig = @Reactive.Signal::new(1)
  let cp_open = @Reactive.Signal::new(true)
  let tv_sel : @Reactive.Signal[String?] = @Reactive.Signal::new(Some("n1"))
  let combo_state = @UiKitBehaviors.ComboboxState::new([
    @UiKitBehaviors.SelectOption::new("alpha", "Alpha"),
    @UiKitBehaviors.SelectOption::new("beta", "Beta"),
  ])
  combo_state.set_open(true)
  let cp_state = @UiKitBehaviors.CommandPaletteState::new([
    @UiKitBehaviors.CommandItem::new("run", "Run Build", group="Build"),
  ])
  let dt_cols = @UiKitBehaviors.TableColumns::new([
    @UiKitBehaviors.ColumnSpec::new("name", "Name"),
    @UiKitBehaviors.ColumnSpec::new("role", "Role"),
  ])
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "PhaseBSuiteApp",
    shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _ : Unit) { ctx.set(()) },
    view=fn(h, _) {
      h
      .el("ui:vstack")
      .children([
        @UiKitAuthoring.radio_group(
          items=[
            @spec.Item::new("a", label="One"),
            @spec.Item::new("b", label="Two"),
          ],
          value=@Ui.Bind::signal(rg_sig),
          testid="pb-rg",
        ),
        @UiKitAuthoring.text_area(
          value=@Ui.Bind::signal(ta_sig),
          label="Notes",
          max_length=10,
          testid="pb-ta",
        ),
        @UiKitAuthoring.toggle_group(
          items=[
            @spec.Item::new("bold", label="B"),
            @spec.Item::new("italic", label="I"),
          ],
          selected=@Ui.Bind::signal(tg_sig),
          multiple=true,
          testid="pb-tg",
        ),
        @UiKitAuthoring.pagination(
          page=@Ui.Bind::signal(pg_sig),
          total_pages=5,
          testid="pb-pg",
        ),
        @UiKitAuthoring.combobox(state=combo_state, id="pb-combo"),
        @UiKitAuthoring.command_palette(
          state=cp_state,
          open=@Ui.Bind::signal(cp_open),
          id="pb-cp",
        ),
        @UiKitAuthoring.data_table(
          table_columns=dt_cols,
          rows_fn=fn() {
            [
              @UiKitBehaviors.DataTableRow::new("r1", ["Ada", "Eng"]),
              @UiKitBehaviors.DataTableRow::new("r2", ["Grace", "Arch"]),
            ]
          },
          testid="pb-dt",
        ),
        @UiKitAuthoring.tree_view(
          rows=[
            @UiKitBehaviors.TreeViewRow::new(
              "n1",
              "Root",
              has_children=true,
              expanded=true,
            ),
            @UiKitBehaviors.TreeViewRow::new("n2", "Leaf", depth=1),
          ],
          selected=@Ui.Bind::signal(tv_sel),
          row_testid_prefix="pb-tv-",
          testid="pb-tv",
        ),
      ])
    },
  )
  let root = @UiTesting.mount_test_root(comp, ())
  root.settle()
  // DataTable omits empty sort-indicator labels when unsorted and toggles ▲/▼ on click.
  assert_false(root.text().contains("▲"))
  assert_false(root.text().contains("▼"))
  root.fire(@UiTesting.Locator::test_id("pb-dt-col-name"), "click")
  root.settle()
  assert_true(root.text().contains("▲"))
  root.fire(@UiTesting.Locator::test_id("pb-dt-col-name"), "click")
  root.settle()
  assert_true(root.text().contains("▼"))

  // RadioGroup & Pagination interaction
  root.fire(@UiTesting.Locator::test_id("pb-rg-b"), "click")
  root.fire(@UiTesting.Locator::test_id("pb-pg-page-3"), "click")
  root.fire(@UiTesting.Locator::test_id("pb-tg-italic"), "click")
  root.fire_value(
    @UiTesting.Locator::test_id("pb-ta-input"),
    "input",
    "0123456789EXTRA",
  )
  root.settle()
  assert_eq(rg_sig.peek(), "b")
  assert_eq(pg_sig.peek(), 3)
  assert_eq(tg_sig.peek(), ["bold", "italic"])
  assert_eq(ta_sig.peek(), "0123456789")
  assert_true(root.text().contains("Run Build"))
  assert_true(root.text().contains("Alpha"))
  assert_true(root.text().contains("Leaf"))
  root.dispose()
}

///|
async test "P2 Checkbox System: native ui:checkbox, same snapshot, change + agent share one channel" {
  let mk = fn(binding : @UiKitAuthoring.Realization) {
    let env0 = @UiKitAuthoring.builtin_env(@skin.default_skin())
    let env = match env0.with_binding("Checkbox", binding) {
      Ok(e) => e
      Err(_) => abort("Checkbox must declare Styled and System")
    }
    let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
    let sig = @Reactive.Signal::new(false)
    let log : Ref[Array[Bool]] = Ref([])
    let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
      "P2CheckboxApp",
      shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
      init=fn(ctx) { ctx.set(()) },
      update=fn(ctx, _ : Unit) { ctx.set(()) },
      view=fn(h, _) {
        h
        .el("ui:vstack")
        .children([
          @UiKitAuthoring.checkbox(
            checked=@Ui.Bind::signal(sig),
            label="Accept terms",
            on_change=fn(v) { log.val.push(v) },
            testid="p2-cb",
          ),
        ])
      },
    )
    (env, sig, log, @UiTesting.mount_test_root(comp, ()))
  }
  let (env_s, _, _, root_s) = mk(Styled)
  root_s.settle()
  let html_s = root_s.html()
  assert_false(html_s.contains("ui:checkbox"))
  assert_true(html_s.contains("checkbox-indicator"))
  let snap_s = env_s.agents.snapshot()[0]
  root_s.dispose()
  let (env_m, sig, log, root) = mk(System)
  root.settle()
  let html = root.html()
  assert_true(html.contains("ui:checkbox"))
  assert_true(html.contains("appearance-auto"))
  assert_true(html.contains("accent-primary"))
  assert_false(html.contains("checkbox-indicator"))
  assert_true(root.text().contains("Accept terms"))
  let snap = env_m.agents.snapshot()[0]
  assert_eq(snap.id, snap_s.id)
  assert_eq(snap.component, snap_s.component)
  assert_eq(snap.role, snap_s.role)
  assert_eq(snap.state, snap_s.state)
  assert_eq(snap.actions, snap_s.actions)
  // The native control reports its value on "change".
  root.fire_payload(
    @UiTesting.Locator::test_id("p2-cb"),
    "change",
    @Ui.DomEventPayload::make(checked=true),
  )
  root.settle()
  assert_eq(sig.peek(), true)
  assert_eq(log.val, [true])
  // A repeated report of the held value does not fire again.
  root.fire_payload(
    @UiTesting.Locator::test_id("p2-cb"),
    "change",
    @Ui.DomEventPayload::make(checked=true),
  )
  root.settle()
  assert_eq(log.val, [true])
  // Click has no handler: the native element owns the gesture.
  root.fire(@UiTesting.Locator::test_id("p2-cb"), "click")
  root.settle()
  assert_eq(sig.peek(), true)
  assert_eq(env_m.agents.act(snap.id, "toggle"), Ok(Json::string("false")))
  assert_eq(sig.peek(), false)
  assert_eq(log.val, [true, false])
  root.dispose()
}

///|
async test "P2 RadioGroup System: one native radio per option, same snapshot, click + agent share one channel" {
  let mk = fn(binding : @UiKitAuthoring.Realization) {
    let env0 = @UiKitAuthoring.builtin_env(@skin.default_skin())
    let env = match env0.with_binding("RadioGroup", binding) {
      Ok(e) => e
      Err(_) => abort("RadioGroup must declare Styled and System")
    }
    let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
    let sig = @Reactive.Signal::new("fast")
    let log : Ref[Array[String]] = Ref([])
    let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
      "P2RadioApp",
      shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
      init=fn(ctx) { ctx.set(()) },
      update=fn(ctx, _ : Unit) { ctx.set(()) },
      view=fn(h, _) {
        h
        .el("ui:vstack")
        .children([
          @UiKitAuthoring.radio_group(
            items=[
              @spec.Item::new("fast", label="Fast"),
              @spec.Item::new("balanced", label="Balanced"),
              @spec.Item::new("accurate", label="Accurate"),
            ],
            value=@Ui.Bind::signal(sig),
            on_change=fn(v) { log.val.push(v) },
            testid="p2-rg",
          ),
        ])
      },
    )
    (env, sig, log, @UiTesting.mount_test_root(comp, ()))
  }
  let (env_s, _, _, root_s) = mk(Styled)
  root_s.settle()
  assert_false(root_s.html().contains("ui:custom:radio"))
  assert_true(root_s.html().contains("radio-dot"))
  let snap_s = env_s.agents.snapshot()[0]
  root_s.dispose()
  let (env_m, sig, log, root) = mk(System)
  root.settle()
  let html = root.html()
  assert_eq(html.split("ui:custom:radio").count() - 1 >= 3, true)
  assert_true(html.contains("appearance-auto"))
  assert_false(html.contains("radio-dot"))
  let snap = env_m.agents.snapshot()[0]
  assert_eq(snap.id, snap_s.id)
  assert_eq(snap.component, snap_s.component)
  assert_eq(snap.role, snap_s.role)
  assert_eq(snap.state, snap_s.state)
  assert_eq(snap.actions, snap_s.actions)
  root.fire(@UiTesting.Locator::test_id("p2-rg-balanced"), "click")
  root.settle()
  assert_eq(sig.peek(), "balanced")
  assert_eq(log.val, ["balanced"])
  // Clicking the held option does not fire again.
  root.fire(@UiTesting.Locator::test_id("p2-rg-balanced"), "click")
  root.settle()
  assert_eq(log.val, ["balanced"])
  assert_eq(
    env_m.agents.act(snap.id, "select", payload=Json::string("accurate")),
    Ok(Json::string("accurate")),
  )
  assert_eq(sig.peek(), "accurate")
  assert_eq(log.val, ["balanced", "accurate"])
  root.dispose()
}

///|
async test "P2 SegmentedControl System: native ui:segmented, same snapshot, change + agent share one channel" {
  let mk = fn(binding : @UiKitAuthoring.Realization) {
    let env0 = @UiKitAuthoring.builtin_env(@skin.default_skin())
    let env = match env0.with_binding("SegmentedControl", binding) {
      Ok(e) => e
      Err(_) => abort("SegmentedControl must declare Styled and System")
    }
    let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
    let sig = @Reactive.Signal::new("day")
    let log : Ref[Array[String]] = Ref([])
    let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
      "P2SegApp",
      shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
      init=fn(ctx) { ctx.set(()) },
      update=fn(ctx, _ : Unit) { ctx.set(()) },
      view=fn(h, _) {
        h
        .el("ui:vstack")
        .children([
          @UiKitAuthoring.segmented_control(
            segments=[
              @spec.Item::new("day", label="Day"),
              @spec.Item::new("week", label="Week"),
              @spec.Item::new("month", label="Month"),
            ],
            selected=sig,
            on_change=fn(v) { log.val.push(v) },
            id="p2-seg",
          ),
        ])
      },
    )
    (env, sig, log, @UiTesting.mount_test_root(comp, ()))
  }
  let (env_s, _, _, root_s) = mk(Styled)
  root_s.settle()
  assert_false(root_s.html().contains("ui:segmented"))
  let snap_s = env_s.agents.snapshot()[0]
  root_s.dispose()
  let (env_m, sig, log, root) = mk(System)
  root.settle()
  let html = root.html()
  assert_true(html.contains("ui:segmented"))
  assert_true(html.contains("appearance-auto"))
  assert_false(html.contains("segment-label"))
  let snap = env_m.agents.snapshot()[0]
  assert_eq(snap.id, snap_s.id)
  assert_eq(snap.component, snap_s.component)
  assert_eq(snap.state, snap_s.state)
  assert_eq(snap.actions, snap_s.actions)
  root.fire_payload(
    @UiTesting.Locator::test_id("p2-seg"),
    "change",
    @Ui.DomEventPayload::make(value="week"),
  )
  root.settle()
  assert_eq(sig.peek(), "week")
  assert_eq(log.val, ["week"])
  // Unknown keys reported by a host are ignored.
  root.fire_payload(
    @UiTesting.Locator::test_id("p2-seg"),
    "change",
    @Ui.DomEventPayload::make(value="bogus"),
  )
  root.settle()
  assert_eq(sig.peek(), "week")
  assert_eq(
    env_m.agents.act(snap.id, "select", payload=Json::string("month")),
    Ok(Json::string("month")),
  )
  assert_eq(sig.peek(), "month")
  assert_eq(log.val, ["week", "month"])
  root.dispose()
}

///|
async test "P2 ToggleGroup System: single-select is native ui:segmented; multiple falls back to Styled" {
  let env0 = @UiKitAuthoring.builtin_env(@skin.default_skin())
  let env = match env0.with_binding("ToggleGroup", System) {
    Ok(e) => e
    Err(_) => abort("ToggleGroup must declare Styled and System")
  }
  let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
  let single = @Reactive.Signal::new(["notes"])
  let multi = @Reactive.Signal::new(["a"])
  let log : Ref[Array[String]] = Ref([])
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "P2ToggleApp",
    shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _ : Unit) { ctx.set(()) },
    view=fn(h, _) {
      h
      .el("ui:vstack")
      .children([
        @UiKitAuthoring.toggle_group(
          items=[
            @spec.Item::new("notes", label="Notes"),
            @spec.Item::new("proofs", label="Proofs"),
          ],
          selected=@Ui.Bind::signal(single),
          on_change=fn(v) { log.val.push(v.join(",")) },
          id="p2-tg",
        ),
        @UiKitAuthoring.toggle_group(
          items=[
            @spec.Item::new("a", label="A"),
            @spec.Item::new("b", label="B"),
          ],
          selected=@Ui.Bind::signal(multi),
          multiple=true,
          id="p2-tgm",
        ),
      ])
    },
  )
  let root = @UiTesting.mount_test_root(comp, ())
  root.settle()
  let html = root.html()
  assert_eq(html.split("ui:segmented").count() - 1 >= 1, true)
  // The multiple group renders Styled toggle items.
  assert_true(html.contains("p2-tgm-b"))
  root.fire_payload(
    @UiTesting.Locator::test_id("p2-tg"),
    "change",
    @Ui.DomEventPayload::make(value="proofs"),
  )
  root.settle()
  assert_eq(single.peek(), ["proofs"])
  assert_eq(log.val, ["proofs"])
  root.fire(@UiTesting.Locator::test_id("p2-tgm-b"), "click")
  root.settle()
  assert_eq(multi.peek(), ["a", "b"])
  root.dispose()
}

///|
async test "P2 SecureField + TextArea System: native editors, same snapshot and channels" {
  let mk = fn(binding : @UiKitAuthoring.Realization) {
    let env0 = @UiKitAuthoring.builtin_env(@skin.default_skin())
    let env = env0
      .with_binding("SecureField", binding)
      .unwrap()
      .with_binding("TextArea", binding)
      .unwrap()
    let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
    let pw = @Reactive.Signal::new("")
    let notes = @Reactive.Signal::new("")
    let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
      "P2EditorsApp",
      shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
      init=fn(ctx) { ctx.set(()) },
      update=fn(ctx, _ : Unit) { ctx.set(()) },
      view=fn(h, _) {
        h
        .el("ui:vstack")
        .children([
          @UiKitAuthoring.secure_field(pw, id="p2-pw"),
          @UiKitAuthoring.text_area(
            value=@Ui.Bind::signal(notes),
            testid="p2-ta",
          ),
        ])
      },
    )
    (env, pw, notes, @UiTesting.mount_test_root(comp, ()))
  }
  let (env_s, _, _, root_s) = mk(Styled)
  root_s.settle()
  let hs = root_s.html()
  assert_false(hs.contains("ui:custom:text_area"))
  assert_false(hs.contains("appearance-auto"))
  let snaps_s = env_s.agents.snapshot()
  root_s.dispose()
  let (env_m, pw, notes, root) = mk(System)
  root.settle()
  let html = root.html()
  assert_true(html.contains("ui:custom:text_area"))
  assert_true(html.contains("ui:button"))
  assert_true(html.contains("appearance-auto"))
  let snaps = env_m.agents.snapshot()
  assert_eq(snaps.length(), snaps_s.length())
  for i in 0..<snaps.length() {
    assert_eq(snaps[i].id, snaps_s[i].id)
    assert_eq(snaps[i].state, snaps_s[i].state)
    assert_eq(snaps[i].actions, snaps_s[i].actions)
  }
  root.fire_payload(
    @UiTesting.Locator::test_id("p2-pw-input"),
    "input",
    @Ui.DomEventPayload::make(value="hunter2"),
  )
  root.fire_payload(
    @UiTesting.Locator::test_id("p2-ta"),
    "input",
    @Ui.DomEventPayload::make(value="hello"),
  )
  root.settle()
  assert_eq(pw.peek(), "hunter2")
  assert_eq(notes.peek(), "hello")
  // Native reveal button toggles the same revealed state.
  assert_true(root.html().contains("Show"))
  root.fire(@UiTesting.Locator::test_id("p2-pw-toggle"), "click")
  root.settle()
  assert_true(root.html().contains("Hide"))
  root.dispose()
}

///|
async test "P2 StepperControl + NumberInput System: native steppers, same snapshot and channels" {
  let mk = fn(binding : @UiKitAuthoring.Realization) {
    let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
      .with_binding("StepperControl", binding)
      .unwrap()
      .with_binding("NumberInput", binding)
      .unwrap()
    let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
    let count = @Reactive.Signal::new(2)
    let qty = @Reactive.Signal::new(1.0)
    let log : Ref[Array[String]] = Ref([])
    let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
      "P2StepperApp",
      shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
      init=fn(ctx) { ctx.set(()) },
      update=fn(ctx, _ : Unit) { ctx.set(()) },
      view=fn(h, _) {
        h
        .el("ui:vstack")
        .children([
          @UiKitAuthoring.stepper_control(
            count,
            max=10,
            on_change=fn(v) { log.val.push("count=\{v}") },
            id="p2-st",
          ),
          @UiKitAuthoring.number_input(
            qty,
            min=Some(0.0),
            step=0.5,
            on_change=fn(v) { log.val.push("qty=\{v}") },
            id="p2-ni",
          ),
        ])
      },
    )
    (env, count, qty, log, @UiTesting.mount_test_root(comp, ()))
  }
  let (env_s, _, _, _, root_s) = mk(Styled)
  root_s.settle()
  assert_false(root_s.html().contains("ui:custom:stepper"))
  let snaps_s = env_s.agents.snapshot()
  root_s.dispose()
  let (env_m, count, qty, log, root) = mk(System)
  root.settle()
  let html = root.html()
  assert_true(html.contains("ui:custom:stepper"))
  assert_true(html.contains("appearance-auto"))
  let snaps = env_m.agents.snapshot()
  assert_eq(snaps.length(), snaps_s.length())
  for i in 0..<snaps.length() {
    assert_eq(snaps[i].id, snaps_s[i].id)
    assert_eq(snaps[i].state, snaps_s[i].state)
    assert_eq(snaps[i].actions, snaps_s[i].actions)
  }
  root.fire_value(@UiTesting.Locator::test_id("p2-st-native"), "change", "5")
  root.settle()
  assert_eq(count.peek(), 5)
  // Out-of-range native reports are clamped like every other path.
  root.fire_value(@UiTesting.Locator::test_id("p2-st-native"), "change", "42")
  root.settle()
  assert_eq(count.peek(), 10)
  root.fire_value(@UiTesting.Locator::test_id("p2-ni-stepper"), "change", "1.5")
  root.settle()
  assert_eq(qty.peek(), 1.5)
  root.fire_payload(
    @UiTesting.Locator::test_id("p2-ni-input"),
    "input",
    @Ui.DomEventPayload::make(value="7"),
  )
  root.settle()
  assert_eq(qty.peek(), 7.0)
  let st_id = snaps.filter(fn(s) { s.component == "StepperControl" })[0].id
  assert_eq(env_m.agents.act(st_id, "decrement"), Ok(Json::number(9.0)))
  assert_eq(log.val, ["count=5", "count=10", "qty=1.5", "qty=7", "count=9"])
  root.dispose()
}

///|
async test "P2 DatePicker System: native picker on the noon-UTC wire, same snapshot and channel" {
  let mk = fn(binding : @UiKitAuthoring.Realization) {
    let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
      .with_binding("DatePicker", binding)
      .unwrap()
    let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
    let sel = @Reactive.Signal::new(@UiKitBehaviors.CalDate::new(2026, 12, 17))
    let log : Ref[Array[String]] = Ref([])
    let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
      "P2DateApp",
      shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
      init=fn(ctx) { ctx.set(()) },
      update=fn(ctx, _ : Unit) { ctx.set(()) },
      view=fn(h, _) {
        h
        .el("ui:vstack")
        .children([
          @UiKitAuthoring.date_picker(
            sel,
            on_change=fn(d) { log.val.push(d.format_iso()) },
            id="p2-dp",
          ),
        ])
      },
    )
    (env, sel, log, @UiTesting.mount_test_root(comp, ()))
  }
  let (env_s, _, _, root_s) = mk(Styled)
  root_s.settle()
  assert_false(root_s.html().contains("ui:custom:date_picker"))
  let snap_s = env_s.agents.snapshot()[0]
  root_s.dispose()
  let (env_m, sel, log, root) = mk(System)
  root.settle()
  let html = root.html()
  assert_true(html.contains("ui:custom:date_picker"))
  assert_true(html.contains("appearance-auto"))
  let snap = env_m.agents.snapshot()[0]
  assert_eq(snap.id, snap_s.id)
  assert_eq(snap.state, snap_s.state)
  assert_eq(snap.actions, snap_s.actions)
  // 2026-12-25 at 03:00 UTC and 21:00 UTC both decode to the 25th.
  let day25 = @UiKitBehaviors.CalDate::new(2026, 12, 25).days().to_double() *
    86400000.0
  root.fire_value(
    @UiTesting.Locator::test_id("p2-dp"),
    "change",
    "\{day25 + 3.0 * 3600000.0}",
  )
  root.settle()
  assert_eq(sel.peek().format_iso(), "2026-12-25")
  root.fire_value(
    @UiTesting.Locator::test_id("p2-dp"),
    "change",
    "\{day25 + 21.0 * 3600000.0}",
  )
  root.settle()
  assert_eq(log.val, ["2026-12-25"])
  assert_eq(
    env_m.agents.act(snap.id, "select_day", payload=Json::string("2027-01-02")),
    Ok(Json::string("2027-01-02")),
  )
  assert_eq(log.val, ["2026-12-25", "2027-01-02"])
  root.dispose()
}

///|
async test "P2 ColorPicker System: native color well, same snapshot and channel" {
  let mk = fn(binding : @UiKitAuthoring.Realization) {
    let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
      .with_binding("ColorPicker", binding)
      .unwrap()
    let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
    let color = @Reactive.Signal::new(0x3b82f6U)
    let log : Ref[Array[UInt32]] = Ref([])
    let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
      "P2ColorApp",
      shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
      init=fn(ctx) { ctx.set(()) },
      update=fn(ctx, _ : Unit) { ctx.set(()) },
      view=fn(h, _) {
        h
        .el("ui:vstack")
        .children([
          @UiKitAuthoring.color_picker(
            color,
            on_change=fn(v) { log.val.push(v) },
            id="p2-cp",
          ),
        ])
      },
    )
    (env, color, log, @UiTesting.mount_test_root(comp, ()))
  }
  let (env_s, _, _, root_s) = mk(Styled)
  root_s.settle()
  assert_false(root_s.html().contains("ui:custom:color_well"))
  let snap_s = env_s.agents.snapshot()[0]
  root_s.dispose()
  let (env_m, color, log, root) = mk(System)
  root.settle()
  let html = root.html()
  assert_true(html.contains("ui:custom:color_well"))
  assert_true(html.contains("appearance-auto"))
  assert_false(html.contains("p2-cp-swatch-0"))
  let snap = env_m.agents.snapshot()[0]
  assert_eq(snap.id, snap_s.id)
  assert_eq(snap.state, snap_s.state)
  assert_eq(snap.actions, snap_s.actions)
  root.fire_value(
    @UiTesting.Locator::test_id("p2-cp-well"),
    "change",
    "#EF4444",
  )
  root.settle()
  assert_eq(color.peek(), 0xef4444U)
  // Malformed and same-value reports are ignored.
  root.fire_value(@UiTesting.Locator::test_id("p2-cp-well"), "change", "red")
  root.fire_value(
    @UiTesting.Locator::test_id("p2-cp-well"),
    "change",
    "ef4444ff",
  )
  root.settle()
  assert_eq(log.val, [0xef4444U])
  assert_true(root.html().contains("#ef4444"))
  root.dispose()
}
