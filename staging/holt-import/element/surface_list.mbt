///|
/// Virtualized List (`ListState`) coordination methods on `ComponentSurface`.

///|
fn ComponentSurface::sync_list_prop(
  self : ComponentSurface,
  id : Int32,
  name : String,
  value : PropValue?,
) -> Unit {
  match self.lists.get(id) {
    None => ()
    Some(state) =>
      match name {
        "item_count" =>
          match value {
            Some(Number(n)) => state.set_count(list_count_u32(n))
            _ => state.set_count(0U)
          }
        "estimated_size" =>
          match value {
            Some(Number(n)) => state.set_estimated(n)
            _ => state.set_estimated(50.0)
          }
        "horizontal" =>
          match value {
            Some(Bool(h)) => state.set_horizontal(h)
            _ => state.set_horizontal(false)
          }
        "columns" =>
          match value {
            Some(Number(n)) => state.set_columns(list_count_u32(n))
            _ => state.set_columns(1U)
          }
        "inverted" =>
          match value {
            Some(Bool(inv)) => state.set_inverted(inv)
            _ => state.set_inverted(false)
          }
        "paced" =>
          match value {
            Some(Bool(p)) => state.paced = p
            _ => state.paced = false
          }
        // Virtualize against an outer Scroll.
        "parent" | "parentViewport" | "parent_viewport" =>
          match value {
            Some(Bool(p)) => state.set_parent(p)
            Some(Number(n)) => state.set_parent(n != 0.0)
            _ => state.set_parent(false)
          }
        "end_threshold" =>
          match value {
            Some(Number(n)) => state.end_threshold = n
            _ => ()
          }
        "start_threshold" =>
          match value {
            Some(Number(n)) => state.start_threshold = n
            _ => ()
          }
        "loads_at_start" =>
          match value {
            Some(Bool(b)) => state.loads_at_start = b
            _ => state.loads_at_start = false
          }
        "follow_end" =>
          match value {
            Some(Number(n)) if n >= 0.0 => state.set_follow_end(Some(n))
            _ => state.set_follow_end(None)
          }
        "padding_start" | "padding_end" | "gap" => {
          let n = match value {
            Some(Number(n)) if n > 0.0 => n
            _ => 0.0
          }
          list_set_main_content(state, name, n)
        }
        _ => ()
      }
  }
}

///|
/// Host scroll report for a List: updates offset/viewport, then refreshes
/// the Fenwick window and queues immediate `(listId, slot, index)` binds,
/// emitting `loadMore` / `loadMoreAtStart` component events when edge thresholds cross.
/// `applied` is the count of the host's scrolls the view had applied (pending
/// scrolls up to it are dropped, later ones replayed). Returns false if `id`
/// is not a List.

///|
/// Virtualize this List against an outer Scroll.
pub fn ComponentSurface::list_set_parent(
  self : ComponentSurface,
  id : Int32,
  parent : Bool,
) -> Unit {
  match self.lists.get(id) {
    Some(state) => state.set_parent(parent)
    None => ()
  }
}

///|
/// Whether List `id` uses parent-viewport virtualization.
pub fn ComponentSurface::list_is_parent(
  self : ComponentSurface,
  id : Int32,
) -> Bool {
  match self.lists.get(id) {
    Some(state) => state.parent
    None => false
  }
}

///|
/// Current ListState offset (parent-relative when parent-viewport).
pub fn ComponentSurface::list_offset(
  self : ComponentSurface,
  id : Int32,
) -> Double {
  match self.lists.get(id) {
    Some(state) => state.offset
    None => 0.0
  }
}

///|
/// Feed outer Scroll geometry into a parent-viewport List.
/// Returns whether the list window moved.
pub fn ComponentSurface::list_set_outer(
  self : ComponentSurface,
  id : Int32,
  start : Double,
  offset : Double,
  viewport : Double,
  max : Double,
  settled~ : Bool = true,
) -> Bool {
  match self.lists.get(id) {
    Some(state) => state.set_outer(start, offset, viewport, max, settled)
    None => false
  }
}

///|
fn ComponentSurface::queue_list_binds(
  self : ComponentSurface,
  id : Int32,
  binds : Array[(UInt32, UInt32)],
) -> Unit {
  for pair in binds {
    let (slot, index) = pair
    self.pending_list_binds.retain(entry => !(entry.0 == id && entry.1 == slot))
    self.pending_list_binds.push((id, slot, index))
  }
}

///|
pub fn ComponentSurface::list_report(
  self : ComponentSurface,
  id : Int32,
  offset : Double,
  viewport : Double,
  applied~ : UInt32 = 0U,
) -> Bool {
  match self.lists.get(id) {
    None => false
    Some(state) => {
      state.viewport = viewport
      state.reported(offset, applied)
      let upd = state.update_window()
      self.queue_list_binds(id, upd.binds)
      if upd.edges.end {
        self.pending_list_events.push((id, "loadMore"))
      }
      if upd.edges.start {
        self.pending_list_events.push((id, "loadMoreAtStart"))
      }
      true
    }
  }
}

///|
/// Splice `removed` items at `at` with `inserted` items on List `id`.
/// Queues resulting window binds and returns any scroll anchor delta.
pub fn ComponentSurface::list_splice(
  self : ComponentSurface,
  id : Int32,
  at : UInt32,
  removed : UInt32,
  inserted : UInt32,
) -> Double {
  match self.lists.get(id) {
    None => 0.0
    Some(state) => {
      state.splice(at, removed, inserted)
      let upd = state.update_window()
      self.queue_list_binds(id, upd.binds)
      if upd.edges.end {
        self.pending_list_events.push((id, "loadMore"))
      }
      if upd.edges.start {
        self.pending_list_events.push((id, "loadMoreAtStart"))
      }
      state.take_splice_anchor()
    }
  }
}

///|
/// One main-axis content field (`padding_start` / `padding_end` / `gap`) of
/// a List, mapped onto the axis-aware `ListContentStyle`.
fn list_set_main_content(
  state : @layout.ListState,
  name : String,
  n : Double,
) -> Unit {
  let c = state.content_style
  let p = c.padding
  let h = state.horizontal
  let padding : @layout.ListEdgeInsets = match name {
    "padding_start" =>
      if h {
        { top: p.top, right: p.right, bottom: p.bottom, left: n, }
      } else {
        { top: n, right: p.right, bottom: p.bottom, left: p.left, }
      }
    "padding_end" =>
      if h {
        { top: p.top, right: n, bottom: p.bottom, left: p.left, }
      } else {
        { top: p.top, right: p.right, bottom: n, left: p.left, }
      }
    _ => p
  }
  let (row_gap, column_gap) = if name == "gap" {
    if h {
      (c.row_gap, n)
    } else {
      (n, c.column_gap)
    }
  } else {
    (c.row_gap, c.column_gap)
  }
  state.set_content({ padding, row_gap, column_gap, })
}

///|
/// a layout pass placed List `id`'s cells: fold the measured anchor
/// `delta`, the end anchor (`follow_end` / inverted) and the pinned scroll
/// target into the offset, as commit does after measuring cells.
/// `reported` is the platform offset the pass started from. Returns the
/// offset to scroll to, or None when the platform offset already holds.
pub fn ComponentSurface::list_settle(
  self : ComponentSurface,
  id : Int32,
  reported : Double,
  delta : Double,
) -> Double? {
  match self.lists.get(id) {
    None => None
    Some(state) => {
      state.offset = state.offset + delta
      // A splice already moved `offset` (and the host scrolled by it).
      ignore(state.take_splice_anchor())
      let end_delta = state.anchor_end()
      // An animated pin whose target moved retargets the animation.
      match state.follow_pin(delta + end_delta) {
        @layout.ListFollow::ListFollowTo(to) => return Some(to)
        _ => ()
      }
      if (state.offset - reported).abs() > 0.5 {
        let upd = state.update_window()
        self.queue_list_binds(id, upd.binds)
        if upd.edges.end {
          self.pending_list_events.push((id, "loadMore"))
        }
        if upd.edges.start {
          self.pending_list_events.push((id, "loadMoreAtStart"))
        }
        Some(state.offset)
      } else {
        None
      }
    }
  }
}

///|
/// Pin List `id` to its end (`index` None) or to `index` at `view_position`
/// (0 start, 0.5 center, 1 end). The pin holds while rows above the target
/// are still estimates: later layout passes follow it (`list_settle`).
/// Returns the offset to scroll to now, or None if `id` is not a List.
/// An `animated` pin does not jump the list: the platform animates to the
/// returned offset and the window follows its reports.
pub fn ComponentSurface::list_pin(
  self : ComponentSurface,
  id : Int32,
  index : UInt32?,
  view_position~ : Double = 0.0,
  view_offset~ : Double = 0.0,
  animated~ : Bool = false,
) -> Double? {
  match self.lists.get(id) {
    None => None
    Some(state) => {
      let target = match index {
        None => @layout.ListPinTarget::ListPinTargetEnd
        Some(i) =>
          @layout.ListPinTarget::ListPinTargetIndex(
            index=i,
            view_position~,
            view_offset~,
          )
      }
      // Before the first report there is no viewport to aim in: the pin
      // waits at the current offset and `list_settle` jumps once it is known.
      let at = if state.viewport > 0.0 {
        state.target_offset(target)
      } else {
        state.offset
      }
      state.pin(Some(target), at, animated)
      ignore(state.follow_pin(0.0))
      let upd = state.update_window()
      self.queue_list_binds(id, upd.binds)
      Some(if animated { at } else { state.offset })
    }
  }
}

///|
/// Drain pending `(listId, eventName)` component events (`loadMore` / `loadMoreAtStart`).
pub fn ComponentSurface::take_list_events(
  self : ComponentSurface,
) -> Array[(Int32, String)] {
  let out : Array[(Int32, String)] = []
  for item in self.pending_list_events {
    out.push(item)
  }
  self.pending_list_events.clear()
  out
}

///|
/// Register a recycling item cell view (`cell_id`) at `slot` on List `id`.
pub fn ComponentSurface::list_add_slot(
  self : ComponentSurface,
  id : Int32,
  slot : UInt32,
  cell_id : UInt32,
) -> Bool {
  match self.lists.get(id) {
    None => false
    Some(state) => {
      state.add_slot_cell(@layout.ListCellSlot::ListCellSlotItem(slot), cell_id)
      self.list_cell_owner.set(cell_id.reinterpret_as_int(), id)
      true
    }
  }
}

///|
/// Confirm that `cell_id` on List `id` has rendered item `index`.
pub fn ComponentSurface::list_rendered(
  self : ComponentSurface,
  id : Int32,
  cell_id : UInt32,
  index : UInt32,
) -> Bool {
  match self.lists.get(id) {
    None => false
    Some(state) => {
      state.rendered(cell_id, index)
      true
    }
  }
}

///|
/// Report measured main-axis `size` for item `index` on List `id`.
/// Returns scroll anchor adjustment delta (0.0 when none).
pub fn ComponentSurface::list_measured(
  self : ComponentSurface,
  id : Int32,
  index : UInt32,
  size : Double,
) -> Double {
  match self.lists.get(id) {
    None => 0.0
    Some(state) => state.measured(index, size)
  }
}

///|
/// Compute target scroll offset for `index` on List `id`.
pub fn ComponentSurface::list_offset_for_index(
  self : ComponentSurface,
  id : Int32,
  index : UInt32,
  view_position~ : Double = 0.0,
  view_offset~ : Double = 0.0,
) -> Double? {
  match self.lists.get(id) {
    None => None
    Some(state) =>
      Some(state.offset_for_index(index, view_position, view_offset))
  }
}

///|
/// Compute the `(x, y, w, h)` frame in scroll document coordinates for item
/// `index` of List `id` given `cross_size` (viewport width for vertical lists).
pub fn ComponentSurface::list_cell_frame(
  self : ComponentSurface,
  id : Int32,
  index : UInt32,
  cross_size : Double,
) -> (Double, Double, Double, Double)? {
  match self.lists.get(id) {
    None => None
    Some(state) => {
      if index >= state.count {
        return None
      }
      let main_len = state.row_extent(index)
      let main_pos = state.to_content(state.item_at(index), main_len)
      let cols = if state.columns > 0U { state.columns } else { 1U }
      let col = index % cols
      let (cross_pos, cross_len) = state.column(cross_size, col)
      if state.horizontal {
        Some((main_pos, cross_pos, main_len, cross_len))
      } else {
        Some((cross_pos, main_pos, cross_len, main_len))
      }
    }
  }
}

///|
/// Return all currently rendered `(cell_id, index)` pairs for List `id`.
pub fn ComponentSurface::list_rendered_cells(
  self : ComponentSurface,
  id : Int32,
) -> Array[(Int32, UInt32)] {
  let out : Array[(Int32, UInt32)] = []
  match self.lists.get(id) {
    None => ()
    Some(state) =>
      for s in state.slots {
        match s.ready() {
          Some(idx) => out.push((s.cell.reinterpret_as_int(), idx))
          None => ()
        }
      }
  }
  out
}

///|
/// True when any mounted List has pending window binds or paced overscan work.
/// Feeds `NativeHost::wants_frames` so the display clock keeps ticking until
/// prefetch drains (`holt-frame-clock.md` Phase 4).
pub fn ComponentSurface::has_list_paced(self : ComponentSurface) -> Bool {
  if self.pending_list_binds.length() > 0 {
    return true
  }
  for (_, state) in self.lists {
    if state.has_paced() {
      return true
    }
  }
  false
}

///|
/// Drain pending immediate binds and paced overscan for every List into `out_binds`
/// as `(listId, slot, index)` triples. Cap total slots across lists at `budget`. Returns how many binds were taken.
pub fn ComponentSurface::take_list_paced(
  self : ComponentSurface,
  budget : Int32,
  out_binds : Array[(Int32, UInt32, UInt32)],
) -> Int32 {
  if budget <= 0 {
    return 0
  }
  let mut remaining = budget
  let mut taken : Int32 = 0
  while remaining > 0 && self.pending_list_binds.length() > 0 {
    let item = self.pending_list_binds.remove(0)
    out_binds.push(item)
    taken = taken + 1
    remaining = remaining - 1
  }
  for (list_id, state) in self.lists {
    if remaining <= 0 {
      break
    }
    let local_binds = state.take_paced(remaining)
    let n = local_binds.length()
    for pair in local_binds {
      let (slot, index) = pair
      out_binds.push((list_id, slot, index))
    }
    taken = taken + n
    remaining = remaining - n
  }
  taken
}

///|
/// Inclusive overscan item band for a List after `list_report`, from
/// `items_in(render_window())`. `None` if missing / empty / no overlap.
pub fn ComponentSurface::list_window(
  self : ComponentSurface,
  id : Int32,
) -> (UInt32, UInt32)? {
  match self.lists.get(id) {
    None => None
    Some(state) => {
      let (start, end) = state.render_window()
      state.items_in(start, end)
    }
  }
}

///|
/// Every recycling cell of List `id` with the item it shows: `Some(index)`
/// when the cell is bound and has rendered that item, `None` when it is
/// spare (unbound, or bound but not yet rendered).
pub fn ComponentSurface::list_cells(
  self : ComponentSurface,
  id : Int32,
) -> Array[(Int32, UInt32?)] {
  let out : Array[(Int32, UInt32?)] = []
  match self.lists.get(id) {
    None => ()
    Some(state) =>
      for s in state.slots {
        if s.cell != @layout.LIST_CELL_NONE {
          out.push((s.cell.reinterpret_as_int(), s.ready()))
        }
      }
  }
  out
}

///|
/// True when host node `id` is a mounted List root.
pub fn ComponentSurface::is_list(self : ComponentSurface, id : Int32) -> Bool {
  self.lists.contains(id)
}

///|
/// True when host node `id` is a recycling cell registered via `list_add_slot`.
pub fn ComponentSurface::is_list_cell(
  self : ComponentSurface,
  id : Int32,
) -> Bool {
  self.list_cell_owner.contains(id)
}

///|
/// Mounted List root ids.
pub fn ComponentSurface::list_ids(self : ComponentSurface) -> Array[Int32] {
  let out : Array[Int32] = []
  for (id, _) in self.lists {
    out.push(id)
  }
  out
}

///|
/// Laid-out main-axis extent the List holds for `index` (estimate until
/// measured). `None` when `id` is not a List or `index` is out of range.
pub fn ComponentSurface::list_row_extent(
  self : ComponentSurface,
  id : Int32,
  index : UInt32,
) -> Double? {
  match self.lists.get(id) {
    Some(state) if index < state.count => Some(state.row_extent(index))
    _ => None
  }
}

///|
/// True when List `id` lays out along the horizontal axis.
pub fn ComponentSurface::list_horizontal(
  self : ComponentSurface,
  id : Int32,
) -> Bool {
  match self.lists.get(id) {
    Some(state) => state.horizontal
    None => false
  }
}

///|
/// Main-axis content length for a List (`0.0` if missing).
pub fn ComponentSurface::list_content_len(
  self : ComponentSurface,
  id : Int32,
) -> Double {
  match self.lists.get(id) {
    None => 0.0
    Some(state) => state.content_len()
  }
}
