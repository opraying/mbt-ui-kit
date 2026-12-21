///|
/// Portable layout surfaces, progress indicators, and markdown rendering
/// (`holt/ui/components`) styled via semantic tokens & `DesignSystemSpec`.

///|
pub fn[Msg, R] divider(id~ : String = "") -> @Ui.ViewNode[Msg, R] {
  let tid = if id.is_empty() { None } else { Some(id) }
  @UiKit.separator(
    design=@UiKitSkinCore.default_design(),
    extra_class="shrink-0",
    testid?=tid,
  )
}
