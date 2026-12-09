///|
/// Pure-MoonBit SSOT emitter generating Holt's typed MoonBit `opraying/effect-ui`
/// component vocabulary (`effect/generated_vocab_*.mbt`)
/// directly from `ComponentSurface` (`ComponentSpec`, `ComponentMeta`).
/// Deterministic: sorted by `spec.js_name` in code-point order.

///|
fn mbt_to_snake(raw : String) -> String {
  let out = StringBuilder()
  let mut prev_lower_or_digit = false
  let mut prev_underscore = true
  for i in 0..<raw.length() {
    let cu = raw.code_unit_at(i).to_int()
    if cu == 45 || cu == 95 || cu == 32 {
      if !prev_underscore {
        out.write_char('_')
        prev_underscore = true
      }
      prev_lower_or_digit = false
    } else if cu >= 65 && cu <= 90 {
      if prev_lower_or_digit && !prev_underscore {
        out.write_char('_')
      }
      out.write_char((cu + 32).unsafe_to_char())
      prev_lower_or_digit = false
      prev_underscore = false
    } else {
      out.write_char(cu.unsafe_to_char())
      prev_lower_or_digit = (cu >= 97 && cu <= 122) || (cu >= 48 && cu <= 57)
      prev_underscore = false
    }
  }
  out.to_string()
}

///|
fn mbt_escape_param(name : String) -> String {
  let s = mbt_to_snake(name)
  match s {
    "type"
    | "open"
    | "default"
    | "class"
    | "in"
    | "match"
    | "for"
    | "as"
    | "with"
    | "is"
    | "let"
    | "fn"
    | "test"
    | "try"
    | "catch"
    | "raise"
    | "guard"
    | "defer"
    | "loop"
    | "while"
    | "if"
    | "else"
    | "return"
    | "break"
    | "continue"
    | "struct"
    | "enum"
    | "trait"
    | "impl"
    | "pub"
    | "priv"
    | "mut"
    | "const"
    | "extern"
    | "import"
    | "module"
    | "suberror"
    | "async"
    | "readonly"
    | "true"
    | "false"
    | "self"
    | "super"
    | "init"
    | "main"
    | "derive"
    | "using"
    | "noraise"
    | "ref"
    | "where"
    | "and"
    | "or"
    | "not" => "\{s}_"
    _ => s
  }
}

///|
fn mbt_emit_component_fn(spec : ComponentSpec) -> String {
  let meta = component_meta(spec.js_name)
  let fn_name = "holt_\{mbt_to_snake(spec.js_name)}"
  let out = StringBuilder()
  let params : Array[String] = []
  let body : Array[String] = []
  let seen : Array[String] = []

  let add_param = fn(pname : String, decl : String, stmt : String) {
    if !seen.contains(pname) {
      seen.push(pname)
      params.push(decl)
      body.push(stmt)
    }
  }

  add_param(
    "class_", "class_? : String", "  if class_ is Some(v) { b = b.prop_str(\"class\", v) }",
  )
  add_param(
    "slot", "slot? : String", "  if slot is Some(v) { b = b.attr(\"slot\", v) }",
  )
  add_param("key", "key? : String", "  if key is Some(v) { b = b.key(v) }")
  if meta.focusable {
    add_param(
      "focusable", "focusable? : Bool", "  if focusable is Some(v) { b = b.prop_bool(\"focusable\", v) }",
    )
  }

  for p in spec.props {
    if p.kind is Value {
      let js_name = js_prop_name(p.name)
      let pname = mbt_escape_param(js_name)
      match p.ty {
        Bool =>
          add_param(
            pname,
            "\{pname}? : Bool",
            "  if \{pname} is Some(v) { b = b.prop_bool(\"\{js_name}\", v) }",
          )
        Number =>
          add_param(
            pname,
            "\{pname}? : Double",
            "  if \{pname} is Some(v) { b = b.prop_num(\"\{js_name}\", v) }",
          )
        Text | StyleClass =>
          add_param(
            pname,
            "\{pname}? : String",
            "  if \{pname} is Some(v) { b = b.prop_str(\"\{js_name}\", v) }",
          )
        Render(..) =>
          add_param(
            pname,
            "\{pname}? : (Json) -> @Ui.ViewNode[Msg, R]",
            "  if \{pname} is Some(v) { b = holt_builder_prop_render(b, \"\{js_name}\", v) }",
          )
        InlineStyle | Structured(..) | Any =>
          add_param(
            pname,
            "\{pname}? : Json",
            "  if \{pname} is Some(v) { b = holt_builder_prop_json(b, \"\{js_name}\", v) }",
          )
        Void => ()
      }
    }
  }

  let emit_ev = fn(ev_name : String, payload : ValueType) {
    let pname = mbt_escape_param("on_\{mbt_to_snake(ev_name)}")
    match payload {
      Void =>
        add_param(
          pname,
          "\{pname}? : Msg",
          "  if \{pname} is Some(m) { b = b.on(\"\{ev_name}\", m) }",
        )
      Bool =>
        add_param(
          pname,
          "\{pname}? : (Bool) -> Msg?",
          "  if \{pname} is Some(f) { b = holt_builder_on_bool(b, \"\{ev_name}\", f) }",
        )
      Number =>
        add_param(
          pname,
          "\{pname}? : (Double) -> Msg?",
          "  if \{pname} is Some(f) { b = holt_builder_on_num(b, \"\{ev_name}\", f) }",
        )
      Text | StyleClass =>
        add_param(
          pname,
          "\{pname}? : (String) -> Msg?",
          "  if \{pname} is Some(f) { b = holt_builder_on_str(b, \"\{ev_name}\", f) }",
        )
      InlineStyle | Structured(..) | Render(..) | Any =>
        add_param(
          pname,
          "\{pname}? : (Json) -> Msg?",
          "  if \{pname} is Some(f) { b = holt_builder_on_json(b, \"\{ev_name}\", f) }",
        )
    }
  }
  for e in spec.events {
    emit_ev(e.name, e.payload)
  }
  for e in meta.host_events() {
    emit_ev(e.name, e.payload)
  }

  out.write_string("///|\n")
  out.write_string(
    "/// Typed `@Ui.ViewBuilder` for Holt `\"\{spec.js_name}\"`.\n",
  )
  out.write_string("pub fn[Msg, R] \{fn_name}(\n")
  for p in params {
    out.write_string("  \{p},\n")
  }
  out.write_string(") -> @Ui.ViewBuilder[Msg, R] {\n")
  out.write_string(
    "  let mut b : @Ui.ViewBuilder[Msg, R] = holt_el(\"\{spec.js_name}\")\n",
  )
  for line in body {
    out.write_string("\{line}\n")
  }
  out.write_string("  b\n")
  out.write_string("}\n")
  out.to_string()
}

///|
fn mbt_vocab_prelude(specs : Array[ComponentSpec]) -> String {
  let out = StringBuilder()
  out.write_string(
    (
      #|// Generated from the MoonBit component specs (`holt/element`). Do not edit.
      #|// Regenerate via `./scripts/xtask-js gen-effect-ui`.
      #|
      #|///|
      #|let holt_vocab_ctx_cell : Ref[@Ui.ViewCtx[Unit]?] = { val: None }
      #|
      #|///|
      #|fn holt_vocab_ctx() -> @Ui.ViewCtx[Unit] {
      #|  match holt_vocab_ctx_cell.val {
      #|    Some(c) => c
      #|    None => {
      #|      let c = @Ui.ViewCtx::make(())
      #|      holt_vocab_ctx_cell.val = Some(c)
      #|      c
      #|    }
      #|  }
      #|}
      #|
      #|///|
      #|/// Create an `@Ui.ViewBuilder` for any Holt element tag.
      #|pub fn[Msg, R] holt_el(tag : String) -> @Ui.ViewBuilder[Msg, R] {
      #|  holt_vocab_ctx().el(tag)
      #|}
      #|
      #|///|
      #|extern "js" fn js_holt_builder_prop_json(
      #|  b : UiJsVal,
      #|  name : String,
      #|  json_str : String,
      #|) -> UiJsVal =
      #|  #|(b, name, s) => {
      #|  #|  let v = null;
      #|  #|  try { v = JSON.parse(s); } catch {}
      #|  #|  return b.prop(name, v);
      #|  #|}
      #|
      #|///|
      #|fn[Msg, R] holt_builder_prop_json(
      #|  b : @Ui.ViewBuilder[Msg, R],
      #|  name : String,
      #|  value : Json,
      #|) -> @Ui.ViewBuilder[Msg, R] {
      #|  ui_from_js(js_holt_builder_prop_json(ui_as_js(b), name, value.stringify()))
      #|}
      #|
      #|///|
      #|extern "js" fn js_holt_builder_prop_render(
      #|  b : UiJsVal,
      #|  name : String,
      #|  render_json : (String) -> UiJsVal,
      #|) -> UiJsVal =
      #|  #|(b, name, renderJson) => b.prop(name, (raw) => {
      #|  #|  let s = "null";
      #|  #|  try { s = JSON.stringify(raw === undefined ? null : raw) ?? "null"; } catch {}
      #|  #|  return renderJson(s);
      #|  #|})
      #|
      #|///|
      #|fn[Msg, R] holt_builder_prop_render(
      #|  b : @Ui.ViewBuilder[Msg, R],
      #|  name : String,
      #|  render : (Json) -> @Ui.ViewNode[Msg, R],
      #|) -> @Ui.ViewBuilder[Msg, R] {
      #|  ui_from_js(
      #|    js_holt_builder_prop_render(ui_as_js(b), name, fn(s) {
      #|      let j : Json = @json.parse(s) catch { _ => Json::null() }
      #|      ui_as_js(render(j))
      #|    }),
      #|  )
      #|}
      #|
      #|///|
      #|extern "js" fn js_holt_payload_bool(p : UiJsVal) -> Bool =
      #|  #|(p) => {
      #|  #|  if (typeof p === "boolean") return p;
      #|  #|  if (p && typeof p.value === "boolean") return p.value;
      #|  #|  if (p && typeof p.checked === "boolean") return p.checked;
      #|  #|  return Boolean(p && p.value);
      #|  #|}
      #|
      #|///|
      #|extern "js" fn js_holt_payload_num(p : UiJsVal) -> Double =
      #|  #|(p) => {
      #|  #|  if (typeof p === "number") return p;
      #|  #|  if (p && typeof p.value === "number") return p.value;
      #|  #|  const n = Number(p && p.value !== undefined ? p.value : p);
      #|  #|  return Number.isFinite(n) ? n : 0;
      #|  #|}
      #|
      #|///|
      #|extern "js" fn js_holt_payload_str(p : UiJsVal) -> String =
      #|  #|(p) => {
      #|  #|  if (typeof p === "string") return p;
      #|  #|  if (p && typeof p.value === "string") return p.value;
      #|  #|  return p && p.value !== undefined ? String(p.value) : "";
      #|  #|}
      #|
      #|///|
      #|extern "js" fn js_holt_payload_json_str(p : UiJsVal) -> String =
      #|  #|(p) => {
      #|  #|  try { return JSON.stringify(p === undefined ? null : p) ?? "null"; } catch { return "null"; }
      #|  #|}
      #|
      #|///|
      #|fn[Msg, R] holt_builder_on_bool(
      #|  b : @Ui.ViewBuilder[Msg, R],
      #|  ev : String,
      #|  f : (Bool) -> Msg?,
      #|) -> @Ui.ViewBuilder[Msg, R] {
      #|  b.on_with(ev, fn(p) { f(js_holt_payload_bool(ui_as_js(p))) })
      #|}
      #|
      #|///|
      #|fn[Msg, R] holt_builder_on_num(
      #|  b : @Ui.ViewBuilder[Msg, R],
      #|  ev : String,
      #|  f : (Double) -> Msg?,
      #|) -> @Ui.ViewBuilder[Msg, R] {
      #|  b.on_with(ev, fn(p) { f(js_holt_payload_num(ui_as_js(p))) })
      #|}
      #|
      #|///|
      #|fn[Msg, R] holt_builder_on_str(
      #|  b : @Ui.ViewBuilder[Msg, R],
      #|  ev : String,
      #|  f : (String) -> Msg?,
      #|) -> @Ui.ViewBuilder[Msg, R] {
      #|  b.on_with(ev, fn(p) { f(js_holt_payload_str(ui_as_js(p))) })
      #|}
      #|
      #|///|
      #|fn[Msg, R] holt_builder_on_json(
      #|  b : @Ui.ViewBuilder[Msg, R],
      #|  ev : String,
      #|  f : (Json) -> Msg?,
      #|) -> @Ui.ViewBuilder[Msg, R] {
      #|  b.on_with(ev, fn(p) {
      #|    let j : Json = @json.parse(js_holt_payload_json_str(ui_as_js(p))) catch {
      #|      _ => Json::null()
      #|    }
      #|    f(j)
      #|  })
      #|}
      #|
      #|///|
      #|/// Typed `@Ui.ViewBuilder` for primitive `"view"` container.
      #|pub fn[Msg, R] holt_view(
      #|  class_? : String,
      #|  slot? : String,
      #|  key? : String,
      #|  hidden? : Bool,
      #|  disabled? : Bool,
      #|  accessibility_label? : String,
      #|  on_press? : Msg,
      #|  on_click? : Msg,
      #|) -> @Ui.ViewBuilder[Msg, R] {
      #|  let mut b : @Ui.ViewBuilder[Msg, R] = holt_el("view")
      #|  if class_ is Some(v) { b = b.prop_str("class", v) }
      #|  if slot is Some(v) { b = b.attr("slot", v) }
      #|  if key is Some(v) { b = b.key(v) }
      #|  if hidden is Some(v) { b = b.prop_bool("hidden", v) }
      #|  if disabled is Some(v) { b = b.prop_bool("disabled", v) }
      #|  if accessibility_label is Some(v) { b = b.prop_str("accessibilityLabel", v) }
      #|  if on_press is Some(m) { b = b.on("press", m) }
      #|  if on_click is Some(m) { b = b.on("click", m) }
      #|  b
      #|}
      #|
      #|///|
      #|/// Typed `@Ui.ViewBuilder` for primitive `"text"` container.
      #|pub fn[Msg, R] holt_text_el(
      #|  class_? : String,
      #|  slot? : String,
      #|  key? : String,
      #|) -> @Ui.ViewBuilder[Msg, R] {
      #|  let mut b : @Ui.ViewBuilder[Msg, R] = holt_el("text")
      #|  if class_ is Some(v) { b = b.prop_str("class", v) }
      #|  if slot is Some(v) { b = b.attr("slot", v) }
      #|  if key is Some(v) { b = b.key(v) }
      #|  b
      #|}
      #|
      #|///|
      #|/// Typed `@Ui.ViewBuilder` for primitive `"image"` element.
      #|pub fn[Msg, R] holt_image(
      #|  src? : String,
      #|  class_? : String,
      #|  slot? : String,
      #|  key? : String,
      #|) -> @Ui.ViewBuilder[Msg, R] {
      #|  let mut b : @Ui.ViewBuilder[Msg, R] = holt_el("image")
      #|  if src is Some(v) { b = b.prop_str("src", v) }
      #|  if class_ is Some(v) { b = b.prop_str("class", v) }
      #|  if slot is Some(v) { b = b.attr("slot", v) }
      #|  if key is Some(v) { b = b.key(v) }
      #|  b
      #|}
      #|
    ),
  )
  out.write_string("///|\n")
  out.write_string("/// All registered Holt component tag names.\n")
  out.write_string("pub fn holt_component_tags() -> FixedArray[String] {\n")
  out.write_string("  [\n")
  for spec in specs {
    out.write_string("    \"\{spec.js_name}\",\n")
  }
  out.write_string("  ]\n")
  out.write_string("}\n")
  out.to_string()
}

///|
/// Emit deterministic balanced MoonBit `opraying/effect-ui` vocabulary source shards
/// (each strictly <= 850 lines) covering every registered `ComponentSpec` in `self`.
pub fn ComponentSurface::effect_ui_mbt_declarations_shards(
  self : ComponentSurface,
) -> Array[(String, String)] {
  let specs = self.registry.specs()
  specs.sort_by((a, b) => compare_names(a.js_name, b.js_name))
  let hdr =
    #|// Generated from the MoonBit component specs (`holt/element`). Do not edit.
    #|// Regenerate via `./scripts/xtask-js gen-effect-ui`.
    #|
  let shards : Array[(String, String)] = []
  shards.push(
    ("guest/effect/generated_vocab_core.mbt", mbt_vocab_prelude(specs)),
  )
  let max_lines = 780
  let mut cur = StringBuilder()
  cur.write_string(hdr)
  let mut cur_lines = 2
  let mut shard_idx = 0
  for spec in specs {
    let chunk = "\n" + mbt_emit_component_fn(spec)
    let mut chunk_lines = 0
    for i in 0..<chunk.length() {
      if chunk.code_unit_at(i).to_int() == 10 {
        chunk_lines += 1
      }
    }
    if cur_lines > 2 && cur_lines + chunk_lines > max_lines {
      shards.push(
        ("guest/effect/generated_vocab_\{shard_idx}.mbt", cur.to_string()),
      )
      shard_idx += 1
      cur = StringBuilder()
      cur.write_string(hdr)
      cur_lines = 2
    }
    cur.write_string(chunk)
    cur_lines += chunk_lines
  }
  if cur_lines > 2 {
    shards.push(
      ("guest/effect/generated_vocab_\{shard_idx}.mbt", cur.to_string()),
    )
  }
  shards
}

///|
/// Generate all MoonBit `opraying/effect-ui` vocabulary shards for the default registry.
pub fn generate_effect_ui_mbt_declarations_shards() -> Array[(String, String)] {
  let surface = match ComponentSurface::with_controls() {
    Ok(s) => s
    Err(_) => ComponentSurface::empty()
  }
  surface.effect_ui_mbt_declarations_shards()
}
