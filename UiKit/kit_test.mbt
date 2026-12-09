///|
test "UiKit MVP components render with DesignSystemSpec classes and data-slot contracts" {
  assert_eq(@UiKit.version(), "0.3.0")
  let ds = @UiKit.kit_design_system(AppleHig)
  let btn : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.button(
    "Save",
    design=ds,
    variant="primary",
    size="md",
    on_press="save",
  )
  match btn.to_vnode() {
    Element(tag~, attrs~, events~, ..) => {
      assert_eq(tag, "button")
      assert_true(attrs.contains(("data-slot", "button-root")))
      assert_true(attrs.contains(("role", "button")))
      assert_eq(events.length(), 1)
    }
    _ => fail("expected Element VNode")
  }

  let sw : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.switch_toggle(
    checked=true,
    design=@UiKit.kit_design_system(Cartridge),
    label="Dark Mode",
    on_toggle="toggle",
  )
  match sw.to_vnode() {
    Element(attrs~, ..) => {
      assert_true(attrs.contains(("role", "switch")))
      assert_true(attrs.contains(("data-state", "checked")))
      assert_true(attrs.contains(("aria-checked", "true")))
    }
    _ => fail("expected switch Element")
  }

  let tab_strip : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.tabs(
    [("tokens", "Tokens"), ("gallery", "Gallery")],
    active="gallery",
    design=@UiKit.kit_design_system(Material3),
    on_select=fn(id) { id },
  )
  match tab_strip.to_vnode() {
    Element(attrs~, children~, ..) => {
      assert_true(attrs.contains(("role", "tablist")))
      assert_eq(children.length(), 2)
    }
    _ => fail("expected tablist Element")
  }
}

///|
test "UiKit Tier 1 & Tier 2 components render across skins with ARIA & Presence contracts" {
  assert_eq(@UiKit.all_component_specs().length(), 26)
  assert_true(@UiKit.find_component_spec("Select") is Some(_))
  assert_true(
    @UiKit.component_catalog_json().stringify().contains("\"Dialog\""),
  )

  let ds = @UiKit.kit_design_system(WinUI3)
  let fld : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.field(
    @UiKit.input(value="hello", placeholder="Type…", design=ds, on_input=fn(
      s,
    ) {
      s
    }),
    label="Prompt",
    hint="Enter a message",
    design=ds,
  )
  match fld.to_vnode() {
    Element(attrs~, children~, ..) => {
      assert_true(attrs.contains(("data-slot", "field-root")))
      assert_eq(children.length(), 3)
    }
    _ => fail("expected field Element")
  }

  let sld : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.slider(
    value=42.0,
    min=0.0,
    max=100.0,
    design=ds,
    label="Opacity",
  )
  match sld.to_vnode() {
    Element(attrs~, ..) => {
      assert_true(attrs.contains(("role", "slider")))
      assert_true(attrs.contains(("aria-valuenow", "42")))
    }
    _ => fail("expected slider Element")
  }

  let dlg : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.dialog(
    [
      @UiKit.callout(
        [@ui.ViewNode::text("Saved")],
        title="Done",
        tone="success",
        design=ds,
      ),
    ],
    open=true,
    phase=Starting,
    title="Settings",
    design=ds,
    on_dismiss="close",
  )
  match dlg.to_vnode() {
    Element(attrs~, children~, ..) => {
      assert_true(attrs.contains(("data-slot", "dialog-backdrop")))
      assert_true(attrs.contains(("data-starting", "true")))
      assert_eq(children.length(), 1)
    }
    _ => fail("expected dialog backdrop")
  }

  let sel : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.select(
    [("light", "Light"), ("dark", "Dark")],
    value="dark",
    open=true,
    highlighted="light",
    design=@UiKit.kit_design_system(Tokyo90s),
    on_select=fn(v) { v },
  )
  match sel.to_vnode() {
    Element(children~, ..) => assert_eq(children.length(), 2)
    _ => fail("expected select root with trigger + listbox")
  }

  let acc : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.accordion(
    [
      {
        id: "a",
        title: "Colors",
        open: true,
        body: @UiKit.kbd("⌘K", design=ds),
      },
    ],
    design=ds,
    on_toggle=fn(id) { id },
  )
  match acc.to_vnode() {
    Element(attrs~, children~, ..) => {
      assert_true(attrs.contains(("data-slot", "accordion-root")))
      assert_eq(children.length(), 1)
    }
    _ => fail("expected accordion")
  }
}

///|
test "UiKit Tier 3 workbench components render cleanly" {
  let ds = @UiKit.kit_design_system(Material3)
  let tbl : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.data_table(
    [{ id: "name", label: "Name", }],
    [{ id: "r1", cells: ["Button"], }],
    selected_id="r1",
    design=ds,
  )
  match tbl.to_vnode() {
    Element(attrs~, children~, ..) => {
      assert_true(attrs.contains(("role", "table")))
      assert_eq(children.length(), 2)
    }
    _ => fail("expected table")
  }
  let tree : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.tree_view(
    [
      {
        id: "root",
        label: "UiKit",
        depth: 0,
        has_children: true,
        expanded: true,
      },
    ],
    selected_id="root",
    design=ds,
  )
  match tree.to_vnode() {
    Element(attrs~, children~, ..) => {
      assert_true(attrs.contains(("role", "tree")))
      assert_eq(children.length(), 1)
    }
    _ => fail("expected tree")
  }
  let shell : @ui.ViewNode[String, @ui.NoEnv] = @UiKit.sidebar_shell(
    [{ title: "Nav", items: [("a", "Overview")], }],
    @UiKit.empty_state(title="Nothing here", detail="Add items", design=ds),
    active_id="a",
    design=ds,
  )
  match shell.to_vnode() {
    Element(attrs~, children~, ..) => {
      assert_true(attrs.contains(("data-slot", "sidebar-shell")))
      assert_eq(children.length(), 2)
    }
    _ => fail("expected sidebar shell")
  }
}
