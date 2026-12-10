///|
/// Undo/redo `HistoryState`.
pub(all) struct HistoryItem {
  step : Step
  map : StepMap
  selection : Selection
}

///|
pub(all) struct HistoryBranch {
  items : Array[HistoryItem]
}

///|
pub fn HistoryBranch::empty() -> HistoryBranch {
  { items: [], }
}

///|
pub fn HistoryBranch::len(self : HistoryBranch) -> Int32 {
  self.items.length()
}

///|
pub(all) struct HistoryState {
  done : HistoryBranch
  undone : HistoryBranch
  prev_time : Int64
  prev_ranges : Array[Int32]
  new_group_delay : Int64
  max_depth : Int32
}

///|
pub fn HistoryState::empty(
  new_group_delay~ : Int64 = 500L,
  max_depth~ : Int32 = 100,
) -> HistoryState {
  {
    done: HistoryBranch::empty(),
    undone: HistoryBranch::empty(),
    prev_time: 0L,
    prev_ranges: [],
    new_group_delay,
    max_depth,
  }
}

///|
pub fn close_history(h : HistoryState) -> HistoryState {
  {
    done: h.done,
    undone: h.undone,
    prev_time: 0L,
    prev_ranges: [],
    new_group_delay: h.new_group_delay,
    max_depth: h.max_depth,
  }
}

///|
fn same_group_adjacent(prev_ranges : Array[Int32], tr : Transaction) -> Bool {
  if prev_ranges.length() == 0 || tr.transform.steps.length() == 0 {
    return false
  }
  let m = tr.transform.steps[0].get_map()
  if m.ranges.length() < 3 || prev_ranges.length() < 3 {
    return false
  }
  let prev_end = prev_ranges[0] + prev_ranges[2]
  let cur_start = m.ranges[0]
  let cur_old_end = cur_start + m.ranges[1]
  cur_start == prev_end || cur_old_end == prev_end
}

///|
fn invert_items_for_tr(
  tr : Transaction,
  sel_before : Selection,
) -> Array[HistoryItem] {
  let out : Array[HistoryItem] = []
  let steps = tr.transform.steps
  let docs = tr.transform.docs
  let mut i = 0
  while i < steps.length() {
    let inv = steps[i].invert(docs[i])
    let map = steps[i].get_map()
    out.push({ step: inv, map, selection: sel_before, })
    i = i + 1
  }
  out
}

///|
pub fn history_apply(
  h : HistoryState,
  tr : Transaction,
  sel_before : Selection,
) -> HistoryState {
  if tr.meta.get("history$") is Some(_) {
    return h
  }
  if !tr.add_to_history || tr.transform.steps.length() == 0 {
    return h
  }
  let items = invert_items_for_tr(tr, sel_before)
  let new_done_items : Array[HistoryItem] = []
  for it in h.done.items {
    new_done_items.push(it)
  }
  let can_merge = tr.time - h.prev_time < h.new_group_delay &&
    same_group_adjacent(h.prev_ranges, tr) &&
    new_done_items.length() > 0 &&
    items.length() == 1
  if can_merge {
    let last_idx = new_done_items.length() - 1
    let prev_item = new_done_items[last_idx]
    match items[0].step.merge(prev_item.step) {
      Some(merged_inv) =>
        new_done_items[last_idx] = {
          step: merged_inv,
          map: prev_item.map,
          selection: prev_item.selection,
        }
      None => new_done_items.push(items[0])
    }
  } else {
    for it in items {
      new_done_items.push(it)
    }
  }
  while new_done_items.length() > h.max_depth {
    ignore(new_done_items.remove(0))
  }
  let last_ranges = tr.transform.steps[tr.transform.steps.length() - 1].get_map().ranges
  {
    done: { items: new_done_items, },
    undone: HistoryBranch::empty(),
    prev_time: tr.time,
    prev_ranges: last_ranges,
    new_group_delay: h.new_group_delay,
    max_depth: h.max_depth,
  }
}

///|
/// Undo the most recent history item on `state`, returning `(next_state, transaction)`.
pub fn undo(state : EditorState) -> (EditorState, Transaction)? {
  let done = state.history.done.items
  if done.length() == 0 {
    return None
  }
  let remaining_done : Array[HistoryItem] = []
  let mut i = 0
  while i < done.length() - 1 {
    remaining_done.push(done[i])
    i = i + 1
  }
  let item = done[done.length() - 1]
  let tr = state.tr().set_meta("history$", "undo")
  match tr.transform.step(item.step) {
    Err(_) => return None
    Ok(_) => ()
  }
  let redo_step = item.step.invert(state.doc)
  let new_undone : Array[HistoryItem] = []
  for u in state.history.undone.items {
    new_undone.push(u)
  }
  new_undone.push({
    step: redo_step,
    map: redo_step.get_map(),
    selection: state.selection,
  })
  ignore(tr.set_selection(item.selection))
  let next_history : HistoryState = {
    done: { items: remaining_done, },
    undone: { items: new_undone, },
    prev_time: 0L,
    prev_ranges: [],
    new_group_delay: state.history.new_group_delay,
    max_depth: state.history.max_depth,
  }
  let next_state : EditorState = {
    schema: state.schema,
    doc: tr.doc(),
    selection: item.selection,
    stored_marks: state.stored_marks,
    history: next_history,
  }
  Some((next_state, tr))
}

///|
/// Redo the most recently undone history item on `state`, returning `(next_state, transaction)`.
pub fn redo(state : EditorState) -> (EditorState, Transaction)? {
  let undone = state.history.undone.items
  if undone.length() == 0 {
    return None
  }
  let remaining_undone : Array[HistoryItem] = []
  let mut i = 0
  while i < undone.length() - 1 {
    remaining_undone.push(undone[i])
    i = i + 1
  }
  let item = undone[undone.length() - 1]
  let tr = state.tr().set_meta("history$", "redo")
  match tr.transform.step(item.step) {
    Err(_) => return None
    Ok(_) => ()
  }
  let undo_step = item.step.invert(state.doc)
  let new_done : Array[HistoryItem] = []
  for d in state.history.done.items {
    new_done.push(d)
  }
  new_done.push({
    step: undo_step,
    map: undo_step.get_map(),
    selection: state.selection,
  })
  ignore(tr.set_selection(item.selection))
  let next_history : HistoryState = {
    done: { items: new_done, },
    undone: { items: remaining_undone, },
    prev_time: 0L,
    prev_ranges: [],
    new_group_delay: state.history.new_group_delay,
    max_depth: state.history.max_depth,
  }
  let next_state : EditorState = {
    schema: state.schema,
    doc: tr.doc(),
    selection: item.selection,
    stored_marks: state.stored_marks,
    history: next_history,
  }
  Some((next_state, tr))
}
