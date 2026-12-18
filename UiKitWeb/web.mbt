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
fn effective_testid(testid : String?, id : String) -> String? {
  match testid {
    Some(t) if !t.is_empty() => Some(t)
    _ => if !id.is_empty() { Some(id) } else { None }
  }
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
  @UiKitSystem.vstack(
    max_width=max_w,
    spacing=12.0,
    class="w-full mx-auto px-4 gap-3",
    key?,
    testid?=effective_testid(testid, id),
    children,
  )
}

