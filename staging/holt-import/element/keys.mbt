///|
/// Component key bindings. A key-down
/// reaches a component as its canonical name (`@core.Keystroke::event_key`:
/// `"ArrowLeft"`, `"Shift+Tab"`, `"Cmd+A"`, `"Enter"`, `"a"`) with an
/// auto-repeat bit. `Element::on_key` binds a keystroke written as the
/// keymap writes it (`"mod+a"`, `"shift+pageup"`, `"enter"`) on a part; the
/// binding matches through `@core.Keystroke`, honours `When` and `repeat`
/// a `directed` binding swaps Left and Right in a right-to-left layout.
/// `on_key_down` still sees every key name after the bindings pass.

///|
/// One `on_key` binding: the keystroke parsed with Apple conventions (`mod`
/// is Command) and without (`mod` is Control).
struct KeyBindingEntry {
  apple : @core.Keystroke
  other : @core.Keystroke
  /// Fires while the key comes from an input part (`When` resolved).
  in_text : Bool
  /// Fires again on auto-repeats; else a repeat is taken without running.
  repeat : Bool
  /// A horizontal step: Left and Right swap in a right-to-left layout.
  directed : Bool
  /// Whether it is bound right now (read untracked as the key comes).
  active : () -> Bool
  f : () -> Unit
}

///|
/// Host facts key handling reads: the layout direction and whether `mod`
/// is Command (`apple_keys`). Shared by the instances of one registry.
pub struct KeyEnv {
  priv mut rtl : Bool
  priv mut rtl_signal : @reactive.Signal[Bool]?
  priv mut apple : Bool
}

///|
fn KeyEnv::new() -> KeyEnv {
  { rtl: false, rtl_signal: None, apple: true, }
}

///|
/// Back the direction with a signal on `graph`, so views that read
/// `Scope::rtl` follow a direction change.
fn KeyEnv::bind(self : KeyEnv, graph : @reactive.Graph) -> Unit {
  if self.rtl_signal is None {
    self.rtl_signal = Some(graph.signal(self.rtl))
  }
}

///|
fn KeyEnv::set_rtl(self : KeyEnv, rtl : Bool) -> Unit {
  self.rtl = rtl
  match self.rtl_signal {
    Some(s) => ignore(s.try_set(rtl))
    None => ()
  }
}

///|
/// Binds `keystroke` (keymap text: `"enter"`, `"shift+pageup"`, `"mod+a"`,
/// `"alt+left"`; aborts when it does not parse) on this node: a key-down on
/// it or a part below runs `f` and is taken. `when_` decides whether it fires
/// while the key comes from an input part (`Auto`: unless the keystroke edits
/// text). `repeat=false` runs `f` once per press: auto-repeats are taken
/// without running. `directed` marks a horizontal step: in a right-to-left
/// layout ArrowLeft fires the `right` binding and ArrowRight the `left` one.
/// `active` says whether the binding holds right now (read untracked as the
/// key comes: a time field binds Tab only while a segment follows); an
/// inactive binding lets the key go on as if it were not there.
/// The newest binding of a keystroke wins; bindings run before `on_key_down`.
pub fn Element::on_key(
  self : Element,
  keystroke : String,
  f : () -> Unit,
  when_~ : @core.KeyWhenStub = Auto,
  repeat~ : Bool = true,
  directed~ : Bool = false,
  active~ : () -> Bool = () => true,
) -> Element {
  let parse = (apple : Bool) => {
    match @core.Keystroke::parse_with(keystroke, apple) {
      Ok(k) => k
      Err(e) => abort(e)
    }
  }
  let apple = parse(true)
  let other = parse(false)
  let in_text = match when_ {
    Auto => !apple.edits_text()
    Always => true
    NotEditing => false
  }
  self.key_bindings.push({ apple, other, in_text, repeat, directed, active, f, })
  self
}

///|
/// Runs the newest binding matching `stroke`. `true` when one matched (an
/// auto-repeat of a once-only binding matches without running).
fn Element::fire_key_binding(
  self : Element,
  graph : @reactive.Graph,
  stroke : @core.Keystroke,
  editing~ : Bool,
  repeat~ : Bool,
  rtl~ : Bool,
  apple~ : Bool,
) -> Bool {
  let mirrored = stroke.mirrored()
  let mut i = self.key_bindings.length() - 1
  while i >= 0 {
    let b = self.key_bindings[i]
    let want = if apple { b.apple } else { b.other }
    let got = if rtl && b.directed { mirrored } else { stroke }
    if want == got &&
      (b.in_text || !editing) &&
      graph.untrack(() => (b.active)()) {
      if !repeat || b.repeat {
        let f = b.f
        graph.batch(() => graph.untrack(() => f()))
      }
      return true
    }
    i = i - 1
  }
  false
}

///|
/// Whether the layout runs right to left (`MountItem::LayoutDirection`),
/// tracked: a view that reads it follows a direction change.
pub fn Scope::rtl(self : Scope) -> Bool {
  let env = self.host.keys
  match env.rtl_signal {
    Some(s) =>
      match s.try_get() {
        Some(v) => v
        None => env.rtl
      }
    None => env.rtl
  }
}

///|
/// `key` (a key-down name) as a horizontal control reads it: ArrowLeft and
/// ArrowRight swap in a right-to-left layout.
pub fn Scope::directed(self : Scope, key : String) -> String {
  @core.directed_key_name(key, self.host.keys.rtl)
}

///|
/// The layout runs right to left (`rtl`) from now on: `Scope::rtl` readers
/// follow, `directed` bindings and `Scope::directed` mirror Left / Right.
pub fn ComponentSurface::set_layout_rtl(
  self : ComponentSurface,
  rtl : Bool,
) -> Unit {
  self.registry.host.keys.set_rtl(rtl)
}

///|
/// Whether `mod` in `on_key` bindings is Command (`true`, Apple platforms)
/// or Control.
pub fn ComponentSurface::set_apple_keys(
  self : ComponentSurface,
  apple : Bool,
) -> Unit {
  self.registry.host.keys.apple = apple
}
