///|
test "UiKitBase primitives construct ViewNodes with canonical ui:* tags" {
  let slider_val = @Reactive.Signal::new(42.0)
  let on = @Reactive.Signal::new(true)
  let lbl : (String) -> @Ui.ViewNode[Unit, Unit] = fn(t) {
    @Ui.ViewBuilder::make("ui:label").prop_str("text", t).text_child(t)
  }
  let tree : @Ui.ViewNode[Unit, Unit] = @Ui.ViewBuilder::make("ui:vstack").children([
      @UiKitBase.slider(
        fn() { slider_val.get() },
        min=0.0,
        max=100.0,
        id="b-sl",
      ),
      @UiKitBase.styled_slider(fn() { slider_val.get() }, id="b-ssl"),
      @UiKitBase.toggle(fn() { on.get() }, children=[lbl("On")], id="b-tg"),
    ],
  )
  match tree.to_vnode() {
    Element(tag~, children~, ..) => {
      assert_eq(tag, "ui:vstack")
      assert_eq(children.length(), 3)
    }
    _ => abort("expected Element VNode")
  }
}
