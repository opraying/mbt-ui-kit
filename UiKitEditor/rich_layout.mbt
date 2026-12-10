///|
/// Block virtualization height index, `NodeViewRegistry`, and geometry/decoration types
/// for `holt/editor`'s rich editor view controller.
#derive(Eq, Debug)
pub(all) struct CaretRect {
  x : Double
  y : Double
  width : Double
  height : Double
}

///|
#derive(Eq, Debug)
pub(all) struct Decoration {
  from : Int32
  to : Int32
  kind : String
  css_class : String
}

///|
#derive(Eq, Debug)
pub(all) struct ImeComposition {
  active : Bool
  from : Int32
  to : Int32
  text : String
  cursor_offset : Int32
}

///|
pub fn ImeComposition::none() -> ImeComposition {
  { active: false, from: 0, to: 0, text: "", cursor_offset: 0, }
}

///|
#derive(Eq, Debug)
pub(all) struct BlockLayoutEntry {
  block_index : Int32
  start_pos : Int32
  end_pos : Int32
  type_name : String
  y : Double
  height : Double
}

///|
#derive(Eq, Debug)
pub(all) struct VisibleBlockRange {
  first_index : Int32
  last_index : Int32
  total_blocks : Int32
  total_height : Double
  entries : Array[BlockLayoutEntry]
}

///|
/// Prefix-sum index of top-level blocks for O(log N) viewport virtualization.
pub(all) struct BlockHeightIndex {
  mut entries : Array[BlockLayoutEntry]
  mut total_height : Double
}

///|
fn estimate_block_height(
  block : @kernel.Node,
  viewport_width : Double,
  line_height : Double,
) -> Double {
  let w = if viewport_width > 80.0 { viewport_width } else { 80.0 }
  let lh = if line_height > 8.0 { line_height } else { 22.0 }
  match block.type_name {
    "heading" => {
      let lvl = block.attrs.get_int("level", 1)
      let scale = if lvl == 1 { 1.6 } else if lvl == 2 { 1.35 } else { 1.15 }
      let chars_per_line = (w / (9.5 * scale)).floor().to_int().max(10)
      let lines = ((block.text_content().length() + chars_per_line - 1) /
      chars_per_line).max(1)
      lines.to_double() * lh * scale + 12.0
    }
    "code_block" => {
      let lines = block.text_content().split("\n").count().max(1)
      lines.to_double() * (lh * 0.9) + 20.0
    }
    "table" => block.child_count().max(1).to_double() * (lh + 10.0) + 8.0
    "horizontal_rule" => 20.0
    "bullet_list" | "ordered_list" => {
      let mut h = 8.0
      let mut i = 0
      while i < block.child_count() {
        h = h + estimate_block_height(block.child(i), w - 24.0, lh)
        i = i + 1
      }
      h
    }
    _ => {
      let chars_per_line = (w / 8.5).floor().to_int().max(12)
      let lines = ((block.text_content().length() + chars_per_line - 1) /
      chars_per_line).max(1)
      lines.to_double() * lh + 8.0
    }
  }
}

///|
pub fn BlockHeightIndex::build(
  doc : @kernel.Node,
  viewport_width : Double,
  line_height : Double,
) -> BlockHeightIndex {
  let entries : Array[BlockLayoutEntry] = []
  let mut y = 0.0
  let mut pos = 0
  let mut i = 0
  while i < doc.child_count() {
    let blk = doc.child(i)
    let sz = blk.node_size()
    let h = estimate_block_height(blk, viewport_width, line_height)
    entries.push({
      block_index: i,
      start_pos: pos,
      end_pos: pos + sz,
      type_name: blk.type_name,
      y,
      height: h,
    })
    y = y + h
    pos = pos + sz
    i = i + 1
  }
  { entries, total_height: y, }
}

///|
/// Binary-search visible blocks intersecting `[viewport_top - overscan, viewport_top + viewport_height + overscan]`.
pub fn BlockHeightIndex::compute_visible_blocks(
  self : BlockHeightIndex,
  viewport_top : Double,
  viewport_height : Double,
  overscan~ : Double = 200.0,
) -> VisibleBlockRange {
  let total = self.entries.length()
  if total == 0 {
    return {
      first_index: 0,
      last_index: -1,
      total_blocks: 0,
      total_height: 0.0,
      entries: [],
    }
  }
  let top = (viewport_top - overscan).max(0.0)
  let bottom = viewport_top + viewport_height + overscan
  // Binary search first block whose bottom > top
  let mut lo = 0
  let mut hi = total - 1
  let mut first = total - 1
  while lo <= hi {
    let mid = (lo + hi) / 2
    let e = self.entries[mid]
    if e.y + e.height > top {
      first = mid
      hi = mid - 1
    } else {
      lo = mid + 1
    }
  }
  let visible : Array[BlockLayoutEntry] = []
  let mut idx = first
  let mut last = first
  while idx < total {
    let e = self.entries[idx]
    if e.y > bottom && visible.length() > 0 {
      break
    }
    visible.push(e)
    last = idx
    idx = idx + 1
  }
  {
    first_index: first,
    last_index: last,
    total_blocks: total,
    total_height: self.total_height,
    entries: visible,
  }
}

///|
pub fn BlockHeightIndex::block_at_pos(
  self : BlockHeightIndex,
  pos : Int32,
) -> BlockLayoutEntry? {
  let n = self.entries.length()
  if n == 0 {
    return None
  }
  let mut lo = 0
  let mut hi = n - 1
  let mut best = 0
  while lo <= hi {
    let mid = (lo + hi) / 2
    let e = self.entries[mid]
    if e.start_pos <= pos {
      best = mid
      lo = mid + 1
    } else {
      hi = mid - 1
    }
  }
  Some(self.entries[best])
}

///|
pub fn BlockHeightIndex::block_at_y(
  self : BlockHeightIndex,
  y : Double,
) -> BlockLayoutEntry? {
  let n = self.entries.length()
  if n == 0 {
    return None
  }
  let clamped = if y < 0.0 { 0.0 } else { y }
  let mut lo = 0
  let mut hi = n - 1
  let mut best = n - 1
  while lo <= hi {
    let mid = (lo + hi) / 2
    let e = self.entries[mid]
    if e.y <= clamped {
      best = mid
      lo = mid + 1
    } else {
      hi = mid - 1
    }
  }
  Some(self.entries[best])
}

///|
/// Rendered descriptor returned by a `NodeView` in `NodeViewRegistry`.
#derive(Eq, Debug)
pub(all) struct NodeViewRender {
  part_name : String
  label : String
  editable_content : Bool
  selected : Bool
  attrs_summary : String
}

///|
/// Context passed to a custom `NodeView`.
pub(all) struct NodeViewCx {
  get_pos : () -> Int32?
  node : @kernel.Node
  selected : Bool
  decorations : Array[Decoration]
}

///|
pub fn NodeViewCx::pos(self : NodeViewCx) -> Int32? {
  (self.get_pos)()
}

///|
pub(all) struct NodeViewSpec {
  create : (NodeViewCx) -> NodeViewRender
  update : (@kernel.Node, Array[Decoration]) -> Bool
  editable_content_slot : Bool
}

///|
pub(all) struct NodeViewRegistry {
  views : Map[String, NodeViewSpec]
}

///|
pub fn NodeViewRegistry::new() -> NodeViewRegistry {
  { views: Map([]), }
}

///|
pub fn NodeViewRegistry::register(
  self : NodeViewRegistry,
  type_name : String,
  spec : NodeViewSpec,
) -> Unit {
  self.views.set(type_name, spec)
}

///|
pub fn NodeViewRegistry::has(
  self : NodeViewRegistry,
  type_name : String,
) -> Bool {
  self.views.contains(type_name)
}

///|
pub fn NodeViewRegistry::render_node(
  self : NodeViewRegistry,
  cx : NodeViewCx,
) -> NodeViewRender? {
  match self.views.get(cx.node.type_name) {
    Some(spec) => Some((spec.create)(cx))
    None => None
  }
}
