///|
/// Resolved document position (`ResolvedPos`) and block range (`NodeRange`).
pub(all) struct ResolvedStep {
  node : Node
  index : Int32
  offset : Int32
}

///|
pub(all) struct ResolvedPos {
  pos : Int32
  path : Array[ResolvedStep]
  parent_offset : Int32
}

///|
pub fn Node::resolve(self : Node, pos : Int32) -> ResolvedPos {
  let clamped = if pos < 0 {
    0
  } else if pos > self.content.size {
    self.content.size
  } else {
    pos
  }
  let path : Array[ResolvedStep] = []
  let mut cur = self
  let mut rem = clamped
  let mut base_offset = 0
  while true {
    let (idx, start_in_cur) = cur.content.find_index(rem)
    path.push({ node: cur, index: idx, offset: base_offset, })
    if idx >= cur.content.children.length() {
      return { pos: clamped, path, parent_offset: rem, }
    }
    let child = cur.content.children[idx]
    let child_end = start_in_cur + child.node_size()
    if child.is_text() || rem == start_in_cur || rem >= child_end {
      return { pos: clamped, path, parent_offset: rem, }
    }
    // Descend inside `child` (skipping its 1-unit opening token)
    base_offset = base_offset + start_in_cur + 1
    rem = rem - start_in_cur - 1
    cur = child
  }
  { pos: clamped, path, parent_offset: rem, }
}

///|
pub fn ResolvedPos::depth(self : ResolvedPos) -> Int32 {
  self.path.length() - 1
}

///|
pub fn ResolvedPos::node(self : ResolvedPos, depth : Int32) -> Node {
  self.path[depth].node
}

///|
pub fn ResolvedPos::parent(self : ResolvedPos) -> Node {
  self.path[self.depth()].node
}

///|
pub fn ResolvedPos::index(self : ResolvedPos, depth : Int32) -> Int32 {
  self.path[depth].index
}

///|
pub fn ResolvedPos::start(self : ResolvedPos, depth : Int32) -> Int32 {
  self.path[depth].offset
}

///|
pub fn ResolvedPos::end(self : ResolvedPos, depth : Int32) -> Int32 {
  let step = self.path[depth]
  step.offset + step.node.content.size
}

///|
pub fn ResolvedPos::before(self : ResolvedPos, depth : Int32) -> Int32 {
  if depth == 0 {
    0
  } else {
    self.path[depth].offset - 1
  }
}

///|
pub fn ResolvedPos::after(self : ResolvedPos, depth : Int32) -> Int32 {
  if depth == 0 {
    self.path[0].node.content.size
  } else {
    let step = self.path[depth]
    step.offset + step.node.content.size + 1
  }
}

///|
pub fn ResolvedPos::doc(self : ResolvedPos) -> Node {
  self.path[0].node
}

///|
pub fn ResolvedPos::shared_depth(self : ResolvedPos, pos : Int32) -> Int32 {
  let mut d = self.depth()
  while d > 0 {
    if self.start(d) <= pos && pos <= self.end(d) {
      return d
    }
    d = d - 1
  }
  0
}

///|
pub fn ResolvedPos::same_parent(
  self : ResolvedPos,
  other : ResolvedPos,
) -> Bool {
  self.pos - self.parent_offset == other.pos - other.parent_offset
}

///|
pub fn ResolvedPos::node_after(self : ResolvedPos) -> Node? {
  let parent = self.parent()
  let idx = self.index(self.depth())
  if idx < parent.content.children.length() {
    Some(parent.content.children[idx])
  } else {
    None
  }
}

///|
pub fn ResolvedPos::node_before(self : ResolvedPos) -> Node? {
  let parent = self.parent()
  let idx = self.index(self.depth())
  if idx > 0 && idx - 1 < parent.content.children.length() {
    Some(parent.content.children[idx - 1])
  } else {
    None
  }
}

///|
pub fn ResolvedPos::marks(self : ResolvedPos) -> Array[Mark] {
  let parent = self.parent()
  let idx = self.index(self.depth())
  if self.parent_offset == 0 {
    return []
  }
  if idx < parent.content.children.length() {
    let child = parent.content.children[idx]
    if child.is_text() {
      return child.marks
    }
  }
  if idx > 0 {
    let prev = parent.content.children[idx - 1]
    if prev.is_text() {
      return prev.marks
    }
  }
  []
}

///|
pub(all) struct NodeRange {
  from : ResolvedPos
  to : ResolvedPos
  depth : Int32
}

///|
pub fn ResolvedPos::block_range(
  self : ResolvedPos,
  other : ResolvedPos,
) -> NodeRange? {
  let mut d = self.shared_depth(other.pos)
  while d >= 0 {
    let n = self.node(d)
    if !n.is_text() {
      return Some({ from: self, to: other, depth: d, })
    }
    if d == 0 {
      break
    }
    d = d - 1
  }
  None
}

///|
pub fn NodeRange::start(self : NodeRange) -> Int32 {
  self.from.start(self.depth)
}

///|
pub fn NodeRange::end(self : NodeRange) -> Int32 {
  self.to.end(self.depth)
}

///|
pub fn NodeRange::parent(self : NodeRange) -> Node {
  self.from.node(self.depth)
}
