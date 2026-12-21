///|
test "UiKitReactive lazy_grid constructs cleanly (no ambient theme)" {
  assert_eq(@UiKitSkinCore.default_design().name, "@ui-kit/default")
  let grid_view : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKitReactive.lazy_grid(
    fn() { ["0", "1", "2", "3"] },
    render=fn(item, _idx) { @UiKitReactive.comp_text(item) },
    id="rx-grid",
  )
  let _ = grid_view.to_vnode()
}

///|
fn collect_rendered_tags_rec(
  node : @Ui.RenderedNode,
  out : Array[String],
) -> Unit {
  match node {
    RElement(tag~, children~, ..) => {
      out.push(tag)
      for c in children {
        collect_rendered_tags_rec(c, out)
      }
    }
    RFragment(children) =>
      for c in children {
        collect_rendered_tags_rec(c, out)
      }
    _ => ()
  }
}

///|
test "UiKitReactive layout primitives mount as plain host elements" {
  let clicked = Ref(0)
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "layout-test",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _ : Unit) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitReactive.comp_col(class="gap-2", children=[
        @UiKitReactive.comp_row(children=[
          @UiKitReactive.comp_text("Title"),
          @UiKitReactive.comp_dyn_text(fn() { "n=\{clicked.val}" }),
        ]),
        @UiKitReactive.comp_pressable(
          on_click=Some(fn() { clicked.val += 1 }),
          testid="rx-press",
          children=[@UiKitReactive.comp_text("Press")],
        ),
        @UiKitReactive.comp_scroll(children=[@UiKitReactive.comp_box()]),
      ])
    },
  )
  let tree = @Ui.MountedTree::mount(comp, (), @Ui.RuntimeContext::new())
  let tags : Array[String] = []
  collect_rendered_tags_rec(tree.render(), tags)
  assert_true(tags.contains("ui:vstack"))
  assert_true(tags.contains("ui:hstack"))
  assert_true(tags.contains("ui:label"))
  assert_true(tags.contains("ui:scroll"))
  tree.dispose()
}
