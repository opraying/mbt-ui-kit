///|
/// Roving focus: a group whose items are one stop
/// the keyboard focus (Tab), between which the arrow keys move it, as
/// WAI-ARIA's tab list, radio group and toolbar patterns have it. `Tabs`
/// `RadioGroup`, `ToggleGroup` and `Toolbar` make a `Roving` and hand it
/// down through the tree-scoped context; each `Tab` / `Radio` under one
/// each `Toggle`, `Button`, `Link` and popup trigger under a toolbar
/// a toggle group (`Scope::bar_item`), joins it with `Scope::rove`. An item
/// outside a group stays a stop of its own.
/// The stop is the item the focus is on, else (`remember`, a toolbar) the
/// item it last left or (the others) the current one (the selected tab
/// the checked radio, the first pressed toggle), else the first enabled
/// one: only that item's root is `focusable`, so Tab enters and leaves the
/// group in one step. The items are component roots whose stop the
/// component decides (`Element::owns_focus`; the host takes it over the
/// guest's). An arrow key makes the item it moves to the stop and focuses
/// it (`Element::take_focus`), then activates it (automatic activation: a
/// tab is selected, a radio checked; a toolbar's items do nothing). The
/// keys are bindings of each item (`Element::on_key`): Left / Right are
/// `directed`, so they trade places in a right-to-left layout; disabled
/// items are skipped; the ends wrap unless `wrap` is off. A text field
/// a slider inside a toolbar is no item, so its arrow keys stay its own.
/// The items are in the host tree's order (`ContextBook::rank`, re-sorted
/// each settle), as group members are.

///|
/// Which arrow keys move between a group's items.
#derive(Eq, Debug)
pub(all) enum RovingKeys {
  /// Left / Up the previous item, Right / Down the next: a tab list or a
  /// toggle group laid out by the app, a radio group.
  Both
  /// Left / Right only (a toolbar row): Up / Down stay the items' own (a
  /// menu's trigger opens with Down).
  Horizontal
  /// Up / Down only (a column).
  Vertical
}

///|
priv enum RovingStep {
  Previous
  Next
  First
  Last
}

///|
priv struct RovingItem {
  key : Int32
  el : Element
  /// Host id of the item instance's root (document order).
  root : () -> Int32
  /// Selected / checked / pressed: where Tab enters (unless `remember`).
  current : () -> Bool
  disabled : () -> Bool
  /// Whether it is the stop: what its `focusable` reads.
  is_stop : @reactive.Signal[Bool]
  /// What moving the focus to it does besides.
  activate : () -> Unit
}

///|
/// A group of items with one stop of the keyboard focus (see above).
pub struct Roving {
  priv graph : @reactive.Graph
  priv contexts : ContextBook
  priv items : Array[RovingItem]
  /// Bumped as items come, go and move.
  priv changed : @reactive.Signal[Int32]
  /// The item the keyboard focus is on, or a key just moved it to (0: none).
  priv focus : @reactive.Signal[Int32]
  /// The item the keyboard focus was on last (0: none).
  priv last : @reactive.Signal[Int32]
  priv keys : () -> RovingKeys
  priv home_end : Bool
  priv remember : Bool
  priv wrap : () -> Bool
  priv mut next_key : Int32
  priv mut live : Bool
}

///|
/// A group under the running owner (the group instance's view): `keys`
/// says which arrows move, `home_end` whether Home / End go to the ends,
/// `remember` whether Tab comes back to the item the focus last left (a
/// toolbar) instead of the current one, `wrap` whether the arrows go round
/// the ends.
pub fn Roving::new(
  cx : Scope,
  keys~ : () -> RovingKeys = () => Both,
  home_end~ : Bool = true,
  remember~ : Bool = false,
  wrap~ : () -> Bool = () => true,
) -> Roving {
  let g = cx.graph
  let r : Roving = {
    graph: g,
    contexts: cx.groups.contexts,
    items: [],
    changed: g.signal(0),
    focus: g.signal(0),
    last: g.signal(0),
    keys,
    home_end,
    remember,
    wrap,
    next_key: 0,
    live: true,
  }
  let stop = g.memo(() => r.stop_now())
  // Tells the item that stops being the stop and the one that becomes it.
  let shown : Ref[Int32] = { val: 0, }
  ignore(
    g.render_effect(() => {
      let next = stop.get()
      g.untrack(() => {
        let prev = shown.val
        shown.val = next
        for i in r.items.copy() {
          if i.key == next {
            ignore(i.is_stop.try_set(true))
          } else if i.key == prev {
            ignore(i.is_stop.try_set(false))
          }
        }
      })
    }),
  )
  r.contexts.on_settle(g, () => if r.sort() { r.bump() })
  g.on_cleanup(() => r.live = false)
  r
}

///|
fn Roving::bump(self : Roving) -> Unit {
  match self.changed.try_get() {
    Some(n) => ignore(self.changed.try_set(n + 1))
    None => ()
  }
}

///|
/// The stop's key (tracked; 0 when every item is disabled or none joined).
fn Roving::stop_now(self : Roving) -> Int32 {
  ignore(self.changed.get())
  let enabled = (key : Int32) => {
    key > 0 && self.items.iter().any(i => i.key == key && !(i.disabled)())
  }
  let f = self.focus.get()
  if enabled(f) {
    return f
  }
  if self.remember {
    let l = self.last.get()
    if enabled(l) {
      return l
    }
  } else {
    for i in self.items {
      if (i.current)() && !(i.disabled)() {
        return i.key
      }
    }
  }
  for i in self.items {
    if !(i.disabled)() {
      return i.key
    }
  }
  0
}

///|
/// Puts the items in document order; whether it changed.
fn Roving::sort(self : Roving) -> Bool {
  let rank = (i : RovingItem) => {
    let r = (i.root)()
    match (if r > 0 { self.contexts.rank(r) } else { None }) {
      Some(n) => n
      None => 0x3fffffff
    }
  }
  let before = self.items.map(i => i.key)
  self.items.sort_by((a, b) => {
    let ra = rank(a)
    let rb = rank(b)
    if ra != rb {
      ra.compare(rb)
    } else {
      a.key.compare(b.key)
    }
  })
  let mut changed = false
  for n, k in before {
    if self.items[n].key != k {
      changed = true
      break
    }
  }
  changed
}

///|
fn Roving::add(self : Roving, item : RovingItem) -> Unit {
  self.items.push(item)
  ignore(self.sort())
  self.bump()
}

///|
fn Roving::remove(self : Roving, key : Int32) -> Unit {
  for n = self.items.length() - 1; n >= 0; n = n - 1 {
    if self.items[n].key == key {
      // No stop of this group any more (it may join another, whose stop
      // effect says whether it is that one's).
      ignore(self.items[n].is_stop.try_set(false))
      ignore(self.items.remove(n))
      break
    }
  }
  // The group may be ending too: its signals may be gone.
  if self.focus.try_get() == Some(key) {
    ignore(self.focus.try_set(0))
  }
  self.bump()
}

///|
/// Whether keystroke `name` (`"left"`, `"home"`, …) moves in this group now.
fn Roving::binds(self : Roving, name : String) -> Bool {
  if !self.live {
    return false
  }
  match name {
    "home" | "end" => self.home_end
    "left" | "right" => (self.keys)() != Vertical
    "up" | "down" => (self.keys)() != Horizontal
    _ => false
  }
}

///|
/// Moves the focus by `step`, past disabled items, around the ends while
/// `wrap` holds, and activates the item it reaches.
fn Roving::step(self : Roving, step : RovingStep) -> Unit {
  let enabled = self.items.filter(i => !(i.disabled)())
  let n = enabled.length()
  if n == 0 {
    return
  }
  let focus = self.focus.peek()
  let mut from = -1
  for at, i in enabled {
    if i.key == focus {
      from = at
      break
    }
  }
  let wrap = (self.wrap)()
  let to = match (step, from) {
    (First, _) | (Next, -1) => 0
    (Last, _) | (Previous, -1) => n - 1
    (Next, at) => if at + 1 < n { at + 1 } else if wrap { 0 } else { at }
    (Previous, at) => if at > 0 { at - 1 } else if wrap { n - 1 } else { at }
  }
  if to == from {
    return
  }
  let item = enabled[to]
  // The stop first, so the item is focusable when the focus comes.
  self.graph.batch(() => {
    ignore(self.focus.set(item.key))
    ignore(self.last.set(item.key))
  })
  item.el.take_focus()
  (item.activate)()
}

///|
/// The item `key` took the keyboard focus.
fn Roving::focused(self : Roving, key : Int32) -> Unit {
  self.graph.batch(() => {
    ignore(self.focus.try_set(key))
    ignore(self.last.try_set(key))
  })
}

///|
/// The item `key` left the keyboard focus (unless a key already moved it
/// to another item).
fn Roving::blurred(self : Roving, key : Int32) -> Unit {
  if self.focus.try_get() == Some(key) {
    ignore(self.focus.try_set(0))
  }
}

///|
/// The root element `el` of this instance is an item of the group
/// `group()` names (tracked: it follows when the instance moves under
/// another group, and stays a stop of its own outside one): `focusable`
/// only while it is the group's stop (outside one, while enabled),
/// reporting the focus to the group,
/// with the group's arrow keys bound on it. `current`: where Tab enters a
/// group that does not remember; `activate`: what the arrows reaching it
/// do besides moving the focus. Call it after the view's own `on_focus` /
/// `on_blur`.
pub fn Scope::rove(
  self : Scope,
  el : Element,
  group : () -> Roving?,
  current~ : () -> Bool = () => false,
  disabled~ : () -> Bool,
  activate~ : () -> Unit = () => (),
) -> Unit {
  let g = self.graph
  let is_stop = g.signal(false)
  let joined : Ref[(Roving, Int32)?] = { val: None, }
  ignore(
    g.render_effect(() => {
      match group() {
        Some(r) =>
          g.untrack(() => {
            r.next_key += 1
            let key = r.next_key
            r.add({
              key,
              el,
              root: () => self.root,
              current,
              disabled,
              is_stop,
              activate,
            })
            joined.val = Some((r, key))
            g.on_cleanup(() => {
              r.remove(key)
              match joined.val {
                Some((_, k)) if k == key => joined.val = None
                _ => ()
              }
            })
          })
        None => ()
      }
    }),
  )
  el.owns_focus = true
  ignore(
    el.focusable(() => {
      match group() {
        Some(_) => is_stop.get()
        None => !disabled()
      }
    }),
  )
  let own_focus = el.on_focus
  el.on_focus = Some(() => {
    match joined.val {
      Some((r, key)) => r.focused(key)
      None => ()
    }
    match own_focus {
      Some(f) => f()
      None => ()
    }
  })
  let own_blur = el.on_blur
  el.on_blur = Some(() => {
    match joined.val {
      Some((r, key)) => r.blurred(key)
      None => ()
    }
    match own_blur {
      Some(f) => f()
      None => ()
    }
  })
  for name in ["left", "right", "up", "down", "home", "end"] {
    let step : RovingStep = match name {
      "left" | "up" => Previous
      "right" | "down" => Next
      "home" => First
      _ => Last
    }
    ignore(
      el.on_key(
        name,
        () => {
          match joined.val {
            Some((r, _)) => r.step(step)
            None => ()
          }
        },
        directed=name == "left" || name == "right",
        active=() => {
          match joined.val {
            Some((r, _)) => r.binds(name)
            None => false
          }
        },
      ),
    )
  }
}

///|
/// Whether component root `id` decides its own stop of the keyboard focus
/// (`Element::owns_focus`, a roving item): the host applies its
/// `SetFocusable` and keeps the guest's `focusable` off it.
pub fn ComponentSurface::root_owns_focus(
  self : ComponentSurface,
  id : Int32,
) -> Bool {
  match self.nodes.get(id) {
    Some(inst) => inst.element.owns_focus
    None => false
  }
}
