///|
test "core_component_specs serialize to structured JSON" {
  let specs = @UiKitSpec.core_component_specs()
  assert_eq(specs.length(), 6)
  let sw = @UiKitSpec.switch_spec().to_json().stringify()
  assert_true(sw.contains("\"jsName\":\"Switch\""))
  assert_true(sw.contains("\"hostTag\":\"Switch\""))
  assert_true(sw.contains("\"role\":\"switch\""))
  assert_true(sw.contains("\"switch-track\""))
  assert_true(sw.contains("\"toggle\""))
}

///|
test "all_component_specs covers all 82 UiKitHost specs across Core, Navigation, and Widget layers" {
  let all = @UiKitSpec.all_component_specs()
  assert_eq(all.length(), 82)
  assert_eq(@UiKitSpec.nav_component_specs().length(), 4)
  assert_eq(@UiKitSpec.widget_component_specs().length(), 1)
  assert_eq(@UiKitSpec.native_control_specs().length(), 16)
  assert_eq(@UiKitSpec.button_spec().layer, @UiKitSpec.ComponentLayer::Core)
  assert_eq(
    @UiKitSpec.nav_stack_spec().layer,
    @UiKitSpec.ComponentLayer::Navigation,
  )
  assert_eq(@UiKitSpec.icon_spec().layer, @UiKitSpec.ComponentLayer::Widget)
  let expected = [
    "Breadcrumb", "Pagination", "EmptyState", "Combobox", "CommandPalette", "DataTable",
    "TreeView", "Field", "TextArea", "NavStack", "NavScreen", "NavTabs", "NavSplit",
    "Icon", "LazyGrid", "LazyList", "ReorderableList",
  ]
  for name in expected {
    let spec = @UiKitSpec.find_component_spec(name).unwrap()
    assert_eq(spec.host_tag(), name)
  }
  let dt = @UiKitSpec.data_table_spec()
  assert_eq(dt.props[0].ty.ts_type(), "DataTableColumn[]")
  assert_true(dt.props[0].ty.is_json_wire())
  assert_eq(@UiKitSpec.to_snake_case("openIds"), "open_ids")
  assert_eq(@UiKitSpec.to_camel_case("total_pages"), "totalPages")
  assert_eq(@UiKitSpec.to_pascal_case("page_change"), "PageChange")
}

///|
test "AgentRegistry snapshot, query, and audited act" {
  let reg = @UiKitSpec.AgentRegistry::new()
  let mut checked = false
  let mut last_source = ""
  reg.register(
    "dark-mode",
    @UiKitSpec.AgentTarget::new(
      snapshot=fn() {
        {
          id: "dark-mode",
          component: "Switch",
          role: "switch",
          label: "Dark Mode",
          disabled: false,
          state: Map([("checked", Json::boolean(checked))]),
          actions: ["toggle"],
        }
      },
      invoke=fn(action, _payload, source) {
        if action == "toggle" {
          checked = !checked
          last_source = source.name()
          Ok(Json::boolean(checked))
        } else {
          InvalidAction(action)
        }
      },
    ),
  )
  assert_eq(reg.query(role="switch").length(), 1)
  assert_eq(reg.query(component="Button").length(), 0)
  assert_eq(reg.act("dark-mode", "toggle"), Ok(Json::boolean(true)))
  assert_eq(last_source, "agent")
  assert_eq(reg.snapshot()[0].state.get("checked"), Some(Json::boolean(true)))
  assert_true(reg.act("missing", "toggle") is NotFound(_))
}

///|
test "AgentRegistry unregister purges order; unregister_if only removes the exact registered target (B3)" {
  let reg = @UiKitSpec.AgentRegistry::new()
  let mk = fn(id : String) -> @UiKitSpec.AgentTarget {
    @UiKitSpec.AgentTarget::new(
      snapshot=fn() {
        {
          id,
          component: "Switch",
          role: "switch",
          label: "",
          disabled: false,
          state: Map([]),
          actions: ["toggle"],
        }
      },
      invoke=fn(_, _, _) { Ok(Json::null()) },
    )
  }
  let t1 = mk("a")
  let t2 = mk("a")
  reg.register("a", t1)
  reg.register("b", mk("b"))
  assert_eq(reg.snapshot().length(), 2)
  // unregister_if with a DIFFERENT target instance must not remove.
  reg.unregister_if("a", t2)
  assert_eq(reg.snapshot().length(), 2)
  assert_eq(reg.act("a", "toggle"), Ok(Json::null()))
  // unregister_if with the exact registered target removes cleanly.
  reg.unregister_if("a", t1)
  assert_eq(reg.snapshot().length(), 1)
  assert_eq(reg.snapshot()[0].id, "b")
  assert_true(reg.act("a", "toggle") is NotFound(_))
  // Re-register after unregister: order must not duplicate the entry.
  reg.register("a", t1)
  assert_eq(reg.snapshot().map(fn(s) { s.id }), ["b", "a"])
  reg.unregister("a")
  assert_eq(reg.snapshot().map(fn(s) { s.id }), ["b"])
  reg.register("a", t2)
  assert_eq(reg.snapshot().map(fn(s) { s.id }), ["b", "a"])
  // unregister of unknown id is a no-op for order.
  reg.unregister("missing")
  assert_eq(reg.snapshot().length(), 2)
}

///|
test "B-P0-08 all 98 actions across 77 specs are canonical snake_case ActionSpecs" {
  let specs = @UiKitSpec.all_component_specs()
  let mut total_actions = 0
  for s in specs {
    let typed = s.action_specs()
    assert_eq(typed.length(), s.actions.length())
    for i in 0..<s.actions.length() {
      let raw = s.actions[i].name
      assert_eq(raw, @UiKitSpec.to_snake_case(raw))
      assert_eq(typed[i].name, raw)
      assert_true(raw != "setValue" && raw != "setChecked")
      total_actions += 1
    }
  }
  assert_eq(total_actions, 98)
  let canonical = @UiKitSpec.all_canonical_actions()
  assert_eq(canonical.length(), 33)
  let expected_canonical = [
    "open", "close", "toggle", "select", "set_value", "pop", "pop_to_root", "toggle_sidebar",
    "toggle_trailing", "press", "set_checked", "clear", "increment", "decrement",
    "dismiss", "toggle_visibility", "prev_month", "next_month", "select_day", "step_hour",
    "step_minute", "search", "confirm", "cancel", "submit_command", "next", "prev",
    "open_menu", "expand", "collapse", "refresh", "add", "remove",
  ]
  for act in expected_canonical {
    assert_true(canonical.contains(act))
  }
  assert_eq(@UiKitSpec.switch_spec().action_specs(), [
    @UiKitSpec.ActionSpec::new("toggle", arg=Void, ret=Bool),
    @UiKitSpec.ActionSpec::new("set_checked", arg=Bool, ret=Bool),
  ])
  assert_eq(@UiKitSpec.input_spec().action_specs(), [
    @UiKitSpec.ActionSpec::new("set_value", arg=Text, ret=Text),
    @UiKitSpec.ActionSpec::new("clear", arg=Void, ret=Void),
  ])
  assert_eq(@UiKitSpec.slider_spec().action_specs(), [
    @UiKitSpec.ActionSpec::new("set_value", arg=Float, ret=Float),
    @UiKitSpec.ActionSpec::new("increment", arg=Void, ret=Float),
    @UiKitSpec.ActionSpec::new("decrement", arg=Void, ret=Float),
  ])
  assert_eq(@UiKitSpec.accordion_spec().action_specs(), [
    @UiKitSpec.ActionSpec::new("toggle", arg=Text, ret=Bool),
  ])
  assert_eq(@UiKitSpec.tree_view_spec().action_specs(), [
    @UiKitSpec.ActionSpec::new("select", arg=Text, ret=Text),
    @UiKitSpec.ActionSpec::new("toggle", arg=Text, ret=Bool),
  ])
  // Lookup is declaration-based: camelCase input normalises, unknown is None.
  assert_eq(
    @UiKitSpec.switch_spec().action_spec("setChecked"),
    Some(@UiKitSpec.ActionSpec::new("set_checked", arg=Bool, ret=Bool)),
  )
  assert_eq(@UiKitSpec.switch_spec().action_spec("open"), None)
  let catalog_str = @UiKitSpec.component_catalog_json().stringify()
  assert_false(catalog_str.contains("\"setValue\""))
  assert_false(catalog_str.contains("\"setChecked\""))
  assert_true(catalog_str.contains("\"actionSpecs\""))
  assert_true(catalog_str.contains("\"wireKey\""))
  assert_true(catalog_str.contains("\"jsonWire\":true"))
}

///|
test "B-P0-07 wire_prop_keys and json_wire_prop_keys cover all Json and Structured props" {
  assert_eq(@UiKitSpec.accordion_spec().json_wire_prop_keys(), ["open_ids"])
  assert_eq(@UiKitSpec.breadcrumb_spec().json_wire_prop_keys(), ["items"])
  assert_eq(@UiKitSpec.combobox_spec().json_wire_prop_keys(), ["options"])
  assert_eq(@UiKitSpec.command_palette_spec().json_wire_prop_keys(), [
    "commands",
  ])
  assert_eq(@UiKitSpec.data_table_spec().json_wire_prop_keys(), [
    "columns", "rows", "selected_ids", "state", "page_sizes",
  ])
  assert_eq(@UiKitSpec.nav_tabs_spec().json_wire_prop_keys(), ["items"])
  assert_eq(@UiKitSpec.tree_view_spec().json_wire_prop_keys(), [
    "rows", "selected_ids",
  ])
  assert_eq(@UiKitSpec.token_input_spec().json_wire_prop_keys(), ["tokens"])
  let mut json_wire_count = 0
  for s in @UiKitSpec.all_component_specs() {
    json_wire_count += s.json_wire_prop_keys().length()
  }
  assert_eq(json_wire_count, 28)
}

///|
test "P4c spec count redefinition: 82 catalog components; Native* merged as System realizations" {
  let catalog = @UiKitSpec.all_component_specs()
  assert_eq(catalog.length(), 82)
  // Styled ⊇ System: every native control realizes at least one catalog
  // component, and each such component lists it among its System controls.
  let realized : Array[String] = []
  for s in @UiKitSpec.native_control_specs() {
    let names = s.realized_components()
    assert_true(names.length() > 0)
    assert_eq(s.realizes(), names.get(0))
    for name in names {
      let spec = @UiKitSpec.find_component_spec(name).unwrap()
      assert_true(
        spec.system_controls().map(fn(c) { c.js_name }).contains(s.js_name),
      )
      if !realized.contains(name) {
        realized.push(name)
      }
    }
  }
  assert_eq(@UiKitSpec.system_only_control_specs().length(), 0)
  assert_eq(@UiKitSpec.native_control_specs().length(), 16)
  assert_eq(realized.length(), 18)
  // Many-to-many: one component, several natives (primary first) and
  // one native, several components.
  let input = @UiKitSpec.find_component_spec("Input").unwrap()
  assert_eq(input.system_controls().map(fn(c) { c.js_name }), [
    "NativeTextField", "NativeSearchField",
  ])
  assert_eq(
    input.system_control().map(fn(c) { c.js_name }),
    Some("NativeTextField"),
  )
  assert_eq(
    @UiKitSpec.find_component_spec("ToggleGroup")
    .unwrap()
    .system_control()
    .map(fn(c) { c.js_name }),
    Some("NativeSegmented"),
  )
  assert_eq(
    @UiKitSpec.find_component_spec("Badge").unwrap().system_control(),
    None,
  )
}
