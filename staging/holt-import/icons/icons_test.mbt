///|
test "icons table has 60+ icons with unique names and SF symbols" {
  let ids = @icons.all_icon_ids()
  assert_true(ids.length() >= 80)
  let seen : Map[String, Bool] = Map([])
  for id in ids {
    let name = id.name()
    assert_false(seen.contains(name))
    seen.set(name, true)
    assert_eq(@icons.IconId::from_name(name), Some(id))
    assert_true(id.sf_symbol() is Some(_))
    let spec = @icons.lucide_spec(id)
    assert_eq(spec.view_box, 24.0)
    assert_true(spec.cmds.length() > 0)
  }
}

///|
test "icon drawing renderer produces valid DrawingStub and caches hits" {
  let cache = @icons.IconDrawingCache::new()
  let d1 = cache.get_or_render(
    @icons.IconId::Search,
    size=16.0,
    color=@color.Color::rgb(r=20, g=40, b=60),
  )
  let d2 = cache.get_or_render(
    @icons.IconId::Search,
    size=16.0,
    color=@color.Color::rgb(r=20, g=40, b=60),
  )
  assert_eq(cache.len(), 1)
  assert_eq(d1.ops.length(), d2.ops.length())
  assert_true(d1.ops.length() >= 8)

  let view_spec = @icons.icon_view_spec(
    @icons.IconId::GitBranch,
    size=20.0,
    cache~,
  )
  assert_eq(cache.len(), 2)
  assert_eq(view_spec.sf_symbol, Some("arrow.triangle.branch"))
  assert_true(view_spec.drawing.ops.length() > 10)
}

///|
test "render_icon_drawing handles rounded rects, cubics, and arcs" {
  for
    id in [
      @icons.IconId::Copy,
      @icons.IconId::Eye,
      @icons.IconId::Moon,
      @icons.IconId::Trash,
      @icons.IconId::Pipette,
    ] {
    let drawing = @icons.render_icon_drawing(id, size=24.0)
    assert_true(drawing.ops.length() > 10)
  }
}
