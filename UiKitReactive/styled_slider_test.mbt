///|
test "styled_slider renders a self-drawn ui:slider root and maps pointer x to a fraction" {
  let v = @Reactive.Signal::new(42.0)
  let node : @Ui.ViewNode[Unit, Unit] = @UiKitReactive.styled_slider(
    fn() { v.get() },
    id="rx-ssl",
  )
  match node.to_vnode() {
    Element(attrs~, ..) => assert_true(attrs.contains(("role", "slider")))
    _ => abort("expected Element VNode")
  }
  let g = @UiKitReactive.SliderGeometry::of_cells(
    track_w=Ref(110.0),
    thumb_w=Ref(10.0),
    dragging=Ref(false),
  )
  assert_eq(g.fraction_at(5.0), 0.0)
  assert_eq(g.fraction_at(55.0), 0.5)
  assert_eq(g.fraction_at(500.0), 1.0)
}
