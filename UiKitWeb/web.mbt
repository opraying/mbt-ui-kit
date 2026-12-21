///|
/// Web-idiomatic components (`opraying/ui-kit/web`).

///|
/// Whether this platform module applies to the running platform (the web).
/// Every function here can be imported and called on every platform; off
/// this platform its native controls render nothing (an empty node).
pub fn is_available() -> Bool {
  @UiPlatform.is_web()
}

///|
/// Centered max-width responsive container.
pub fn[Msg, R] responsive_container(
  max_w~ : Double = 960.0,
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make("ui:vstack")
    .prop_num("max_width", max_w)
    .prop_num("spacing", 12.0)
    .prop_str("class", "w-full mx-auto px-4 gap-3")
  match key {
    Some(k) if !k.is_empty() => b = b.key(k)
    _ => ()
  }
  match testid {
    Some(t) if !t.is_empty() =>
      b = b.attr("data-testid", t).prop_str("testid", t)
    _ => ()
  }
  b.children(children)
}
