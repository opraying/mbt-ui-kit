///|
/// Caller-bindable component state (spec v11 §0.3), shared by the
/// authoring pilots: a component's stateful prop is an optional
/// `@Ui.Bind[T]` plus an `initial` value. Bound
/// (`@Ui.Bind::signal(sig)` / `@Ui.Bind::of(value, set)`): reads go
/// through the bind (tracked for a signal) and writes call `Bind::set`.
/// Unbound: the instance's internal signal — created once in setup from
/// `initial`, never in render (§4 N9) — keeps the state.
priv struct Bound[T] {
  bind : @Ui.Bind[T]?
  internal : @Reactive.Signal[T]
}

///|
/// The effective state cell for one render or callback.
fn[T] bound(bind : @Ui.Bind[T]?, internal : @Reactive.Signal[T]) -> Bound[T] {
  { bind, internal, }
}

///|
/// Current value, tracked (a bound signal or the internal signal).
fn[T] Bound::get(self : Bound[T]) -> T {
  match self.bind {
    Some(b) => b.get()
    None => self.internal.get()
  }
}

///|
/// Current value, untracked.
fn[T] Bound::peek(self : Bound[T]) -> T {
  match self.bind {
    Some(b) => b.peek()
    None => self.internal.peek()
  }
}

///|
/// Write a new value: through the bind when bound, else into the
/// internal signal.
fn[T] Bound::set(self : Bound[T], value : T) -> Unit {
  match self.bind {
    Some(b) => b.set(value)
    None => ignore(self.internal.set(value))
  }
}

///|
/// Props equality for an optional bind (`Bind::same`: signal identity or
/// equal snapshots).
fn[T : Eq] same_bind(a : @Ui.Bind[T]?, b : @Ui.Bind[T]?) -> Bool {
  match (a, b) {
    (Some(x), Some(y)) => x.same(y)
    (None, None) => true
    _ => false
  }
}
