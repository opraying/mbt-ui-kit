///|
/// Immutable `Mark`, `Fragment`, `Node`, and `Slice`.
#derive(Eq)
pub(all) struct Mark {
  type_name : String
  attrs : Attrs
}

///|
pub fn Mark::new(type_name : String, attrs~ : Attrs = Attrs::empty()) -> Mark {
  { type_name, attrs, }
}

///|
pub fn marks_eq(a : Array[Mark], b : Array[Mark]) -> Bool {
  if a.length() != b.length() {
    return false
  }
  let mut i = 0
  while i < a.length() {
    if a[i] != b[i] {
      return false
    }
    i = i + 1
  }
  true
}

///|
pub fn add_mark_to_set(
  schema : Schema,
  marks : Array[Mark],
  mark : Mark,
) -> Array[Mark] {
  let excludes = match schema.mark_type(mark.type_name) {
    Some(mt) => mt.excludes
    None => [mark.type_name]
  }
  let excl_all = excludes.contains("*")
  let out : Array[Mark] = []
  let mut inserted = false
  for m in marks {
    if m == mark {
      return marks
    }
    if excl_all || excludes.contains(m.type_name) {
      continue
    }
    if !inserted && mark.type_name < m.type_name {
      out.push(mark)
      inserted = true
    }
    out.push(m)
  }
  if !inserted {
    out.push(mark)
  }
  out
}

///|
pub fn remove_mark_from_set(marks : Array[Mark], mark : Mark) -> Array[Mark] {
  let out : Array[Mark] = []
  for m in marks {
    if m != mark {
      out.push(m)
    }
  }
  out
}

///|
pub fn has_mark(marks : Array[Mark], type_name : String) -> Bool {
  for m in marks {
    if m.type_name == type_name {
      return true
    }
  }
  false
}

///|
pub(all) struct Fragment {
  children : Array[Node]
  size : Int32
}

///|
pub(all) struct Node {
  type_name : String
  attrs : Attrs
  content : Fragment
  marks : Array[Mark]
  text : String?
}

///|
pub impl Eq for Fragment with fn equal(self, other) {
  if self.size != other.size ||
    self.children.length() != other.children.length() {
    return false
  }
  let mut i = 0
  while i < self.children.length() {
    if self.children[i] != other.children[i] {
      return false
    }
    i = i + 1
  }
  true
}

///|
pub impl Eq for Node with fn equal(self, other) {
  self.type_name == other.type_name &&
  self.attrs == other.attrs &&
  self.content == other.content &&
  marks_eq(self.marks, other.marks) &&
  self.text == other.text
}

///|
#derive(Eq)
pub(all) struct Slice {
  content : Fragment
  open_start : Int32
  open_end : Int32
}

///|
pub fn Fragment::empty() -> Fragment {
  { children: [], size: 0, }
}

///|
pub fn Fragment::from_array(nodes : Array[Node]) -> Fragment {
  let normalized : Array[Node] = []
  let mut size = 0
  for n in nodes {
    match n.text {
      Some(t) => {
        if t == "" {
          continue
        }
        if normalized.length() > 0 {
          let last_idx = normalized.length() - 1
          let last = normalized[last_idx]
          match last.text {
            Some(lt) if marks_eq(last.marks, n.marks) => {
              normalized[last_idx] = {
                type_name: "text",
                attrs: Attrs::empty(),
                content: Fragment::empty(),
                marks: last.marks,
                text: Some(lt + t),
              }
              size = size + t.length()
              continue
            }
            _ => ()
          }
        }
        normalized.push(n)
        size = size + t.length()
      }
      None => {
        normalized.push(n)
        size = size + n.node_size()
      }
    }
  }
  { children: normalized, size, }
}

///|
pub fn Fragment::child_count(self : Fragment) -> Int32 {
  self.children.length()
}

///|
pub fn Fragment::child(self : Fragment, index : Int32) -> Node {
  self.children[index]
}

///|
pub fn Fragment::append(self : Fragment, other : Fragment) -> Fragment {
  if self.children.length() == 0 {
    return other
  }
  if other.children.length() == 0 {
    return self
  }
  let merged : Array[Node] = []
  for c in self.children {
    merged.push(c)
  }
  for c in other.children {
    merged.push(c)
  }
  Fragment::from_array(merged)
}

///|
pub fn Fragment::replace_child(
  self : Fragment,
  index : Int32,
  node : Node,
) -> Fragment {
  let copy : Array[Node] = []
  let mut i = 0
  while i < self.children.length() {
    if i == index {
      copy.push(node)
    } else {
      copy.push(self.children[i])
    }
    i = i + 1
  }
  Fragment::from_array(copy)
}

///|
pub fn Fragment::find_index(self : Fragment, pos : Int32) -> (Int32, Int32) {
  if pos == 0 {
    return (0, 0)
  }
  if pos >= self.size {
    return (self.children.length(), self.size)
  }
  let mut cur = 0
  let mut i = 0
  while i < self.children.length() {
    let child_sz = self.children[i].node_size()
    let end = cur + child_sz
    if end > pos {
      return (i, cur)
    }
    cur = end
    i = i + 1
  }
  (self.children.length(), self.size)
}

///|
pub fn Fragment::cut(self : Fragment, from : Int32, to : Int32) -> Fragment {
  if from >= to {
    return Fragment::empty()
  }
  let result : Array[Node] = []
  let mut pos = 0
  for child in self.children {
    let end = pos + child.node_size()
    if end > from && pos < to {
      match child.text {
        Some(t) => {
          let a = if from > pos { from - pos } else { 0 }
          let b = if to < end { to - pos } else { t.length() }
          if a < b {
            result.push(
              Node::text(
                t.clamped_view(start=a, end=b).to_owned(),
                marks=child.marks,
              ),
            )
          }
        }
        None => {
          let inner_from = if from > pos + 1 { from - pos - 1 } else { 0 }
          let inner_to = if to < end - 1 {
            to - pos - 1
          } else {
            child.content.size
          }
          result.push(child.copy(child.content.cut(inner_from, inner_to)))
        }
      }
    }
    pos = end
  }
  Fragment::from_array(result)
}

///|
pub fn Node::node_size(self : Node) -> Int32 {
  match self.text {
    Some(t) => t.length()
    None => 2 + self.content.size
  }
}

///|
pub fn Node::is_text(self : Node) -> Bool {
  self.text is Some(_)
}

///|
pub fn Node::is_leaf(self : Node, schema : Schema) -> Bool {
  match schema.node_type(self.type_name) {
    Some(nt) => nt.is_leaf
    None => self.text is Some(_) || self.content.children.length() == 0
  }
}

///|
pub fn Node::is_inline(self : Node, schema : Schema) -> Bool {
  match schema.node_type(self.type_name) {
    Some(nt) => nt.is_inline
    None => self.text is Some(_)
  }
}

///|
pub fn Node::child_count(self : Node) -> Int32 {
  self.content.children.length()
}

///|
pub fn Node::child(self : Node, index : Int32) -> Node {
  self.content.children[index]
}

///|
pub fn Node::text(value : String, marks~ : Array[Mark] = []) -> Node {
  {
    type_name: "text",
    attrs: Attrs::empty(),
    content: Fragment::empty(),
    marks,
    text: Some(value),
  }
}

///|
pub fn Node::create(
  schema : Schema,
  type_name : String,
  attrs~ : Attrs = Attrs::empty(),
  content~ : Fragment = Fragment::empty(),
  marks~ : Array[Mark] = [],
) -> Node {
  let merged_attrs = match schema.node_type(type_name) {
    Some(nt) => {
      let m : Map[String, AttrValue] = Map([])
      for k, sp in nt.spec.attrs {
        match sp.default_val {
          Some(v) => m.set(k, v)
          None => ()
        }
      }
      for k, v in attrs.values {
        m.set(k, v)
      }
      { values: m, }
    }
    None => attrs
  }
  { type_name, attrs: merged_attrs, content, marks, text: None, }
}

///|
pub fn Node::copy(self : Node, content : Fragment) -> Node {
  {
    type_name: self.type_name,
    attrs: self.attrs,
    content,
    marks: self.marks,
    text: self.text,
  }
}

///|
pub fn Node::with_marks(self : Node, marks : Array[Mark]) -> Node {
  {
    type_name: self.type_name,
    attrs: self.attrs,
    content: self.content,
    marks,
    text: self.text,
  }
}

///|
pub fn Node::with_attrs(self : Node, attrs : Attrs) -> Node {
  {
    type_name: self.type_name,
    attrs,
    content: self.content,
    marks: self.marks,
    text: self.text,
  }
}

///|
pub fn Node::text_content(self : Node) -> String {
  let sb = StringBuilder()
  fn walk(node : Node) -> Unit {
    match node.text {
      Some(t) => sb.write_string(t)
      None =>
        for c in node.content.children {
          walk(c)
        }
    }
  }
  walk(self)
  sb.to_string()
}

///|
pub fn Node::check_valid(self : Node, schema : Schema) -> Bool {
  match schema.node_type(self.type_name) {
    None => false
    Some(nt) => {
      if self.is_text() {
        return true
      }
      let names : Array[String] = []
      for c in self.content.children {
        names.push(c.type_name)
        if !c.check_valid(schema) {
          return false
        }
      }
      nt.check_content_names(names)
    }
  }
}

///|
pub fn Slice::empty() -> Slice {
  { content: Fragment::empty(), open_start: 0, open_end: 0, }
}

///|
pub fn Slice::size(self : Slice) -> Int32 {
  self.content.size - self.open_start - self.open_end
}

///|
fn replace_outer(
  from : ResolvedPos,
  to : ResolvedPos,
  slice : Slice,
  depth : Int32,
) -> Result[Node, String] {
  let node = from.node(depth)
  let index = from.index(depth)
  if index == to.index(depth) &&
    depth < from.depth() &&
    depth < to.depth() &&
    from.depth() > depth &&
    to.depth() > depth &&
    depth < slice.open_start &&
    depth < slice.open_end {
    // Wait: descend only when slice is open at both ends past `depth`? No:
    // replace descends when from.index(depth) == to.index(depth)
    // depth < from.depth -... Let's handle cleanly via standard replace_tree!
    ()
  }
  let _ = node
  Err("unused")
}

///|
fn unwrap_slice_level(slice : Slice) -> Slice {
  if slice.open_start == 0 && slice.open_end == 0 {
    return slice
  }
  slice
}

///|
/// `Node::replace(from, to, slice)`.
pub fn Node::replace(
  self : Node,
  from_pos : Int32,
  to_pos : Int32,
  slice : Slice,
) -> Result[Node, String] {
  if from_pos < 0 || to_pos < from_pos || to_pos > self.content.size {
    return Err(
      "replace range [\{from_pos}, \{to_pos}) out of bounds 0..\{self.content.size}",
    )
  }
  let from = self.resolve(from_pos)
  let to = self.resolve(to_pos)
  if slice.open_start > from.depth() || slice.open_end > to.depth() {
    return Err("slice open depth exceeds document depth")
  }
  replace_at_depth(from, to, slice, 0)
}

///|
fn replace_at_depth(
  from : ResolvedPos,
  to : ResolvedPos,
  slice : Slice,
  depth : Int32,
) -> Result[Node, String] {
  let parent = from.node(depth)
  if depth < from.depth() &&
    depth < to.depth() &&
    from.index(depth) == to.index(depth) {
    if slice.open_start == 0 && slice.open_end == 0 {
      match replace_at_depth(from, to, slice, depth + 1) {
        Ok(updated_child) =>
          return Ok(
            parent.copy(
              parent.content.replace_child(from.index(depth), updated_child),
            ),
          )
        Err(e) => return Err(e)
      }
    } else if slice.open_start > 0 &&
      slice.open_end > 0 &&
      slice.content.children.length() == 1 {
      let inner_node = slice.content.children[0]
      let inner_slice : Slice = {
        content: inner_node.content,
        open_start: slice.open_start - 1,
        open_end: slice.open_end - 1,
      }
      match replace_at_depth(from, to, inner_slice, depth + 1) {
        Ok(updated_child) =>
          return Ok(
            parent.copy(
              parent.content.replace_child(from.index(depth), updated_child),
            ),
          )
        Err(e) => return Err(e)
      }
    }
  }
  let start_frag = parent.content.cut(0, from.pos - from.start(depth))
  let end_frag = parent.content.cut(
    to.pos - to.start(depth),
    parent.content.size,
  )
  let placed = build_placed_fragment(from, to, slice, depth)
  let combined = start_frag.append(placed).append(end_frag)
  Ok(parent.copy(combined))
}

///|
fn build_placed_fragment(
  from : ResolvedPos,
  to : ResolvedPos,
  slice : Slice,
  depth : Int32,
) -> Fragment {
  let _ = unwrap_slice_level(slice)
  if slice.open_start == 0 && slice.open_end == 0 {
    return slice.content
  }
  let kids = slice.content.children
  if kids.length() == 0 {
    if depth < from.depth() && depth < to.depth() {
      let left_node = from.node(depth + 1)
      let left_cut = left_node.content.cut(0, from.pos - from.start(depth + 1))
      let right_node = to.node(depth + 1)
      let right_cut = right_node.content.cut(
        to.pos - to.start(depth + 1),
        right_node.content.size,
      )
      return Fragment::from_array([left_node.copy(left_cut.append(right_cut))])
    }
    return Fragment::empty()
  }
  let out : Array[Node] = []
  // Left boundary
  let first = kids[0]
  let merged_first = if slice.open_start > 0 && depth < from.depth() {
    let left_node = from.node(depth + 1)
    let left_cut = left_node.content.cut(0, from.pos - from.start(depth + 1))
    if kids.length() == 1 && slice.open_end > 0 && depth < to.depth() {
      let right_node = to.node(depth + 1)
      let right_cut = right_node.content.cut(
        to.pos - to.start(depth + 1),
        right_node.content.size,
      )
      left_node.copy(left_cut.append(first.content).append(right_cut))
    } else {
      left_node.copy(left_cut.append(first.content))
    }
  } else if kids.length() == 1 && slice.open_end > 0 && depth < to.depth() {
    let right_node = to.node(depth + 1)
    let right_cut = right_node.content.cut(
      to.pos - to.start(depth + 1),
      right_node.content.size,
    )
    first.copy(first.content.append(right_cut))
  } else {
    first
  }
  out.push(merged_first)
  let mut i = 1
  while i < kids.length() - 1 {
    out.push(kids[i])
    i = i + 1
  }
  if kids.length() > 1 {
    let last = kids[kids.length() - 1]
    let merged_last = if slice.open_end > 0 && depth < to.depth() {
      let right_node = to.node(depth + 1)
      let right_cut = right_node.content.cut(
        to.pos - to.start(depth + 1),
        right_node.content.size,
      )
      last.copy(last.content.append(right_cut))
    } else {
      last
    }
    out.push(merged_last)
  }
  Fragment::from_array(out)
}

///|
/// Extract a `Slice` from `[from_pos, to_pos)` preserving open depths at shared ancestors.
pub fn Node::slice(self : Node, from_pos : Int32, to_pos : Int32) -> Slice {
  if from_pos >= to_pos {
    return Slice::empty()
  }
  let from = self.resolve(from_pos)
  let to = self.resolve(to_pos)
  let depth = from.shared_depth(to_pos)
  let start = from.start(depth)
  let content = from.node(depth).content.cut(from_pos - start, to_pos - start)
  { content, open_start: from.depth() - depth, open_end: to.depth() - depth, }
}

///|
fn dummy_replace_outer_ref() -> Unit {
  ignore(replace_outer)
}

///|
let _keep_unused_guard : Unit = dummy_replace_outer_ref()
