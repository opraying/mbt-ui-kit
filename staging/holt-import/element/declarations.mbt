///|
/// `track_class` → `trackClass`.
pub fn js_prop_name(name : String) -> String {
  let out = StringBuilder()
  let mut upper = false
  for c in name {
    if c == '_' {
      upper = true
    } else if upper {
      out.write_string(c.to_string().to_upper())
      upper = false
    } else {
      out.write_char(c)
    }
  }
  out.to_string()
}

///|
/// `change` → `onChange`, `value_changed` → `onValueChanged`.
pub fn js_handler_name(event : String) -> String {
  let camel = js_prop_name(event)
  if camel.length() == 0 {
    return "on"
  }
  let head = camel.clamped_view(end=1).to_owned().to_upper()
  "on" + head + camel.clamped_view(start=1).to_owned()
}

///|
fn ts_value_type(ty : ValueType) -> String {
  match ty {
    Bool => "boolean"
    Number => "number"
    Text | StyleClass => "string"
    InlineStyle => "StyleObject"
    Structured(ts=t) => t
    Render(ts=t) => "((value: \{t}) => JSX.Element)"
    Void => "undefined"
    Any => "unknown"
  }
}

///|
fn ts_handler(
  name : String,
  payload : ValueType,
  arg~ : String = "value",
) -> String {
  let handler = match payload {
    Void => "() => void"
    ty => "(\{arg}: \{ts_value_type(ty)}) => void"
  }
  "  \{js_handler_name(name)}?: (\{handler}) | undefined;\n"
}

///|
/// The props interface of `spec`: the root's look and refs, `focusable`
/// on a focus-stop root, the spec's props, the spec's events (delivered
/// through `__holtComponentEvent`), and the generic root events the host
/// delivers for its metadata (`ComponentMeta::host_events`). No handler is
/// declared that neither path delivers.
fn ts_props(spec : ComponentSpec) -> String {
  let meta = component_meta(spec.js_name)
  let out = StringBuilder()
  out.write_string("export interface \{spec.js_name}Props {\n")
  out.write_string("  class?: string | undefined;\n")
  out.write_string("  style?: StyleObject | undefined;\n")
  if meta.focusable {
    out.write_string("  focusable?: boolean | undefined;\n")
  }
  out.write_string("  ref?: NativeComponentRef | undefined;\n")
  out.write_string("  nodeRef?: NativeComponentRef | undefined;\n")
  for p in spec.props {
    let opt = if p.optional { "?" } else { "" }
    let ty = match p.kind {
      Children | Slot => "JSX.Element"
      Value => ts_value_type(p.ty)
    }
    let undef = if p.optional && p.kind is Value { " | undefined" } else { "" }
    out.write_string("  \{js_prop_name(p.name)}\{opt}: \{ty}\{undef};\n")
  }
  let declared : Array[String] = []
  for e in spec.events {
    let h = js_handler_name(e.name)
    if !declared.contains(h) {
      declared.push(h)
      out.write_string(ts_handler(e.name, e.payload))
    }
  }
  for e in meta.host_events() {
    let h = js_handler_name(e.name)
    if !declared.contains(h) {
      declared.push(h)
      out.write_string(ts_handler(e.name, e.payload, arg=e.arg))
    }
  }
  out.write_string("}\n")
  out.to_string()
}

///|
/// The instance methods of `js_name` (`componentMethods<CarouselMethods>`),
/// `""` when it has none.
fn ts_methods(js_name : String) -> String {
  let methods = component_methods(js_name)
  if methods.length() == 0 {
    return ""
  }
  let out = StringBuilder()
  out.write_string("export interface \{js_name}Methods {\n")
  for m in methods {
    let args = m.args
      .map(a => {
        let opt = if a.optional { "?" } else { "" }
        "\{js_prop_name(a.name)}\{opt}: \{ts_value_type(a.ty)}"
      })
      .join(", ")
    let ret = match m.ret {
      Void => "void"
      ty => ts_value_type(ty)
    }
    out.write_string("  \{js_prop_name(m.name)}(\{args}): \{ret};\n")
  }
  out.write_string("}\n")
  out.to_string()
}

///|
/// TypeScript module declaring one Solid component per registered spec
/// (`jsx/src/base-components.ts`). Deterministic: sorted by JS name
/// (code-point order).

///|
/// The named TS types structured props refer to, declared once at the top
/// of the generated file.
pub fn component_ts_types() -> Array[String] {
  [
    TREE_ITEM_TS_DECL,
    TREE_ENTRY_TS_DECL,
    LISTBOX_ENTRY_TS_DECL,
    CALENDAR_DAY_TS_DECL,
    PAGINATION_ITEM_TS_DECL,
    TIME_FIELD_SEGMENT_TS_DECL,
  ]
}

///|
pub fn ComponentSurface::ts_declarations(self : ComponentSurface) -> String {
  let specs = self.registry.specs()
  specs.sort_by((a, b) => compare_names(a.js_name, b.js_name))
  let out = StringBuilder()
  out.write_string(
    (
      #|// Generated from the MoonBit component specs. Do not edit.
      #|
      #|import type { StyleObject } from "@holt/core/host-tree";
      #|import { nativeComponent, type NativeComponentRef } from "./native-component.ts";
      #|
    ),
  )
  // Named types the props refer to (a recursive one cannot be inline).
  for decl in component_ts_types() {
    out.write_string("\n\{decl}\n")
  }
  for spec in specs {
    out.write_string("\n")
    out.write_string(ts_props(spec))
    out.write_string(
      "\nexport const \{spec.js_name} = nativeComponent<\{spec.js_name}Props>(\"\{spec.js_name}\");\n",
    )
    let methods = ts_methods(spec.js_name)
    if methods.length() > 0 {
      out.write_string("\n")
      out.write_string(methods)
    }
  }
  out.write_string("\nexport interface ComponentRecipeMap {\n")
  for spec in specs {
    let parts = spec.parts().map(p => "\"\{p}\"").join(" | ")
    out.write_string("  \{spec.js_name}: Record<\{parts}, string>;\n")
  }
  out.write_string("}\n")
  out.write_string("\nexport interface ComponentStateMap {\n")
  for spec in specs {
    let states = component_meta(spec.js_name).states
    let ty = if states.length() == 0 {
      "never"
    } else {
      states.map(s => "\"\{s}\"").join(" | ")
    }
    out.write_string("  \{spec.js_name}: \{ty};\n")
  }
  out.write_string("}\n")
  out.to_string()
}

///|
/// Generate TypeScript `.d.ts` ambient declarations for every registered
/// native component spec in `self`. Deterministic: sorted by JS name.
pub fn ComponentSurface::dts_declarations(self : ComponentSurface) -> String {
  let specs = self.registry.specs()
  specs.sort_by((a, b) => compare_names(a.js_name, b.js_name))
  let out = StringBuilder()
  out.write_string(
    (
      #|// Generated from the MoonBit component specs. Do not edit.
      #|
      #|import type { StyleObject } from "@holt/core/host-tree";
      #|import type { NativeComponentRef } from "./native-component.ts";
      #|
      #|export type NativeComponent<P> = (props: P) => JSX.Element;
      #|
    ),
  )
  for decl in component_ts_types() {
    out.write_string("\n\{decl}\n")
  }
  for spec in specs {
    out.write_string("\n")
    out.write_string(ts_props(spec))
    out.write_string(
      "\nexport declare const \{spec.js_name}: NativeComponent<\{spec.js_name}Props>;\n",
    )
    let methods = ts_methods(spec.js_name)
    if methods.length() > 0 {
      out.write_string("\n")
      out.write_string(methods)
    }
  }
  out.write_string("\nexport interface ComponentRecipeMap {\n")
  for spec in specs {
    let parts = spec.parts().map(p => "\"\{p}\"").join(" | ")
    out.write_string("  \{spec.js_name}: Record<\{parts}, string>;\n")
  }
  out.write_string("}\n")
  out.write_string("\nexport interface ComponentStateMap {\n")
  for spec in specs {
    let states = component_meta(spec.js_name).states
    let ty = if states.length() == 0 {
      "never"
    } else {
      states.map(s => "\"\{s}\"").join(" | ")
    }
    out.write_string("  \{spec.js_name}: \{ty};\n")
  }
  out.write_string("}\n")
  out.to_string()
}

///|
/// Generate `.d.ts` declarations for the default component registry (`with_controls`).
pub fn generate_dts_declarations() -> String {
  let surface = match ComponentSurface::with_controls() {
    Ok(s) => s
    Err(_) => ComponentSurface::empty()
  }
  surface.dts_declarations()
}

///|
/// Code-point order (`String::compare` orders by length first).
fn compare_names(a : String, b : String) -> Int32 {
  let n = if a.length() < b.length() { a.length() } else { b.length() }
  for i = 0; i < n; i = i + 1 {
    let x = a.code_unit_at(i).to_int()
    let y = b.code_unit_at(i).to_int()
    if x != y {
      return x - y
    }
  }
  a.length() - b.length()
}
