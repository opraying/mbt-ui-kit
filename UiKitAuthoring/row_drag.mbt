///|
/// How long a drag has to rest over a closed folder before it opens.
const ROW_HOLD_MS : Double = 700.0

///|
/// Dragging the chosen rows of a list, tree or table to another place. `listen`
/// goes on every row that is mounted, `key` on the element around them. While
/// rows are dragged `in_hand` names the one under the pointer: it has to stay
/// mounted when the list scrolls on, the drag is its (`parked` is the look of a
/// row that is there only for that). `moves` tells the rows to fade and
/// `place_at` the row that shows where they would go, which `drop_line` draws.
pub struct RowDrag {
  priv held : @Reactive.Signal[String]
  priv mut ids : Array[String]
  priv place : @Reactive.Signal[(String, @behaviors.TreeDrop)?]
  /// Where the pointer went down, from the top of the first row.
  priv mut from : Double
}

///|
pub fn RowDrag::new() -> RowDrag {
  let graph = @Reactive.Graph::default_graph()
  { held: graph.signal(""), ids: [], place: graph.signal(None), from: 0.0, }
}

///|
/// The row under the pointer, "" without a drag; a view that reads it follows.
pub fn RowDrag::in_hand(self : RowDrag) -> String {
  self.held.get()
}

///|
/// Whether the row `id` is among those dragged.
pub fn RowDrag::moves(self : RowDrag, id : String) -> Bool {
  self.held.get() != "" && self.ids.contains(id)
}

///|
/// Where the drop goes, when it is at the row `id`.
pub fn RowDrag::place_at(self : RowDrag, id : String) -> @behaviors.TreeDrop? {
  match self.place.get() {
    Some((at, drop)) if at == id => Some(drop)
    _ => None
  }
}

///|
/// The classes a row `id` gets for the drag, after its own.
pub fn RowDrag::row_class(
  self : RowDrag,
  id : String,
  parked~ : Bool = false,
) -> String {
  let look = if parked {
    " opacity-0 overflow-hidden"
  } else if self.moves(id) {
    " opacity-50"
  } else {
    ""
  }
  " relative" +
  look +
  (if self.place_at(id) == Some(Inside) {
    " ring-2 ring-inset ring-ring"
  } else {
    ""
  })
}

///|
/// The line before or after the row `id`, for the end of its children.
pub fn[Msg, R] RowDrag::drop_line(
  self : RowDrag,
  id : String,
  left~ : Int32 = 0,
) -> @Ui.ViewNode[Msg, R]? {
  let side = match self.place_at(id) {
    Some(Before) => "top-0"
    Some(After) => "bottom-0"
    _ => return None
  }
  Some(
    slot_el(
      "ui:vstack",
      "row-drop",
      "absolute left-[\{left}px] right-0 h-0.5 rounded-full bg-primary \{side}",
      key="drop",
    ).to_node(),
  )
}

///|
/// Forget the drag; the rows stay where they are.
pub fn RowDrag::let_go(self : RowDrag) -> Unit {
  ignore(self.held.set(""))
  ignore(self.place.set(None))
}

///|
/// Make the row `id` the handle of a drag. `take` is asked at the start for the
/// rows that move and for the top of this one; `at` for the place of a pointer
/// that far down in the content. `on_drop` gets the rows and the place. `on_rest`
/// hears the place when the pointer rests there: a tree opens a folder.
pub fn[Msg, R] RowDrag::listen(
  self : RowDrag,
  row : @Ui.ViewBuilder[Msg, R],
  id : String,
  take~ : () -> (Array[String], Double),
  at~ : (Array[String], Double) -> (String, @behaviors.TreeDrop)?,
  on_drop~ : (Array[String], String, @behaviors.TreeDrop) -> Unit,
  on_rest? : (String, @behaviors.TreeDrop) -> Unit,
) -> @Ui.ViewBuilder[Msg, R] {
  let go = fn(raw : String) {
    if self.held.peek() == id && event_numbers(raw) is [_, _, _, _, _, dy, ..] {
      ignore(self.place.set(at(self.ids, self.from + dy)))
    }
  }
  let mut row = row
    .prop_bool("pan_enabled", true)
    .prop_num("pan_threshold", 5.0)
    .prop_bool("pan_scrolls", true)
    .on_ex("pan_start", fn(ev) {
      let (ids, top) = take()
      if event_numbers(ev.value()) is [_, y0, ..] && !ids.is_empty() {
        self.ids = ids
        self.from = top + y0
        ignore(self.held.set(id))
        go(ev.value())
      }
      None
    })
    .on_ex("pan_move", fn(ev) {
      go(ev.value())
      None
    })
    .on_ex("pan_end", fn(_) {
      let mine = self.held.peek() == id
      let place = self.place.peek()
      self.let_go()
      if mine && place is Some((to, drop)) {
        on_drop(self.ids, to, drop)
      }
      None
    })
    .on_ex("pan_cancel", fn(_) {
      self.let_go()
      None
    })
  if on_rest is Some(rest) {
    row = row
      .prop_num("pan_hold", ROW_HOLD_MS)
      .on_ex("pan_hold", fn(_) {
        if self.held.peek() == id && self.place.peek() is Some((to, drop)) {
          rest(to, drop)
        }
        None
      })
  }
  row
}

///|
/// A key press on the list, before its other keys; whether the drag took it.
/// While rows are dragged Escape puts them back and the other keys do nothing.
/// Option with Up or Down moves the rows `chosen` one step. `rows` are those of
/// the list as shown.
pub fn RowDrag::key(
  self : RowDrag,
  ev : @Ui.DomEventPayload,
  rows : ArrayView[@behaviors.TreeViewRow],
  chosen : () -> Array[String],
  on_drop : (Array[String], String, @behaviors.TreeDrop) -> Unit,
) -> Bool {
  let held = self.held.peek()
  if held != "" {
    if rows.iter().any(fn(r) { r.id == held }) {
      if ev.key() == "Escape" {
        ev.mark_default_prevented()
        ev.stop_propagation()
        self.let_go()
      }
      return true
    }
    // Gone while it was dragged.
    self.let_go()
  }
  guard ev.alt_key() && ev.key() is ("ArrowUp" | "ArrowDown") else {
    return false
  }
  ev.mark_default_prevented()
  let ids = chosen()
  if @behaviors.step_drop(rows, ids, up=ev.key() == "ArrowUp")
    is Some((to, drop)) {
    on_drop(ids, to, drop)
  }
  true
}
