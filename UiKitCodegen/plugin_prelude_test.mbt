///|
test "plugin spec bindings emit only the helpers they use" {
  let plain : @spec.ComponentSpec = {
    name: "acme::Gauge",
    js_name: "acme:Gauge",
    meta: @spec.ComponentMeta::new(role="img"),
    layer: Core,
    slots: [],
    props: [@spec.PropSpec::value("value", ty=Float)],
    events: [],
    actions: [],
  }
  let jsx = @UiKitCodegen.generate_ts_jsx_ui_for_specs([plain])
  assert_true(jsx.contains("import { createElement, spread } from"))
  assert_false(jsx.contains("command"))
  assert_false(jsx.contains("serializeKitProps"))
  assert_false(jsx.contains("EMPTY_WIRE_MAP"))
  assert_false(jsx.contains("EMPTY_JSON_WIRE"))
  assert_true(jsx.contains("export function AcmeGauge(props: AcmeGaugeProps)"))
  // A camelCase wire rename pulls in the serializer + EMPTY_JSON_WIRE only.
  let renamed = {
    ..plain,
    props: [@spec.PropSpec::value("font_size", ty=Float)],
  }
  let jsx2 = @UiKitCodegen.generate_ts_jsx_ui_for_specs([renamed])
  assert_true(jsx2.contains("function serializeKitProps("))
  assert_true(jsx2.contains("const EMPTY_JSON_WIRE"))
  assert_false(jsx2.contains("EMPTY_WIRE_MAP"))
  assert_false(jsx2.contains("command"))
}

///|
test "core kit bindings keep the full prelude" {
  let jsx = @UiKitCodegen.generate_ts_jsx_ui()
  assert_true(jsx.contains("import { command, createElement, spread } from"))
  assert_true(jsx.contains("const EMPTY_WIRE_MAP"))
  assert_true(jsx.contains("const EMPTY_JSON_WIRE"))
  assert_true(jsx.contains("function serializeKitProps("))
}
