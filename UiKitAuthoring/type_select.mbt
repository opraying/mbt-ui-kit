///|
/// Finds a row by the letters typed in quick succession, as desktop lists,
/// menus and pop-up buttons do. One letter goes to the next row that begins
/// with it, more letters stay on a row while it matches. Keep one per list, and
/// set the prop `type_select` on the element that listens for `keydown`: a
/// native host keeps letters from lists otherwise.
pub struct TypeSelect {
  priv typed : @behaviors.TypeaheadState
}

///|
pub fn TypeSelect::new() -> TypeSelect {
  { typed: @behaviors.TypeaheadState::new(timeout_ms=1000.0), }
}

///|
/// Whether the key press writes a character that can be looked up. The space
/// bar has other uses in a list.
pub fn TypeSelect::takes(ev : @Ui.DomEventPayload) -> Bool {
  let key = ev.key()
  key.length() == 1 &&
  key != " " &&
  !ev.alt_key() &&
  !ev.meta_key() &&
  !ev.ctrl_key()
}

///|
/// The row for `key` among `n`, from row `at` (negative = none yet). `text_of`
/// gives a row's text ("" = cannot be found).
pub fn TypeSelect::find(
  self : TypeSelect,
  key : String,
  at : Int32,
  n : Int32,
  text_of : (Int32) -> String,
) -> Int32? {
  let items = Array::makei(n, fn(i) {
    @behaviors.TypeaheadItem::new(
      i.to_string(),
      text_of(i).replace_all(old=" ", new=""),
    )
  })
  let current_id = if at < 0 { None } else { Some(at.to_string()) }
  let found = self.typed.push(key, @env.now().to_double(), items, current_id?)
  guard found is Some(id) else { return None }
  Some(@string.parse_int(id)) catch {
    _ => None
  }
}

///|
/// Start over: the list was opened anew, or moved with another key.
pub fn TypeSelect::reset(self : TypeSelect) -> Unit {
  self.typed.reset()
}
