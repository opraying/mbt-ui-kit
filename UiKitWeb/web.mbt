///|
/// Web-idiomatic components (`opraying/ui-kit/web`).

///|
pub fn is_available(platform_id : String) -> Bool {
  platform_id == "web" || platform_id == "browser"
}

///|
fn effective_testid(testid : String?, id : String) -> String? {
  match testid {
    Some(t) if !t.is_empty() => Some(t)
    _ => if !id.is_empty() { Some(id) } else { None }
  }
}

///|
/// Top browser navigation bar.
pub fn[Msg, R] browser_nav_bar(
  brand : String,
  links~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  actions~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  @UiKitSystem.kit_hstack(
    height=52.0,
    spacing=16.0,
    align=Center,
    justify=SpaceBetween,
    class="w-full h-[52] px-4 bg-surface border-b border-line",
    key?,
    testid?=effective_testid(testid, id),
    [
      @UiKitSystem.kit_hstack(spacing=16.0, align=Center, [
        @UiKitSystem.kit_label(brand, class="text-sm font-bold text-label"),
        @UiKitSystem.kit_hstack(spacing=8.0, align=Center, links),
      ]),
      @UiKitSystem.kit_hstack(spacing=8.0, align=Center, actions),
    ],
  )
}

///|
/// Centered max-width responsive container.
pub fn[Msg, R] responsive_container(
  max_w~ : Double = 960.0,
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  @UiKitSystem.kit_vstack(
    max_width=max_w,
    spacing=12.0,
    class="w-full mx-auto px-4 gap-3",
    key?,
    testid?=effective_testid(testid, id),
    children,
  )
}

///|
/// Web breadcrumb navigation strip.
pub fn[Msg, R] breadcrumb_strip(
  items : ArrayView[(String, () -> Unit)],
  on_navigate? : (String) -> Msg,
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let children : Array[@Ui.ViewNode[Msg, R]] = []
  for i in 0..<items.length() {
    let (label, cb) = items[i]
    if i > 0 {
      children.push(@UiKitSystem.kit_label("/", class="text-xs text-muted"))
    }
    let last = i == items.length() - 1
    let mut b = @Ui.ViewBuilder::make(@UiHostCore.NativeKind::RowButton.tag())
      .attr("role", "link")
      .attr("class", "px-1.5 py-0.5 rounded-[4] hover:bg-hover")
      .prop_str("class", "px-1.5 py-0.5 rounded-[4] hover:bg-hover")
      .on_ex("click", fn(_) {
        cb()
        match on_navigate {
          Some(f) => Some(f(label))
          None => None
        }
      })
    b = b.key("crumb-\{i}")
    children.push(
      b.children([
        @UiKitSystem.kit_label(
          label,
          class=if last {
            "text-xs font-bold text-label"
          } else {
            "text-xs text-muted"
          },
        ),
      ]),
    )
  }
  @UiKitSystem.kit_hstack(
    wrap=Wrap,
    spacing=4.0,
    align=Center,
    class="flex-row flex-wrap items-center gap-1",
    key?,
    testid?=effective_testid(testid, id),
    children,
  )
}

///|
/// Full-width bottom web footer bar.
pub fn[Msg, R] sticky_footer_bar(
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  @UiKitSystem.kit_hstack(
    height=44.0,
    spacing=16.0,
    align=Center,
    justify=SpaceBetween,
    class="w-full h-[44] px-4 bg-surface border-t border-line",
    key?,
    testid?=effective_testid(testid, id),
    children,
  )
}
