///|
/// The popup and keys of the lists whose items are guest children joined
/// through a `Group` (`Menu` / `MenuItem`, `Submenu`; `Popover`'s popup):
/// the items are the group's live members, the highlight is the group's,
/// and a keyboard move reveals the member's row (`Group::highlight_by_key`,
/// `Group::reveal_row`). Lists of structured items (`Select`, `Combobox`,
/// `Command`) use `listbox.mbt` instead.

///|
/// The anchored popup parts: `(backdrop, layer, popup)` around `slot`, the
/// slot inside a scroll part (the host caps the popup's height at the room
/// it has, so a long list scrolls; a keyboard move reveals its row).
fn popup_parts(
  cx : Scope,
  role~ : Int32,
  popup_class~ : Prop[Int32],
  backdrop_class~ : Prop[Int32],
  slot~ : String,
) -> (Element, Element, Element) {
  let rows = Element::scroll(cx).flex_col().focusable(() => false).slot(slot)
  let popup = Element::new(cx)
    .flex_col()
    .role(role)
    .style(() => popup_class.get())
    .focusable(() => false)
    .press_boundary()
    .child(rows)
  let layer = Element::new(cx).focusable(() => false).child(popup)
  let backdrop = Element::new(cx)
    .style(() => backdrop_class.get())
    .focusable(() => false)
  (backdrop, layer, popup)
}

///|
/// The first live member's value whose label starts with `key` (one
/// letter or digit, any case), after `from`, around the end.
fn typeahead(group : Group, from : String, key : String) -> String? {
  if key.length() != 1 {
    return None
  }
  let want = key.to_lower()
  let members = group.members.filter(m => m.live && !(m.disabled)())
  let n = members.length()
  if n == 0 {
    return None
  }
  let mut at = -1
  for i, m in members {
    if (m.value)() == from {
      at = i
    }
  }
  for k = 1; k <= n; k = k + 1 {
    let m = members[(at + k + n) % n]
    let label = (m.label)()
    let name = if label.length() > 0 { label } else { (m.value)() }
    if name.to_lower().has_prefix(want) {
      return Some((m.value)())
    }
  }
  None
}

///|
/// An open menu's highlight moves by `key` (`"ArrowDown"`,
/// `"ArrowUp"`, `"Home"`, `"End"`), revealing its row.
fn step_highlight(group : Group, key : String) -> Unit {
  let cur = group.highlight.peek()
  let current = if cur.length() > 0 { Some(cur) } else { None }
  match group.step(current, key) {
    Some(next) => group.highlight_by_key(next)
    None => ()
  }
}

///|
/// The keys of a menu trigger (`listbox.rs` `bind_keys`): while
/// closed, Down / Up open it (`open_by` with the key, once per press);
/// while open, Up / Down / Home / End move the highlight (repeating) and
/// Escape closes it (`close`, once).
fn list_trigger_keys(
  el : Element,
  group : Group,
  is_open : () -> Bool,
  open_by : ((String) -> Unit)?,
  close : () -> Unit,
) -> Element {
  let closed = () => !is_open()
  match open_by {
    Some(open_by) =>
      ignore(
        el
        .on_key("down", () => open_by("ArrowDown"), repeat=false, active=closed)
        .on_key("up", () => open_by("ArrowUp"), repeat=false, active=closed),
      )
    None => ()
  }
  el
  .on_key("down", () => step_highlight(group, "ArrowDown"), active=is_open)
  .on_key("up", () => step_highlight(group, "ArrowUp"), active=is_open)
  .on_key("home", () => step_highlight(group, "Home"), active=is_open)
  .on_key("end", () => step_highlight(group, "End"), active=is_open)
  .on_key("escape", close, repeat=false, active=is_open)
}
