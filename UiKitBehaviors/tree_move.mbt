///|
/// Where something dragged lands, relative to a row of the tree.
#derive(Eq, Debug)
pub(all) enum TreeDrop {
  Before
  /// Among its children, as the last one.
  Inside
  After
}

///|
/// The row and place for a pointer `y` rows down in a tree that shows `rows`
/// (2.5 = the middle of the third row). `moving` are the ids in hand: neither
/// they nor what is below them can take the drop, which gives `None`.
pub fn tree_drop_at(
  rows : ArrayView[TreeViewRow],
  moving : ArrayView[String],
  y : Double,
) -> (String, TreeDrop)? {
  if rows.is_empty() {
    return None
  }
  let last = rows.length() - 1
  let at = y.floor().to_int().max(0).min(last)
  let part = y - at.to_double()
  let row = rows[at]
  let (to, drop) = if part >= 1.0 {
    // Below the last row: the end of the top level.
    let mut top = last
    while top > 0 && rows[top].depth > rows[0].depth {
      top -= 1
    }
    (top, After)
  } else if row.has_children && part >= 0.25 && part <= 0.75 {
    (at, Inside)
  } else if part < 0.5 {
    (at, Before)
  } else if row.expanded && at < last && rows[at + 1].depth > row.depth {
    // Under an open folder is before the first thing in it.
    (at + 1, Before)
  } else {
    (at, After)
  }
  // The row itself and the folders it is in.
  let mut depth = rows[to].depth + 1
  for i = to; i >= 0; i = i - 1 {
    if rows[i].depth < depth {
      if moving.contains(rows[i].id) {
        return None
      }
      depth = rows[i].depth
    }
  }
  Some((rows[to].id, drop))
}

///|
/// The tree after a drop: the items `ids` with all below them, in the order they
/// had, taken out and put at `target`. An item in a folder that moves too goes
/// with it. Unchanged when the target is among what moves, or not there.
pub fn[T] move_tree_items(
  items : Array[TreeItem[T]],
  ids : ArrayView[String],
  target : String,
  drop : TreeDrop,
) -> Array[TreeItem[T]] {
  let moved : Array[TreeItem[T]] = []
  fn without(list : Array[TreeItem[T]]) -> Array[TreeItem[T]] {
    let out = []
    for item in list {
      if ids.contains(item.id) {
        moved.push(item)
      } else {
        out.push({ ..item, children: without(item.children), })
      }
    }
    out
  }

  let found = Ref(false)
  fn put(list : Array[TreeItem[T]]) -> Array[TreeItem[T]] {
    let out = []
    for item in list {
      if item.id != target {
        out.push({ ..item, children: put(item.children), })
        continue
      }
      found.val = true
      match drop {
        Before => {
          out.append(moved)
          out.push(item)
        }
        Inside => out.push({ ..item, children: [..item.children, ..moved], })
        After => {
          out.push(item)
          out.append(moved)
        }
      }
    }
    out
  }

  let rest = without(items)
  let out = put(rest)
  if found.val {
    out
  } else {
    items
  }
}
