///|
/// Immutable `Selection`, `Transaction`, and `EditorState`.
#derive(Eq, Debug)
pub(all) enum Selection {
  TextSelection(anchor~ : Int32, head~ : Int32)
  NodeSelection(pos~ : Int32)
  AllSelection(size~ : Int32)
}

///|
pub fn Selection::cursor(pos : Int32) -> Selection {
  TextSelection(anchor=pos, head=pos)
}

///|
pub fn Selection::from(self : Selection) -> Int32 {
  match self {
    TextSelection(anchor~, head~) => if anchor <= head { anchor } else { head }
    NodeSelection(pos~) => pos
    AllSelection(..) => 0
  }
}

///|
pub fn Selection::to(self : Selection, doc~ : Node? = None) -> Int32 {
  match self {
    TextSelection(anchor~, head~) => if anchor >= head { anchor } else { head }
    NodeSelection(pos~) =>
      match doc {
        Some(d) =>
          match d.resolve(pos).node_after() {
            Some(n) => pos + n.node_size()
            None => pos + 1
          }
        None => pos + 1
      }
    AllSelection(size~) => size
  }
}

///|
pub fn Selection::anchor(self : Selection) -> Int32 {
  match self {
    TextSelection(anchor~, ..) => anchor
    NodeSelection(pos~) => pos
    AllSelection(..) => 0
  }
}

///|
pub fn Selection::head(self : Selection) -> Int32 {
  match self {
    TextSelection(head~, ..) => head
    NodeSelection(pos~) => pos
    AllSelection(size~) => size
  }
}

///|
pub fn Selection::is_empty(self : Selection) -> Bool {
  match self {
    TextSelection(anchor~, head~) => anchor == head
    NodeSelection(..) => false
    AllSelection(size~) => size == 0
  }
}

///|
pub fn Selection::map(
  self : Selection,
  doc : Node,
  mapping : Mapping,
) -> Selection {
  let max_pos = doc.content.size
  fn clamp(p : Int32) -> Int32 {
    if p < 0 {
      0
    } else if p > max_pos {
      max_pos
    } else {
      p
    }
  }
  match self {
    TextSelection(anchor~, head~) =>
      TextSelection(
        anchor=clamp(mapping.map(anchor)),
        head=clamp(mapping.map(head)),
      )
    NodeSelection(pos~) => {
      let r = mapping.map_result(pos, assoc=1)
      if r.deleted {
        TextSelection(anchor=clamp(r.pos), head=clamp(r.pos))
      } else {
        NodeSelection(pos=clamp(r.pos))
      }
    }
    AllSelection(..) => AllSelection(size=max_pos)
  }
}

///|
pub(all) struct Transaction {
  transform : Transform
  mut selection : Selection?
  mut stored_marks : Array[Mark]?
  meta : Map[String, String]
  mut time : Int64
  mut add_to_history : Bool
}

///|
pub fn Transaction::new(
  schema : Schema,
  doc : Node,
  selection : Selection,
  time~ : Int64 = 0L,
) -> Transaction {
  {
    transform: Transform::new(schema, doc),
    selection: Some(selection),
    stored_marks: None,
    meta: Map([]),
    time,
    add_to_history: true,
  }
}

///|
pub fn Transaction::set_selection(
  self : Transaction,
  sel : Selection,
) -> Transaction {
  self.selection = Some(sel)
  self
}

///|
pub fn Transaction::set_meta(
  self : Transaction,
  key : String,
  val : String,
) -> Transaction {
  self.meta.set(key, val)
  self
}

///|
pub fn Transaction::set_add_to_history(
  self : Transaction,
  flag : Bool,
) -> Transaction {
  self.add_to_history = flag
  self
}

///|
pub fn Transaction::doc(self : Transaction) -> Node {
  self.transform.doc
}

///|
pub fn Transaction::steps(self : Transaction) -> Array[Step] {
  self.transform.steps
}

///|
pub fn Transaction::mapping(self : Transaction) -> Mapping {
  self.transform.mapping
}

///|
pub fn Transaction::insert_text(
  self : Transaction,
  text : String,
  from? : Int32,
  to? : Int32,
) -> Result[Unit, StepError] {
  let sel = self.selection.unwrap_or(Selection::cursor(0))
  let f = from.unwrap_or(sel.from())
  let t = to.unwrap_or(sel.to(doc=Some(self.transform.doc)))
  let marks = self.stored_marks.unwrap_or(self.transform.doc.resolve(f).marks())
  match self.transform.insert_text(text, f, to=t, marks~) {
    Err(e) => Err(e)
    Ok(_) => {
      let next_pos = f + text.length()
      self.selection = Some(Selection::cursor(next_pos))
      Ok(())
    }
  }
}

///|
pub fn Transaction::delete_selection(
  self : Transaction,
) -> Result[Unit, StepError] {
  let sel = self.selection.unwrap_or(Selection::cursor(0))
  let f = sel.from()
  let t = sel.to(doc=Some(self.transform.doc))
  if f >= t {
    return Ok(())
  }
  match self.transform.delete(f, t) {
    Err(e) => Err(e)
    Ok(_) => {
      self.selection = Some(Selection::cursor(f))
      Ok(())
    }
  }
}

///|
pub(all) struct EditorState {
  schema : Schema
  doc : Node
  selection : Selection
  stored_marks : Array[Mark]
  history : HistoryState
}

///|
pub fn EditorState::create(
  schema : Schema,
  doc~ : Node? = None,
  selection~ : Selection? = None,
) -> EditorState {
  let d = match doc {
    Some(n) => n
    None =>
      Node::create(
        schema,
        schema.top_node,
        content=Fragment::from_array([Node::create(schema, "paragraph")]),
      )
  }
  let sel = selection.unwrap_or(
    Selection::cursor(if d.content.size > 0 { 1 } else { 0 }),
  )
  {
    schema,
    doc: d,
    selection: sel,
    stored_marks: [],
    history: HistoryState::empty(),
  }
}

///|
pub fn EditorState::tr(self : EditorState, time~ : Int64 = 0L) -> Transaction {
  Transaction::new(self.schema, self.doc, self.selection, time~)
}

///|
pub fn EditorState::apply(self : EditorState, tr : Transaction) -> EditorState {
  let new_doc = tr.doc()
  let new_sel = match tr.selection {
    Some(s) => s
    None => self.selection.map(new_doc, tr.mapping())
  }
  let new_marks = tr.stored_marks.unwrap_or(self.stored_marks)
  let new_history = history_apply(self.history, tr, self.selection)
  {
    schema: self.schema,
    doc: new_doc,
    selection: new_sel,
    stored_marks: new_marks,
    history: new_history,
  }
}
