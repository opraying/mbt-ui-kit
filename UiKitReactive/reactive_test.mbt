///|
test "UiKitReactive ambient theme + core/pro components construct cleanly" {
  @UiKitRecipes.reset_active_theme()
  let ds_sig = @UiKitRecipes.active_design_system()
  assert_eq(ds_sig.name, "@ui-kit/default")
  assert_false(@UiKitRecipes.active_dark())

  @UiKitRecipes.set_active_design_system(
    @UiKitRecipes.kit_design_system(Material3),
  )
  @UiKitRecipes.set_active_dark(true)
  assert_eq(@UiKitRecipes.active_design_system().name, "@ui-kit/material3")
  assert_true(@UiKitRecipes.active_dark())

  let chk = @UiKitReactive.owned_signal(true)
  let tab = @UiKitReactive.owned_signal(0)
  let sel = @UiKitReactive.owned_signal(["a"])
  let btn : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.kit_button(
    "Save",
    variant=Primary,
    size=Md,
    id="rx-btn",
  )
  let sw : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.switch_control(
    "Dark mode",
    chk,
    id="rx-sw",
  )
  let tb : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.tabs_bar(
    [("one", "One"), ("two", "Two")],
    tab,
    id="rx-tabs",
  )
  let card_node : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.card(
    title="Summary",
    subtitle="Live kit card",
    children=[btn, sw, tb],
    id="rx-card",
  )
  match card_node.to_vnode() {
    Element(tag~, ..) => assert_eq(tag, "ui:vstack")
    _ => abort("expected Element VNode for card")
  }

  let cols = @UiKitBehaviors.TableColumns::new([
    @UiKitBehaviors.ColumnSpec::new("name", "Name"),
  ])
  let table_state = @UiKitBehaviors.TableSelectionState::new(
    mode=@UiKitBehaviors.Row,
  )
  let dt : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.data_table(
    cols,
    fn() {
      [
        @UiKitReactive.DataTableRow::new("r1", ["Alpha"]),
        @UiKitReactive.DataTableRow::new("r2", ["Beta"]),
      ]
    },
    selection=Some(table_state),
    id="rx-dt",
  )
  let cmd_state = @UiKitBehaviors.CommandPaletteState::new([
    @UiKitBehaviors.CommandItem::new("open", "Open File", group="File"),
  ])
  let cmd_open = @Reactive.Signal::new(true)
  let cp : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.command_palette(
    cmd_state,
    cmd_open,
    id="rx-cmd",
  )
  let grid_view : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.lazy_grid(
    fn() { ["0", "1", "2", "3"] },
    render=fn(item, _idx) { @UiKitReactive.comp_text(item) },
    id="rx-grid",
  )
  let insp_root = @UiKitBehaviors.ObjectValue::VObj([
    ("version", @UiKitBehaviors.ObjectValue::VStr("0.5.0")),
  ])
  let exp = @Reactive.Signal::new(["root"])
  let insp : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.object_inspector(
    insp_root,
    exp,
    id="rx-insp",
  )
  let tg : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.toggle_group(
    [
      @UiKitReactive.ToggleItem::new("a", "A"),
      @UiKitReactive.ToggleItem::new("b", "B"),
    ],
    sel,
    id="rx-tg",
  )
  for n in [dt, cp, grid_view, insp, tg] {
    let _ = n.to_vnode()
  }
  @UiKitRecipes.reset_active_theme()
}
