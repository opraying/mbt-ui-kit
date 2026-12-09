///|
test "core_component_specs serialize to structured JSON" {
  let specs = @UiKitSpec.core_component_specs()
  assert_eq(specs.length(), 6)
  let sw = @UiKitSpec.switch_spec().to_json().stringify()
  assert_true(sw.contains("\"jsName\":\"Switch\""))
  assert_true(sw.contains("\"role\":\"switch\""))
  assert_true(sw.contains("\"switch-track\""))
  assert_true(sw.contains("\"toggle\""))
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
