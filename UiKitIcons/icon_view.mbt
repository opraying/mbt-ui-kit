///|
/// Vector Icon ViewNode wrappers & guest bag entry (`icon_bag_def`),
/// moved from `UiKitWidgets` (Component Authoring Spec v12).

///|
/// The components of the kit draw the icons of their items from this set.
fn init {
  let drawn = IconDrawingCache::new()
  @UiKitAuthoring.item_icons.val = fn(name, size) {
    match IconId::from_name(name) {
      Some(icon) => Some(drawn.get_or_render(icon, size~, stroke_width=1.75))
      None => None
    }
  }
}

///|
fn kit_color_from_argb(hex : UInt32) -> @color.Color {
  let rgb = if hex <= 0xFFFFFFU { hex } else { hex & 0xFFFFFFU }
  @color.Color::from_rgb_hex(rgb)
}

///|
/// Mount canonical `"HDB1"` draw-batch `Bytes` into an `@Ui.ViewNode` `ui:custom:canvas`.
pub fn[Msg, R] drawing_batch_canvas(
  batch : Bytes,
  width : Double,
  height : Double,
  class~ : String = "",
  extra_props~ : Array[(String, String)] = [],
  current_color~ : Bool = false,
  on_click~ : (() -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let wi = width.round().to_int().max(1)
  let hi = height.round().to_int().max(1)
  @UiKitAuthoring.comp_canvas(
    wi,
    hi,
    class~,
    draw_batch=Some(batch),
    extra_props~,
    current_color~,
    on_click~,
    id~,
  )
}

///|
/// A line icon. Without `color` or `palette` it takes the colour of the text
/// around it, so it follows the theme and the state of the button it is in.
pub fn[Msg, R] icon_view(
  icon : IconId,
  size~ : Double = 16.0,
  color~ : UInt32? = None,
  stroke_width~ : Double = 1.75,
  prefer_native_symbol~ : Bool = false,
  palette~ : @skin.SemanticPalette? = None,
  on_click~ : (() -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let pal = @skin.resolve_palette(palette)
  let c_hex = color.unwrap_or(pal.label)
  let spec = icon_view_spec(
    icon,
    size~,
    color=kit_color_from_argb(c_hex),
    stroke_width~,
    prefer_native_symbol~,
  )
  let props : Array[(String, String)] = [("iconName", icon.name())]
  let follows = color is None && palette is None
  match spec.sf_symbol {
    Some(sym) if prefer_native_symbol => props.push(("sfSymbol", sym))
    _ => ()
  }
  drawing_batch_canvas(
    spec.batch,
    size,
    size,
    class="shrink-0",
    extra_props=props,
    current_color=follows,
    on_click~,
    id~,
  )
}

///|
/// Look up an icon by string name (e.g. `"search"`, `"settings"`, `"check"`).
pub fn[Msg, R] icon_by_name(
  name : String,
  size~ : Double = 16.0,
  color~ : UInt32? = None,
  fallback~ : IconId = Info,
  prefer_native_symbol~ : Bool = false,
  palette~ : @skin.SemanticPalette? = None,
  on_click~ : (() -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let icon = IconId::from_name(name).unwrap_or(fallback)
  icon_view(
    icon,
    size~,
    color~,
    prefer_native_symbol~,
    palette~,
    on_click~,
    id~,
  )
}

///|
fn bag_hex_nibble(c : Char) -> UInt32? {
  if c >= '0' && c <= '9' {
    Some((c.to_int() - '0'.to_int()).reinterpret_as_uint())
  } else if c >= 'a' && c <= 'f' {
    Some((c.to_int() - 'a'.to_int() + 10).reinterpret_as_uint())
  } else if c >= 'A' && c <= 'F' {
    Some((c.to_int() - 'A'.to_int() + 10).reinterpret_as_uint())
  } else {
    None
  }
}

///|
fn bag_hex_u32_opt(raw : String) -> UInt32? {
  let trimmed = raw.trim().to_owned()
  if trimmed.is_empty() {
    return None
  }
  let body = match trimmed.strip_prefix("#") {
    Some(r) => r.to_owned()
    None =>
      match trimmed.strip_prefix("0x") {
        Some(r) => r.to_owned()
        None => trimmed
      }
  }
  if body.is_empty() || body.length() > 8 {
    return None
  }
  let mut acc : UInt32 = 0U
  for ch in body {
    match bag_hex_nibble(ch) {
      Some(d) => acc = (acc << 4) | d
      None => return None
    }
  }
  Some(acc)
}

///|
/// Prop-bag registry entry for `Icon` (replaces `UiKitWidgets.widget_bag_defs`).
pub fn icon_bag_def() -> @UiKitAuthoring.ComponentDef[@UiKitAuthoring.BagProps] {
  @UiKitAuthoring.define_bag_component(@UiKitSpec.icon_spec(), fn(c) {
    icon_by_name(
      c.str("name", default="star"),
      size=c.num("size", default=20.0),
      color=bag_hex_u32_opt(c.str("color")),
      prefer_native_symbol=c.bool("prefer_native_symbol"),
      on_click=Some(fn() { c.emit("press", []) }),
      id=c.str("testid"),
    )
  })
}
