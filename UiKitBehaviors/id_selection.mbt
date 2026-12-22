///|
/// The chosen rows of a list or table, by id, so that sorting or filtering the
/// rows does not change what is chosen. `order` is always the ids as shown now.
///
/// It follows the desktop: a click chooses one row, with Command or Control it
/// adds or removes one, with Shift it chooses everything from the `anchor`.
#derive(Eq, Debug)
pub(all) struct IdSelection {
  ids : Array[String]
  /// Where a Shift range starts.
  anchor : String?
  /// The row chosen last; the arrow keys go on from it.
  lead : String?
}

///|
pub fn IdSelection::empty() -> IdSelection {
  { ids: [], anchor: None, lead: None, }
}

///|
/// Only `id`.
pub fn IdSelection::only(id : String) -> IdSelection {
  { ids: [id], anchor: Some(id), lead: Some(id), }
}

///|
/// These rows, chosen from outside. The anchor and lead stay if still chosen.
pub fn IdSelection::set(
  self : IdSelection,
  ids : ArrayView[String],
) -> IdSelection {
  let kept = fn(at : String?) {
    match at {
      Some(id) if ids.contains(id) => at
      _ => ids.last()
    }
  }
  { ids: ids.to_owned(), anchor: kept(self.anchor), lead: kept(self.lead), }
}

///|
fn id_set(ids : ArrayView[String]) -> Map[String, Bool] {
  let set : Map[String, Bool] = Map([])
  for id in ids {
    set[id] = true
  }
  set
}

///|
/// Choose `id`. `toggle` (Command or Control) adds or removes it, `range`
/// (Shift) chooses the rows from the anchor to it.
pub fn IdSelection::pick(
  self : IdSelection,
  order : ArrayView[String],
  id : String,
  toggle~ : Bool = false,
  range~ : Bool = false,
) -> IdSelection {
  guard order.search(id) is Some(to) else { return self }
  if range && self.anchor is Some(anchor) && order.search(anchor) is Some(from) {
    let span = order[from.min(to):from.max(to) + 1]
    return { ids: span.to_owned(), anchor: self.anchor, lead: Some(id), }
  }
  if toggle {
    let ids = if self.ids.contains(id) {
      self.ids.filter(fn(x) { x != id })
    } else {
      // In the order shown, whatever the order of the clicks; rows on other
      // pages stay chosen.
      let shown = id_set(order)
      let chosen = id_set(self.ids)
      [
        ..self.ids.filter(fn(x) { !shown.contains(x) }),
        ..order.filter(fn(x) { x == id || chosen.contains(x) }),
      ]
    }
    return { ids, anchor: Some(id), lead: Some(id), }
  }
  IdSelection::only(id)
}

///|
/// Every row.
pub fn IdSelection::all(
  self : IdSelection,
  order : ArrayView[String],
) -> IdSelection {
  {
    ids: order.to_owned(),
    anchor: order.get(0),
    lead: match self.lead {
      Some(id) if order.contains(id) => self.lead
      _ => order.last()
    },
  }
}

///|
/// The box in the header: choose all of `order` or, when they all are, none of
/// them. Rows not in `order` stay as they are.
pub fn IdSelection::toggle_all(
  self : IdSelection,
  order : ArrayView[String],
) -> IdSelection {
  let shown = id_set(order)
  let chosen = id_set(self.ids)
  let others = self.ids.filter(fn(x) { !shown.contains(x) })
  let ids = if order.iter().all(fn(x) { chosen.contains(x) }) {
    others
  } else {
    [..others, ..order]
  }
  { ids, anchor: None, lead: None, }
}
