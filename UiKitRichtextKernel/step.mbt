///|
/// Atomic, invertible, mappable `Step`s.
#derive(Eq, Debug)
pub(all) enum StepError {
  Apply(String)
  Invalid(String)
}

///|
#derive(Eq)
pub(all) enum Step {
  ReplaceStep(from~ : Int32, to~ : Int32, slice~ : Slice, structure~ : Bool)
  ReplaceAroundStep(
    from~ : Int32,
    to~ : Int32,
    gap_from~ : Int32,
    gap_to~ : Int32,
    slice~ : Slice,
    insert~ : Int32,
    structure~ : Bool,
  )
  AddMarkStep(from~ : Int32, to~ : Int32, mark~ : Mark)
  RemoveMarkStep(from~ : Int32, to~ : Int32, mark~ : Mark)
  AttrStep(pos~ : Int32, attr~ : String, value~ : AttrValue)
}

///|
fn transform_marks_in_fragment(
  frag : Fragment,
  from : Int32,
  to : Int32,
  base : Int32,
  f : (Node) -> Node,
) -> Fragment {
  let out : Array[Node] = []
  let mut pos = base
  for child in frag.children {
    let end = pos + child.node_size()
    if end <= from || pos >= to {
      out.push(child)
    } else if child.is_text() {
      let t = child.text.unwrap_or("")
      let a = if from > pos { from - pos } else { 0 }
      let b = if to < end { to - pos } else { t.length() }
      if a > 0 {
        out.push(
          Node::text(
            t.clamped_view(start=0, end=a).to_owned(),
            marks=child.marks,
          ),
        )
      }
      if a < b {
        let mid = Node::text(
          t.clamped_view(start=a, end=b).to_owned(),
          marks=child.marks,
        )
        out.push(f(mid))
      }
      if b < t.length() {
        out.push(
          Node::text(
            t.clamped_view(start=b, end=t.length()).to_owned(),
            marks=child.marks,
          ),
        )
      }
    } else {
      let inner = transform_marks_in_fragment(
        child.content,
        from,
        to,
        pos + 1,
        f,
      )
      out.push(child.copy(inner))
    }
    pos = end
  }
  Fragment::from_array(out)
}

///|
fn update_node_at(
  parent : Node,
  target_pos : Int32,
  base : Int32,
  f : (Node) -> Result[Node, StepError],
) -> Result[Node, StepError] {
  let mut pos = base
  let mut i = 0
  while i < parent.content.children.length() {
    let child = parent.content.children[i]
    let end = pos + child.node_size()
    if pos == target_pos {
      match f(child) {
        Ok(updated) =>
          return Ok(parent.copy(parent.content.replace_child(i, updated)))
        Err(e) => return Err(e)
      }
    }
    if target_pos > pos && target_pos < end && !child.is_text() {
      match update_node_at(child, target_pos, pos + 1, f) {
        Ok(updated_child) =>
          return Ok(parent.copy(parent.content.replace_child(i, updated_child)))
        Err(e) => return Err(e)
      }
    }
    pos = end
    i = i + 1
  }
  Err(StepError::Apply("no node at position \{target_pos}"))
}

///|
fn node_at_pos(doc : Node, target_pos : Int32) -> Node? {
  let mut cur = doc
  let mut rem = target_pos
  while true {
    let (idx, start) = cur.content.find_index(rem)
    if idx >= cur.content.children.length() {
      return None
    }
    let child = cur.content.children[idx]
    if start == rem {
      return Some(child)
    }
    if child.is_text() || rem >= start + child.node_size() {
      return None
    }
    cur = child
    rem = rem - start - 1
  }
  None
}

///|
/// Apply `self` to `doc`, returning the updated `Node` or a `StepError`.
pub fn Step::apply(
  self : Step,
  schema : Schema,
  doc : Node,
) -> Result[Node, StepError] {
  match self {
    ReplaceStep(from~, to~, slice~, ..) =>
      match doc.replace(from, to, slice) {
        Ok(n) => Ok(n)
        Err(e) => Err(StepError::Apply(e))
      }
    ReplaceAroundStep(from~, to~, gap_from~, gap_to~, slice~, insert~, ..) => {
      if from < 0 ||
        gap_from < from ||
        gap_to < gap_from ||
        to < gap_to ||
        to > doc.content.size {
        return Err(StepError::Apply("invalid ReplaceAroundStep bounds"))
      }
      let gap = doc.slice(gap_from, gap_to)
      let placed = match slice.content.children.length() {
        0 => gap
        _ => {
          // Insert `gap.content` at `insert` inside `slice.content`
          let dummy = Node::create(
            schema,
            schema.top_node,
            content=slice.content,
          )
          match dummy.replace(insert, insert, gap) {
            Ok(placed_doc) =>
              {
                content: placed_doc.content,
                open_start: slice.open_start,
                open_end: slice.open_end,
              }
            Err(e) => return Err(StepError::Apply(e))
          }
        }
      }
      match doc.replace(from, to, placed) {
        Ok(n) => Ok(n)
        Err(e) => Err(StepError::Apply(e))
      }
    }
    AddMarkStep(from~, to~, mark~) => {
      let updated = transform_marks_in_fragment(doc.content, from, to, 0, n => {
        n.with_marks(add_mark_to_set(schema, n.marks, mark))
      })
      Ok(doc.copy(updated))
    }
    RemoveMarkStep(from~, to~, mark~) => {
      let updated = transform_marks_in_fragment(doc.content, from, to, 0, n => {
        n.with_marks(remove_mark_from_set(n.marks, mark))
      })
      Ok(doc.copy(updated))
    }
    AttrStep(pos~, attr~, value~) =>
      update_node_at(doc, pos, 0, n => {
        Ok(n.with_attrs(n.attrs.set_attr(attr, value)))
      })
  }
}

///|
/// Position map for this step.
pub fn Step::get_map(self : Step) -> StepMap {
  match self {
    ReplaceStep(from~, to~, slice~, ..) =>
      StepMap::new([from, to - from, slice.size()])
    ReplaceAroundStep(from~, to~, gap_from~, gap_to~, slice~, insert~, ..) => {
      let gap_size = gap_to - gap_from
      let slice_sz = slice.size()
      StepMap::new([
        from,
        gap_from - from,
        insert,
        gap_to,
        to - gap_to,
        slice_sz - insert - gap_size + (gap_to - gap_from),
      ])
    }
    AddMarkStep(..) | RemoveMarkStep(..) | AttrStep(..) => StepMap::empty()
  }
}

///|
/// Compute the inverse step relative to `before_doc` (the document before this step ran).
pub fn Step::invert(self : Step, before_doc : Node) -> Step {
  match self {
    ReplaceStep(from~, to~, slice~, structure~) =>
      ReplaceStep(
        from~,
        to=from + slice.size(),
        slice=before_doc.slice(from, to),
        structure~,
      )
    ReplaceAroundStep(
      from~,
      to~,
      gap_from~,
      gap_to~,
      slice~,
      insert~,
      structure~,
    ) => {
      let gap = before_doc.slice(from, to)
      let _ = gap
      let new_to = from + slice.size() + (gap_to - gap_from)
      let new_gap_from = from + insert
      let new_gap_to = new_gap_from + (gap_to - gap_from)
      let before_left = before_doc.slice(from, gap_from)
      let before_right = before_doc.slice(gap_to, to)
      let merged : Slice = {
        content: before_left.content.append(before_right.content),
        open_start: before_left.open_start,
        open_end: before_right.open_end,
      }
      ReplaceAroundStep(
        from~,
        to=new_to,
        gap_from=new_gap_from,
        gap_to=new_gap_to,
        slice=merged,
        insert=before_left.size(),
        structure~,
      )
    }
    AddMarkStep(from~, to~, mark~) => RemoveMarkStep(from~, to~, mark~)
    RemoveMarkStep(from~, to~, mark~) => AddMarkStep(from~, to~, mark~)
    AttrStep(pos~, attr~, ..) => {
      let prev_val = match node_at_pos(before_doc, pos) {
        Some(n) => n.attrs.get(attr).unwrap_or(AttrValue::Null)
        None => AttrValue::Null
      }
      AttrStep(pos~, attr~, value=prev_val)
    }
  }
}

///|
/// Remap `self` through `mapping`; returns `None` if the affected range was deleted.
pub fn Step::map(self : Step, mapping : Mapping) -> Step? {
  match self {
    ReplaceStep(from~, to~, slice~, structure~) => {
      let r_from = mapping.map_result(from, assoc=1)
      let r_to = mapping.map_result(to, assoc=-1)
      if r_from.deleted_across && r_to.deleted_across {
        return None
      }
      let nf = r_from.pos
      let nt = if r_to.pos < nf { nf } else { r_to.pos }
      Some(ReplaceStep(from=nf, to=nt, slice~, structure~))
    }
    ReplaceAroundStep(
      from~,
      to~,
      gap_from~,
      gap_to~,
      slice~,
      insert~,
      structure~,
    ) => {
      let rf = mapping.map_result(from, assoc=1)
      let rt = mapping.map_result(to, assoc=-1)
      let rgf = mapping.map_result(gap_from, assoc=-1)
      let rgt = mapping.map_result(gap_to, assoc=1)
      if rf.deleted || rt.deleted || rgf.deleted || rgt.deleted {
        return None
      }
      Some(
        ReplaceAroundStep(
          from=rf.pos,
          to=rt.pos,
          gap_from=rgf.pos,
          gap_to=rgt.pos,
          slice~,
          insert~,
          structure~,
        ),
      )
    }
    AddMarkStep(from~, to~, mark~) => {
      let nf = mapping.map(from, assoc=1)
      let nt = mapping.map(to, assoc=-1)
      if nf >= nt {
        None
      } else {
        Some(AddMarkStep(from=nf, to=nt, mark~))
      }
    }
    RemoveMarkStep(from~, to~, mark~) => {
      let nf = mapping.map(from, assoc=1)
      let nt = mapping.map(to, assoc=-1)
      if nf >= nt {
        None
      } else {
        Some(RemoveMarkStep(from=nf, to=nt, mark~))
      }
    }
    AttrStep(pos~, attr~, value~) => {
      let r = mapping.map_result(pos, assoc=1)
      if r.deleted {
        None
      } else {
        Some(AttrStep(pos=r.pos, attr~, value~))
      }
    }
  }
}

///|
/// Try to coalesce two consecutive `ReplaceStep`s when adjacent (typing/backspacing).
pub fn Step::merge(self : Step, other : Step) -> Step? {
  match (self, other) {
    (
      ReplaceStep(from=f1, to=t1, slice=s1, structure=false),
      ReplaceStep(from=f2, to=t2, slice=s2, structure=false),
    ) => {
      if s1.open_start == 0 &&
        s1.open_end == 0 &&
        s2.open_start == 0 &&
        s2.open_end == 0 {
        let end1 = f1 + s1.size()
        if f2 == end1 && t2 == end1 {
          return Some(
            ReplaceStep(
              from=f1,
              to=t1,
              slice={
                content: s1.content.append(s2.content),
                open_start: 0,
                open_end: 0,
              },
              structure=false,
            ),
          )
        }
        if t2 == f1 && f2 < t2 && s2.size() == 0 {
          return Some(ReplaceStep(from=f2, to=t1, slice=s1, structure=false))
        }
      }
      None
    }
    _ => None
  }
}
