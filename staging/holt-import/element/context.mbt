///|
/// Tree-scoped context between instances. Each
/// component instance runs under its own root owner, so the graph's own
/// context (`@reactive.ContextKey`) does not reach from one instance to
/// another. Here a provider is an instance (`Scope::provide`, a group's
/// `GroupBook::open_group`), and a consumer (`Scope::use_context`) takes the
/// value of the nearest providing instance above its root in the host tree.
/// The host installs its tree (`ComponentSurface::set_tree`) and reports
/// every insert, move and removal (`ComponentSurface::note_tree_change`)
/// the surface re-resolves every consumer before it hands out tree ops
/// (`ComponentSurface::take_ops`), and ranks the consumers' roots
/// document order (`ContextBook::rank`), which groups order their members
/// by. A part of an instance whose host parent is outside that instance (a
/// popup layer the host hangs off the window root) counts as a child of the
/// instance's root, so a menu item in a menu's popup still finds its menu.
/// With no tree installed (a surface driven without a host: typed tests)
/// a consumer takes the innermost live provider when it is made, as the
/// guest makes a parent's node before its children's.

///|
/// The host tree contexts resolve through: a node's parent (`0` for none:
/// detached, or the top) and its children in order.
pub(all) struct HostTree {
  parent : (Int32) -> Int32
  children : (Int32) -> Array[Int32]
}

///|
let next_tree_context : Ref[Int32] = { val: 0, }

///|
let next_tree_slot : Ref[Int32] = { val: 0, }

///|
/// A tree-scoped context key; its values are held per provider.
pub struct TreeContext[T] {
  priv id : Int32
  priv values : Map[Int32, T]
}

///|
pub fn[T] TreeContext::new() -> TreeContext[T] {
  next_tree_context.val += 1
  { id: next_tree_context.val, values: Map([]), }
}

///|
priv struct Provider {
  key : Int32
  slot : Int32
  /// Host id of the providing instance's root (or one of its parts), `0`
  /// before it is mounted.
  at : () -> Int32
}

///|
priv struct Consumer {
  key : Int32
  /// Host id of the consuming instance's root, `0` before it is mounted.
  root : () -> Int32
  /// Takes the provider slot found (`None`: no provider above).
  resolve : (Int32?) -> Unit
}

///|
/// The providers and consumers of one registry, and the host tree they
/// resolve through.
pub struct ContextBook {
  priv providers : Array[Provider]
  priv consumers : Array[Consumer]
  priv mut tree : HostTree?
  priv mut dirty : Bool
  /// Consumer root → its place in document order (last settle).
  priv ranks : Map[Int32, Int32]
  /// Run after each settle (a group re-sorts its members).
  priv settled : Array[() -> Unit]
}

///|
pub fn ContextBook::new() -> ContextBook {
  {
    providers: [],
    consumers: [],
    tree: None,
    dirty: false,
    ranks: Map([]),
    settled: [],
  }
}

///|
/// Resolves through `tree` from now on (every consumer at the next settle).
pub fn ContextBook::set_tree(self : ContextBook, tree : HostTree) -> Unit {
  self.tree = Some(tree)
  self.dirty = true
}

///|
/// The host tree changed (an insert, move or removal): consumers are
/// resolved again at the next settle. Nothing to do without consumers.
pub fn ContextBook::note_change(self : ContextBook) -> Unit {
  if self.consumers.length() > 0 {
    self.dirty = true
  }
}

///|
/// Whether a settle has work (a tree is installed and something changed).
pub fn ContextBook::is_dirty(self : ContextBook) -> Bool {
  self.dirty && self.tree is Some(_)
}

///|
/// Provides `value` for `key` from the instance at host node `at()`, under
/// the running owner; withdrawn when that owner is disposed.
pub fn[T] ContextBook::provide(
  self : ContextBook,
  graph : @reactive.Graph,
  key : TreeContext[T],
  value : T,
  at~ : () -> Int32,
) -> Unit {
  next_tree_slot.val += 1
  let slot = next_tree_slot.val
  key.values[slot] = value
  let p : Provider = { key: key.id, slot, at, }
  self.providers.push(p)
  self.note_change()
  graph.on_cleanup(() => {
    key.values.remove(slot)
    for i = self.providers.length() - 1; i >= 0; i = i - 1 {
      if physical_equal(self.providers[i], p) {
        ignore(self.providers.remove(i))
        break
      }
    }
    self.note_change()
  })
}

///|
/// The value of `key` the instance rooted at host node `root()` sees,
/// tracked: it follows when the instance moves under another provider.
/// Under the running owner.
pub fn[T] ContextBook::consume(
  self : ContextBook,
  graph : @reactive.Graph,
  key : TreeContext[T],
  root~ : () -> Int32,
) -> () -> T? {
  let first : Int32? = match self.tree {
    Some(_) => None
    None => {
      let mut found = None
      for i = self.providers.length() - 1; i >= 0; i = i - 1 {
        if self.providers[i].key == key.id {
          found = Some(self.providers[i].slot)
          break
        }
      }
      found
    }
  }
  let slot = graph.signal(first)
  let c : Consumer = {
    key: key.id,
    root,
    resolve: s => ignore(slot.try_set(s)),
  }
  self.consumers.push(c)
  self.dirty = true
  graph.on_cleanup(() => {
    for i = self.consumers.length() - 1; i >= 0; i = i - 1 {
      if physical_equal(self.consumers[i], c) {
        ignore(self.consumers.remove(i))
        break
      }
    }
  })
  () => {
    match slot.try_get() {
      Some(Some(s)) => key.values.get(s)
      _ => None
    }
  }
}

///|
/// Place of instance root `root` in document order among the consumers'
/// roots (last settle), `None` when it is not one or is detached.
pub fn ContextBook::rank(self : ContextBook, root : Int32) -> Int32? {
  self.ranks.get(root)
}

///|
/// Runs `f` after each settle, under the running owner (until it is
/// disposed).
pub fn ContextBook::on_settle(
  self : ContextBook,
  graph : @reactive.Graph,
  f : () -> Unit,
) -> Unit {
  self.settled.push(f)
  graph.on_cleanup(() => {
    for i = self.settled.length() - 1; i >= 0; i = i - 1 {
      if physical_equal(self.settled[i], f) {
        ignore(self.settled.remove(i))
        break
      }
    }
  })
}

///|
/// Lexicographic order of two tree paths (a prefix comes first).
fn path_compare(a : Array[Int32], b : Array[Int32]) -> Int32 {
  let n = if a.length() < b.length() { a.length() } else { b.length() }
  for i in 0..<n {
    if a[i] != b[i] {
      return a[i].compare(b[i])
    }
  }
  a.length().compare(b.length())
}

///|
/// Resolves every consumer through the host tree and ranks their roots,
/// when something changed. `part_owner(id)` is the root of the instance
/// part `id` belongs to (`0` when `id` is not a part). Whether it ran.
pub fn ContextBook::settle(
  self : ContextBook,
  part_owner : (Int32) -> Int32,
) -> Bool {
  guard self.dirty && self.tree is Some(tree) else { return false }
  self.dirty = false
  // The logical parent: the host parent, except for a part hung outside
  // its instance (a popup layer), which belongs under the instance root.
  let up = (n : Int32) => {
    let p = (tree.parent)(n)
    let r = part_owner(n)
    if r > 0 && p != r && part_owner(p) != r {
      r
    } else {
      p
    }
  }
  let at_root : Map[Int32, Array[Provider]] = Map([])
  for p in self.providers {
    let id = (p.at)()
    if id <= 0 {
      continue
    }
    let owner = part_owner(id)
    let r = if owner > 0 { owner } else { id }
    match at_root.get(r) {
      Some(list) => list.push(p)
      None => at_root[r] = [p]
    }
  }
  let consumers = self.consumers.copy()
  for c in consumers {
    let start = (c.root)()
    let mut found : Int32? = None
    if start > 0 {
      let mut n = up(start)
      let mut steps = 0
      while n > 0 && found is None && steps < 100000 {
        match at_root.get(n) {
          Some(list) =>
            for i = list.length() - 1; i >= 0; i = i - 1 {
              if list[i].key == c.key {
                found = Some(list[i].slot)
                break
              }
            }
          None => ()
        }
        n = up(n)
        steps += 1
      }
    }
    (c.resolve)(found)
  }
  // Document order of the consumers' roots: the path of child indexes
  // from the top (a popup layer sorts after its instance's own children).
  let keyed : Array[(Int32, Array[Int32])] = []
  for c in self.consumers {
    let r = (c.root)()
    if r <= 0 {
      continue
    }
    let path : Array[Int32] = []
    let mut n = r
    let mut steps = 0
    while steps < 100000 {
      let p = up(n)
      if p <= 0 {
        break
      }
      let at = if p == (tree.parent)(n) {
        match (tree.children)(p).search(n) {
          Some(i) => i
          None => 0
        }
      } else {
        0x3fffffff
      }
      path.push(at)
      n = p
      steps += 1
    }
    path.rev_in_place()
    keyed.push((r, path))
  }
  keyed.sort_by((a, b) => path_compare(a.1, b.1))
  self.ranks.clear()
  for i, k in keyed {
    self.ranks[k.0] = i
  }
  for f in self.settled.copy() {
    f()
  }
  true
}

///|
/// Provides `value` for `key` to the instances inside this one in the host
/// tree, for this instance's life.
pub fn[T] Scope::provide(self : Scope, key : TreeContext[T], value : T) -> Unit {
  self.groups.contexts.provide(self.graph, key, value, at=() => self.root)
}

///|
/// The value of `key` from the nearest instance above this one in the host
/// tree that provides it, tracked: it follows
/// when this instance moves.
pub fn[T] Scope::use_context(self : Scope, key : TreeContext[T]) -> () -> T? {
  self.groups.contexts.consume(self.graph, key, root=() => self.root)
}

///|
/// Host id of this instance's root (`0` before it is mounted).
pub fn Scope::root_id(self : Scope) -> Int32 {
  self.root
}
