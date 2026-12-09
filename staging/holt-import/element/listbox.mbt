///|
/// The list `Select`, `Combobox` and `Command` show: its model, its state and its rows, with no look.
/// - **The model** (pure, tested on its own): the items indexed once per
/// change of them (`ListboxIndex`: each item's label and keywords in lower
/// case, its section, its id), the rows a query shows (`ListboxShown`: the
/// items whose label or a keyword holds the query, ignoring case, in their
/// order; adjacent items of one `group` form a section under a header, a
/// section with no match goes, and, when asked, a separator goes between
/// two sections shown), the moves of the highlight between the enabled
/// items (`ListboxShown::step`: around the ends, by a page, to the first
/// the last), typeahead (`ListboxTypeahead`, `ListboxShown::find_typed`:
/// the next enabled item whose label starts with what was typed in the
/// last second) and where the highlight goes when the rows change
/// (`ListboxShown::follow`). A query that holds the last one (a character
/// typed) searches only its matches.
/// - **`Listbox`**: that state in signals for one component: the highlight
/// (spread over `LISTBOX_LIT` signals, so a move notifies the two rows it
/// leaves and reaches), revealing the highlighted row on a keyboard move
/// telling screen readers (while a search field edits the highlighted
/// label is announced through `Scope::announce`, so the field keeps the
/// focus; else the row takes the screen reader's focus), the list's keys
/// (`Listbox::bind_keys`) and its rows (`Listbox::present`: headers
/// separators and options with `focus:` while highlighted, `selected:`
/// `checked:`, `disabled:`; the pointer highlights the row it enters).
/// Choosing is the component's: the select closes, a combobox of several
/// values toggles the item, the command reports it.

///|
/// An item of a listbox: a `Select`'s or `Combobox`'s option (`value`,
/// `title`), a `Command`'s command (`id`, `label`).
#derive(Eq, Debug)
pub(all) struct ListboxItem {
  /// What identifies it (a select's value, a command's id): unique among
  /// the items.
  id : String
  /// What its row shows, what screen readers say, what queries and
  /// typeahead match.
  label : String
  /// More words a query matches besides the label.
  keywords : Array[String]
  /// Its section: adjacent items of one group show under a header.
  group : String?
  /// The keystroke that runs the same command (the app binds it).
  shortcut : String?
  /// The keys pass over it and presses do nothing: `disabled:` on its row.
  disabled : Bool
  /// The one in effect: `checked:` on its row.
  checked : Bool
}

///|
pub fn ListboxItem::new(id : String, label : String) -> ListboxItem {
  {
    id,
    label,
    keywords: [],
    group: None,
    shortcut: None,
    disabled: false,
    checked: false,
  }
}

///|
/// What the app's `render_item` gets of the item at `index`: its id and label under `id_key`
/// `label_key` (as the app's items name them), `index`, `keywords`, `group`
/// `shortcut` when it has them (with `shortcut_label`, the shortcut as
/// menus show it: `⇧⌘P` when `apple`, else `Ctrl+Shift+P`), `disabled`
/// `checked`, and the row's `selected` and `highlighted`.
pub fn ListboxItem::entry_json(
  self : ListboxItem,
  index : Int32,
  id_key~ : String = "value",
  label_key~ : String = "title",
  selected~ : Bool = false,
  highlighted~ : Bool = false,
  apple~ : Bool = true,
) -> Json {
  let o : Map[String, Json] = Map([])
  o[id_key] = Json::string(self.id)
  o[label_key] = Json::string(self.label)
  o["index"] = Json::number(index.to_double())
  if self.keywords.length() > 0 {
    o["keywords"] = Json::array(self.keywords.map(k => Json::string(k)))
  }
  match self.group {
    Some(g) => o["group"] = Json::string(g)
    None => ()
  }
  match self.shortcut {
    Some(s) => {
      o["shortcut"] = Json::string(s)
      match @core.Keystroke::parse_with(s, apple) {
        Ok(k) => o["shortcut_label"] = Json::string(k.label(apple))
        Err(_) => ()
      }
    }
    None => ()
  }
  o["disabled"] = Json::boolean(self.disabled)
  o["checked"] = Json::boolean(self.checked)
  o["selected"] = Json::boolean(selected)
  o["highlighted"] = Json::boolean(highlighted)
  Json::object(o)
}

///|
/// The TypeScript types of what a listbox's render functions get: a
/// `Select`'s / `Combobox`'s option, a `Command`'s command, a section.
const LISTBOX_ENTRY_TS_DECL : String =
  #|export type SelectEntry = { value: string; title: string; index: number; keywords?: string[]; group?: string; disabled: boolean; checked: boolean; selected: boolean; highlighted: boolean };
  #|export type CommandEntry = { id: string; label: string; index: number; keywords?: string[]; group?: string; shortcut?: string; shortcut_label?: string; disabled: boolean; checked: boolean; selected: boolean; highlighted: boolean };
  #|export type ListboxGroup = { heading: string; index: number };

///|
/// The items a guest passes: objects whose `id` key (`"value"` for a
/// select's, `"id"` for a command's) and `label` key (`"title"`, `"label"`)
/// are strings, with `keywords`, `group`, `shortcut`, `disabled` and
/// `checked` optional.
pub fn ListboxItem::list_of_json(
  j : Json,
  id~ : String = "value",
  label~ : String = "title",
) -> Result[Array[ListboxItem], String] {
  guard j is Array(list) else { return Err("expected an array of items") }
  let out = []
  for j in list {
    guard j is Object(o) else { return Err("expected `{ \{id}, \{label} }`") }
    guard o.get(id) is Some(String(item_id)) else {
      return Err("an item without a string `\{id}`")
    }
    guard o.get(label) is Some(String(item_label)) else {
      return Err("item `\{item_id}` without a string `\{label}`")
    }
    let text = (name : String) => {
      match o.get(name) {
        Some(String(s)) => Some(s)
        _ => None
      }
    }
    let flag = (name : String) => o.get(name) is Some(True)
    let keywords = match o.get("keywords") {
      Some(Array(ks)) =>
        ks.filter_map(k => {
          match k {
            String(s) => Some(s)
            _ => None
          }
        })
      _ => []
    }
    out.push({
      id: item_id,
      label: item_label,
      keywords,
      group: text("group"),
      shortcut: text("shortcut"),
      disabled: flag("disabled"),
      checked: flag("checked"),
    })
  }
  Ok(out)
}

///|
/// What the list keeps of its items for every query, made again only when
/// the items change: a keystroke folds no label.
pub struct ListboxIndex {
  /// Each item's label, then each keyword on a line of its own, in lower
  /// case: what queries match (a query is one line, so it never spans two)
  /// and typeahead (which starts on the label).
  folded : Array[String]
  /// The first item of each item's section (adjacent items of one group).
  section : Array[Int32]
  /// Each id's item (the first of an id given twice).
  priv ids : Map[String, Int32]
}

///|
pub fn ListboxIndex::new(items : Array[ListboxItem]) -> ListboxIndex {
  let section = []
  let mut start = 0
  for i, item in items {
    if i > 0 && items[i - 1].group != item.group {
      start = i
    }
    section.push(start)
  }
  let folded = items.map(item => {
    let text = StringBuilder()
    text.write_string(item.label.to_lower())
    for k in item.keywords {
      text.write_char('\n')
      text.write_string(k.to_lower())
    }
    text.to_string()
  })
  let ids = Map([])
  for at, item in items {
    if !ids.contains(item.id) {
      ids[item.id] = at
    }
  }
  { folded, section, ids, }
}

///|
/// The item of `id` (the first, for an id given twice).
pub fn ListboxIndex::find(self : ListboxIndex, id : String) -> Int32? {
  self.ids.get(id)
}

///|
/// The items whose folded text holds `query` (folded; every item for an
/// empty one), in their order: among `among` when given (the matches of a
/// query this one holds, which hold all of its matches).
pub fn ListboxIndex::matching(
  self : ListboxIndex,
  query : String,
  among~ : Array[Int32]? = None,
) -> Array[Int32] {
  let hit = (i : Int32) => query.length() == 0 || self.folded[i].contains(query)
  match among {
    Some(list) => list.filter(hit)
    None => {
      let out = []
      for i in 0..<self.folded.length() {
        if hit(i) {
          out.push(i)
        }
      }
      out
    }
  }
}

///|
/// A row of the list.
#derive(Eq, Debug)
pub(all) enum ListboxRow {
  /// The header of the section whose `group` is `heading`, from item
  /// `first` (shown or not, so the row keeps its key whatever the query
  /// hides).
  Header(heading~ : String, first~ : Int32)
  /// Between two sections shown, before the section from item `first`.
  Separator(first~ : Int32)
  /// An item, by its index among the items.
  Item(Int32)
}

///|
/// The rows' key in a keyed list.
pub fn ListboxRow::key(self : ListboxRow) -> String {
  match self {
    Header(first~, ..) => "h\{first}"
    Separator(first~) => "s\{first}"
    Item(i) => "i\{i}"
  }
}

///|
/// The rows the items show for a query, with what the highlight's moves
/// look up in them.
#derive(Eq, Debug)
pub struct ListboxShown {
  /// The rows: the matching items in their order; a header before the
  /// first item shown of each section with a group, a separator between
  /// two sections shown when asked.
  rows : Array[ListboxRow]
  /// The items shown, in order.
  items : Array[Int32]
  /// Their rows (increasing too).
  priv item_rows : Array[Int32]
  /// The enabled ones among the items shown.
  enabled : Array[Int32]
}

///|
/// The rows of `matches` (indices of `items`, increasing), with a
/// separator between two sections when `separators`.
pub fn ListboxShown::new(
  items : Array[ListboxItem],
  index : ListboxIndex,
  matches : Array[Int32],
  separators~ : Bool = false,
) -> ListboxShown {
  let shown : ListboxShown = {
    rows: [],
    items: [],
    item_rows: [],
    enabled: [],
  }
  let mut section : Int32? = None
  for i in matches {
    let item = items[i]
    let start = index.section[i]
    if section != Some(start) {
      // A separator only once a section was shown before this one: never
      // leading, trailing or doubled.
      if separators && section is Some(_) {
        shown.rows.push(Separator(first=start))
      }
      section = Some(start)
      match item.group {
        Some(heading) => shown.rows.push(Header(heading~, first=start))
        None => ()
      }
    }
    shown.item_rows.push(shown.rows.length())
    shown.rows.push(Item(i))
    shown.items.push(i)
    if !item.disabled {
      shown.enabled.push(i)
    }
  }
  shown
}

///|
/// The rows `items` show for `query` (ignoring case), made at once.
pub fn ListboxShown::of(
  items : Array[ListboxItem],
  query : String,
  separators~ : Bool = false,
) -> ListboxShown {
  let index = ListboxIndex::new(items)
  ListboxShown::new(items, index, index.matching(query.to_lower()), separators~)
}

///|
/// How many of `list` (increasing) are below `x`, or at most `x` when
/// `inclusive`.
fn listbox_partition(
  list : Array[Int32],
  x : Int32,
  inclusive~ : Bool,
) -> Int32 {
  let mut lo = 0
  let mut hi = list.length()
  while lo < hi {
    let mid = lo + (hi - lo) / 2
    let below = if inclusive { list[mid] <= x } else { list[mid] < x }
    if below {
      lo = mid + 1
    } else {
      hi = mid
    }
  }
  lo
}

///|
/// Where `x` is in `list` (increasing), by bisection.
fn listbox_find(list : Array[Int32], x : Int32) -> Int32? {
  let at = listbox_partition(list, x, inclusive=false)
  if at < list.length() && list[at] == x {
    Some(at)
  } else {
    None
  }
}

///|
/// The row of item `item`, if it is shown.
pub fn ListboxShown::row_of(self : ListboxShown, item : Int32) -> Int32? {
  match listbox_find(self.items, item) {
    Some(at) => Some(self.item_rows[at])
    None => None
  }
}

///|
/// Whether item `item` is shown and enabled.
pub fn ListboxShown::is_enabled(self : ListboxShown, item : Int32) -> Bool {
  listbox_find(self.enabled, item) is Some(_)
}

///|
/// A move of the highlight.
#derive(Eq, Debug)
pub(all) enum ListboxMove {
  /// The next enabled item, the first after the last.
  Next
  /// The previous enabled item, the last before the first.
  Previous
  /// The first enabled item.
  First
  /// The last enabled item.
  Last
  /// This many enabled items on, stopping at the last.
  PageDown(Int32)
  /// This many enabled items back, stopping at the first.
  PageUp(Int32)
}

///|
/// Where the highlight goes from item `from` (none, or one not shown: as
/// none; a disabled one shown: from its place) by `by`, among the enabled
/// items shown; `None` when none is.
pub fn ListboxShown::step(
  self : ListboxShown,
  from : Int32?,
  by : ListboxMove,
) -> Int32? {
  let order = self.enabled
  let n = order.length()
  if n == 0 {
    return None
  }
  let last = n - 1
  let at = match from {
    Some(f) if self.row_of(f) is Some(_) => Some(f)
    _ => None
  }
  // How many enabled items are before `at`, and whether it is one.
  let (before, on) = match at {
    Some(f) => {
      let before = listbox_partition(order, f, inclusive=false)
      (before, before < n && order[before] == f)
    }
    None => (0, false)
  }
  let k = match (by, at) {
    (First, _) | (Next, None) | (PageDown(_), None) => 0
    (Last, _) | (Previous, None) | (PageUp(_), None) => last
    (Next, Some(_)) => {
      let next = if on { before + 1 } else { before }
      if next > last {
        0
      } else {
        next
      }
    }
    (Previous, Some(_)) => if before == 0 { last } else { before - 1 }
    (PageDown(d), Some(_)) => {
      let start = if on { before } else if before > 0 { before - 1 } else { 0 }
      (start + (if d < 1 { 1 } else { d })).clamp(min=0, max=last)
    }
    (PageUp(d), Some(_)) => {
      let start = if before < last { before } else { last }
      (start - (if d < 1 { 1 } else { d })).clamp(min=0, max=last)
    }
  }
  Some(order[k])
}

///|
/// The enabled item `typed` (folded) jumps to from item `from`: the first
/// one, going on from `from` and around, whose label starts with it. The
/// same character typed again moves on to the next label starting with it,
/// as native lists do; more characters keep the item while it still
/// matches.
pub fn ListboxShown::find_typed(
  self : ListboxShown,
  index : ListboxIndex,
  from : Int32?,
  typed : String,
) -> Int32? {
  let order = self.enabled
  let n = order.length()
  let chars = typed.to_array()
  if n == 0 || chars.length() == 0 {
    return None
  }
  let first = chars[0]
  let repeated = chars.iter().all(c => c == first)
  let prefix = if repeated { first.to_string() } else { typed }
  let at = match from {
    Some(f) if self.row_of(f) is Some(_) => Some(f)
    _ => None
  }
  let start = match at {
    // A repeated character moves on; a longer prefix starts at the item it
    // is on.
    Some(f) => listbox_partition(order, f, inclusive=repeated)
    None => 0
  }
  for k in 0..<n {
    let i = order[(start + k) % n]
    if index.folded[i].has_prefix(prefix) {
      return Some(i)
    }
  }
  None
}

///|
/// Where the highlight goes when the items or the rows change: to the item
/// of `id` while it is shown and enabled, else to the first enabled item.
pub fn ListboxShown::follow(
  self : ListboxShown,
  items : Array[ListboxItem],
  id : String,
) -> Int32? {
  for i in self.enabled {
    if items[i].id == id {
      return Some(i)
    }
  }
  self.enabled.get(0)
}

///|
/// How long typeahead keeps what was typed before it starts again (ms).
const LISTBOX_TYPEAHEAD_RESET_MS : Double = 1000.0

///|
/// What was typed for typeahead: the characters typed less than a second
/// apart.
pub struct ListboxTypeahead {
  priv mut typed : String
  priv mut at : Double?
}

///|
pub fn ListboxTypeahead::new() -> ListboxTypeahead {
  { typed: "", at: None, }
}

///|
/// `key` typed at `at` (ms): what was typed since the last pause, folded.
pub fn ListboxTypeahead::push(
  self : ListboxTypeahead,
  key : String,
  at : Double,
) -> String {
  match self.at {
    Some(last) if at - last <= LISTBOX_TYPEAHEAD_RESET_MS => ()
    _ => self.typed = ""
  }
  self.at = Some(at)
  self.typed = self.typed + key.to_lower()
  self.typed
}

///|
/// Starts again.
pub fn ListboxTypeahead::clear(self : ListboxTypeahead) -> Unit {
  self.typed = ""
  self.at = None
}

///|
/// The keys typeahead takes: one letter or digit.
fn listbox_typeahead_key(key : String) -> Bool {
  match key.to_array() {
    [c] =>
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')
    _ => false
  }
}

///|
/// What screen readers hear as a trigger's value: the labels of the items
/// of `ids` (in that order; ids no item has are left out), joined by `, `;
/// `None` while no item is.
pub fn ListboxItem::selected_titles(
  items : Array[ListboxItem],
  ids : Array[String],
) -> String? {
  let out = StringBuilder()
  let mut any = false
  for id in ids {
    for it in items {
      if it.id == id {
        if any {
          out.write_string(", ")
        }
        out.write_string(it.label)
        any = true
        break
      }
    }
  }
  if any {
    Some(out.to_string())
  } else {
    None
  }
}

///|
/// How many signals the highlight is spread over for the rows to read
/// (`Listbox::is_highlighted`): more than the rows a popup shows.
const LISTBOX_LIT : Int32 = 32

///|
/// What moved the highlight.
#derive(Eq, Debug)
pub(all) enum ListboxVia {
  /// A key (or the list opening, or a query): the row is revealed and
  /// screen readers are told.
  Keyboard
  /// The pointer (or new items): the row is under it already.
  Pointer
}

///|
/// A listbox's state in one component instance: its items, the rows for
/// the query, the highlighted item and what reveals it.
pub struct Listbox {
  priv cx : Scope
  items : @reactive.Memo[Array[ListboxItem]]
  index : @reactive.Memo[ListboxIndex]
  shown : @reactive.Memo[ListboxShown]
  /// The highlighted item, by its index among the items.
  highlight : @reactive.Signal[Int32?]
  /// The highlight as each row reads it (`Listbox::is_highlighted`).
  priv lit : Array[@reactive.Signal[Int32?]]
  /// Its id, which the highlight follows when the items change.
  priv highlighted : Ref[String?]
  /// The item whose row takes the screen reader's focus once it is built.
  priv reveal_to : @reactive.Signal[Int32?]
  /// The rows the list builds (`present`): only those near its viewport.
  priv rows : Ref[VirtualRows?]
  priv typeahead : ListboxTypeahead
  /// A search field edits while the list is open: screen readers hear the
  /// highlighted label instead of moving to its row.
  priv searchable : () -> Bool
  /// The highlighted id changed (`Command`'s `highlight_change`).
  priv mut on_highlight : (String?) -> Unit
  /// Where the pointer last moved over a row, and whether a key moved the
  /// highlight since.
  priv pointer : Ref[(Double, Double)?]
  priv keyed : Ref[Bool]
}

///|
/// The state of the list of `items` for `query` (the effective one: the
/// app's or the field's; matched ignoring case, every item for an empty
/// one, and every item whatever it is while `filter` is false), with a
/// separator between two sections while `separators`.
pub fn Listbox::new(
  cx : Scope,
  items : () -> Array[ListboxItem],
  query~ : () -> String,
  searchable~ : () -> Bool,
  separators~ : () -> Bool = () => false,
  filter~ : () -> Bool = () => true,
) -> Listbox {
  let g = cx.graph
  let items = g.memo(() => items())
  let index = g.memo_with(() => ListboxIndex::new(items.get()), same=(_, _) => {
    false
  })
  // The last query the rows were made for, and its matches: a query that
  // holds it (one more character typed) searches only them.
  let narrow : Ref[(ListboxIndex, String, Array[Int32])?] = Ref(None)
  let shown = g.memo(() => {
    let list = items.get()
    let ix = index.get()
    let q = if filter() { query().to_lower() } else { "" }
    let among = match narrow.val {
      Some((nix, nq, matches)) if physical_equal(nix, ix) && q.contains(nq) =>
        Some(matches)
      _ => None
    }
    let matches = ix.matching(q, among~)
    narrow.val = if q.length() > 0 { Some((ix, q, matches)) } else { None }
    ListboxShown::new(list, ix, matches, separators=separators())
  })
  {
    cx,
    items,
    index,
    shown,
    highlight: g.signal(None),
    lit: Array::makei(LISTBOX_LIT, _ => g.signal(None)),
    highlighted: Ref(None),
    reveal_to: g.signal(None),
    rows: Ref(None),
    typeahead: ListboxTypeahead::new(),
    searchable,
    on_highlight: _ => (),
    pointer: Ref(None),
    keyed: Ref(false),
  }
}

///|
/// The rows now, untracked.
pub fn Listbox::shown_now(self : Listbox) -> ListboxShown {
  self.cx.graph.untrack(() => self.shown.get())
}

///|
/// The items now, untracked.
pub fn Listbox::items_now(self : Listbox) -> Array[ListboxItem] {
  self.cx.graph.untrack(() => self.items.get())
}

///|
/// The item at `i` now, untracked.
pub fn Listbox::item_now(self : Listbox, i : Int32) -> ListboxItem? {
  self.items_now().get(i)
}

///|
/// The item of `id` now, untracked.
pub fn Listbox::find_now(self : Listbox, id : String) -> Int32? {
  self.cx.graph.untrack(() => self.index.get()).find(id)
}

///|
/// Reports each change of the highlighted id to `f`.
pub fn Listbox::on_highlight_change(
  self : Listbox,
  f : (String?) -> Unit,
) -> Unit {
  self.on_highlight = f
}

///|
/// Highlights `item`: by a key it is revealed and screen readers hear of
/// it.
pub fn Listbox::set_highlight(
  self : Listbox,
  item : Int32?,
  via : ListboxVia,
) -> Unit {
  let id = match item {
    Some(i) => self.item_now(i).map(it => it.id)
    None => None
  }
  let changed = self.highlighted.val != id
  self.highlighted.val = id
  let was = self.highlight.peek()
  if was != item {
    match was {
      Some(w) => ignore(self.lit[w % LISTBOX_LIT].set(None))
      None => ()
    }
    match item {
      Some(i) => ignore(self.lit[i % LISTBOX_LIT].set(Some(i)))
      None => ()
    }
    ignore(self.highlight.set(item))
  }
  if changed {
    (self.on_highlight)(id)
  }
  if via == Keyboard {
    match item {
      Some(i) => {
        self.reveal(i)
        ignore(self.reveal_to.set(Some(i)))
        // While a search field edits, moving the screen reader's focus
        // would leave it: the label is announced; else the row takes their
        // focus as it reveals itself.
        if (self.searchable)() {
          match self.item_now(i) {
            Some(it) => self.cx.announce(it.label)
            None => ()
          }
        }
      }
      None => ()
    }
  }
}

///|
/// Item `item`'s row comes wholly into view, built first when it is not
/// (`VirtualRows::reveal`); above the view, with its section's header when
/// it is the first item of its section.
fn Listbox::reveal(self : Listbox, item : Int32) -> Unit {
  guard self.rows.val is Some(rows) else { return }
  let shown = self.shown_now()
  guard shown.row_of(item) is Some(row) else { return }
  let above = match rows.in_view() {
    Some((first, _)) => row < first
    None => false
  }
  let target = if above && row > 0 && shown.rows[row - 1] is Header(..) {
    row - 1
  } else {
    row
  }
  rows.reveal(target)
}

///|
/// How many rows a page key moves by: the rows wholly in view, or
/// `VIRTUAL_ROWS_PAGE` before the list said.
pub fn Listbox::page(self : Listbox) -> Int32 {
  match self.rows.val {
    Some(rows) => rows.page()
    None => VIRTUAL_ROWS_PAGE
  }
}

///|
/// Whether `item` is highlighted (tracked): a move notifies only the
/// readers of its two items' signals, the rows that changed.
pub fn Listbox::is_highlighted(self : Listbox, item : Int32) -> Bool {
  item >= 0 && self.lit[item % LISTBOX_LIT].get() == Some(item)
}

///|
/// The pointer is over item `i`'s row: an enabled item is highlighted.
fn Listbox::point_at(self : Listbox, i : Int32) -> Unit {
  if i >= 0 &&
    self.highlight.peek() != Some(i) &&
    self.shown_now().is_enabled(i) {
    self.set_highlight(Some(i), Pointer)
  }
}

///|
/// Moves the highlight by a key.
pub fn Listbox::move_by(self : Listbox, by : ListboxMove) -> Unit {
  self.keyed.val = true
  match self.shown_now().step(self.highlight.peek(), by) {
    Some(next) => self.set_highlight(Some(next), Keyboard)
    None => ()
  }
}

///|
/// Highlights the first enabled item the rows show, as a key would.
pub fn Listbox::highlight_first(self : Listbox) -> Unit {
  self.set_highlight(self.shown_now().step(None, First), Keyboard)
}

///|
/// The enabled item a typed `key` (with what was typed before it) jumps
/// to from `from`; `None` for a key typeahead does not take.
pub fn Listbox::typed(self : Listbox, key : String, from : Int32?) -> Int32? {
  if !listbox_typeahead_key(key) {
    return None
  }
  let typed = self.typeahead.push(key, self.cx.now_ms())
  let ix = self.cx.graph.untrack(() => self.index.get())
  self.shown_now().find_typed(ix, from, typed)
}

///|
/// The highlight jumps by typeahead; whether the key was taken.
pub fn Listbox::type_ahead(self : Listbox, key : String) -> Bool {
  match self.typed(key, self.highlight.peek()) {
    Some(i) => {
      self.keyed.val = true
      self.set_highlight(Some(i), Keyboard)
      true
    }
    None => false
  }
}

///|
/// The list opens: typeahead starts again and the item `initial` picks
/// from the rows and the items is highlighted (revealed, and told to
/// screen readers).
pub fn Listbox::opened(
  self : Listbox,
  initial : (ListboxShown, Array[ListboxItem]) -> Int32?,
) -> Unit {
  self.typeahead.clear()
  self.keyed.val = false
  self.set_highlight(initial(self.shown_now(), self.items_now()), Keyboard)
}

///|
/// The list closed: typeahead starts again.
pub fn Listbox::closed(self : Listbox) -> Unit {
  self.typeahead.clear()
}

///|
/// Other items or rows (`Select`'s, `Combobox`'s): the highlight follows
/// its id while it is shown and enabled, else goes to the first enabled
/// item; with no highlight it stays none.
pub fn Listbox::follow_items(self : Listbox) -> Unit {
  let g = self.cx.graph
  ignore(
    g.render_effect(() => {
      let s = self.shown.get()
      g.untrack(() => {
        guard self.highlighted.val is Some(id) else { return }
        let list = self.items.get()
        let here = match self.highlight.peek() {
          Some(i) if s.is_enabled(i) && list.get(i).map(it => it.id) == Some(id) =>
            Some(i)
          _ => None
        }
        let next = match here {
          Some(i) => Some(i)
          None => s.follow(list, id)
        }
        if next != self.highlight.peek() {
          self.set_highlight(next, Pointer)
        }
      })
    }),
  )
}

///|
/// Each change of the rows (`Command`'s): a new `query` highlights its
/// first enabled item; new items keep the highlighted one while it is shown
/// and enabled, else the first enabled item. The first rows' highlight is
/// neither revealed nor announced.
pub fn Listbox::follow_query(self : Listbox, query : () -> String) -> Unit {
  let g = self.cx.graph
  let last : Ref[String?] = Ref(None)
  ignore(
    g.render_effect(() => {
      let s = self.shown.get()
      let q = query()
      g.untrack(() => {
        let initial = last.val is None
        let reset = last.val != Some(q)
        last.val = Some(q)
        let kept = if reset {
          None
        } else {
          match self.highlighted.val {
            Some(id) =>
              match self.index.get().find(id) {
                Some(i) if s.is_enabled(i) => Some(i)
                _ => None
              }
            None => None
          }
        }
        let next = match kept {
          Some(i) => Some(i)
          None => s.step(None, First)
        }
        let keyboard = !initial && (reset || next != self.highlight.peek())
        self.set_highlight(next, if keyboard { Keyboard } else { Pointer })
      })
    }),
  )
}

///|
/// Highlights the item of `id` from the keyboard when it is shown and
/// enabled; whether it did.
pub fn Listbox::highlight_id(self : Listbox, id : String) -> Bool {
  match self.find_now(id) {
    Some(i) if self.shown_now().is_enabled(i) => {
      self.set_highlight(Some(i), Keyboard)
      true
    }
    _ => false
  }
}

///|
/// Binds the list's keys on `el` while `active` holds: Up and Down move the
/// highlight (around the ends), Page Up and Down by a page, Home and End to
/// the first and the last (`home_end`: not a search field's, whose own they
/// are), Return chooses the highlighted item (`choose`). The moves repeat
/// while held, Return does not.
pub fn Listbox::bind_keys(
  self : Listbox,
  el : Element,
  choose~ : (Int32) -> Unit,
  active~ : () -> Bool = () => true,
  home_end~ : Bool = true,
  when_~ : @core.KeyWhenStub = Always,
) -> Element {
  let accept = () => {
    match self.highlight.peek() {
      Some(i) => choose(i)
      None => ()
    }
  }
  let el = el
    .on_key("down", () => self.move_by(Next), when_~, active~)
    .on_key("up", () => self.move_by(Previous), when_~, active~)
    .on_key(
      "pagedown",
      () => self.move_by(PageDown(self.page())),
      when_~,
      active~,
    )
    .on_key("pageup", () => self.move_by(PageUp(self.page())), when_~, active~)
    .on_key("enter", accept, when_~, repeat=false, active~)
  if home_end {
    el
    .on_key("home", () => self.move_by(First), active~)
    .on_key("end", () => self.move_by(Last), active~)
  } else {
    el
  }
}

///|
/// The rows in `list` (a scroll part): a header (`group_class`) before
/// each section, a separator (`separator_class`) between two sections when
/// the rows have them, and an option per item (`item_class`): `focus:`
/// while highlighted, `selected:` while `selected` says so, `checked:`
/// while the item is, `disabled:`. The pointer entering a row highlights
/// it; a press on an enabled one is `choose`. A keyboard move reveals its
/// row and, without a search field, gives it the screen reader's focus.
///
/// While `render_item` (the app set its `render_item` function) an option
/// shows the app's render of it (`Element::render_child`, key `item:<index>`)
/// instead of its label, with the item's JSON (`ListboxItem::entry_json`,
/// `id_key` / `label_key` naming its id and label as the app's items do) and
/// its state (`selected`, `highlighted`): a move of the highlight updates
/// the render, it does not render it again. Likewise a header and
/// `render_group` (key `group:<first>`, `{ heading, index }`).
pub fn Listbox::present(
  self : Listbox,
  list : Element,
  item_class~ : () -> Int32,
  group_class~ : () -> Int32,
  separator_class~ : () -> Int32 = () => 0,
  selected~ : (String) -> Bool = _ => false,
  choose~ : (Int32) -> Unit,
  render_item~ : () -> Bool = () => false,
  render_group~ : () -> Bool = () => false,
  id_key~ : String = "value",
  label_key~ : String = "title",
) -> Unit {
  let cx = self.cx
  let g = cx.graph
  // Only the rows near the list's viewport are built: a page step is the rows in view, a key move past them scrolls
  // there and builds the row.
  // Rows leaving the window show rows of their kind coming into it: every row reads what it shows through `row`.
  let (groups, options) = (Ref(0), Ref(0))
  let rows = list.virtual_rows(
    cx,
    () => self.shown.get().rows,
    key=row => row.key(),
    kind=row => {
      match row {
        Header(..) => "header"
        Separator(..) => "separator"
        Item(_) => "item"
      }
    },
    row=(row, _) => {
      // The guest's render of a row is the row's, whatever it shows.
      let next = (n : Ref[Int32]) => {
        n.val += 1
        "\{n.val - 1}"
      }
      match g.untrack(row) {
        Header(..) => {
          let render_key = next(groups)
          let heading = () => {
            match row() {
              Header(heading~, ..) => heading
              _ => ""
            }
          }
          let first = () => {
            match row() {
              Header(first~, ..) => first
              _ => 0
            }
          }
          Element::new(cx)
          .role(@core.AX_ROLE_HEADER)
          .focusable(() => false)
          .style(group_class)
          .accessibility_label(heading)
          .text(() => if render_group() { "" } else { heading() })
          .render_child(
            cx,
            prop="render_group",
            key="group:" + render_key,
            on=render_group,
            value=() => {
              "heading": Json::string(heading()),
              "index": Json::number(first().to_double()),
            },
          )
        }
        Separator(..) =>
          Element::new(cx)
          .role(@core.AX_ROLE_SEPARATOR)
          .focusable(() => false)
          // Screen readers skip it.
          .accessibility_hidden(() => true)
          .style(separator_class)
        Item(_) => {
          let render_key = next(options)
          // The item this row shows now (tracked).
          let at = () => {
            match row() {
              Item(i) => i
              _ => -1
            }
          }
          let item = () => self.items.get().get(at())
          let disabled = () => item().map(it => it.disabled).unwrap_or(false)
          let el = Element::new(cx)
            .role(@core.AX_ROLE_OPTION)
            .focusable(() => false)
            .style(item_class)
            .disabled(disabled)
            .checked(() => item().map(it => it.checked).unwrap_or(false))
            .selected(() => {
              match item() {
                Some(it) => selected(it.id)
                None => false
              }
            })
            .highlighted(() => self.is_highlighted(at()))
            .accessibility_label(() => item().map(it => it.label).unwrap_or(""))
            .text(() => {
              if render_item() {
                ""
              } else {
                item().map(it => it.label).unwrap_or("")
              }
            })
            .render_child(
              cx,
              prop="render_item",
              key="item:" + render_key,
              on=render_item,
              value=() => {
                let i = at()
                match item() {
                  Some(it) =>
                    it.entry_json(
                      i,
                      id_key~,
                      label_key~,
                      selected=selected(it.id),
                      highlighted=self.is_highlighted(i),
                      apple=cx.host.keys.apple,
                    )
                  None => Json::null()
                }
              },
            )
            // The pointer highlights a row: as it enters (unless a key
            // moved the highlight since the pointer last moved, so a row the
            // keys scroll under a still pointer does not take it) and as it
            // moves to another place over it.
            .on_hover_in(() => {
              if !self.keyed.val {
                self.point_at(g.untrack(at))
              }
            })
            .on_pointer_move((x, y) => {
              if self.pointer.val != Some((x, y)) {
                self.pointer.val = Some((x, y))
                self.keyed.val = false
                self.point_at(g.untrack(at))
              }
            })
            .on_press(() => if !g.untrack(disabled) { choose(g.untrack(at)) })
            // A press does not take the focus from the search field or the
            // list (after `on_press`, which makes a node a focus stop).
            .focusable(() => false)
          // The highlighted row (revealed by `set_highlight`) takes the
          // screen reader's focus once built.
          ignore(
            g.render_effect(() => {
              let i = at()
              if self.reveal_to.get() == Some(i) {
                g.untrack(() => {
                  ignore(self.reveal_to.set(None))
                  if !(self.searchable)() {
                    el.accessibility_focus()
                  }
                })
              }
            }),
          )
          el
        }
      }
    },
  )
  self.rows.val = Some(rows)
}

///|
/// The query of a listbox: the app's when it sets one (`controlled`), else
/// the field's own, which each opening and close puts back to the default.
pub struct ListboxQuery {
  priv graph : @reactive.Graph
  priv controlled : () -> String?
  priv own : @reactive.Signal[String]
  priv default : () -> String
}

///|
pub fn ListboxQuery::new(
  cx : Scope,
  controlled~ : () -> String? = () => None,
  default~ : () -> String = () => "",
) -> ListboxQuery {
  let graph = cx.graph
  { graph, controlled, own: graph.signal(graph.untrack(default)), default, }
}

///|
/// The query now (tracked).
pub fn ListboxQuery::get(self : ListboxQuery) -> String {
  match (self.controlled)() {
    Some(q) => q
    None => self.own.get()
  }
}

///|
/// Whether the app sets the query (untracked).
pub fn ListboxQuery::is_controlled(self : ListboxQuery) -> Bool {
  self.graph.untrack(self.controlled) is Some(_)
}

///|
/// The field holds `text`: its own query follows while the app sets none;
/// whether it did.
pub fn ListboxQuery::edited(self : ListboxQuery, text : String) -> Bool {
  if self.is_controlled() {
    return false
  }
  ignore(self.own.set(text))
  true
}

///|
/// Back to the default (each opening and close).
pub fn ListboxQuery::reset(self : ListboxQuery) -> Unit {
  ignore(self.own.set(self.graph.untrack(self.default)))
}
