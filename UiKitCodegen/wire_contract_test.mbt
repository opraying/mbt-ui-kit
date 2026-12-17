///|
test "wire contract carries tags, wire keys, events, platform props, probes" {
  let gauge : @spec.ComponentSpec = {
    name: "acme::Gauge",
    js_name: "acme:Gauge",
    meta: @spec.ComponentMeta::new(role="img"),
    layer: Core,
    slots: [],
    props: [@spec.PropSpec::value("font_size", ty=Float)],
    events: [@spec.EventSpec::new("open_change", payload=Bool)],
    actions: [],
  }
  let json = @UiKitCodegen.generate_ui_wire_contract_json(
    [("acme", [gauge])],
    host_accepts=fn(t) { t.contains(":") },
    host_handles=fn(w) { w != "macosKeyModifiers" },
    tag_probes=["acme:Gauge", "Blink"],
  )
  let doc = @json.parse(json) catch { _ => fail("invalid JSON") }
  guard doc
    is {
      "components": [c],
      "tagProbes": [p1, p2],
      "platformProps": [_, ..],
      ..
    } else {
    fail("shape")
  }
  guard c
    is {
      "tag": "acme:Gauge",
      "hostAccepts": True,
      "binding": "AcmeGauge",
      "props": [
        { "ts": "fontSize", "wire": "font_size", "jsonWire": False, .. },
      ],
      "events": [{ "prop": "onOpenChange", "wire": "open_change", .. }],
      ..
    } else {
    fail("component")
  }
  assert_true(p1 is { "tag": "acme:Gauge", "hostAccepts": True, .. })
  assert_true(p2 is { "tag": "Blink", "hostAccepts": False, .. })
  assert_true(json.contains("\"wire\": \"macosKeyEquivalent\""))
  guard doc is { "platformProps": pps, .. } && pps is Array(pps) else {
    fail("platformProps")
  }
  for pp in pps {
    match pp {
      { "wire": "macosKeyModifiers", "hostHandles": handled, .. } =>
        assert_true(handled is False)
      { "hostHandles": handled, .. } => assert_true(handled is True)
      _ => fail("platform prop shape")
    }
  }
}
