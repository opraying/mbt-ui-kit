///|
/// Owner-scoped incremental display-row index & lazy viewport renderer built on
/// `holt/reactive` + `holt/reactive/incr`.
///
/// Partitions source lines into `Named` articulated chunks (default 32 lines):
/// - Single-line edits mutate only one chunk cell and recompute total wrapped
///   display rows in O(log(L / chunk)) via `monoid_of_tree`.
/// - Viewport rendering uses `list_map_lazy` + `to_array(limit~)`, leaving
///   lines below the visible viewport lazily suspended.
/// - Binds to a `@reactive.Graph` owner so closing an editor tab disposes and
///   recycles all reactive graph slots with zero native Perceus RC leaks.

///|
#derive(Eq, Debug)
pub(all) struct IncrLineLayout {
  source_line : Int32
  wrapped_rows : Int32
  text : String
}

///|
fn count_wrapped_rows(line : String, wrap_cols : Int32) -> Int32 {
  if wrap_cols <= 0 {
    return 1
  }
  let len = line.length()
  if len <= wrap_cols {
    1
  } else {
    (len + wrap_cols - 1) / wrap_cols
  }
}

///|
/// Incremental chunked document display index & lazy viewport pipeline.
pub struct IncrDisplayIndex {
  priv scope : @incr.Scope
  priv chunk_size : Int32
  priv wrap_cols : @reactive.Signal[Int32]
  priv chunks : Array[Array[String]]
  priv tree_cells : Array[@incr.Art[@incr.IncrTree[String]]]
  priv list_cells : Array[@incr.Art[@incr.IncrList[String]]]
  priv total_rows_art : @incr.Art[Int32]
  priv mapped_list_art : @incr.Art[@incr.IncrList[IncrLineLayout]]
}

///|
/// Builds an owner-scoped `IncrDisplayIndex` on `graph` for `lines`.
pub fn IncrDisplayIndex::new(
  graph : @reactive.Graph,
  lines : Array[String],
  wrap_cols~ : Int32 = 0,
  chunk_size~ : Int32 = 32,
) -> IncrDisplayIndex {
  let cs = if chunk_size <= 0 { 32 } else { chunk_size }
  let scope = @incr.Scope::new(graph)
  let wrap_sig = graph.run_with_owner(scope.owner(), () => {
    graph.signal(wrap_cols)
  })
  let total_lines = lines.length()
  let num_chunks = if total_lines == 0 {
    1
  } else {
    (total_lines + cs - 1) / cs
  }
  let chunks : Array[Array[String]] = []
  let tree_cells : Array[@incr.Art[@incr.IncrTree[String]]] = []
  for c in 0..<num_chunks {
    let start = c * cs
    let end = (start + cs).min(total_lines)
    let seg : Array[String] = []
    for i in start..<end {
      seg.push(lines[i])
    }
    chunks.push(seg)
    tree_cells.push(scope.cell(@incr.IncrTree::from_array(seg)))
  }
  fn build_tree(
    lo : Int32,
    hi : Int32,
    id : Int32,
  ) -> (@incr.IncrTree[String], Int32) {
    if hi - lo == 1 {
      (@incr.IncrTree::Art(tree_cells[lo]), 0)
    } else {
      let mid = (lo + hi) / 2
      let (l, ll) = build_tree(lo, mid, id * 2)
      let (r, rl) = build_tree(mid, hi, id * 2 + 1)
      let lvl = ll.max(rl) + 1
      (@incr.IncrTree::Named(@incr.name_of_int(id), lvl, l, r), lvl)
    }
  }
  let tree = build_tree(0, num_chunks, 1).0
  let row_sum_tbl = @incr.monoid_of_tree(
    scope,
    0,
    line => count_wrapped_rows(line, wrap_sig.get()),
    (a, b) => a + b,
  )
  let total_rows_art = row_sum_tbl.named(
    @incr.name_of_string("total_rows"),
    tree,
  )

  // Articulated list sharing the exact same chunk boundaries for lazy viewport demand.
  let list_cells : Array[@incr.Art[@incr.IncrList[String]]] = Array::make(
    num_chunks,
    scope.put(@incr.IncrList::Nil),
  )
  let mut tail : @incr.IncrList[String] = Nil
  for c = num_chunks - 1; c >= 0; c = c - 1 {
    let seg = chunks[c]
    let mut node = tail
    for j = seg.length() - 1; j >= 0; j = j - 1 {
      node = Cons(seg[j], node)
    }
    let cell = scope.cell(node)
    list_cells[c] = cell
    tail = Named(@incr.name_of_int(c), Art(cell))
  }
  let mapper = @incr.list_map_lazy(scope, line => {
    source_line: -1,
    wrapped_rows: count_wrapped_rows(line, wrap_sig.get()),
    text: line,
  })
  let mapped_list_art = mapper.named(@incr.name_of_string("viewport"), tail)

  {
    scope,
    chunk_size: cs,
    wrap_cols: wrap_sig,
    chunks,
    tree_cells,
    list_cells,
    total_rows_art,
    mapped_list_art,
  }
}

///|
/// Updates the text of a single source line in O(chunk + log(L / chunk)).
pub fn IncrDisplayIndex::edit_line(
  self : IncrDisplayIndex,
  line_idx : Int32,
  next_text : String,
) -> Unit {
  if line_idx < 0 {
    return
  }
  let c = line_idx / self.chunk_size
  let off = line_idx % self.chunk_size
  if c >= self.chunks.length() || off >= self.chunks[c].length() {
    return
  }
  if self.chunks[c][off] == next_text {
    return
  }
  let next_seg = self.chunks[c].copy()
  next_seg[off] = next_text
  self.chunks[c] = next_seg
  let next_tail : @incr.IncrList[String] = if c + 1 < self.list_cells.length() {
    Named(@incr.name_of_int(c + 1), Art(self.list_cells[c + 1]))
  } else {
    Nil
  }
  let mut list_seg = next_tail
  for j = next_seg.length() - 1; j >= 0; j = j - 1 {
    list_seg = Cons(next_seg[j], list_seg)
  }
  self.scope
  .graph()
  .batch(() => {
    self.tree_cells[c].set(@incr.IncrTree::from_array(next_seg))
    self.list_cells[c].set(list_seg)
  })
}

///|
/// Updates the soft-wrap column width (`0` disables soft-wrapping).
pub fn IncrDisplayIndex::set_wrap_cols(
  self : IncrDisplayIndex,
  cols : Int32,
) -> Unit {
  ignore(self.wrap_cols.set(cols))
}

///|
/// Total wrapped display rows across the entire document (tracked reactively,
/// computed incrementally in O(log(L / chunk)) per line edit).
pub fn IncrDisplayIndex::total_display_rows(self : IncrDisplayIndex) -> Int32 {
  self.total_rows_art.force()
}

///|
/// Demands layout metadata for at most the first `limit` lines (leaving
/// offscreen chunks lazily unevaluated).
pub fn IncrDisplayIndex::visible_prefix(
  self : IncrDisplayIndex,
  limit : Int32,
) -> Array[IncrLineLayout] {
  let raw = self.mapped_list_art.force().to_array(limit~)
  let out : Array[IncrLineLayout] = []
  for i, item in raw {
    out.push({
      source_line: i,
      wrapped_rows: item.wrapped_rows,
      text: item.text,
    })
  }
  out
}

///|
/// Disposes this document index and recycles all reactive graph slots.
pub fn IncrDisplayIndex::dispose(self : IncrDisplayIndex) -> Unit {
  self.scope.dispose()
}
