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

///|
fn collect_classes_rec(vnode : @Ui.VNode[Unit], out : Array[String]) -> Unit {
  match vnode {
    Element(props~, children~, ..) => {
      for pair in props {
        if pair.0 == "class" {
          match pair.1 {
            Str(s) => out.push(s)
            _ => ()
          }
        }
      }
      for c in children {
        collect_classes_rec(c, out)
      }
    }
    _ => ()
  }
}

///|
test "UiKitReactive avatar, progress_bar, and checkbox emit semantic tokens without legacy aliases" {
  @UiKitRecipes.reset_active_theme()
  let chk = @UiKitReactive.owned_signal(true)
  let av : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.avatar("MK", id="av")
  let pb : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.progress_bar(
    fn() { 60.0 },
    label="Build",
    id="pb",
  )
  let cb : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.checkbox(
    "Enable",
    chk,
    id="cb",
  )
  let classes : Array[String] = []
  for node in [av, pb, cb] {
    collect_classes_rec(node.to_vnode(), classes)
  }
  let joined = classes.join(" ")
  assert_true(joined.contains("bg-primary"))
  assert_true(joined.contains("text-foreground"))
  assert_false(joined.contains("text-label"))
  assert_false(joined.contains("bg-surface"))
  assert_false(joined.contains("border-line"))
  assert_false(joined.contains("bg-accent"))
}

///|
fn collect_rendered_attrs_rec(
  node : @Ui.RenderedNode,
  out : Array[(String, String)],
) -> Unit {
  match node {
    RElement(attrs~, children~, ..) => {
      for a in attrs {
        out.push(a)
      }
      for c in children {
        collect_rendered_attrs_rec(c, out)
      }
    }
    RFragment(children) =>
      for c in children {
        collect_rendered_attrs_rec(c, out)
      }
    _ => ()
  }
}

///|
test "UiKitReactive converged controls delegate to @UiKit with data-slot and lift/press tokens" {
  @UiKitRecipes.reset_active_theme()
  let clicked = Ref(0)
  let chk = @UiKitReactive.owned_signal(true)
  let sw = @UiKitReactive.owned_signal(false)
  let tab = @UiKitReactive.owned_signal(0)
  let acc = @UiKitReactive.owned_signal(false)
  let rg = @UiKitReactive.owned_signal("a")
  let tg = @UiKitReactive.owned_signal(["a"])
  let pg = @UiKitReactive.owned_signal(1)

  let btn : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.kit_button(
    "Click",
    on_click=Some(fn() { clicked.val += 1 }),
    id="conv-btn",
  )
  let btn_classes : Array[String] = []
  collect_classes_rec(btn.to_vnode(), btn_classes)
  let btn_cls = btn_classes.join(" ")
  assert_true(btn_cls.contains("var(--lift-x)"))
  assert_true(btn_cls.contains("var(--press-scale)"))

  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "conv-test",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _ : Unit) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitReactive.comp_col(children=[
        @UiKitReactive.kit_button(
          "Click",
          on_click=Some(fn() { clicked.val += 1 }),
          id="conv-btn",
        ),
        @UiKitReactive.card(title="Card", children=[], id="conv-card"),
        @UiKitReactive.callout("Heads up", "Body", id="conv-callout"),
        @UiKitReactive.divider(id="conv-div"),
        @UiKitReactive.breadcrumb_bar(
          [("Home", fn() { () }), ("Sub", fn() { () })],
          id="conv-bc",
        ),
        @UiKitReactive.checkbox("Chk", chk, id="conv-chk"),
        @UiKitReactive.switch_control("Sw", sw, id="conv-sw"),
        @UiKitReactive.tabs_bar(
          [("one", "One"), ("two", "Two")],
          tab,
          id="conv-tabs",
        ),
        @UiKitReactive.accordion_item(
          "Acc",
          acc,
          fn() { @UiKitReactive.comp_text("Body") },
          id="conv-acc",
        ),
        @UiKitReactive.radio_group([("a", "A"), ("b", "B")], rg, id="conv-rg"),
        @UiKitReactive.toggle_group(
          [@UiKitReactive.ToggleItem::new("a", "A")],
          tg,
          id="conv-tg",
        ),
        @UiKitReactive.pagination(pg, 5, id="conv-pg"),
      ])
    },
  )
  let tree = @Ui.MountedTree::mount(comp, (), @Ui.RuntimeContext::new())
  let all_attrs : Array[(String, String)] = []
  collect_rendered_attrs_rec(tree.render(), all_attrs)
  let slots : Array[String] = all_attrs
    .iter()
    .filter_map(fn(a) { if a.0 == "data-slot" { Some(a.1) } else { None } })
    .collect()
  assert_true(slots.contains("button-root"))
  assert_true(slots.contains("card-root"))
  assert_true(slots.contains("callout-root"))
  assert_true(slots.contains("separator-root"))
  assert_true(slots.contains("breadcrumb-row"))
  assert_true(slots.contains("checkbox-root"))
  assert_true(slots.contains("switch-track"))
  assert_true(slots.contains("tabs-track"))
  assert_true(slots.contains("accordion-root"))
  assert_true(slots.contains("radio-root"))
  assert_true(slots.contains("toggle-row"))
  assert_true(slots.contains("pagination-row"))
  tree.dispose()
}

///|
fn count_empty_labels_rec(node : @Ui.RenderedNode) -> Int32 {
  match node {
    RElement(tag~, props~, children~, ..) => {
      let mut n = 0
      if tag == "ui:label" {
        for p in props {
          if p.0 == "text" {
            match p.1 {
              Str(s) if s.is_empty() => n += 1
              _ => ()
            }
          }
        }
      }
      for c in children {
        n += count_empty_labels_rec(c)
      }
      n
    }
    RFragment(children) => {
      let mut n = 0
      for c in children {
        n += count_empty_labels_rec(c)
      }
      n
    }
    _ => 0
  }
}

///|
test "UiKitReactive Batch 2 overlays and workbench delegate to @UiKit with zero empty labels" {
  @UiKitRecipes.reset_active_theme()
  let pop_open = @UiKitReactive.owned_signal(true)
  let tip_open = @UiKitReactive.owned_signal(true)
  let toast_open = @UiKitReactive.owned_signal(true)
  let sel_open = @UiKitReactive.owned_signal(true)
  let sel_val = @UiKitReactive.owned_signal("a")
  let tree_sel = @UiKitReactive.owned_signal(Some("root"))
  let cols = @UiKitBehaviors.TableColumns::new([
    @UiKitBehaviors.ColumnSpec::new("name", "Name"),
    @UiKitBehaviors.ColumnSpec::new("role", "Role"),
  ])

  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "batch2-test",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _ : Unit) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitReactive.comp_col(children=[
        @UiKitReactive.popover(
          pop_open,
          trigger=@UiKitReactive.comp_text("Trig"),
          content=fn() { @UiKitReactive.comp_text("Pop") },
          id="b2-pop",
        ),
        @UiKitReactive.tooltip(
          "Hint",
          trigger=@UiKitReactive.comp_text("TipTrig"),
          open=Some(tip_open),
          id="b2-tip",
        ),
        @UiKitReactive.toast_banner(
          toast_open,
          message=fn() { "Saved" },
          id="b2-toast",
        ),
        @UiKitReactive.select_dropdown(
          [
            @UiKitBehaviors.SelectOption::new("a", "Alpha"),
            @UiKitBehaviors.SelectOption::new("b", "Beta"),
          ],
          sel_val,
          open=Some(sel_open),
          id="b2-sel",
        ),
        @UiKitReactive.tree_view(
          fn() {
            [
              @UiKitBehaviors.TreeItem::new("root", "Root", "root", children=[
                @UiKitBehaviors.TreeItem::new("leaf", "Leaf", "leaf"),
              ]),
            ]
          },
          tree_sel,
          id="b2-tree",
        ),
        @UiKitReactive.data_table(
          cols,
          fn() {
            [
              @UiKitReactive.DataTableRow::new("r1", ["Ada", "Engineer"]),
              @UiKitReactive.DataTableRow::new("r2", ["Grace", "Architect"]),
            ]
          },
          id="b2-table",
        ),
      ])
    },
  )
  let tree = @Ui.MountedTree::mount(comp, (), @Ui.RuntimeContext::new())
  let rendered = tree.render()
  assert_eq(count_empty_labels_rec(rendered), 0)
  let all_attrs : Array[(String, String)] = []
  collect_rendered_attrs_rec(rendered, all_attrs)
  let slots : Array[String] = all_attrs
    .iter()
    .filter_map(fn(a) { if a.0 == "data-slot" { Some(a.1) } else { None } })
    .collect()
  assert_true(slots.contains("popover-panel"))
  assert_true(slots.contains("tooltip-panel"))
  assert_true(slots.contains("toast-root"))
  assert_true(slots.contains("select-trigger"))
  assert_true(slots.contains("select-panel"))
  assert_true(slots.contains("select-option"))
  assert_true(slots.contains("tree-root"))
  assert_true(slots.contains("tree-row"))
  assert_true(slots.contains("table-root"))
  assert_true(slots.contains("table-header"))
  assert_true(slots.contains("table-row"))
  tree.dispose()
}

///|
test "UiKitReactive Batch 3 combobox, command_palette, and empty_state delegate to @UiKit with zero empty labels" {
  @UiKitRecipes.reset_active_theme()
  let combo_state = @UiKitBehaviors.ComboboxState::new(
    [
      @UiKitBehaviors.SelectOption::new("alpha", "Alpha"),
      @UiKitBehaviors.SelectOption::new("beta", "Beta"),
    ],
    selected=["alpha"],
  )
  combo_state.set_open(true)
  let cmd_state = @UiKitBehaviors.CommandPaletteState::new([
    @UiKitBehaviors.CommandItem::new(
      "new-file",
      "New File",
      group="File",
      subtitle="Create a new MoonBit source file",
      shortcut="⌘N",
    ),
    @UiKitBehaviors.CommandItem::new("open-file", "Open File", group="File"),
  ])
  let cmd_open = @Reactive.Signal::new(true)
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "batch3-test",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _ : Unit) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitReactive.comp_col(children=[
        @UiKitReactive.combobox(combo_state, id="b3-combo"),
        @UiKitReactive.command_palette(cmd_state, cmd_open, id="b3-cmd"),
        @UiKit.empty_state(
          title="Nothing here",
          detail="Add items to continue",
          icon=@UiKitReactive.comp_text("★"),
          action=@UiKitReactive.kit_button("Add Item", id="b3-empty-act"),
          testid="b3-empty",
          title_testid="b3-empty-title",
          detail_testid="b3-empty-desc",
        ),
      ])
    },
  )
  let tree = @Ui.MountedTree::mount(comp, (), @Ui.RuntimeContext::new())
  let rendered = tree.render()
  assert_eq(count_empty_labels_rec(rendered), 0)
  let all_attrs : Array[(String, String)] = []
  collect_rendered_attrs_rec(rendered, all_attrs)
  let slots : Array[String] = all_attrs
    .iter()
    .filter_map(fn(a) { if a.0 == "data-slot" { Some(a.1) } else { None } })
    .collect()
  assert_true(slots.contains("select-panel"))
  assert_true(slots.contains("select-option"))
  assert_true(slots.contains("select-option-check"))
  assert_true(slots.contains("menu-panel"))
  assert_true(slots.contains("menu-item"))
  assert_true(slots.contains("menu-item-subtitle"))
  assert_true(slots.contains("kbd-root"))
  assert_true(slots.contains("empty-root"))
  assert_true(slots.contains("empty-title"))
  assert_true(slots.contains("empty-detail"))
  tree.dispose()
}
