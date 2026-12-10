///|
/// RichEditor UI viewport controller over `holt/richtext/kernel`:
/// IME composition & surrounding replacement range, caret/selection rect synthesis,
/// block drag-handle reordering, formatting toolbar commands, and Markdown copy/paste.

///|
/// Stateful RichEditor viewport controller over `@kernel.EditorState`.
pub(all) struct RichEditorController {
  mut state : @kernel.EditorState
  mut editable : Bool
  mut focused : Bool
  mut composition : ImeComposition
  node_views : NodeViewRegistry
  mut decorations : Array[Decoration]
  mut viewport_width : Double
  mut line_height : Double
  mut heights : BlockHeightIndex
  mut revision : Int32
}

///|
pub fn RichEditorController::new(
  schema~ : @kernel.Schema = @kernel.default_rich_schema(),
  doc~ : @kernel.Node? = None,
  editable~ : Bool = true,
  viewport_width~ : Double = 640.0,
  line_height~ : Double = 22.0,
) -> RichEditorController {
  let state = @kernel.EditorState::create(schema, doc~)
  let heights = BlockHeightIndex::build(state.doc, viewport_width, line_height)
  {
    state,
    editable,
    focused: false,
    composition: ImeComposition::none(),
    node_views: NodeViewRegistry::new(),
    decorations: [],
    viewport_width,
    line_height,
    heights,
    revision: 0,
  }
}

///|
pub fn RichEditorController::from_markdown(
  markdown : String,
  editable~ : Bool = true,
  viewport_width~ : Double = 640.0,
  line_height~ : Double = 22.0,
) -> RichEditorController {
  let schema = @kernel.default_rich_schema()
  let doc = @kernel.doc_from_markdown(schema, markdown)
  RichEditorController::new(
    schema~,
    doc=Some(doc),
    editable~,
    viewport_width~,
    line_height~,
  )
}

///|
fn RichEditorController::rebuild_heights(self : RichEditorController) -> Unit {
  self.heights = BlockHeightIndex::build(
    self.state.doc,
    self.viewport_width,
    self.line_height,
  )
}

///|
pub fn RichEditorController::apply(
  self : RichEditorController,
  tr : @kernel.Transaction,
) -> Unit {
  self.state = self.state.apply(tr)
  self.revision = self.revision + 1
  if tr.steps().length() > 0 {
    self.rebuild_heights()
  }
}

///|
pub fn RichEditorController::compute_visible_blocks(
  self : RichEditorController,
  viewport_top : Double,
  viewport_height : Double,
  overscan~ : Double = 200.0,
) -> VisibleBlockRange {
  self.heights.compute_visible_blocks(viewport_top, viewport_height, overscan~)
}

///|
pub fn RichEditorController::set_viewport_width(
  self : RichEditorController,
  width : Double,
) -> Unit {
  if width > 0.0 && width != self.viewport_width {
    self.viewport_width = width
    self.rebuild_heights()
  }
}

///|
pub fn RichEditorController::set_selection(
  self : RichEditorController,
  sel : @kernel.Selection,
) -> Unit {
  let tr = self.state.tr().set_selection(sel)
  self.apply(tr)
}

///|
pub fn RichEditorController::insert_text(
  self : RichEditorController,
  text : String,
  time~ : Int64 = 0L,
) -> Bool {
  if !self.editable {
    return false
  }
  let tr = self.state.tr(time~)
  match tr.insert_text(text) {
    Ok(_) => {
      self.apply(tr)
      true
    }
    Err(_) => false
  }
}

///|
pub fn RichEditorController::delete_selection(
  self : RichEditorController,
  time~ : Int64 = 0L,
) -> Bool {
  if !self.editable {
    return false
  }
  let tr = self.state.tr(time~)
  match tr.delete_selection() {
    Ok(_) => {
      self.apply(tr)
      true
    }
    Err(_) => false
  }
}

///|
pub fn RichEditorController::split_block(
  self : RichEditorController,
  time~ : Int64 = 0L,
) -> Bool {
  if !self.editable {
    return false
  }
  let pos = self.state.selection.head()
  let tr = self.state.tr(time~)
  match tr.transform.split(pos) {
    Ok(_) => {
      ignore(tr.set_selection(@kernel.Selection::cursor(pos + 2)))
      self.apply(tr)
      true
    }
    Err(_) => false
  }
}

///|
fn selection_has_mark(
  doc : @kernel.Node,
  from : Int32,
  to : Int32,
  mark_name : String,
) -> Bool {
  if from >= to {
    return @kernel.has_mark(doc.resolve(from).marks(), mark_name)
  }
  let slice = doc.slice(from, to)
  let mut found = false
  fn walk(frag : @kernel.Fragment) -> Unit {
    for c in frag.children {
      if c.is_text() {
        if @kernel.has_mark(c.marks, mark_name) {
          found = true
          return
        }
      } else {
        walk(c.content)
      }
    }
  }
  walk(slice.content)
  found
}

///|
/// Toggle `mark_name` across the active selection (or stored marks when collapsed).
pub fn RichEditorController::toggle_mark(
  self : RichEditorController,
  mark_name : String,
  attrs~ : @kernel.Attrs = @kernel.Attrs::empty(),
  time~ : Int64 = 0L,
) -> Bool {
  if !self.editable {
    return false
  }
  let from = self.state.selection.from()
  let to = self.state.selection.to(doc=Some(self.state.doc))
  let mark = @kernel.Mark::new(mark_name, attrs~)
  let tr = self.state.tr(time~)
  if from == to {
    let cur = tr.stored_marks.unwrap_or(self.state.stored_marks)
    let next = if @kernel.has_mark(cur, mark_name) {
      @kernel.remove_mark_from_set(cur, mark)
    } else {
      @kernel.add_mark_to_set(self.state.schema, cur, mark)
    }
    tr.stored_marks = Some(next)
    self.apply(tr)
    return true
  }
  let res = if selection_has_mark(self.state.doc, from, to, mark_name) {
    tr.transform.remove_mark(from, to, mark)
  } else {
    tr.transform.add_mark(from, to, mark)
  }
  match res {
    Ok(_) => {
      self.apply(tr)
      true
    }
    Err(_) => false
  }
}

///|
/// Convert the block containing the selection to `type_name` (e.g. `heading`, `paragraph`, `code_block`).
pub fn RichEditorController::set_block(
  self : RichEditorController,
  type_name : String,
  attrs~ : @kernel.Attrs = @kernel.Attrs::empty(),
  time~ : Int64 = 0L,
) -> Bool {
  if !self.editable {
    return false
  }
  let from = self.state.selection.from()
  let to = self.state.selection.to(doc=Some(self.state.doc))
  let tr = self.state.tr(time~)
  match tr.transform.set_block_type(from, to, type_name, attrs~) {
    Ok(_) => {
      self.apply(tr)
      true
    }
    Err(_) => false
  }
}

///|
/// Insert a `rows x cols` table at the current block boundary (or end of current block).
pub fn RichEditorController::insert_table(
  self : RichEditorController,
  rows~ : Int32 = 2,
  cols~ : Int32 = 2,
  time~ : Int64 = 0L,
) -> Bool {
  if !self.editable || rows <= 0 || cols <= 0 {
    return false
  }
  let schema = self.state.schema
  let row_nodes : Array[@kernel.Node] = []
  let mut r = 0
  while r < rows {
    let cell_nodes : Array[@kernel.Node] = []
    let role = if r == 0 { "table_header" } else { "table_cell" }
    let mut c = 0
    while c < cols {
      let para = @kernel.Node::create(schema, "paragraph")
      cell_nodes.push(
        @kernel.Node::create(
          schema,
          role,
          content=@kernel.Fragment::from_array([para]),
        ),
      )
      c = c + 1
    }
    row_nodes.push(
      @kernel.Node::create(
        schema,
        "table_row",
        content=@kernel.Fragment::from_array(cell_nodes),
      ),
    )
    r = r + 1
  }
  let table = @kernel.Node::create(
    schema,
    "table",
    content=@kernel.Fragment::from_array(row_nodes),
  )
  let resolved = self.state.doc.resolve(self.state.selection.head())
  let insert_at = if resolved.depth() >= 1 {
    resolved.after(1)
  } else {
    self.state.doc.content.size
  }
  let tr = self.state.tr(time~)
  match tr.transform.insert(insert_at, [table]) {
    Ok(_) => {
      ignore(tr.set_selection(@kernel.Selection::cursor(insert_at + 4)))
      self.apply(tr)
      true
    }
    Err(_) => false
  }
}

///|
pub fn RichEditorController::merge_cells(
  self : RichEditorController,
  table_pos : Int32,
  rect : @kernel.TableRect,
  time~ : Int64 = 0L,
) -> Bool {
  if !self.editable {
    return false
  }
  let tr = self.state.tr(time~)
  match @kernel.merge_cells(tr, table_pos, rect) {
    Ok(_) => {
      self.apply(tr)
      true
    }
    Err(_) => false
  }
}

///|
pub fn RichEditorController::undo(self : RichEditorController) -> Bool {
  match @kernel.undo(self.state) {
    Some((next, _)) => {
      self.state = next
      self.revision = self.revision + 1
      self.rebuild_heights()
      true
    }
    None => false
  }
}

///|
pub fn RichEditorController::redo(self : RichEditorController) -> Bool {
  match @kernel.redo(self.state) {
    Some((next, _)) => {
      self.state = next
      self.revision = self.revision + 1
      self.rebuild_heights()
      true
    }
    None => false
  }
}

///|
/// Reorder top-level block `from_idx` to `to_idx` via an undoable document transaction.
pub fn RichEditorController::move_block(
  self : RichEditorController,
  from_idx : Int32,
  to_idx : Int32,
  time~ : Int64 = 0L,
) -> Bool {
  if !self.editable {
    return false
  }
  let count = self.state.doc.child_count()
  if from_idx < 0 ||
    from_idx >= count ||
    to_idx < 0 ||
    to_idx >= count ||
    from_idx == to_idx {
    return false
  }
  let children = self.state.doc.content.children.copy()
  let moved = children.remove(from_idx)
  children.insert(to_idx, moved)
  let next_doc = self.state.doc.copy(@kernel.Fragment::from_array(children))
  let tr = self.state.tr(time~)
  match
    tr.transform.replace(0, self.state.doc.content.size, slice={
      content: next_doc.content,
      open_start: 0,
      open_end: 0,
    }) {
    Ok(_) => {
      let mut pos = 0
      let mut k = 0
      while k < to_idx {
        pos = pos + next_doc.child(k).node_size()
        k = k + 1
      }
      ignore(tr.set_selection(@kernel.Selection::cursor(pos + 1)))
      self.apply(tr)
      true
    }
    Err(_) => false
  }
}

///|
/// IME composition lifecycle + surrounding replacement range query.
pub fn RichEditorController::compose_start(self : RichEditorController) -> Unit {
  if !self.editable {
    return
  }
  let from = self.state.selection.from()
  let to = self.state.selection.to(doc=Some(self.state.doc))
  self.composition = { active: true, from, to, text: "", cursor_offset: 0, }
}

///|
pub fn RichEditorController::compose_update(
  self : RichEditorController,
  text : String,
  cursor_offset~ : Int32 = -1,
) -> Unit {
  if !self.editable {
    return
  }
  if !self.composition.active {
    self.compose_start()
  }
  let cur = if cursor_offset < 0 { text.length() } else { cursor_offset }
  self.composition = {
    active: true,
    from: self.composition.from,
    to: self.composition.to,
    text,
    cursor_offset: cur,
  }
}

///|
pub fn RichEditorController::compose_commit(
  self : RichEditorController,
  text : String,
  time~ : Int64 = 0L,
) -> Bool {
  if !self.editable {
    return false
  }
  let from = if self.composition.active {
    self.composition.from
  } else {
    self.state.selection.from()
  }
  let to = if self.composition.active {
    self.composition.to
  } else {
    self.state.selection.to(doc=Some(self.state.doc))
  }
  self.composition = ImeComposition::none()
  let tr = self.state.tr(time~)
  match tr.insert_text(text, from~, to~) {
    Ok(_) => {
      self.apply(tr)
      true
    }
    Err(_) => false
  }
}

///|
pub fn RichEditorController::compose_cancel(
  self : RichEditorController,
) -> Unit {
  self.composition = ImeComposition::none()
}

///|
/// Return `(range_from, range_to, text)` around the caret for platform IME surrounding text.
pub fn RichEditorController::surrounding_replacement_range(
  self : RichEditorController,
  before~ : Int32 = 32,
  after~ : Int32 = 32,
) -> (Int32, Int32, String) {
  let head = self.state.selection.head()
  let resolved = self.state.doc.resolve(head)
  let parent_start = if resolved.depth() >= 1 {
    resolved.start(resolved.depth())
  } else {
    0
  }
  let parent_text = resolved.parent().text_content()
  let offset_in_parent = (head - parent_start).max(0).min(parent_text.length())
  let lo = (offset_in_parent - before).max(0)
  let hi = (offset_in_parent + after).min(parent_text.length())
  let snippet = parent_text.clamped_view(start=lo, end=hi).to_owned()
  (parent_start + lo, parent_start + hi, snippet)
}

///|
/// Synthesize caret coordinates in editor content space for `pos`.
pub fn RichEditorController::coords_at_pos(
  self : RichEditorController,
  pos : Int32,
) -> CaretRect? {
  let entry = match self.heights.block_at_pos(pos) {
    Some(e) => e
    None => return None
  }
  let blk = self.state.doc.child(entry.block_index)
  let char_w = 8.5
  let cols = (self.viewport_width / char_w).floor().to_int().max(12)
  let rel = (pos - entry.start_pos - 1).max(0)
  let text_len = blk.text_content().length()
  let clamped_rel = if rel > text_len { text_len } else { rel }
  let line = clamped_rel / cols
  let col = clamped_rel % cols
  Some({
    x: col.to_double() * char_w,
    y: entry.y + 4.0 + line.to_double() * self.line_height,
    width: 2.0,
    height: self.line_height,
  })
}

///|
/// Hit-test a content coordinate `(x, y)` back to a document position.
pub fn RichEditorController::pos_at_coords(
  self : RichEditorController,
  x : Double,
  y : Double,
) -> Int32 {
  let entry = match self.heights.block_at_y(y) {
    Some(e) => e
    None => return 0
  }
  let blk = self.state.doc.child(entry.block_index)
  let char_w = 8.5
  let cols = (self.viewport_width / char_w).floor().to_int().max(12)
  let local_y = (y - entry.y - 4.0).max(0.0)
  let line = (local_y / self.line_height).floor().to_int()
  let col = (x.max(0.0) / char_w).round().to_int()
  let text_len = blk.text_content().length()
  let rel = (line * cols + col).min(text_len)
  entry.start_pos + 1 + rel
}

///|
/// Synthesize selection highlight rectangles across blocks for the active selection.
pub fn RichEditorController::selection_rects(
  self : RichEditorController,
) -> Array[CaretRect] {
  let from = self.state.selection.from()
  let to = self.state.selection.to(doc=Some(self.state.doc))
  if from >= to {
    match self.coords_at_pos(from) {
      Some(r) => return [r]
      None => return []
    }
  }
  let out : Array[CaretRect] = []
  for entry in self.heights.entries {
    if entry.end_pos <= from || entry.start_pos >= to {
      continue
    }
    let a = if from > entry.start_pos + 1 { from } else { entry.start_pos + 1 }
    let b = if to < entry.end_pos - 1 { to } else { entry.end_pos - 1 }
    match (self.coords_at_pos(a), self.coords_at_pos(b)) {
      (Some(ra), Some(rb)) =>
        if ra.y == rb.y {
          out.push({
            x: ra.x,
            y: ra.y,
            width: (rb.x - ra.x).max(4.0),
            height: ra.height,
          })
        } else {
          out.push({
            x: ra.x,
            y: ra.y,
            width: (self.viewport_width - ra.x).max(4.0),
            height: ra.height,
          })
          out.push({ x: 0.0, y: rb.y, width: rb.x.max(4.0), height: rb.height, })
        }
      _ => ()
    }
  }
  out
}

///|
/// Copy the selected range (or whole document when collapsed) as Markdown.
pub fn RichEditorController::copy_markdown(
  self : RichEditorController,
) -> String {
  let from = self.state.selection.from()
  let to = self.state.selection.to(doc=Some(self.state.doc))
  if from >= to {
    return @kernel.doc_to_markdown(self.state.doc)
  }
  let slice = self.state.doc.slice(from, to)
  let blocks : Array[@kernel.Node] = []
  let inline_buf : Array[@kernel.Node] = []
  let flush_inline = fn() {
    if !inline_buf.is_empty() {
      blocks.push(
        @kernel.Node::create(
          self.state.schema,
          "paragraph",
          content=@kernel.Fragment::from_array(inline_buf.copy()),
        ),
      )
      inline_buf.clear()
    }
  }
  for child in slice.content.children {
    if child.is_inline(self.state.schema) {
      inline_buf.push(child)
    } else {
      flush_inline()
      blocks.push(child)
    }
  }
  flush_inline()
  let sub = @kernel.Node::create(
    self.state.schema,
    self.state.schema.top_node,
    content=@kernel.Fragment::from_array(blocks),
  )
  @kernel.doc_to_markdown(sub)
}

///|
/// Paste Markdown at the current selection via `@kernel.doc_from_markdown`.
pub fn RichEditorController::paste_markdown(
  self : RichEditorController,
  markdown : String,
  time~ : Int64 = 0L,
) -> Bool {
  if !self.editable {
    return false
  }
  let parsed = @kernel.doc_from_markdown(self.state.schema, markdown)
  let from = self.state.selection.from()
  let to = self.state.selection.to(doc=Some(self.state.doc))
  let tr = self.state.tr(time~)
  let slice : @kernel.Slice = if parsed.child_count() == 1 &&
    parsed.child(0).type_name == "paragraph" {
    { content: parsed.child(0).content, open_start: 0, open_end: 0, }
  } else {
    { content: parsed.content, open_start: 1, open_end: 1, }
  }
  match tr.transform.replace(from, to, slice~) {
    Ok(_) => {
      self.apply(tr)
      true
    }
    Err(_) => false
  }
}
