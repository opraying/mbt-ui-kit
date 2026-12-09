///|
/// Pure-MoonBit SSOT emitter generating Holt's typed `effect/ui` element
/// vocabulary (`effect/ui/generated/vocabulary.ts`) directly from
/// `ComponentSurface` (`ComponentSpec`, `ComponentMeta`, `component_methods`).
/// Deterministic: sorted by `spec.js_name` in code-point order.

///|
fn effect_ui_value_type(ty : ValueType) -> String {
  match ty {
    Bool => "boolean"
    Number => "number"
    Text | StyleClass => "string"
    InlineStyle => "StyleObject"
    Structured(ts=t) => t
    Render(ts=t) => "((value: \{t}) => unknown)"
    Void => "undefined"
    Any => "unknown"
  }
}

///|
fn effect_ui_event_payload(ty : ValueType) -> String {
  match ty {
    Void => "Record<string, never>"
    Bool => "{ readonly value: boolean }"
    Number => "{ readonly value: number }"
    Text | StyleClass => "{ readonly value: string }"
    InlineStyle => "StyleObject"
    Structured(ts=t) => t
    Render(..) | Any => "unknown"
  }
}

///|
fn effect_ui_props_interface(spec : ComponentSpec) -> String {
  let meta = component_meta(spec.js_name)
  let out = StringBuilder()
  out.write_string("export interface \{spec.js_name}Props {\n")
  out.write_string("  class?: string | undefined;\n")
  out.write_string("  style?: StyleObject | undefined;\n")
  out.write_string("  slot?: string | undefined;\n")
  if meta.focusable {
    out.write_string("  focusable?: boolean | undefined;\n")
  }
  let seen : Array[String] = ["class", "style", "slot", "focusable"]
  for p in spec.props {
    if p.kind is Value {
      let pname = js_prop_name(p.name)
      if !seen.contains(pname) {
        seen.push(pname)
        out.write_string(
          "  \{pname}?: \{effect_ui_value_type(p.ty)} | undefined;\n",
        )
      }
    }
  }
  out.write_string("}\n")
  out.to_string()
}

///|
fn effect_ui_events_interface(spec : ComponentSpec) -> String {
  let meta = component_meta(spec.js_name)
  let out = StringBuilder()
  out.write_string("export interface \{spec.js_name}Events {\n")
  let declared : Array[String] = []
  let emit_ev = fn(ev_name : String, payload : ValueType) {
    let payload_ts = effect_ui_event_payload(payload)
    if !declared.contains(ev_name) {
      declared.push(ev_name)
      out.write_string("  readonly \"\{ev_name}\": \{payload_ts};\n")
    }
    let camel = js_prop_name(ev_name)
    if camel != ev_name && !declared.contains(camel) {
      declared.push(camel)
      out.write_string("  readonly \"\{camel}\": \{payload_ts};\n")
    }
  }
  for e in spec.events {
    emit_ev(e.name, e.payload)
  }
  for e in meta.host_events() {
    emit_ev(e.name, e.payload)
  }
  out.write_string("}\n")
  out.to_string()
}

///|
fn effect_ui_slots_of(spec : ComponentSpec) -> Array[String] {
  let slots : Array[String] = []
  for p in spec.props {
    if p.kind is Slot {
      slots.push(p.name)
    }
  }
  slots
}

///|
/// Emit the complete TypeScript `View.Vocabulary` module for `effect/ui`
/// covering primitive Holt tags (`view`, `text`, `image`, `scroll`) and every
/// registered `ComponentSpec` in `self`.
pub fn ComponentSurface::effect_ui_declarations(
  self : ComponentSurface,
) -> String {
  let specs = self.registry.specs()
  specs.sort_by((a, b) => compare_names(a.js_name, b.js_name))
  let out = StringBuilder()
  out.write_string(
    (
      #|// Generated from the MoonBit component specs (`holt/element`). Do not edit.
      #|// Regenerate via `./scripts/xtask-js gen-effect-ui`.
      #|
      #|import * as Component from "effect/ui/Component";
      #|import * as View from "effect/ui/View";
      #|import type { NodeMirror, StyleObject } from "@holt/core/host-tree";
      #|
      #|export class HoltElement<
      #|  out Msg,
      #|  out R = never,
      #|  in out Props = Record<string, unknown>,
      #|  in out Events = Record<string, unknown>,
      #|  out Tag extends string = string,
      #|> extends View.ContainerBuilder<Msg, R, Events, NodeMirror | number, Tag> {
      #|  declare readonly "~Props"?: Props;
      #|  declare readonly "~With"?: HoltElement<Msg, R | this["~Add"], Props, Events, Tag>;
      #|
      #|  cls(value: string | false | null | undefined): this {
      #|    if (!value) return this;
      #|    const cur = (this as unknown as { readonly props?: Readonly<Record<string, unknown>> }).props?.class;
      #|    const prev = typeof cur === "string" ? cur : "";
      #|    const next = prev ? `${prev} ${value}` : value;
      #|    return this.prop("class", next);
      #|  }
      #|
      #|  slot(name: string): this {
      #|    return this.attr("slot", name);
      #|  }
      #|
      #|  set<K extends keyof Props & string>(name: K, value: Props[K]): this {
      #|    return this.prop(name, value);
      #|  }
      #|
      #|  withProps(next: Partial<Props>): this {
      #|    let out: this = this;
      #|    for (const [k, v] of Object.entries(next)) {
      #|      out = out.prop(k, v);
      #|    }
      #|    return out;
      #|  }
      #|}
      #|
      #|export interface PrimitiveViewProps {
      #|  class?: string | undefined;
      #|  style?: StyleObject | undefined;
      #|  slot?: string | undefined;
      #|  hidden?: boolean | undefined;
      #|  disabled?: boolean | undefined;
      #|  accessibilityLabel?: string | undefined;
      #|  horizontal?: boolean | undefined;
      #|  src?: string | undefined;
      #|}
      #|
      #|export interface PrimitiveViewEvents {
      #|  readonly press: Record<string, never>;
      #|  readonly click: Record<string, never>;
      #|  readonly hoverIn: Record<string, never>;
      #|  readonly hoverOut: Record<string, never>;
      #|}
      #|
    ),
  )
  for decl in component_ts_types() {
    out.write_string("\n\{decl}\n")
  }
  for spec in specs {
    out.write_string("\n")
    out.write_string(effect_ui_props_interface(spec))
    out.write_string("\n")
    out.write_string(effect_ui_events_interface(spec))
  }
  out.write_string(
    "\nexport const primitiveTags = [\"view\", \"text\", \"image\", \"scroll\"] as const;\n",
  )
  out.write_string("\nexport const componentTags = [\n")
  for spec in specs {
    out.write_string("  \"\{spec.js_name}\",\n")
  }
  out.write_string("] as const;\n")
  out.write_string(
    "\nexport const holtElements: ReadonlyArray<string> = [...primitiveTags, ...componentTags];\n",
  )
  out.write_string("\nexport interface ComponentDescriptor {\n")
  out.write_string("  readonly name: string;\n")
  out.write_string("  readonly nativeWidget: boolean;\n")
  out.write_string("  readonly slots: ReadonlyArray<string>;\n")
  out.write_string("  readonly events: ReadonlyArray<string>;\n")
  out.write_string("}\n")
  out.write_string(
    "\nexport const componentDescriptors: Readonly<Record<string, ComponentDescriptor>> = {\n",
  )
  for spec in specs {
    let meta = component_meta(spec.js_name)
    let slots = effect_ui_slots_of(spec).map(s => "\"\{s}\"").join(", ")
    let evs = spec.events.map(e => "\"\{e.name}\"").join(", ")
    let nw = if meta.native_widget > 0 { "true" } else { "false" }
    out.write_string(
      "  \{spec.js_name}: { name: \"\{spec.js_name}\", nativeWidget: \{nw}, slots: [\{slots}], events: [\{evs}] },\n",
    )
  }
  out.write_string("};\n")
  out.write_string("\nexport interface Tags<Msg> {\n")
  out.write_string(
    "  readonly view: View.Shorthand<HoltElement<Msg, never, PrimitiveViewProps, PrimitiveViewEvents>>;\n",
  )
  out.write_string(
    "  readonly text: View.Shorthand<HoltElement<Msg, never, PrimitiveViewProps, PrimitiveViewEvents>>;\n",
  )
  out.write_string(
    "  readonly image: View.Shorthand<HoltElement<Msg, never, PrimitiveViewProps, PrimitiveViewEvents>>;\n",
  )
  out.write_string(
    "  readonly scroll: View.Shorthand<HoltElement<Msg, never, PrimitiveViewProps, PrimitiveViewEvents>>;\n",
  )
  for spec in specs {
    out.write_string(
      "  readonly \{spec.js_name}: View.Shorthand<HoltElement<Msg, never, \{spec.js_name}Props, \{spec.js_name}Events>>;\n",
    )
  }
  out.write_string("}\n")
  out.write_string(
    (
      #|
      #|export interface Elements extends View.Elements {
      #|  readonly Tags: Tags<this["Msg"]>;
      #|  readonly Host: never;
      #|}
      #|
      #|export const Elements: Elements | undefined = undefined;
      #|
      #|export const name = "holt";
      #|
      #|const makeTags = (): Readonly<Record<string, View.ElementBuilder<any, any, any, any>>> => {
      #|  const out: Record<string, View.ElementBuilder<any, any, any, any>> = {};
      #|  for (const tag of holtElements) {
      #|    out[tag] = View.shorthand(new HoltElement(tag));
      #|  }
      #|  return out;
      #|};
      #|
      #|export const tags: Readonly<Record<string, View.ElementBuilder<any, any, any, any>>> = makeTags();
      #|
      #|export const vocabulary: View.Vocabulary<Elements> = { name, tags, Elements };
      #|
      #|export const component: Component.Define<Elements> = Component.withElements(vocabulary);
      #|
    ),
  )
  out.to_string()
}

///|
/// Generate the `effect/ui` vocabulary module for the default component registry (`with_controls`).
pub fn generate_effect_ui_declarations() -> String {
  let surface = match ComponentSurface::with_controls() {
    Ok(s) => s
    Err(_) => ComponentSurface::empty()
  }
  surface.effect_ui_declarations()
}
