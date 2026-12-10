///|
/// Document `Transform` builder accumulating steps, docs, and `Mapping`.
pub(all) struct Transform {
  schema : Schema
  mut doc : Node
  steps : Array[Step]
  docs : Array[Node]
  mapping : Mapping
}

///|
pub fn Transform::new(schema : Schema, doc : Node) -> Transform {
  { schema, doc, steps: [], docs: [], mapping: Mapping::new(), }
}

///|
pub fn Transform::step(
  self : Transform,
  step : Step,
) -> Result[Unit, StepError] {
  match step.apply(self.schema, self.doc) {
    Err(e) => Err(e)
    Ok(next_doc) => {
      self.docs.push(self.doc)
      self.steps.push(step)
      self.mapping.append_map(step.get_map())
      self.doc = next_doc
      Ok(())
    }
  }
}

///|
pub fn Transform::replace(
  self : Transform,
  from : Int32,
  to : Int32,
  slice~ : Slice = Slice::empty(),
) -> Result[Unit, StepError] {
  self.step(ReplaceStep(from~, to~, slice~, structure=false))
}

///|
pub fn Transform::delete(
  self : Transform,
  from : Int32,
  to : Int32,
) -> Result[Unit, StepError] {
  self.replace(from, to, slice=Slice::empty())
}

///|
pub fn Transform::insert(
  self : Transform,
  pos : Int32,
  nodes : Array[Node],
) -> Result[Unit, StepError] {
  self.replace(pos, pos, slice={
    content: Fragment::from_array(nodes),
    open_start: 0,
    open_end: 0,
  })
}

///|
pub fn Transform::insert_text(
  self : Transform,
  text : String,
  from : Int32,
  to~ : Int32 = -1,
  marks~ : Array[Mark] = [],
) -> Result[Unit, StepError] {
  let end = if to < 0 { from } else { to }
  let content = if text == "" {
    Fragment::empty()
  } else {
    Fragment::from_array([Node::text(text, marks~)])
  }
  self.replace(from, end, slice={ content, open_start: 0, open_end: 0, })
}

///|
pub fn Transform::add_mark(
  self : Transform,
  from : Int32,
  to : Int32,
  mark : Mark,
) -> Result[Unit, StepError] {
  self.step(AddMarkStep(from~, to~, mark~))
}

///|
pub fn Transform::remove_mark(
  self : Transform,
  from : Int32,
  to : Int32,
  mark : Mark,
) -> Result[Unit, StepError] {
  self.step(RemoveMarkStep(from~, to~, mark~))
}

///|
pub fn Transform::set_node_attr(
  self : Transform,
  pos : Int32,
  attr : String,
  value : AttrValue,
) -> Result[Unit, StepError] {
  self.step(AttrStep(pos~, attr~, value~))
}

///|
/// Split the block around `pos` (`depth` levels up from `pos.depth()`, default 1).
pub fn Transform::split(
  self : Transform,
  pos : Int32,
  depth~ : Int32 = 1,
) -> Result[Unit, StepError] {
  let r = self.doc.resolve(pos)
  if depth < 1 || depth > r.depth() {
    return Err(StepError::Invalid("invalid split depth \{depth}"))
  }
  let mut frag = Fragment::empty()
  let mut d = r.depth()
  let limit = r.depth() - depth + 1
  while d >= limit {
    let n = r.node(d)
    let cloned = Node::create(
      self.schema,
      n.type_name,
      attrs=n.attrs,
      content=frag,
      marks=n.marks,
    )
    frag = Fragment::from_array([cloned])
    d = d - 1
  }
  let slice : Slice = { content: frag, open_start: depth, open_end: depth, }
  self.step(ReplaceStep(from=pos, to=pos, slice~, structure=true))
}

///|
/// Join the blocks immediately before and after `pos` (`depth` levels).
pub fn Transform::join(
  self : Transform,
  pos : Int32,
  depth~ : Int32 = 1,
) -> Result[Unit, StepError] {
  if pos < depth || pos + depth > self.doc.content.size {
    return Err(StepError::Invalid("cannot join at \{pos}"))
  }
  self.step(
    ReplaceStep(
      from=pos - depth,
      to=pos + depth,
      slice=Slice::empty(),
      structure=true,
    ),
  )
}

///|
/// Change the block node wrapping `[from, to)` to `type_name` with `attrs`.
pub fn Transform::set_block_type(
  self : Transform,
  from : Int32,
  to : Int32,
  type_name : String,
  attrs~ : Attrs = Attrs::empty(),
) -> Result[Unit, StepError] {
  let r = self.doc.resolve(from)
  if r.depth() == 0 {
    return Err(StepError::Invalid("cannot set_block_type on document root"))
  }
  let d = r.depth()
  let start = r.before(d)
  let end = r.after(d)
  let _ = to
  let cur = r.node(d)
  let replacement = Node::create(
    self.schema,
    type_name,
    attrs~,
    content=cur.content,
    marks=cur.marks,
  )
  self.step(
    ReplaceStep(
      from=start,
      to=end,
      slice={
        content: Fragment::from_array([replacement]),
        open_start: 0,
        open_end: 0,
      },
      structure=true,
    ),
  )
}
