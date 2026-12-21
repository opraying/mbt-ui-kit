///|
/// Private `@Ui.ViewNode` layout & identity helpers for `UiKitSystem`.
/// Layout primitives (`vstack`, `hstack`, `label`, `row_button`, `custom_view`,
/// `with_class`, `bind_class`, `divider`) belong exclusively in `UiNative`.

///|
fn[Msg, R] apply_full_layout(
  builder : @Ui.ViewBuilder[Msg, R],
  padding? : Insets,
  spacing? : Double,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  fill_cross? : Bool,
  align? : Align,
  justify? : Justify,
  wrap? : WrapMode,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  surface? : SurfaceToken,
  corner_radius? : Double,
  border? : Bool,
  titlebar_safe_area? : Bool,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = builder
  match padding {
    Some(p) =>
      b = b
        .prop_num("pad_top", p.top)
        .prop_num("pad_right", p.right)
        .prop_num("pad_bottom", p.bottom)
        .prop_num("pad_left", p.left)
    Option::None => ()
  }
  match spacing {
    Some(s) => b = b.prop_num("spacing", s)
    Option::None => ()
  }
  match grow {
    Some(g) => b = b.prop_bool("grow", g)
    Option::None => ()
  }
  match flex_grow {
    Some(fg) => b = b.prop_num("flex_grow", fg)
    Option::None => ()
  }
  match flex_shrink {
    Some(fs) => b = b.prop_num("flex_shrink", fs)
    Option::None => ()
  }
  match fill_cross {
    Some(fc) => b = b.prop_bool("fill_cross", fc)
    Option::None => ()
  }
  match align {
    Some(a) => b = b.prop_str("align", a.to_token())
    Option::None => ()
  }
  match justify {
    Some(j) => b = b.prop_str("justify", j.to_token())
    Option::None => ()
  }
  match wrap {
    Some(w) => b = b.prop_str("wrap", w.to_token())
    Option::None => ()
  }
  match width {
    Some(w) => b = b.prop_num("width", w)
    Option::None => ()
  }
  match height {
    Some(h) => b = b.prop_num("height", h)
    Option::None => ()
  }
  match min_width {
    Some(mw) => b = b.prop_num("min_width", mw)
    Option::None => ()
  }
  match max_width {
    Some(mw) => b = b.prop_num("max_width", mw)
    Option::None => ()
  }
  match min_height {
    Some(mh) => b = b.prop_num("min_height", mh)
    Option::None => ()
  }
  match max_height {
    Some(mh) => b = b.prop_num("max_height", mh)
    Option::None => ()
  }
  match surface {
    Some(s) => b = b.prop_str("surface", s.to_token())
    Option::None => ()
  }
  match corner_radius {
    Some(r) => b = b.prop_num("corner_radius", r)
    Option::None => ()
  }
  match border {
    Some(flag) => b = b.prop_bool("border", flag)
    Option::None => ()
  }
  match titlebar_safe_area {
    Some(flag) => b = b.prop_bool("titlebar_safe_area", flag)
    Option::None => ()
  }
  b
}

///|
fn[Msg, R] custom_view_node(
  name : String,
  props~ : ArrayView[(String, @Ui.PropValue)] = [],
  spacing? : Double,
  padding? : Insets,
  corner_radius? : Double,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Custom(name).tag())
  for pair in props {
    match pair.1 {
      Str(s) => b = b.prop_str(pair.0, s)
      Bool(flag) => b = b.prop_bool(pair.0, flag)
      Num(n) => b = b.prop_num(pair.0, n)
      Bytes(bs) => b = b.prop_bytes(pair.0, bs)
    }
  }
  b = apply_system_identity(
    apply_full_layout(
      b,
      spacing?,
      padding?,
      grow?,
      width?,
      height?,
      corner_radius?,
    ),
    key,
    testid,
    Option::None,
    Option::None,
    Option::None,
  )
  b.children(children)
}
