///|
/// Choosing rows as desktop lists do it, for a list, tree or table of any look:
/// a click chooses one, with Command (Control) it adds or removes one, with
/// Shift it chooses all from the last click; the arrow keys, Home and End move,
/// with Shift they extend; Command+A takes all; typed letters go to the row that
/// begins with them. Rows are known by their ids, so
/// sorting and filtering keep them.
///
/// Put `click` on the rows and `key` on the element around them, give that one
/// `aria-multiselectable` and a role of `listbox`, `tree`, `table` or `grid`, and
/// the row's `reveal` prop what `reveals` says. For typed letters it also needs
/// the prop `type_select`: a native host keeps them from lists otherwise.
pub struct RowPicker {
  priv many : () -> Bool
  priv one : () -> @Ui.Bind[String]
  priv some : () -> @Ui.Bind[Array[String]]
  priv on_change : (@behaviors.IdSelection) -> Unit
  // The anchor and the lead; the ids are in the binds, which the app may write.
  priv mut marks : @behaviors.IdSelection
  priv mut by_key : Bool
  // The last value of `one` that needs no following.
  priv mut seen : String
  priv typed : TypeSelect
}

///|
/// `one` has the row chosen last, `some` all of them when there can be `many`.
/// `on_change` hears what the user chose, after the binds have it.
pub fn RowPicker::new(
  one~ : () -> @Ui.Bind[String],
  some~ : () -> @Ui.Bind[Array[String]],
  many~ : () -> Bool,
  on_change~ : (@behaviors.IdSelection) -> Unit,
) -> RowPicker {
  {
    many,
    one,
    some,
    on_change,
    marks: @behaviors.IdSelection::empty(),
    by_key: false,
    seen: "",
    typed: TypeSelect::new(),
  }
}

///|
fn one_id(id : String) -> Array[String] {
  if id.is_empty() {
    []
  } else {
    [id]
  }
}

///|
/// The rows chosen; a view that reads it follows them.
pub fn RowPicker::ids(self : RowPicker) -> Array[String] {
  if (self.many)() {
    (self.some)().get()
  } else {
    one_id((self.one)().get())
  }
}

///|
/// The same for an event handler.
pub fn RowPicker::peek(self : RowPicker) -> @behaviors.IdSelection {
  self.marks.set(
    if (self.many)() {
      (self.some)().peek()
    } else {
      one_id((self.one)().peek())
    },
  )
}

///|
pub fn RowPicker::choose(
  self : RowPicker,
  next : @behaviors.IdSelection,
) -> Unit {
  self.marks = next
  if (self.many)() {
    (self.some)().set(next.ids)
  }
  let one = match next.lead {
    Some(id) if next.ids.contains(id) => id
    _ => next.ids.last().unwrap_or("")
  }
  self.seen = one
  (self.one)().set(one)
  (self.on_change)(next)
}

///|
/// A click on the row `id`; `order` has the ids as shown. `toggle` and `range`
/// as if Command or Shift were held.
pub fn RowPicker::click(
  self : RowPicker,
  order : ArrayView[String],
  id : String,
  toggle~ : Bool = false,
  range~ : Bool = false,
) -> Unit {
  self.by_key = false
  let many = (self.many)()
  self.choose(
    self.peek().pick(order, id, toggle=toggle && many, range=range && many),
  )
}

///|
/// The row a context menu opens on: it is chosen alone unless it is one of
/// those chosen already, which the menu is for then.
pub fn RowPicker::click_for_menu(
  self : RowPicker,
  order : ArrayView[String],
  id : String,
) -> Unit {
  self.by_key = false
  if !self.peek().ids.contains(id) {
    self.choose(self.peek().pick(order, id))
  }
}

///|
/// A box that stands for all of `ids`.
pub fn RowPicker::toggle_all(self : RowPicker, ids : ArrayView[String]) -> Unit {
  self.by_key = false
  self.choose(self.peek().toggle_all(ids))
}

///|
/// A key press on the list. Gives the place of the row it went to; `show` hears
/// it before the row is chosen, for lists that mount rows as needed. `page` is how
/// many rows Page Up and Down pass, `label` the text that typed letters look for.
pub fn RowPicker::key(
  self : RowPicker,
  order : ArrayView[String],
  ev : @Ui.DomEventPayload,
  show~ : (Int32) -> Unit = fn(_) { () },
  page~ : Int32 = 10,
  label? : (Int32) -> String,
) -> Int32? {
  let many = (self.many)()
  let now = self.peek()
  if ev.meta_key() || ev.ctrl_key() {
    if many && ev.key() == "a" {
      ev.mark_default_prevented()
      self.by_key = false
      self.choose(now.all(order))
    }
    return None
  }
  let at = now.lead.bind(fn(id) { order.search(id) })
  let last = order.length() - 1
  let to = match ev.key() {
    _ if last < 0 => None
    "PageDown" => Some((at.unwrap_or(0) + page.max(1)).min(last))
    "PageUp" => Some((at.unwrap_or(last) - page.max(1)).max(0))
    key if TypeSelect::takes(ev) =>
      match label {
        Some(text_of) =>
          self.typed.find(key, at.unwrap_or(-1), order.length(), text_of)
        None => None
      }
    key => step_list(key, at, order.length())
  }
  guard to is Some(i) else { return None }
  ev.mark_default_prevented()
  if ev.key().length() == 1 {
    // Shift only writes a capital.
    self.by_key = true
    show(i)
    self.choose(now.pick(order, order[i]))
    return Some(i)
  }
  if to == at {
    return None
  }
  self.by_key = true
  show(i)
  self.choose(now.pick(order, order[i], range=ev.shift_key() && many))
  Some(i)
}

///|
/// Go to the row `id` with the keyboard, as from a key of your own.
pub fn RowPicker::go(
  self : RowPicker,
  order : ArrayView[String],
  id : String,
) -> Unit {
  self.by_key = true
  self.choose(self.peek().pick(order, id))
}

///|
/// Whether the row was reached with the keyboard and has to come into view.
pub fn RowPicker::reveals(self : RowPicker, id : String) -> Bool {
  self.by_key && self.marks.lead == Some(id)
}

///|
/// The row the app chose since the last call (the first one gives the row chosen
/// at the start). It comes into view then, as if reached with the keyboard. Call
/// it in the render; a list that mounts rows as needed has to mount this one.
pub fn RowPicker::follow(self : RowPicker) -> String? {
  let id = (self.one)().get()
  if id == self.seen {
    return None
  }
  self.seen = id
  if id.is_empty() {
    return None
  }
  let mut now = self.peek()
  if !now.ids.contains(id) {
    // The app chose it alone.
    (self.some)().set([id])
    now = @behaviors.IdSelection::only(id)
  }
  self.marks = { ids: now.ids, anchor: Some(id), lead: Some(id), }
  self.by_key = true
  Some(id)
}

///|
/// The user scrolled away: leave the view where it is.
pub fn RowPicker::scrolled(self : RowPicker) -> Unit {
  self.by_key = false
}
