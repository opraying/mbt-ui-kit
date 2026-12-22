///|
/// Cached canonical HDB1 renderer for `opraying/ui-kit/UiKitIcons`.
#derive(Eq, Hash, Debug)
pub(all) struct IconCacheKey {
  id : IconId
  size_q : Int32
  rgba : UInt32
  stroke_width_q : Int32
}

///|
/// Cache storing pre-compiled canonical `"HDB1"` `Bytes` icon draw batches.
pub(all) struct IconDrawingCache {
  entries : Map[IconCacheKey, Bytes]
}

///|
pub fn IconDrawingCache::new() -> IconDrawingCache {
  { entries: Map([]), }
}

///|
pub fn IconDrawingCache::len(self : IconDrawingCache) -> Int32 {
  self.entries.length()
}

///|
pub fn IconDrawingCache::clear(self : IconDrawingCache) -> Unit {
  self.entries.clear()
}

///|
/// Render `id` to HDB1 `Bytes`, returning a cached instance when present.
pub fn IconDrawingCache::get_or_render(
  self : IconDrawingCache,
  id : IconId,
  size~ : Double = 24.0,
  color~ : @color.Color = @color.Color::black(),
  stroke_width~ : Double = 2.0,
) -> Bytes {
  let key : IconCacheKey = {
    id,
    size_q: (size * 100.0).round().to_int(),
    rgba: color.packed,
    stroke_width_q: (stroke_width * 100.0).round().to_int(),
  }
  match self.entries.get(key) {
    Some(cached) => cached
    None => {
      let batch = render_icon_batch(id, size~, color~, stroke_width~)
      self.entries.set(key, batch)
      batch
    }
  }
}

///|
/// Unified icon view description pairing HDB1 vector batch with optional SF Symbol.
pub(all) struct IconViewSpec {
  id : IconId
  size : Double
  color : @color.Color
  sf_symbol : String?
  prefer_native_symbol : Bool
  batch : Bytes
}

///|
pub fn icon_view_spec(
  id : IconId,
  size~ : Double = 24.0,
  color~ : @color.Color = @color.Color::black(),
  stroke_width~ : Double = 2.0,
  prefer_native_symbol~ : Bool = true,
  cache? : IconDrawingCache,
) -> IconViewSpec {
  let batch = match cache {
    Some(c) => c.get_or_render(id, size~, color~, stroke_width~)
    None => render_icon_batch(id, size~, color~, stroke_width~)
  }
  { id, size, color, sf_symbol: id.sf_symbol(), prefer_native_symbol, batch, }
}

///|
/// Emit an `IconId` directly into an HDB1 `@UiCanvas.DrawBatchBuilder`.
pub fn emit_icon_ops(
  out : @UiCanvas.DrawBatchBuilder,
  id : IconId,
  size~ : Double = 24.0,
  color~ : @color.Color = @color.Color::black(),
  stroke_width~ : Double = 2.0,
) -> Unit {
  let spec = lucide_spec(id)
  let scale = if spec.view_box > 0.0 { size / spec.view_box } else { 1.0 }
  let r = color.r().to_double() / 255.0
  let g = color.g().to_double() / 255.0
  let b = color.b().to_double() / 255.0
  let a = color.a().to_double() / 255.0
  out.save()
  out.scale(scale, scale)
  out.stroke_path(
    outline_path(spec.cmds),
    @UiCanvas.StrokeStyle::new(stroke_width, cap=Round, join=Round),
    Solid(r, g, b, a),
  )
  out.restore()
}

///|
/// Compile an `IconId` into canonical HDB1 `Bytes` without XML parsing.
pub fn render_icon_batch(
  id : IconId,
  size~ : Double = 24.0,
  color~ : @color.Color = @color.Color::black(),
  stroke_width~ : Double = 2.0,
) -> Bytes {
  let out = @UiCanvas.DrawBatchBuilder::new()
  emit_icon_ops(out, id, size~, color~, stroke_width~)
  out.to_bytes()
}
