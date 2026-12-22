///|
/// Shared authoring layout/class primitives (`comp_*`, `hex6`, `bg_class`,
/// `merge_cls`, `normalize_role`, `code_tone_color`, `part_class`,
/// `tone_surface_class`, `SemanticPalette` / `resolve_palette`).
/// Moved here when retiring `UiKitReactive` (Component Authoring Spec v12).

///|
pub using @skin {type SemanticPalette, resolve_palette}

///|
/// Resolve a part class string from `design` (Default base skin when
/// `None`), conflict-merging `extra` via `@UiKitSkinCore.part_class`.
pub fn part_class(
  key : String,
  extra~ : String = "",
  design~ : @tw.DesignSystemSpec? = None,
) -> String {
  let spec = match design {
    Some(s) => s
    None => @skin.default_design()
  }
  @skin.part_class(spec, key, extra~)
}

///|
pub fn tone_surface_class(tone : @behaviors.Tone) -> String {
  part_class("tone.surface.\{@behaviors.tone_part_key(tone)}")
}

///|
/// Resolve a display color for a `CodeTone` against `palette`.
pub fn code_tone_color(
  tone : @behaviors.CodeTone,
  pal : @skin.SemanticPalette,
) -> UInt32 {
  // On a light ground the bright ones could not be read.
  let dark = luma(pal.surface) < 0.5
  match tone {
    Keyword => pal.accent
    Literal => if dark { 0x38bdf8U } else { 0x0369a1U }
    Str => if dark { 0x4ade80U } else { 0x15803dU }
    Num => if dark { 0xfbbf24U } else { 0xb45309U }
    Comment => pal.muted
    TypeName => pal.accent
    Punctuation | Plain => pal.label
  }
}

///|
/// Format an RGB/ARGB `UInt32` as a 6-digit hex color string (`#rrggbb`).
pub fn hex6(hex : UInt32) -> String {
  let rgb = hex & 0xFFFFFFU
  let chars = "0123456789abcdef".to_array()
  let sb = StringBuilder()
  sb.write_char('#')
  for shift = 20; shift >= 0; shift = shift - 4 {
    let nib = ((rgb >> shift) & 0xFU).reinterpret_as_int()
    sb.write_char(chars[nib])
  }
  sb.to_string()
}

///|
pub fn bg_class(hex : UInt32?) -> String {
  match hex {
    Some(c) => "bg-[\{hex6(c)}]"
    None => ""
  }
}

///|
pub fn text_color_class(hex : UInt32?) -> String {
  match hex {
    Some(c) => "text-[\{hex6(c)}]"
    None => ""
  }
}

///|
pub fn merge_cls(a : String, b : String) -> String {
  if a.is_empty() {
    b
  } else if b.is_empty() {
    a
  } else {
    a + " " + b
  }
}

///|
pub fn[Msg, R] comp_with_identity(
  builder : @Ui.ViewBuilder[Msg, R],
  id : String,
  testid : String?,
  key : String?,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = builder
  let eff_testid = match testid {
    Some(t) if !t.is_empty() => Some(t)
    _ => if !id.is_empty() { Some(id) } else { None }
  }
  if !id.is_empty() {
    b = b.attr("id", id)
  }
  match eff_testid {
    Some(t) => b = b.attr("data-testid", t).prop_str("testid", t)
    None => ()
  }
  match key {
    Some(k) if !k.is_empty() => b = b.key(k)
    _ => ()
  }
  b
}

///|
pub fn[Msg, R] comp_with_click(
  builder : @Ui.ViewBuilder[Msg, R],
  disabled : Bool,
  on_click : (() -> Unit)?,
  on_click_msg : Msg?,
) -> @Ui.ViewBuilder[Msg, R] {
  if disabled {
    return builder
  }
  let mut b = builder
  match on_click {
    Some(cb) =>
      b = b.on_ex("click", fn(_) {
        cb()
        None
      })
    None => ()
  }
  match on_click_msg {
    Some(msg) => b = b.on_click(msg)
    None => ()
  }
  b
}

///|
pub fn[Msg, R] comp_col(
  class~ : String = "",
  id~ : String = "",
  testid? : String,
  key? : String,
  role~ : String = "",
  bg~ : UInt32? = None,
  width~ : Double? = None,
  height~ : Double? = None,
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
) -> @Ui.ViewNode[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = comp_with_identity(
    @Ui.ViewBuilder::make("ui:vstack"),
    id,
    testid,
    key,
  )
  let cls = merge_cls(class, bg_class(bg))
  if !cls.is_empty() {
    b = b.prop_str("class", cls)
  }
  if !role.is_empty() {
    b = b.attr("role", normalize_role(role))
  }
  match width {
    Some(w) => b = b.prop_num("width", w)
    None => ()
  }
  match height {
    Some(h) => b = b.prop_num("height", h)
    None => ()
  }
  b.children(children)
}

///|
pub fn[Msg, R] comp_row(
  class~ : String = "",
  id~ : String = "",
  testid? : String,
  key? : String,
  role~ : String = "",
  bg~ : UInt32? = None,
  width~ : Double? = None,
  height~ : Double? = None,
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
) -> @Ui.ViewNode[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = comp_with_identity(
    @Ui.ViewBuilder::make("ui:hstack"),
    id,
    testid,
    key,
  )
  let cls = merge_cls(class, bg_class(bg))
  if !cls.is_empty() {
    b = b.prop_str("class", cls)
  }
  if !role.is_empty() {
    b = b.attr("role", normalize_role(role))
  }
  match width {
    Some(w) => b = b.prop_num("width", w)
    None => ()
  }
  match height {
    Some(h) => b = b.prop_num("height", h)
    None => ()
  }
  b.children(children)
}

///|
pub fn[Msg, R] comp_box(
  class~ : String = "",
  id~ : String = "",
  testid? : String,
  key? : String,
  role~ : String = "",
  bg~ : UInt32? = None,
  width~ : Double? = None,
  height~ : Double? = None,
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
) -> @Ui.ViewNode[Msg, R] {
  comp_col(class~, id~, testid?, key?, role~, bg~, width~, height~, children~)
}

///|
pub fn[Msg, R] comp_pressable(
  class~ : String = "",
  id~ : String = "",
  testid? : String,
  key? : String,
  role~ : String = "button",
  disabled~ : Bool = false,
  accessibility_label~ : String? = None,
  bg~ : UInt32? = None,
  width~ : Double? = None,
  height~ : Double? = None,
  on_click~ : (() -> Unit)? = None,
  on_click_msg? : Msg,
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
) -> @Ui.ViewNode[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = comp_with_identity(
    @Ui.ViewBuilder::make("ui:row_button"),
    id,
    testid,
    key,
  )
  let cls = merge_cls(class, bg_class(bg))
  if !cls.is_empty() {
    b = b.prop_str("class", cls)
  }
  if !role.is_empty() {
    b = b.attr("role", normalize_role(role))
  }
  if disabled {
    b = b.prop_bool("disabled", true).attr("aria-disabled", "true")
  }
  match accessibility_label {
    Some(lbl) if !lbl.is_empty() => b = b.attr("aria-label", lbl)
    _ => ()
  }
  match width {
    Some(w) => b = b.prop_num("width", w)
    None => ()
  }
  match height {
    Some(h) => b = b.prop_num("height", h)
    None => ()
  }
  comp_with_click(b, disabled, on_click, on_click_msg).children(children)
}

///|
pub fn[Msg, R] comp_text(
  content : String,
  class~ : String = "",
  id~ : String = "",
  color~ : UInt32? = None,
  bg~ : UInt32? = None,
) -> @Ui.ViewNode[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = comp_with_identity(
    @Ui.ViewBuilder::make("ui:label"),
    id,
    None,
    None,
  ).prop_str("text", content)
  let cls = merge_cls(merge_cls(class, text_color_class(color)), bg_class(bg))
  if !cls.is_empty() {
    b = b.prop_str("class", cls)
  }
  b.text_child(content)
}

///|
pub fn[Msg, R] comp_dyn_text(
  compute : () -> String,
  class~ : String = "",
  id~ : String = "",
  color~ : UInt32? = None,
  bg~ : UInt32? = None,
) -> @Ui.ViewNode[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = comp_with_identity(
    @Ui.ViewBuilder::make("ui:label"),
    id,
    None,
    None,
  ).dyn_attr("ui_prop:text", compute)
  let cls = merge_cls(merge_cls(class, text_color_class(color)), bg_class(bg))
  if !cls.is_empty() {
    b = b.prop_str("class", cls)
  }
  b.dyn_text_child(compute)
}

///|
fn parse_scroll_xy(raw : String) -> (Double, Double) {
  let parts : Array[String] = []
  for seg in raw.split(",") {
    parts.push(seg.to_owned())
  }
  if parts.length() < 2 {
    return (0.0, 0.0)
  }
  let x = @behaviors.parse_number_text(parts[0]).unwrap_or(0.0)
  let y = @behaviors.parse_number_text(parts[1]).unwrap_or(0.0)
  (x, y)
}

///|
pub fn[Msg, R] comp_scroll(
  class~ : String = "",
  id~ : String = "",
  height~ : Double? = None,
  bg~ : UInt32? = None,
  on_scroll~ : ((Double, Double) -> Unit)? = None,
  offset_y? : () -> Double,
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
) -> @Ui.ViewNode[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = comp_with_identity(
    @Ui.ViewBuilder::make("ui:scroll"),
    id,
    None,
    None,
  ).prop_bool("vertical", true)
  let cls = merge_cls(class, bg_class(bg))
  if !cls.is_empty() {
    b = b.prop_str("class", cls)
  }
  match height {
    Some(h) => b = b.prop_num("height", h)
    None => ()
  }
  if offset_y is Some(y) {
    b = b.dyn_attr("ui_prop:scroll_offset_y", fn() { y().to_string() })
  }
  match on_scroll {
    Some(cb) =>
      b = b.on_ex("scroll", fn(ev) {
        let (x, y) = parse_scroll_xy(ev.value())
        cb(x, y)
        None
      })
    None => ()
  }
  b.children(children)
}

///|
pub fn[Msg, R] comp_canvas(
  width : Int32,
  height : Int32,
  class~ : String = "",
  rgba~ : (Int32, Int32, Bytes)? = None,
  canvas2d_ops~ : String = "",
  draw_batch~ : Bytes? = None,
  extra_props~ : Array[(String, String)] = [],
  current_color~ : Bool = false,
  on_click~ : (() -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let wi = width.max(1)
  let hi = height.max(1)
  let mut b : @Ui.ViewBuilder[Msg, R] = comp_with_identity(
      @Ui.ViewBuilder::make("ui:custom:canvas"),
      id,
      None,
      None,
    )
    .prop_num("width", wi.to_double())
    .prop_num("height", hi.to_double())
  if !class.is_empty() {
    b = b.prop_str("class", class)
  }
  if !canvas2d_ops.is_empty() {
    b = b.prop_str("canvas2dOps", canvas2d_ops)
  }
  match draw_batch {
    Some(bs) => b = b.prop_bytes("batch", bs)
    None => ()
  }
  match rgba {
    Some((rw, rh, bytes)) =>
      b = b
        .prop_num("rgba_width", rw.to_double())
        .prop_num("rgba_height", rh.to_double())
        .prop_bytes("rgba", bytes)
    None => ()
  }
  // Drawn in the colour of the text around it.
  if current_color {
    b = b.prop_bool("current_color", true)
  }
  for pair in extra_props {
    b = b.prop_str(pair.0, pair.1)
  }
  comp_with_click(b, false, on_click, None).to_node()
}

///|
let known_roles : Array[String] = [
  "none", "button", "link", "search", "image", "imagebutton", "keyboardkey", "text",
  "adjustable", "header", "summary", "alert", "checkbox", "combobox", "menu", "menubar",
  "menuitem", "progressbar", "radio", "radiogroup", "scrollbar", "spinbutton", "switch",
  "tab", "tablist", "timer", "toolbar", "list", "grid", "table", "row", "cell", "columnheader",
  "rowgroup", "listbox", "option", "group", "region", "navigation", "tree", "treeitem",
  "menuitemcheckbox", "menuitemradio",
]

///|
/// Trim + lowercase + alias normalization for ARIA/AX role names.
pub fn normalize_role(raw : String) -> String {
  let s = raw.trim().to_lower().to_owned()
  if s == "" {
    return ""
  }
  if s == "0" || s == "none" {
    return "none"
  }
  let aliased = match s {
    "searchbox" => "search"
    "slider" => "adjustable"
    "heading" => "header"
    "progress" => "progressbar"
    "radiobutton" => "radio"
    "stepper" => "spinbutton"
    "listitem" => "cell"
    "list_item" => "cell"
    "nav" => "navigation"
    "image_button" => "imagebutton"
    "tree_item" => "treeitem"
    "column_header" => "columnheader"
    "row_group" => "rowgroup"
    _ => s
  }
  for r in known_roles {
    if r == aliased {
      return aliased
    }
  }
  ""
}

///|
/// How light a colour (RGB24) looks, from 0 to 1.
fn luma(rgb : UInt32) -> Double {
  let part = fn(shift : Int32) { ((rgb >> shift) & 0xFFU).to_double() / 255.0 }
  0.299 * part(16) + 0.587 * part(8) + 0.114 * part(0)
}
