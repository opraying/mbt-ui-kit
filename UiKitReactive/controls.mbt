///|
/// Portable interactive controls (`holt/ui/components`):
/// checkbox, switch, slider, tabs, accordion, form-bound inputs, and radio group.

///|
pub fn[Msg, R] accordion_item(
  title : String,
  open : @Reactive.Signal[Bool],
  content : () -> @Ui.ViewNode[Msg, R],
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  reactive_dyn(key="acc-" + id, fn() {
    let is_open = open.get()
    let item_id = if id.is_empty() { "item" } else { id }
    let tid = if id.is_empty() { None } else { Some(id) }
    @UiKit.accordion(
      [
        {
          id: item_id,
          title,
          open: is_open,
          body: if is_open {
            content()
          } else {
            @Ui.ViewNode::empty()
          },
        },
      ],
      design=@UiKitSkinCore.default_design(),
      on_toggle_cb=fn(_) { ignore(open.set(!open.peek())) },
      extra_class="w-full",
      testid?=tid,
    )
  })
}
