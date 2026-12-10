///|
/// `TableMap` grid solver, cell lookup, and merge/split operations.
#derive(Eq, Debug)
pub(all) struct TableRect {
  left : Int32
  top : Int32
  right : Int32
  bottom : Int32
}

///|
#derive(Eq, Debug)
pub(all) enum TableProblem {
  Collision(row~ : Int32, pos~ : Int32, count~ : Int32)
  Missing(row~ : Int32, count~ : Int32)
  OverlongRowspan(pos~ : Int32, count~ : Int32)
  ZeroSized
}

///|
pub(all) struct TableMap {
  width : Int32
  height : Int32
  map : Array[Int32] // cell pos relative to table content start
  problems : Array[TableProblem]
}

///|
fn find_table_width(table : Node) -> Int32 {
  let mut width = -1
  let mut has_rowspan = false
  let mut row = 0
  while row < table.child_count() {
    let row_node = table.child(row)
    let mut row_w = 0
    let mut i = 0
    while i < row_node.child_count() {
      let cell = row_node.child(i)
      row_w = row_w + cell.attrs.get_int("colspan", 1)
      if cell.attrs.get_int("rowspan", 1) > 1 {
        has_rowspan = true
      }
      i = i + 1
    }
    if width == -1 {
      width = row_w
    } else if width != row_w {
      width = if row_w > width { row_w } else { width }
    }
    row = row + 1
  }
  let _ = has_rowspan
  if width < 0 {
    0
  } else {
    width
  }
}

///|
/// Compute the `TableMap` grid for `table`.
pub fn TableMap::compute(table : Node) -> TableMap {
  let width = find_table_width(table)
  let height = table.child_count()
  if width == 0 || height == 0 {
    return { width, height, map: [], problems: [TableProblem::ZeroSized], }
  }
  let map = Array::make(width * height, 0)
  let problems : Array[TableProblem] = []
  let mut map_pos = 0
  let mut pos = 0
  let mut row = 0
  while row < height {
    let row_node = table.child(row)
    pos = pos + 1
    let mut i = 0
    while true {
      while map_pos < map.length() && map[map_pos] != 0 {
        map_pos = map_pos + 1
      }
      if i >= row_node.child_count() {
        break
      }
      let cell = row_node.child(i)
      let colspan = cell.attrs.get_int("colspan", 1).max(1)
      let rowspan = cell.attrs.get_int("rowspan", 1).max(1)
      let mut h = 0
      while h < rowspan {
        if row + h >= height {
          problems.push(TableProblem::OverlongRowspan(pos~, count=rowspan - h))
          break
        }
        let start = map_pos + h * width
        let mut w = 0
        while w < colspan {
          let slot = start + w
          if slot < (row + h + 1) * width && slot < map.length() {
            if map[slot] != 0 {
              problems.push(TableProblem::Collision(row~, pos~, count=1))
            } else {
              map[slot] = pos
            }
          }
          w = w + 1
        }
        h = h + 1
      }
      map_pos = map_pos + colspan
      pos = pos + cell.node_size()
      i = i + 1
    }
    let row_end = (row + 1) * width
    let mut missing = 0
    while map_pos < row_end && map_pos < map.length() {
      if map[map_pos] == 0 {
        missing = missing + 1
      }
      map_pos = map_pos + 1
    }
    if missing > 0 {
      problems.push(TableProblem::Missing(row~, count=missing))
    }
    pos = pos + 1
    row = row + 1
  }
  { width, height, map, problems, }
}

///|
pub fn TableMap::position_at(
  self : TableMap,
  row : Int32,
  col : Int32,
) -> Int32? {
  if row < 0 || row >= self.height || col < 0 || col >= self.width {
    return None
  }
  let p = self.map[row * self.width + col]
  if p == 0 {
    None
  } else {
    Some(p)
  }
}

///|
pub fn TableMap::find_cell(self : TableMap, cell_pos : Int32) -> TableRect? {
  let mut left = self.width
  let mut top = self.height
  let mut right = -1
  let mut bottom = -1
  let mut r = 0
  while r < self.height {
    let mut c = 0
    while c < self.width {
      if self.map[r * self.width + c] == cell_pos {
        if c < left {
          left = c
        }
        if r < top {
          top = r
        }
        if c + 1 > right {
          right = c + 1
        }
        if r + 1 > bottom {
          bottom = r + 1
        }
      }
      c = c + 1
    }
    r = r + 1
  }
  if right < 0 {
    None
  } else {
    Some({ left, top, right, bottom, })
  }
}

///|
pub fn TableMap::cells_in_rect(
  self : TableMap,
  rect : TableRect,
) -> Array[Int32] {
  let out : Array[Int32] = []
  let mut r = rect.top
  while r < rect.bottom && r < self.height {
    let mut c = rect.left
    while c < rect.right && c < self.width {
      let p = self.map[r * self.width + c]
      if p != 0 && !out.contains(p) {
        out.push(p)
      }
      c = c + 1
    }
    r = r + 1
  }
  out
}

///|
/// Merge all cells inside `rect` of the table at `table_pos` into the top-left cell.
pub fn merge_cells(
  tr : Transaction,
  table_pos : Int32,
  rect : TableRect,
) -> Result[Unit, StepError] {
  let schema = tr.transform.schema
  let doc = tr.doc()
  let resolved = doc.resolve(table_pos + 1)
  let table = resolved.node(resolved.depth())
  let tm = TableMap::compute(table)
  let cells = tm.cells_in_rect(rect)
  if cells.length() <= 1 {
    return Ok(())
  }
  let merged_content : Array[Node] = []
  for cp in cells {
    let abs_pos = table_pos + 1 + cp
    match doc.resolve(abs_pos).node_after() {
      Some(cell) =>
        for kid in cell.content.children {
          merged_content.push(kid)
        }
      None => ()
    }
  }
  let first_pos = cells[0]
  let colspan = rect.right - rect.left
  let rowspan = rect.bottom - rect.top
  // Build updated table directly and replace
  let new_rows : Array[Node] = []
  let mut r = 0
  let mut row_rel = 0
  while r < table.child_count() {
    let row_node = table.child(r)
    let new_cells : Array[Node] = []
    let mut cell_rel = row_rel + 1
    let mut c = 0
    while c < row_node.child_count() {
      let cell = row_node.child(c)
      if cell_rel == first_pos {
        let attrs = cell.attrs
          .set_attr("colspan", AttrValue::Int(colspan))
          .set_attr("rowspan", AttrValue::Int(rowspan))
        new_cells.push(
          Node::create(
            schema,
            cell.type_name,
            attrs~,
            content=Fragment::from_array(merged_content),
          ),
        )
      } else if !cells.contains(cell_rel) {
        new_cells.push(cell)
      }
      cell_rel = cell_rel + cell.node_size()
      c = c + 1
    }
    new_rows.push(
      Node::create(
        schema,
        row_node.type_name,
        attrs=row_node.attrs,
        content=Fragment::from_array(new_cells),
      ),
    )
    row_rel = row_rel + row_node.node_size()
    r = r + 1
  }
  let new_table = Node::create(
    schema,
    table.type_name,
    attrs=table.attrs,
    content=Fragment::from_array(new_rows),
  )
  tr.transform.step(
    ReplaceStep(
      from=table_pos,
      to=table_pos + table.node_size(),
      slice={
        content: Fragment::from_array([new_table]),
        open_start: 0,
        open_end: 0,
      },
      structure=true,
    ),
  )
}

///|
/// Split a spanned cell at `cell_rel_pos` (relative to table content start) back into `1x1` cells.
pub fn split_cell(
  tr : Transaction,
  table_pos : Int32,
  cell_rel_pos : Int32,
) -> Result[Unit, StepError] {
  let schema = tr.transform.schema
  let doc = tr.doc()
  let resolved = doc.resolve(table_pos + 1)
  let table = resolved.node(resolved.depth())
  let tm = TableMap::compute(table)
  let rect = match tm.find_cell(cell_rel_pos) {
    Some(r) => r
    None => return Err(StepError::Invalid("cell not found at \{cell_rel_pos}"))
  }
  let colspan = rect.right - rect.left
  let rowspan = rect.bottom - rect.top
  if colspan <= 1 && rowspan <= 1 {
    return Ok(())
  }
  let new_rows : Array[Node] = []
  let mut r = 0
  let mut row_rel = 0
  let mut cell_kind = "table_cell"
  while r < table.child_count() {
    let row_node = table.child(r)
    let new_cells : Array[Node] = []
    let mut cur_rel = row_rel + 1
    let mut c = 0
    while c < row_node.child_count() {
      let cell = row_node.child(c)
      if cur_rel == cell_rel_pos {
        cell_kind = cell.type_name
        let base_attrs = cell.attrs
          .set_attr("colspan", AttrValue::Int(1))
          .set_attr("rowspan", AttrValue::Int(1))
        new_cells.push(cell.with_attrs(base_attrs))
        let mut extra = 1
        while extra < colspan {
          new_cells.push(
            Node::create(
              schema,
              cell_kind,
              content=Fragment::from_array([Node::create(schema, "paragraph")]),
            ),
          )
          extra = extra + 1
        }
      } else {
        new_cells.push(cell)
      }
      cur_rel = cur_rel + cell.node_size()
      c = c + 1
    }
    if r > rect.top && r < rect.bottom {
      let mut extra = 0
      while extra < colspan {
        new_cells.push(
          Node::create(
            schema,
            cell_kind,
            content=Fragment::from_array([Node::create(schema, "paragraph")]),
          ),
        )
        extra = extra + 1
      }
    }
    new_rows.push(
      Node::create(
        schema,
        row_node.type_name,
        attrs=row_node.attrs,
        content=Fragment::from_array(new_cells),
      ),
    )
    row_rel = row_rel + row_node.node_size()
    r = r + 1
  }
  let new_table = Node::create(
    schema,
    table.type_name,
    attrs=table.attrs,
    content=Fragment::from_array(new_rows),
  )
  tr.transform.step(
    ReplaceStep(
      from=table_pos,
      to=table_pos + table.node_size(),
      slice={
        content: Fragment::from_array([new_table]),
        open_start: 0,
        open_end: 0,
      },
      structure=true,
    ),
  )
}
