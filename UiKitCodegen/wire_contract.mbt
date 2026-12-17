///|
/// The guest <-> host UI wire contract as JSON, derived from the specs.
/// A host (Holt) commits it as a golden fixture and tests its guest runtime
/// against it, so a convention change on either side fails a test instead of
/// rendering nothing:
///
/// - `components`: per spec, the host tag (the kit registry key), whether the
///   host's name validator accepts it, the generated TS binding, every prop's
///   TS name -> wire key (+ JSON wire encoding) and every event prop -> event.
/// - `platformProps`: per native control, each per-platform bag prop and the
///   prefixed wire key the host dispatches on (`macosKeyEquivalent`).
/// - `tagProbes`: tags with the host's verdict, for the guest's tag grammar.
///
/// `host_handles` says whether the native backends apply a platform prop wire
/// key (`UiHostCore::native_platform_prop_wires`).
///
/// `groups` names each spec list (`kit`, `editor`, ...) so the consumer can
/// map it to its generated module; `host_accepts` is the host's component
/// name validator (`UiKitAuthoring::validate_component_name`).
pub fn generate_ui_wire_contract_json(
  groups : Array[(String, Array[@spec.ComponentSpec])],
  host_accepts~ : (String) -> Bool,
  host_handles~ : (String) -> Bool = fn(_) { true },
  tag_probes~ : Array[String] = [],
) -> String {
  let components : Array[Json] = []
  for g in groups {
    let (group, raw_specs) = g
    for s in sort_specs(raw_specs) {
      let props : Array[Json] = []
      let seen : Array[String] = []
      for p in s.props {
        if p.is_slot || seen.contains(p.ts_name()) {
          continue
        }
        seen.push(p.ts_name())
        props.push({
          "ts": Json::string(p.ts_name()),
          "wire": Json::string(p.wire_key()),
          "tsType": Json::string(p.ty.ts_type()),
          "jsonWire": Json::boolean(p.ty.is_json_wire()),
        })
      }
      let events : Array[Json] = []
      let seen_ev : Array[String] = []
      for ev in s.events {
        let prop = "on\{@spec.to_pascal_case(ev.name)}"
        if seen_ev.contains(prop) {
          continue
        }
        seen_ev.push(prop)
        events.push({
          "prop": Json::string(prop),
          "wire": Json::string(ev.name),
        })
      }
      let tag = s.host_tag()
      components.push({
        "group": Json::string(group),
        "tag": Json::string(tag),
        "hostAccepts": Json::boolean(host_accepts(tag)),
        "binding": Json::string(ts_component_ident(s.js_name)),
        "props": Json::array(props),
        "events": Json::array(events),
      })
    }
  }
  let platform_props : Array[Json] = []
  for c in @spec.native_control_specs() {
    for pp in c.platform_props() {
      platform_props.push({
        "control": Json::string(c.js_name),
        "bag": Json::string(pp.platform),
        "ts": Json::string(pp.name),
        "wire": Json::string(pp.wire),
        "tsType": Json::string(pp.ty.ts_type()),
        "hostHandles": Json::boolean(host_handles(pp.wire)),
      })
    }
  }
  let probes : Array[Json] = tag_probes.map(fn(t) {
    { "tag": Json::string(t), "hostAccepts": Json::boolean(host_accepts(t)) }
  })
  let doc : Json = {
    "generatedBy": Json::string(
      "opraying/ui-kit/UiKitCodegen::generate_ui_wire_contract_json",
    ),
    "version": Json::number(1.0),
    "tagProbes": Json::array(probes),
    "components": Json::array(components),
    "platformProps": Json::array(platform_props),
  }
  doc.stringify(indent=2) + "\n"
}
