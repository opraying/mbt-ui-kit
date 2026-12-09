///|
/// `Tree`: items that hold items, expanded and collapsed, one of them
/// selected, with no look of its own.
/// - **The model** (pure, tested on its own): the app's `items` flattened
/// once per change of them, depth first (`TreeFlat`: each node's parent
/// depth and the end of its subtree), the expanded nodes (`TreeOpen`: the
/// folders among the expanded ids), and the rows the expanded items show
/// (`TreeShown`: the nodes in order, a collapsed item's subtree skipped).
/// The moves of the selection between the enabled rows
/// (`TreeShown::step`) and typeahead (`TreeShown::find_typed`) look rows
/// up by bisection.
/// - **The view**: the rows in a scroll view in the tree's root (only the
/// rows shown exist: the children of a collapsed item are never made). A
/// row's look is the app's `item_class`; its states are its classes'
/// (`selected:`, `expanded:`, `disabled:`, `focus:` for the keys' row
/// while the tree has the keyboard focus). A row shows its label after an
/// indent of its depth.
/// - **Its cost**: a move of the selection notifies the rows whose nodes
/// share one of `TREE_LIT` signals with the node it leaves or reaches
/// expanding or collapsing makes the rows of the subtree that comes into
/// view, and the rows after it keep their cells (keyed by id).
/// The root is one stop of the keyboard focus, the tree for screen readers.
/// The keys act on one row, the cursor: the selected row, else the row
/// the collapsed item the selection is hidden under, else (nothing
/// selected) the first enabled row, where Down starts. Up and Down move the
/// selection between the rows shown (past disabled items, around the
/// ends), Right expands a folder and then moves to its first enabled child
/// Left collapses it and then moves to its parent, Home and End go to the
/// first and last row, Return and Space expand or collapse a folder, Return
/// acts on a leaf (`action`), and letters and digits select by typeahead. A
/// press on a row selects it and expands or collapses a folder; a double
/// press acts on the item.

///|
/// An item of a `Tree`, with the items under it.
#derive(Eq, Debug)
pub(all) struct TreeItem {
  /// What identifies it in `expanded`, `selected` and the events: unique in
  /// the tree, never its label.
  id : String
  /// What its row shows, what screen readers say, what typeahead matches.
  label : String
  /// The items under it, in order: with any, it is a folder.
  children : Array[TreeItem]
  /// The keys pass over it, presses do nothing, `disabled:` styles apply.
  /// Its children stay as `expanded` says.
  disabled : Bool
}

///|
pub fn TreeItem::new(id : String, label : String) -> TreeItem {
  { id, label, children: [], disabled: false, }
}

///|
/// Adds `child` under it.
pub fn TreeItem::child(self : TreeItem, child : TreeItem) -> TreeItem {
  { ..self, children: [..self.children, child], }
}

///|
/// Whether the user can act on it.
pub fn TreeItem::disabled(self : TreeItem, disabled : Bool) -> TreeItem {
  { ..self, disabled, }
}

///|
const TREE_ITEMS_TS : String = "TreeItem[]"

///|
/// `TreeItem`, declared once in the generated declarations
/// (`component_ts_types`): it refers to itself.
const TREE_ITEM_TS_DECL : String = "export type TreeItem = { id: string; label: string; children?: TreeItem[]; disabled?: boolean };"

///|
/// What the app's `render_item` gets of a row:
/// the item, its depth (the row indents by it), and the row's state.
const TREE_ENTRY_TS_DECL : String = "export type TreeEntry = { id: string; label: string; depth: number; folder: boolean; disabled: boolean; expanded: boolean; selected: boolean; highlighted: boolean };"

///|
/// The items the guest passes.
pub fn TreeItem::list_of_json(j : Json) -> Result[Array[TreeItem], String] {
  guard j is Array(list) else { return Err("expected an array of items") }
  let out = []
  for j in list {
    guard j is Object(o) else { return Err("expected `{ id, label }`") }
    guard o.get("id") is Some(String(id)) else {
      return Err("an item without a string `id`")
    }
    guard o.get("label") is Some(String(label)) else {
      return Err("item `\{id}` without a string `label`")
    }
    let children = match o.get("children") {
      Some(Array(_) as cs) =>
        match TreeItem::list_of_json(cs) {
          Ok(cs) => cs
          Err(e) => return Err(e)
        }
      _ => []
    }
    out.push({ id, label, children, disabled: o.get("disabled") is Some(True), })
  }
  Ok(out)
}

///|
/// A node of the flattened items.
#derive(Eq, Debug)
pub struct TreeNode {
  id : String
  label : String
  /// Its parent's node, `-1` at the top.
  parent : Int32
  /// 0 at the top, 1 under a top item, ...
  depth : Int32
  /// The node past its subtree.
  end : Int32
  disabled : Bool
}

///|
/// The items, depth first, made once per change of them.
pub struct TreeFlat {
  nodes : Array[TreeNode]
  /// Each id's node (the first of an id given twice).
  index : Map[String, Int32]
}

///|
pub fn TreeFlat::new(items : Array[TreeItem]) -> TreeFlat {
  let flat : TreeFlat = { nodes: [], index: Map([]), }
  flat.push(items, -1, 0)
  flat
}

///|
fn TreeFlat::push(
  self : TreeFlat,
  items : Array[TreeItem],
  parent : Int32,
  depth : Int32,
) -> Unit {
  for item in items {
    let at = self.nodes.length()
    self.nodes.push({
      id: item.id,
      label: item.label,
      parent,
      depth,
      end: at + 1,
      disabled: item.disabled,
    })
    if !self.index.contains(item.id) {
      self.index[item.id] = at
    }
    self.push(item.children, at, depth + 1)
    self.nodes[at] = { ..self.nodes[at], end: self.nodes.length(), }
  }
}

///|
/// The node of `id`.
pub fn TreeFlat::find(self : TreeFlat, id : String) -> Int32? {
  self.index.get(id)
}

///|
pub fn TreeFlat::parent(self : TreeFlat, node : Int32) -> Int32? {
  match self.nodes.get(node) {
    Some(n) if n.parent >= 0 => Some(n.parent)
    _ => None
  }
}

///|
/// Whether `node` has children.
pub fn TreeFlat::folder(self : TreeFlat, node : Int32) -> Bool {
  match self.nodes.get(node) {
    Some(n) => n.end > node + 1
    None => false
  }
}

///|
pub fn TreeFlat::enabled(self : TreeFlat, node : Int32) -> Bool {
  match self.nodes.get(node) {
    Some(n) => !n.disabled
    None => false
  }
}

///|
pub fn TreeFlat::id(self : TreeFlat, node : Int32) -> String? {
  self.nodes.get(node).map(n => n.id)
}

///|
/// The ancestors of `node`, the nearest first.
pub fn TreeFlat::ancestors(self : TreeFlat, node : Int32) -> Array[Int32] {
  let out = []
  let mut at = self.parent(node)
  while at is Some(p) {
    out.push(p)
    at = self.parent(p)
  }
  out
}

///|
/// The children of `node`, in order.
pub fn TreeFlat::children(self : TreeFlat, node : Int32) -> Array[Int32] {
  let out = []
  guard self.nodes.get(node) is Some(n) else { return out }
  let mut c = node + 1
  while c < n.end {
    out.push(c)
    c = self.nodes[c].end
  }
  out
}

///|
/// Which nodes are expanded: the folders of `ids`.
pub fn TreeFlat::open(self : TreeFlat, ids : Array[String]) -> TreeOpen {
  let nodes = []
  for id in ids {
    match self.find(id) {
      Some(n) if self.folder(n) => nodes.push(n)
      _ => ()
    }
  }
  nodes.sort()
  nodes.dedup()
  { nodes, }
}

///|
/// The expanded nodes, in order.
#derive(Eq, Debug)
pub struct TreeOpen {
  nodes : Array[Int32]
}

///|
pub fn TreeOpen::contains(self : TreeOpen, node : Int32) -> Bool {
  self.nodes.binary_search(node) is Ok(_)
}

///|
/// The rows the items show: every top item, and the children of each
/// expanded item that shows.
#derive(Eq, Debug)
pub struct TreeShown {
  /// The nodes shown, in order (increasing).
  rows : Array[Int32]
}

///|
/// A move of the selection.
#derive(Eq, Debug)
pub(all) enum TreeStep {
  /// The next enabled row, the first after the last.
  Next
  /// The previous enabled row, the last before the first.
  Previous
  First
  Last
}

///|
/// The rows of `flat` with the nodes `open` says are expanded, a collapsed
/// subtree skipped whole.
pub fn TreeShown::new(flat : TreeFlat, open : TreeOpen) -> TreeShown {
  let rows = []
  let mut k = 0
  let mut at = 0
  while at < flat.nodes.length() {
    rows.push(at)
    while k < open.nodes.length() && open.nodes[k] < at {
      k += 1
    }
    at = if k < open.nodes.length() && open.nodes[k] == at {
      at + 1
    } else {
      flat.nodes[at].end
    }
  }
  { rows, }
}

///|
/// The row of `node`, if it shows.
pub fn TreeShown::row_of(self : TreeShown, node : Int32) -> Int32? {
  match self.rows.binary_search(node) {
    Ok(r) => Some(r)
    Err(_) => None
  }
}

///|
/// The row of `node`, else of its nearest ancestor that shows.
fn TreeShown::row_near(
  self : TreeShown,
  flat : TreeFlat,
  node : Int32,
) -> Int32? {
  match self.row_of(node) {
    Some(r) => Some(r)
    None => {
      for a in flat.ancestors(node) {
        if self.row_of(a) is Some(r) {
          return Some(r)
        }
      }
      None
    }
  }
}

///|
/// Where the selection goes from node `from` (from its row, or its nearest
/// ancestor's when it does not show) by `by`, among the enabled rows.
pub fn TreeShown::step(
  self : TreeShown,
  flat : TreeFlat,
  from : Int32?,
  by : TreeStep,
) -> Int32? {
  let count = self.rows.length()
  let enabled = (r : Int32) => flat.enabled(self.rows[r])
  let at = match from {
    Some(f) => self.row_near(flat, f)
    None => None
  }
  let row : Int32? = match (by, at) {
    (First, _) | (Next, None) =>
      for r = 0; r < count; r = r + 1 {
        if enabled(r) {
          break Some(r)
        }
      } nobreak {
        None
      }
    (Last, _) | (Previous, None) =>
      for r = count - 1; r >= 0; r = r - 1 {
        if enabled(r) {
          break Some(r)
        }
      } nobreak {
        None
      }
    (Next, Some(r)) =>
      for k = 1; k <= count; k = k + 1 {
        if enabled((r + k) % count) {
          break Some((r + k) % count)
        }
      } nobreak {
        None
      }
    (Previous, Some(r)) =>
      for k = 1; k <= count; k = k + 1 {
        if enabled((r + count - k) % count) {
          break Some((r + count - k) % count)
        }
      } nobreak {
        None
      }
  }
  row.map(r => self.rows[r])
}

///|
/// The enabled node `typed` (in lower case) jumps to from `from`: the first
/// one, going on from it and around, whose label starts with it. The same
/// character typed again moves on to the next label starting with it; more
/// characters keep the node while it still matches.
pub fn TreeShown::find_typed(
  self : TreeShown,
  flat : TreeFlat,
  from : Int32?,
  typed : String,
) -> Int32? {
  let chars = typed.to_array()
  guard chars.get(0) is Some(first) else { return None }
  let repeated = chars.iter().all(c => c == first)
  let prefix = if repeated { first.to_string() } else { typed }
  let count = self.rows.length()
  let start = match from {
    Some(f) =>
      match self.row_near(flat, f) {
        Some(r) => if repeated { r + 1 } else { r }
        None => 0
      }
    None => 0
  }
  for k = 0; k < count; k = k + 1 {
    let n = self.rows[(start + k) % count]
    if flat.enabled(n) && flat.nodes[n].label.to_lower().has_prefix(prefix) {
      return Some(n)
    }
  }
  None
}

///|
/// The node the keys act on: `selected`'s row, else (hidden under a
/// collapsed item) the row of its nearest ancestor that shows, else
/// (nothing selected) the first enabled row.
pub fn TreeShown::cursor(
  self : TreeShown,
  flat : TreeFlat,
  selected : Int32?,
) -> Int32? {
  let near = match selected {
    Some(n) => self.row_near(flat, n)
    None => None
  }
  match near {
    Some(r) => Some(self.rows[r])
    None => self.step(flat, None, First)
  }
}

///|
/// What was typed since the last pause, for typeahead.
pub struct TreeTypeahead {
  priv typed : StringBuilder
  priv mut at : Double?
}

///|
/// A pause this long (ms) starts typeahead again.
const TREE_TYPEAHEAD_RESET : Double = 1000.0

///|
pub fn TreeTypeahead::new() -> TreeTypeahead {
  { typed: StringBuilder(), at: None, }
}

///|
/// `c` typed at `at` (ms): what was typed since the last pause, in lower
/// case.
pub fn TreeTypeahead::push(
  self : TreeTypeahead,
  c : String,
  at : Double,
) -> String {
  match self.at {
    Some(last) if at - last <= TREE_TYPEAHEAD_RESET => ()
    _ => self.typed.reset()
  }
  self.at = Some(at)
  self.typed.write_string(c.to_lower())
  self.typed.to_string()
}

///|
/// How many signals a node the rows follow (the selection, the cursor) is
/// spread over, by `node % TREE_LIT`: a move wakes the rows whose nodes
/// share a signal with the node it leaves or the node it reaches.
const TREE_LIT : Int32 = 32

///|
/// A node the rows follow, spread over `TREE_LIT` signals as Solid's
/// `createSelector`: a row reads the signal of its own node only.
priv struct TreeLit {
  slots : Array[@reactive.Signal[Int32?]]
}

///|
fn TreeLit::following(g : @reactive.Graph, node : () -> Int32?) -> TreeLit {
  let lit : TreeLit = { slots: Array::makei(TREE_LIT, _ => g.signal(None)), }
  let was : Ref[Int32?] = Ref(None)
  ignore(
    g.render_effect(() => {
      let now = node()
      g.untrack(() => {
        let before = was.val
        if before == now {
          return
        }
        was.val = now
        g.batch(() => {
          if before is Some(n) {
            ignore(lit.slots[n % TREE_LIT].set(None))
          }
          if now is Some(n) {
            ignore(lit.slots[n % TREE_LIT].set(Some(n)))
          }
        })
      })
    }),
  )
  lit
}

///|
/// Whether the node followed is `node` (tracked).
fn TreeLit::holds(self : TreeLit, node : Int32) -> Bool {
  self.slots[node % TREE_LIT].get() == Some(node)
}

///|
/// The second press on a row within this long (ms) is a double press.
const TREE_DOUBLE_PRESS : Double = 500.0

///|
/// How far (points) each level of depth indents a row's label.
const TREE_INDENT : Double = 16.0

///|
/// A row shown: its node and what is fixed for its cell.
#derive(Eq)
priv struct TreeRow {
  node : Int32
  id : String
  depth : Int32
  folder : Bool
}

///|
pub(all) struct Tree {
  mark : Unit
}

///|
pub fn Tree::new() -> Tree {
  { mark: (), }
}

///|
pub fn Tree::component_spec() -> ComponentSpec {
  {
    name: "element::Tree",
    js_name: "Tree",
    props: [
      PropSpec::value("items", optional=true, ty=Structured(ts=TREE_ITEMS_TS)),
      PropSpec::value(
        "expanded",
        optional=true,
        ty=Structured(ts="string[] | null"),
      ),
      PropSpec::value(
        "default_expanded",
        optional=true,
        ty=Structured(ts="string[]"),
      ),
      PropSpec::value(
        "selected",
        optional=true,
        ty=Structured(ts="string | null"),
      ),
      PropSpec::value("default_selected", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("list_class", optional=true, ty=StyleClass),
      PropSpec::value("item_class", optional=true, ty=StyleClass),
      PropSpec::renderer("render_item", ts="TreeEntry"),
    ],
    events: [
      EventSpec::new("expanded_change", payload=Structured(ts="string[]")),
      EventSpec::new("selected_change", payload=Text),
      EventSpec::new("expand", payload=Text),
      EventSpec::new("collapse", payload=Text),
      EventSpec::new("action", payload=Text),
    ],
  }
}

///|
fn tree_ids_of_json(j : Json) -> Result[Array[String], String] {
  guard j is Array(list) else { return Err("expected an array of ids") }
  let out = []
  for j in list {
    guard j is String(s) else { return Err("expected string ids") }
    out.push(s)
  }
  Ok(out)
}

///|
fn tree_ids_json(ids : Array[String]) -> Json {
  Json::array(ids.map(id => Json::string(id)))
}

///|
/// Runs once: the model, the keys, the rows and the methods.
pub fn Tree::view(props : Props, cx : Scope) -> Element {
  let g = cx.graph
  let items_prop = calendar_json_prop(props, "items", TreeItem::list_of_json)
  let expanded_prop = calendar_json_prop(props, "expanded", tree_ids_of_json)
  // `null` selects nothing (controlled); unset leaves the tree its own.
  let selected_prop : Prop[String??] = props
    .json("selected")
    .map(j => {
      match j {
        Some(Null) => Some(None)
        Some(String(s)) => Some(Some(s))
        _ => None
      }
    })
  let disabled = props.bool("disabled")
  let label = props.string_prop("accessibilityLabel")
  // The tree's own state, `None` until the user changes it: the defaults
  // until then (the guest sets them after the view is made).
  let default_expanded = calendar_json_prop(
    props, "default_expanded", tree_ids_of_json,
  )
  let default_selected = props.text_prop("default_selected")
  let own_expanded : @reactive.Signal[Array[String]?] = g.signal(None)
  let own_selected : @reactive.Signal[String??] = g.signal(None)
  let expanded_ids = () => {
    match (expanded_prop.get(), own_expanded.get()) {
      (Some(ids), _) | (None, Some(ids)) => ids
      (None, None) => default_expanded.get().unwrap_or([])
    }
  }
  let selected_id = () => {
    match (selected_prop.get(), own_selected.get()) {
      (Some(id), _) | (None, Some(id)) => id
      (None, None) => default_selected.get()
    }
  }
  let flat = g.memo_with(() => TreeFlat::new(items_prop.get().unwrap_or([])), same=(
    _,
    _,
  ) => false)
  let open = g.memo(() => flat.get().open(expanded_ids()))
  let shown = g.memo(() => TreeShown::new(flat.get(), open.get()))
  // The selected node.
  let current = g.memo(() => {
    match selected_id() {
      Some(id) => flat.get().find(id)
      None => None
    }
  })
  // The node the keys act on: it shows.
  let cursor = g.memo(() => shown.get().cursor(flat.get(), current.get()))
  let lit_selected = TreeLit::following(g, () => current.get())
  let lit_cursor = TreeLit::following(g, () => cursor.get())
  let focused = g.signal(false)
  let peek_flat = () => g.untrack(() => flat.get())
  let peek_shown = () => g.untrack(() => shown.get())
  let is_open = (node : Int32) => g.untrack(() => open.get()).contains(node)
  // The rows the list builds (only those near its viewport), and the id
  // whose row to bring into view.
  let vrows : Ref[VirtualRows?] = Ref(None)
  let reveal_to : @reactive.Signal[String?] = g.signal(None)
  // An item to bring into view once it shows (`reveal_item`): at the first
  // change of the rows after the request, then never.
  let pending : Ref[String?] = Ref(None)
  let typeahead = TreeTypeahead::new()
  // The last press: its node, when, and its count.
  let last_press : Ref[(Int32, Double, Int32)?] = Ref(None)

  // Node `node`'s row comes into view, when it is not wholly there: after
  // the rows are made (a user effect runs after their render effects).
  let bring = (node : Int32) => {
    match peek_flat().id(node) {
      Some(id) => {
        ignore(reveal_to.set(None))
        ignore(reveal_to.set(Some(id)))
      }
      None => ()
    }
  }
  ignore(
    g.effect(() => {
      guard reveal_to.get() is Some(id) else { return }
      g.untrack(() => {
        ignore(reveal_to.set(None))
        // Scrolled to by its offset and built first when it is not.
        match (vrows.val, peek_flat().find(id)) {
          (Some(rows), Some(n)) =>
            match peek_shown().row_of(n) {
              Some(row) => rows.reveal(row)
              None => ()
            }
          _ => ()
        }
      })
    }),
  )
  // The rows changed after `reveal_item`: to its item's row, if it shows.
  ignore(
    g.effect(() => {
      ignore(shown.get())
      g.untrack(() => {
        guard pending.val is Some(id) else { return }
        pending.val = None
        match peek_flat().find(id) {
          Some(n) if peek_shown().row_of(n) is Some(_) => bring(n)
          _ => ()
        }
      })
    }),
  )

  // Expands (`true`) or collapses `node`, reported to the app.
  let set_open = (node : Int32, next : Bool) => {
    let f = peek_flat()
    guard f.id(node) is Some(id) && f.folder(node) else { return }
    if is_open(node) == next {
      return
    }
    let ids = g.untrack(expanded_ids)
    let next_ids = if next {
      // Already there: a later item of the same id, which never expands.
      if ids.contains(id) {
        return
      }
      [..ids, id]
    } else {
      let kept = ids.filter(i => i != id)
      if kept.length() == ids.length() {
        return
      }
      kept
    }
    if expanded_prop.peek() is None {
      ignore(own_expanded.set(Some(next_ids)))
    }
    cx.emit_event(
      EmittedEvent::named_json("expanded_change", tree_ids_json(next_ids)),
    )
    cx.emit_event(
      EmittedEvent::named_string(if next { "expand" } else { "collapse" }, id),
    )
  }
  // Selects `node`; by a key its row comes into view.
  let select_node = (node : Int32, by_key : Bool) => {
    guard peek_flat().id(node) is Some(id) else { return }
    if g.untrack(selected_id) != Some(id) {
      if selected_prop.peek() is None {
        ignore(own_selected.set(Some(Some(id))))
      }
      cx.emit_event(EmittedEvent::named_string("selected_change", id))
    }
    if by_key && peek_shown().row_of(node) is Some(_) {
      bring(node)
    }
  }
  let step = (by : TreeStep) => {
    match peek_shown().step(peek_flat(), g.untrack(() => current.get()), by) {
      Some(next) => select_node(next, true)
      None => ()
    }
  }
  // The node Right, Left, Return and Space act on: the cursor, while
  // something is selected.
  let acted_on = () => {
    match g.untrack(() => current.get()) {
      Some(_) => g.untrack(() => cursor.get())
      None => None
    }
  }
  // Right: a collapsed folder expands, an expanded one moves to its first
  // enabled child.
  let right = () => {
    if g.untrack(() => current.get()) is None {
      return step(First)
    }
    guard acted_on() is Some(node) else { return }
    let f = peek_flat()
    if !f.folder(node) || !f.enabled(node) {
      return
    }
    if !is_open(node) {
      set_open(node, true)
    } else {
      match f.children(node).search_by(c => f.enabled(c)) {
        Some(i) => select_node(f.children(node)[i], true)
        None => ()
      }
    }
  }
  // Left: an expanded folder collapses, anything else moves to its parent
  // (when it is enabled).
  let left = () => {
    if g.untrack(() => current.get()) is None {
      return step(First)
    }
    guard acted_on() is Some(node) else { return }
    let f = peek_flat()
    if f.folder(node) && f.enabled(node) && is_open(node) {
      set_open(node, false)
    } else {
      match f.parent(node) {
        Some(p) if f.enabled(p) => select_node(p, true)
        _ => ()
      }
    }
  }
  let toggle_current = () => {
    guard acted_on() is Some(node) else { return }
    if peek_flat().enabled(node) {
      set_open(node, !is_open(node))
    }
  }
  // Reports an action on `node` when it is enabled.
  let act = (node : Int32) => {
    let f = peek_flat()
    match f.id(node) {
      Some(id) if f.enabled(node) =>
        cx.emit_event(EmittedEvent::named_string("action", id))
      _ => ()
    }
  }
  // Return: a folder expands or collapses, a leaf is acted on.
  let activate = () => {
    guard acted_on() is Some(node) else { return }
    if peek_flat().folder(node) {
      toggle_current()
    } else {
      act(node)
    }
  }
  let typed = (c : String) => {
    let text = typeahead.push(c, cx.host.timers.now())
    match
      peek_shown().find_typed(peek_flat(), g.untrack(() => current.get()), text) {
      Some(next) => select_node(next, true)
      None => ()
    }
  }

  let item_class = props.style_id("item_class")
  let render_item = props.bool("render_item")
  let list = Element::scroll(cx)
    .flex_1()
    .layout(@core.PROP_MIN_H, 0.0)
    .focusable(() => false)
    .style(() => props.style_id("list_class").get())
  let root = Element::new(cx)
    .flex_col()
    .role(@core.AX_ROLE_TREE)
    .optional_accessibility_label(label)
    .disabled(() => disabled.get())
    .on_focus(() => ignore(focused.set(true)))
    .on_blur(() => ignore(focused.set(false)))
    .on_key_down(key => {
      if disabled.peek() {
        return false
      }
      // Right-to-left: ArrowLeft expands and ArrowRight collapses.
      match cx.directed(key) {
        "ArrowDown" => step(Next)
        "ArrowUp" => step(Previous)
        "Home" => step(First)
        "End" => step(Last)
        "ArrowRight" => right()
        "ArrowLeft" => left()
        "Enter" => activate()
        " " | "Space" => toggle_current()
        _ => {
          let k = key.to_lower()
          let chars = k.to_array()
          guard chars is [c] && (c is ('a'..<='z') || c is ('0'..<='9')) else {
            return false
          }
          typed(k)
        }
      }
      true
    })
    .focusable(() => !disabled.get())
    .child(list)
  // A press on node `node`'s row.
  let press = (node : Int32) => {
    if disabled.peek() || !peek_flat().enabled(node) {
      return
    }
    let at = cx.host.timers.now()
    let clicks = match last_press.val {
      Some((n, t, c)) if n == node && at - t <= TREE_DOUBLE_PRESS => c + 1
      _ => 1
    }
    last_press.val = Some((node, at, clicks))
    select_node(node, false)
    set_open(node, !is_open(node))
    // The keys go on from the row pressed.
    if !focused.peek() {
      root.take_focus()
    }
    // The second press of a double press (a triple one acts once).
    if clicks == 2 {
      act(node)
    }
  }
  // Only the rows near the list's viewport are built.
  let serial = Ref(0)
  let rows = list.virtual_rows(
    cx,
    () => {
      let f = flat.get()
      shown.get().rows.map(n => TreeRow::{
        node: n,
        id: f.nodes[n].id,
        depth: f.nodes[n].depth,
        folder: f.folder(n),
      })
    },
    // Depth and folder are the cell's: an item that moves there is made
    // again. A row leaving the window shows one of its depth and kind coming
    // into it, reading the item through `r`.
    key=r => "\{r.depth}:\{r.folder}:\{r.id}",
    kind=r => "\{r.depth}:\{r.folder}",
    row=(r, _) => {
      let fixed = g.untrack(r)
      let render_key = "item:\{serial.val}"
      serial.val += 1
      let node = () => r().node
      let name = () => {
        match flat.get().nodes.get(node()) {
          Some(n) => n.label
          None => ""
        }
      }
      let row_disabled = () => {
        disabled.get() ||
        (match flat.get().nodes.get(node()) {
          Some(n) => n.disabled
          None => true
        })
      }
      let el = Element::new(cx)
        .flex_row()
        .items_center()
        .role(@core.AX_ROLE_TREE_ITEM)
        .style(() => item_class.get())
        .disabled(row_disabled)
        .selected(() => lit_selected.holds(node()))
        .highlighted(() => lit_cursor.holds(node()) && focused.get())
        .accessibility_label(name)
        // Screen readers report the row's depth from 1.
        .accessibility_level(() => fixed.depth + 1)
        .on_press(() => press(g.untrack(node)))
        .focusable(() => false)
      if fixed.folder {
        ignore(el.expanded(() => open.get().contains(node())))
      }
      if fixed.depth > 0 {
        ignore(
          el.child(
            Element::new(cx)
            .focusable(() => false)
            .layout(@core.PROP_WIDTH, fixed.depth.to_double() * TREE_INDENT)
            .layout(@core.PROP_SHRINK, 0.0),
          ),
        )
      }
      // The label, or the app's `render_item` of the row in its place.
      let custom = () => render_item.get()
      ignore(
        el.child(
          Element::new(cx)
          .focusable(() => false)
          .text(() => if custom() { "" } else { name() })
          .render_child(cx, prop="render_item", key=render_key, on=custom, value=() => {
            "id": Json::string(r().id),
            "label": Json::string(name()),
            "depth": Json::number(fixed.depth.to_double()),
            "folder": Json::boolean(fixed.folder),
            "disabled": Json::boolean(row_disabled()),
            "expanded": Json::boolean(
              fixed.folder && open.get().contains(node()),
            ),
            "selected": Json::boolean(lit_selected.holds(node())),
            "highlighted": Json::boolean(
              lit_cursor.holds(node()) && focused.get(),
            ),
          }),
        ),
      )
      el
    },
  )
  vrows.val = Some(rows)
  cx.register_method("reveal_item", args => {
    guard method_string(args, 0) is Some(id) else { return None }
    let f = peek_flat()
    guard f.find(id) is Some(node) else { return None }
    let ids = g.untrack(expanded_ids)
    // The collapsed items above it, the outermost first.
    let added = f
      .ancestors(node)
      .rev()
      .filter(a => !is_open(a))
      .filter_map(a => f.id(a))
      .filter(a => !ids.contains(a))
    let expanding = added.length() > 0
    if expanding {
      // Before the change: the rows may change while it is made.
      pending.val = Some(id)
      let next_ids = [..ids, ..added]
      if expanded_prop.peek() is None {
        ignore(own_expanded.set(Some(next_ids)))
      }
      cx.emit_event(
        EmittedEvent::named_json("expanded_change", tree_ids_json(next_ids)),
      )
      for a in added {
        cx.emit_event(EmittedEvent::named_string("expand", a))
      }
    }
    // Shown at once (nothing to expand, or the tree's own state).
    if (pending.val is Some(_) || !expanding) &&
      peek_shown().row_of(node) is Some(_) {
      pending.val = None
      bring(node)
    }
    None
  })
  root
}

///|
pub fn Tree::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Tree::new())
}

///|
pub impl Component for Tree with fn spec() -> ComponentSpec {
  Tree::component_spec()
}

///|
pub impl Component for Tree with fn view(props : Props, cx : Scope) -> Element {
  Tree::view(props, cx)
}
