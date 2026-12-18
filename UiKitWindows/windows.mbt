///|
/// Windows / Fluent-idiomatic components (`opraying/ui-kit/windows`).

///|
/// Whether this platform module applies to the running platform (Windows).
/// Every function here can be imported and called on every platform; off
/// this platform its native controls render nothing (an empty node).
pub fn is_available() -> Bool {
  @UiPlatform.is_windows()
}

