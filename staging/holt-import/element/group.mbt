///|
/// Cross-instance groups, on the tree-scoped context (`context.mbt`). A group
/// instance opens a group while its view runs and provides it from its
/// root; an item instance looks up the nearest group of its kind above its
/// root in the host tree (`Scope::use_group`) and joins it
/// (`Scope::join_group`), again whenever it moves under another one. The
/// members are kept in document order (the host tree's, re-sorted after
/// each insert, move or removal). The group holds the shown value (a
/// signal its items' bindings read), so selection follows natively with no
/// guest round trip; the value the app is asked to take is routed to the
/// group's root through the book's outbox.

///|
#derive(Eq, Debug)
pub(all) enum GroupKind {
  /// `Tabs` / `Tab`: one value, the selected tab.
  Tabs
  /// `Accordion` / `AccordionItem`: the open items' values.
  Accordion
  /// `Menu` / `MenuItem`: no value; items are chosen.
  Menu
  /// `RadioGroup` / `Radio`: one value, the checked radio.
  Radiogroup
  /// `ToggleGroup` / `Toggle`: the pressed toggles' values (often several).
  Togglegroup
}

///|
/// One item of a group, in document order (join order for an item with no
/// host root).
pub struct GroupMember {
  value : () -> String
  disabled : () -> Bool
  /// What it is called (an option's title: the select's shown value,
  /// typeahead), `""` when unset.
  label : () -> String
  /// Chosen by the keys (a menu item reports `select` on its own root).
  activate : () -> Unit
  /// Hover or ArrowRight opens a nested menu; it is not chosen.
  opens_submenu : Bool
  mut live : Bool
  /// Host id of the item instance's root (`0`: none known).
  priv root : () -> Int32
  /// Join order: ties in document order keep it.
  priv seq : Int32
}

///|
/// One live group (a `Tabs` or an `Accordion` instance).
pub struct Group {
  kind : GroupKind
  /// Host id of the group's root, once mounted.
  root : ElementRef
  /// The shown value: the app's `value` when it sets one, else the group's own.
  shown : () -> Array[String]
  /// The group's own value (uncontrolled), seeded from `default_value`.
  own : @reactive.Signal[Array[String]]
  /// Whether the app controls the value (`value` set).
  controlled : () -> Bool
  /// Several items open at once (Accordion `multiple`).
  multiple : () -> Bool
  disabled : () -> Bool
  members : Array[GroupMember]
  mut live : Bool
  /// The member the keys are on (listbox / menu; `""`: none).
  highlight : @reactive.Signal[String]
  /// The member whose row the popup's scroll part scrolls to (`""`: none):
  /// set by keyboard moves (`Group::highlight_by_key`), cleared by the row
  /// that revealed itself (`Group::reveal_row`).
  reveal : @reactive.Signal[String]
  /// Open submenu key at this level (`""`: none). Desktop Submenu only.
  open_sub : @reactive.Signal[String]
  /// Whether the group's popup is open (listbox / menu), tracked.
  mut is_open : () -> Bool
  /// An item was chosen (listbox / menu): the group closes, reports it.
  mut choose : (String) -> Unit
  /// Bumped when a member joins or leaves (a select's shown label).
  version : @reactive.Signal[Int32]
  priv book : GroupBook
}

///|
/// The registry's open groups and the events routed to group roots.
pub struct GroupBook {
  priv open : Array[Group]
  /// `(root id, event)` the group asked the app for (a Tab press selecting
  /// another tab reports `change` on its `Tabs`). The host delivers them to
  /// the root like the root's own events.
  priv outbox : Array[(Int32, EmittedEvent)]
  /// The registry's tree-scoped contexts (groups are provided there).
  contexts : ContextBook
  priv mut next_key : Int32
  priv mut next_seq : Int32
}

///|
pub fn GroupBook::new() -> GroupBook {
  {
    open: [],
    outbox: [],
    contexts: ContextBook::new(),
    next_key: 0,
    next_seq: 0,
  }
}

///|
let tabs_context : TreeContext[Group] = TreeContext::new()

///|
let accordion_context : TreeContext[Group] = TreeContext::new()

///|
let menu_context : TreeContext[Group] = TreeContext::new()

///|
let radiogroup_context : TreeContext[Group] = TreeContext::new()

///|
let togglegroup_context : TreeContext[Group] = TreeContext::new()

///|
/// The tree-scoped context groups of `kind` are provided under.
pub fn group_context(kind : GroupKind) -> TreeContext[Group] {
  match kind {
    Tabs => tabs_context
    Accordion => accordion_context
    Menu => menu_context
    Radiogroup => radiogroup_context
    Togglegroup => togglegroup_context
  }
}

///|
/// Opens a group under the running owner; it closes when that owner is
/// disposed (the instance is destroyed).
pub fn GroupBook::open_group(
  self : GroupBook,
  graph : @reactive.Graph,
  kind : GroupKind,
  root~ : ElementRef,
  value~ : () -> Array[String]?,
  default_value~ : Array[String],
  multiple~ : () -> Bool,
  disabled~ : () -> Bool,
) -> Group {
  let own = graph.signal(default_value)
  let group : Group = {
    kind,
    root,
    shown: () => {
      match value() {
        Some(v) => v
        None => own.get()
      }
    },
    own,
    controlled: () => value() is Some(_),
    multiple,
    disabled,
    members: [],
    live: true,
    highlight: graph.signal(""),
    reveal: graph.signal(""),
    open_sub: graph.signal(""),
    is_open: () => false,
    choose: _ => (),
    version: graph.signal(0),
    book: self,
  }
  self.open.push(group)
  self.contexts.provide(graph, group_context(kind), group, at=() => {
    if root.is_mounted() {
      root.id()
    } else {
      0
    }
  })
  self.contexts.on_settle(graph, () => ignore(group.sort_members()))
  graph.on_cleanup(() => {
    group.live = false
    for i = self.open.length() - 1; i >= 0; i = i - 1 {
      if physical_equal(self.open[i], group) {
        ignore(self.open.remove(i))
        break
      }
    }
  })
  group
}

///|
/// The innermost live group of `kind` by creation order, fixed when asked
/// (an item that joins with `Group::join`). `Scope::use_group` follows the
/// host tree instead.
pub fn GroupBook::current(self : GroupBook, kind : GroupKind) -> Group? {
  for i = self.open.length() - 1; i >= 0; i = i - 1 {
    let g = self.open[i]
    if g.kind == kind && g.live {
      return Some(g)
    }
  }
  None
}

///|
/// Takes the events routed to group roots since the last call.
pub fn GroupBook::take_routed(self : GroupBook) -> Array[(Int32, EmittedEvent)] {
  let out = self.outbox.copy()
  self.outbox.clear()
  out
}

///|
/// A key for a member that has no `value` of its own (a menu item),
/// unique in the book, so it stays unique in any group the item moves to.
pub fn GroupBook::fresh_key(self : GroupBook) -> String {
  self.next_key += 1
  "#\{self.next_key}"
}

///|
/// `GroupBook::fresh_key` of the group's book.
pub fn Group::fresh_key(self : Group) -> String {
  self.book.fresh_key()
}

///|
/// Reports `ev` on the group's root (routed like `request`'s `change`).
pub fn Group::route(self : Group, ev : EmittedEvent) -> Unit {
  if self.live && self.root.is_mounted() {
    self.book.outbox.push((self.root.id(), ev))
  }
}

///|
/// Joins `self` under the running owner; leaves when that owner is disposed.
/// `root`: host id of the item's root, which places it in document order
/// (`0`: join order).
pub fn Group::join(
  self : Group,
  graph : @reactive.Graph,
  value~ : () -> String,
  disabled~ : () -> Bool,
  label~ : () -> String = () => "",
  activate~ : () -> Unit = () => (),
  opens_submenu~ : Bool = false,
  root~ : () -> Int32 = () => 0,
) -> GroupMember {
  self.book.next_seq += 1
  let m : GroupMember = {
    value,
    disabled,
    label,
    activate,
    opens_submenu,
    live: true,
    root,
    seq: self.book.next_seq,
  }
  self.members.push(m)
  ignore(self.sort_members(notify=false))
  ignore(self.version.update(n => n + 1))
  graph.on_cleanup(() => {
    m.live = false
    for i = self.members.length() - 1; i >= 0; i = i - 1 {
      if physical_equal(self.members[i], m) {
        ignore(self.members.remove(i))
        break
      }
    }
    ignore(self.version.try_set(self.version.peek() + 1))
  })
  m
}

///|
/// Puts the members in document order (their roots' ranks in the book's
/// last settle; join order among those with no rank). Whether the order
/// changed; `notify` bumps `version` then.
pub fn Group::sort_members(self : Group, notify~ : Bool = true) -> Bool {
  let contexts = self.book.contexts
  let rank = (m : GroupMember) => {
    let r = (m.root)()
    if r <= 0 {
      0x3fffffff
    } else {
      match contexts.rank(r) {
        Some(n) => n
        None => 0x3fffffff
      }
    }
  }
  let before = self.members.copy()
  self.members.sort_by((a, b) => {
    let ra = rank(a)
    let rb = rank(b)
    if ra != rb {
      ra.compare(rb)
    } else {
      a.seq.compare(b.seq)
    }
  })
  let mut changed = false
  for i, m in before {
    if !physical_equal(m, self.members[i]) {
      changed = true
      break
    }
  }
  if changed && notify && self.live {
    ignore(self.version.try_set(self.version.peek() + 1))
  }
  changed
}

///|
/// The live member whose value is `value` (tracks joins and leaves).
pub fn Group::find_member(self : Group, value : String) -> GroupMember? {
  ignore(self.version.get())
  for m in self.members {
    if m.live && (m.value)() == value {
      return Some(m)
    }
  }
  None
}

///|
/// The nearest group of `kind` above this instance in the host tree
/// (tracked: it follows when the instance moves; `context.mbt`).
pub fn Scope::use_group(self : Scope, kind : GroupKind) -> () -> Group? {
  self.use_context(group_context(kind))
}

///|
/// Joins the group `group()` names (`Scope::use_group`) for this
/// instance's life, leaving the previous one whenever it changes; ordered
/// by this instance's root in the host tree.
pub fn Scope::join_group(
  self : Scope,
  group : () -> Group?,
  value~ : () -> String,
  disabled~ : () -> Bool,
  label~ : () -> String = () => "",
  activate~ : () -> Unit = () => (),
  opens_submenu~ : Bool = false,
) -> Unit {
  let graph = self.graph
  ignore(
    graph.render_effect(() => {
      match group() {
        Some(g) =>
          graph.untrack(() => {
            ignore(
              g.join(
                graph,
                value~,
                disabled~,
                label~,
                activate~,
                opens_submenu~,
                root=() => self.root,
              ),
            )
          })
        None => ()
      }
    }),
  )
}

///|
/// Reports `ev` on host node `root` (another instance's root: a menu item
/// reporting `select`), delivered like the group root's routed events.
pub fn Group::route_to(self : Group, root : Int32, ev : EmittedEvent) -> Unit {
  if self.live && root > 0 {
    self.book.outbox.push((root, ev))
  }
}

///|
/// Whether `value` is in the shown value (tracked).
pub fn Group::has(self : Group, value : String) -> Bool {
  (self.shown)().contains(value)
}

///|
/// The shown value. Listeners run untracked, so this does not subscribe there.
pub fn Group::peek(self : Group) -> Array[String] {
  (self.shown)()
}

///|
/// The group asks for `next`: its own value follows when the app does not
/// control it, and `change` (the values, comma-joined) is reported to the
/// app. `routed`: the request came from an item, so the event goes to the
/// group's root through the outbox; else the group's own scope `cx` emits
/// it (its root handled the input).
pub fn Group::request(self : Group, next : Array[String], cx~ : Scope?) -> Unit {
  if !self.live {
    return
  }
  if !(self.controlled)() {
    ignore(self.own.set(next))
  }
  let ev = EmittedEvent::named_string("change", join_values(next))
  match cx {
    Some(scope) => scope.emit_event(ev)
    None =>
      if self.root.is_mounted() {
        self.book.outbox.push((self.root.id(), ev))
      }
  }
}

///|
/// The live, enabled members' values, in order.
pub fn Group::enabled_values(self : Group) -> Array[String] {
  let out = []
  for m in self.members {
    if m.live && !(m.disabled)() {
      out.push((m.value)())
    }
  }
  out
}

///|
/// Roving step (WAI-ARIA tab list / toolbar): the value `key` moves to from
/// `current`, around the ends, past disabled members. `None` for other keys
/// or with no enabled member.
pub fn Group::step(self : Group, current : String?, key : String) -> String? {
  let values = self.enabled_values()
  let n = values.length()
  if n == 0 {
    return None
  }
  let at = match current {
    Some(c) =>
      match values.search(c) {
        Some(i) => i
        None => -1
      }
    None => -1
  }
  match key {
    "Home" => Some(values[0])
    "End" => Some(values[n - 1])
    "ArrowRight" | "ArrowDown" =>
      Some(if at < 0 { values[0] } else { values[(at + 1) % n] })
    "ArrowLeft" | "ArrowUp" =>
      Some(if at < 0 { values[n - 1] } else { values[(at + n - 1) % n] })
    _ => None
  }
}

///|
/// `["a", "b"]` → `"a,b"`.
pub fn join_values(values : Array[String]) -> String {
  let out = StringBuilder()
  for i, v in values {
    if i > 0 {
      out.write_char(',')
    }
    out.write_string(v)
  }
  out.to_string()
}

///|
/// `"a, b"` → `["a", "b"]` (blank entries dropped, spaces trimmed).
pub fn split_values(text : String) -> Array[String] {
  let out = []
  let cur = StringBuilder()
  let flush = () => {
    let s = cur.to_string().trim(chars=" ").to_owned()
    if s.length() > 0 {
      out.push(s)
    }
    cur.reset()
  }
  for c in text {
    if c == ',' {
      flush()
    } else {
      cur.write_char(c)
    }
  }
  flush()
  out
}

///|
/// Highlights member `value` from the keyboard: its row is revealed in the
/// popup's scroll part (`Group::reveal_row`).
pub fn Group::highlight_by_key(self : Group, value : String) -> Unit {
  ignore(self.highlight.set(value))
  if value.length() > 0 {
    ignore(self.reveal.set(value))
  }
}

///|
/// Member `value`'s row `row` scrolls into view whenever the keyboard
/// highlights it (`highlight_by_key`), under the running owner.
pub fn Group::reveal_row(
  self : Group,
  graph : @reactive.Graph,
  value : () -> String,
  row : Element,
) -> Unit {
  ignore(
    graph.render_effect(() => {
      let want = self.reveal.get()
      if want.length() > 0 && want == value() {
        graph.untrack(() => {
          ignore(self.reveal.set(""))
          row.reveal()
        })
      }
    }),
  )
}
