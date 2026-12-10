///|
/// Immutable rich-text kernel: Schema, Attrs, and ContentMatch.
#derive(Eq, Debug)
pub(all) enum AttrValue {
  Str(String)
  Int(Int32)
  Float(Double)
  Bool(Bool)
  IntList(Array[Int32])
  Null
}

///|
pub(all) struct Attrs {
  values : Map[String, AttrValue]
}

///|
pub impl Eq for Attrs with fn equal(self, other) {
  if self.values.length() != other.values.length() {
    return false
  }
  for k, v in self.values {
    match other.values.get(k) {
      Some(ov) if ov == v => ()
      _ => return false
    }
  }
  true
}

///|
pub fn Attrs::empty() -> Attrs {
  { values: Map([]), }
}

///|
pub fn Attrs::from_pairs(pairs : Array[(String, AttrValue)]) -> Attrs {
  let m : Map[String, AttrValue] = Map([])
  for p in pairs {
    m.set(p.0, p.1)
  }
  { values: m, }
}

///|
pub fn Attrs::get(self : Attrs, key : String) -> AttrValue? {
  self.values.get(key)
}

///|
pub fn Attrs::set_attr(self : Attrs, key : String, val : AttrValue) -> Attrs {
  let m : Map[String, AttrValue] = Map([])
  for k, v in self.values {
    m.set(k, v)
  }
  m.set(key, val)
  { values: m, }
}

///|
pub fn Attrs::get_int(self : Attrs, key : String, fallback : Int32) -> Int32 {
  match self.values.get(key) {
    Some(Int(n)) => n
    _ => fallback
  }
}

///|
pub fn Attrs::get_string(
  self : Attrs,
  key : String,
  fallback : String,
) -> String {
  match self.values.get(key) {
    Some(Str(s)) => s
    _ => fallback
  }
}

///|
pub fn Attrs::get_bool(self : Attrs, key : String, fallback : Bool) -> Bool {
  match self.values.get(key) {
    Some(Bool(b)) => b
    _ => fallback
  }
}

///|
pub(all) struct AttrSpec {
  default_val : AttrValue?
}

///|
pub(all) struct NodeSpec {
  name : String
  content : String
  marks : String // "_" = all, "" = none, or space-separated mark names
  group : String
  inline : Bool
  atom : Bool
  selectable : Bool
  isolating : Bool
  table_role : String
  attrs : Map[String, AttrSpec]
}

///|
pub fn node_spec(
  name : String,
  content~ : String = "",
  marks~ : String = "_",
  group~ : String = "",
  inline~ : Bool = false,
  atom~ : Bool = false,
  selectable~ : Bool = true,
  isolating~ : Bool = false,
  table_role~ : String = "",
  attrs~ : Array[(String, AttrValue?)] = [],
) -> NodeSpec {
  let amap : Map[String, AttrSpec] = Map([])
  for a in attrs {
    amap.set(a.0, { default_val: a.1, })
  }
  {
    name,
    content,
    marks,
    group,
    inline,
    atom,
    selectable,
    isolating,
    table_role,
    attrs: amap,
  }
}

///|
pub(all) struct MarkSpec {
  name : String
  inclusive : Bool
  excludes : String // "_" = excludes all, "" = excludes none, or space-separated names
  attrs : Map[String, AttrSpec]
}

///|
pub fn mark_spec(
  name : String,
  inclusive~ : Bool = true,
  excludes~ : String = "",
  attrs~ : Array[(String, AttrValue?)] = [],
) -> MarkSpec {
  let amap : Map[String, AttrSpec] = Map([])
  for a in attrs {
    amap.set(a.0, { default_val: a.1, })
  }
  { name, inclusive, excludes, attrs: amap, }
}

///|
/// Compiled content expression matcher (`ContentMatch`).
/// Supports sequences, choices `(a | b)`, groups, `*`, `+`, `?`, and exact/range counts.
pub(all) struct ContentTerm {
  allowed : Array[String] // node names or groups
  min_count : Int32
  max_count : Int32 // -1 = unbounded
}

///|
pub(all) struct ContentMatch {
  raw : String
  terms : Array[ContentTerm]
  resolved : Array[Array[String]] // per term: concrete node type names
}

///|
fn split_ws(s : String) -> Array[String] {
  let out : Array[String] = []
  let mut cur = StringBuilder()
  for c in s {
    if c == ' ' || c == '\t' || c == '\n' {
      let w = cur.to_string()
      if w != "" {
        out.push(w)
        cur = StringBuilder()
      }
    } else {
      cur.write_char(c)
    }
  }
  let tail = cur.to_string()
  if tail != "" {
    out.push(tail)
  }
  out
}

///|
fn parse_content_terms(expr : String) -> Array[ContentTerm] {
  let trimmed = expr.trim().to_owned()
  if trimmed == "" {
    return []
  }
  let chars = trimmed.to_array()
  let n = chars.length()
  let terms : Array[ContentTerm] = []
  let mut i = 0
  while i < n {
    while i < n && (chars[i] == ' ' || chars[i] == '\t') {
      i = i + 1
    }
    if i >= n {
      break
    }
    let names : Array[String] = []
    if chars[i] == '(' {
      i = i + 1
      let sb = StringBuilder()
      while i < n && chars[i] != ')' {
        sb.write_char(chars[i])
        i = i + 1
      }
      if i < n && chars[i] == ')' {
        i = i + 1
      }
      for part in sb.to_string().split("|") {
        let p = part.to_owned().trim().to_owned()
        if p != "" {
          names.push(p)
        }
      }
    } else {
      let sb = StringBuilder()
      while i < n &&
            chars[i] != ' ' &&
            chars[i] != '\t' &&
            chars[i] != '*' &&
            chars[i] != '+' &&
            chars[i] != '?' &&
            chars[i] != '{' {
        sb.write_char(chars[i])
        i = i + 1
      }
      let w = sb.to_string()
      for part in w.split("|") {
        let p = part.to_owned().trim().to_owned()
        if p != "" {
          names.push(p)
        }
      }
    }
    let mut min_c = 1
    let mut max_c = 1
    if i < n {
      if chars[i] == '*' {
        min_c = 0
        max_c = -1
        i = i + 1
      } else if chars[i] == '+' {
        min_c = 1
        max_c = -1
        i = i + 1
      } else if chars[i] == '?' {
        min_c = 0
        max_c = 1
        i = i + 1
      } else if chars[i] == '{' {
        i = i + 1
        let sb = StringBuilder()
        while i < n && chars[i] != '}' {
          sb.write_char(chars[i])
          i = i + 1
        }
        if i < n && chars[i] == '}' {
          i = i + 1
        }
        let spec = sb.to_string().trim().to_owned()
        if spec.contains(",") {
          let parts = spec.split(",").map(v => v.to_owned()).to_array()
          min_c = parse_int_or(parts[0].trim().to_owned(), 0)
          let hi_s = parts[1].trim().to_owned()
          max_c = if hi_s == "" { -1 } else { parse_int_or(hi_s, min_c) }
        } else {
          let v = parse_int_or(spec, 1)
          min_c = v
          max_c = v
        }
      }
    }
    if names.length() > 0 {
      terms.push({ allowed: names, min_count: min_c, max_count: max_c, })
    }
  }
  terms
}

///|
fn parse_int_or(s : String, fallback : Int32) -> Int32 {
  if s == "" {
    return fallback
  }
  let mut v = 0
  for c in s {
    if c >= '0' && c <= '9' {
      v = v * 10 + (c.to_int() - '0'.to_int())
    } else {
      return fallback
    }
  }
  v
}

///|
pub(all) struct NodeType {
  name : String
  spec : NodeSpec
  is_text : Bool
  is_leaf : Bool
  is_block : Bool
  is_inline : Bool
  groups : Array[String]
  allowed_marks : Array[String] // empty if none, ["*"] if all
  mut content_match : ContentMatch
}

///|
pub(all) struct MarkType {
  name : String
  spec : MarkSpec
  excludes : Array[String]
}

///|
pub(all) struct Schema {
  nodes : Map[String, NodeType]
  marks : Map[String, MarkType]
  top_node : String
}

///|
fn expand_allowed(
  names : Array[String],
  nodes : Map[String, NodeType],
) -> Array[String] {
  let out : Array[String] = []
  for target in names {
    for name, nt in nodes {
      if name == target || nt.groups.contains(target) {
        if !out.contains(name) {
          out.push(name)
        }
      }
    }
  }
  out
}

///|
/// Build a `Schema` from node and mark specs, compiling `ContentMatch` expressions.
pub fn Schema::new(
  node_specs : Array[NodeSpec],
  mark_specs : Array[MarkSpec],
  top_node~ : String = "doc",
) -> Schema {
  let nodes : Map[String, NodeType] = Map([])
  for sp in node_specs {
    let is_text = sp.name == "text"
    let is_inline = is_text || sp.inline
    let is_leaf = sp.content.trim() == ""
    let allowed_marks = if sp.marks == "_" {
      ["*"]
    } else if sp.marks == "" {
      []
    } else {
      split_ws(sp.marks)
    }
    let nt : NodeType = {
      name: sp.name,
      spec: sp,
      is_text,
      is_leaf,
      is_block: !is_inline,
      is_inline,
      groups: split_ws(sp.group),
      allowed_marks,
      content_match: { raw: sp.content, terms: [], resolved: [], },
    }
    nodes.set(sp.name, nt)
  }
  for _, nt in nodes {
    let terms = parse_content_terms(nt.spec.content)
    let resolved : Array[Array[String]] = []
    for t in terms {
      resolved.push(expand_allowed(t.allowed, nodes))
    }
    nt.content_match = { raw: nt.spec.content, terms, resolved, }
  }
  let marks : Map[String, MarkType] = Map([])
  for ms in mark_specs {
    let ex = if ms.excludes == "_" {
      ["*"]
    } else if ms.excludes == "" {
      [ms.name]
    } else {
      split_ws(ms.excludes)
    }
    marks.set(ms.name, { name: ms.name, spec: ms, excludes: ex, })
  }
  { nodes, marks, top_node, }
}

///|
pub fn Schema::node_type(self : Schema, name : String) -> NodeType? {
  self.nodes.get(name)
}

///|
pub fn Schema::mark_type(self : Schema, name : String) -> MarkType? {
  self.marks.get(name)
}

///|
pub fn NodeType::default_attrs(self : NodeType) -> Attrs {
  let m : Map[String, AttrValue] = Map([])
  for k, spec in self.spec.attrs {
    match spec.default_val {
      Some(v) => m.set(k, v)
      None => ()
    }
  }
  { values: m, }
}

///|
pub fn NodeType::allows_mark_type(self : NodeType, mark_name : String) -> Bool {
  if self.allowed_marks.length() == 0 {
    return false
  }
  if self.allowed_marks[0] == "*" {
    return true
  }
  self.allowed_marks.contains(mark_name)
}

///|
/// Check whether a sequence of child node type names satisfies this `ContentMatch`.
pub fn ContentMatch::matches_sequence(
  self : ContentMatch,
  child_names : Array[String],
) -> Bool {
  let n_terms = self.terms.length()
  let n_kids = child_names.length()
  if n_terms == 0 {
    return n_kids == 0
  }
  // DP / backtracking matcher over terms
  fn go(t_idx : Int32, k_idx : Int32) -> Bool {
    if t_idx == n_terms {
      return k_idx == n_kids
    }
    let term = self.terms[t_idx]
    let allowed = self.resolved[t_idx]
    let min_c = term.min_count
    let max_c = term.max_count
    let mut max_possible = 0
    while k_idx + max_possible < n_kids &&
          (max_c < 0 || max_possible < max_c) &&
          allowed.contains(child_names[k_idx + max_possible]) {
      max_possible = max_possible + 1
    }
    if max_possible < min_c {
      return false
    }
    let mut take = max_possible
    while take >= min_c {
      if go(t_idx + 1, k_idx + take) {
        return true
      }
      take = take - 1
    }
    false
  }
  go(0, 0)
}

///|
pub fn ContentMatch::allows_child_at_all(
  self : ContentMatch,
  child_name : String,
) -> Bool {
  for r in self.resolved {
    if r.contains(child_name) {
      return true
    }
  }
  false
}

///|
pub fn ContentMatch::default_child_name(self : ContentMatch) -> String? {
  for r in self.resolved {
    if r.length() > 0 {
      return Some(r[0])
    }
  }
  None
}

///|
pub fn NodeType::check_content_names(
  self : NodeType,
  child_names : Array[String],
) -> Bool {
  self.content_match.matches_sequence(child_names)
}

///|
/// Rich-text schema including tables and inline math.
pub fn default_rich_schema() -> Schema {
  let nodes = [
    node_spec("doc", content="block+"),
    node_spec("paragraph", content="inline*", group="block"),
    node_spec("heading", content="inline*", group="block", attrs=[
      ("level", Some(AttrValue::Int(1))),
    ]),
    node_spec("blockquote", content="block+", group="block"),
    node_spec("code_block", content="text*", marks="", group="block", attrs=[
      ("language", Some(AttrValue::Str(""))),
    ]),
    node_spec("horizontal_rule", group="block"),
    node_spec("bullet_list", content="list_item+", group="block"),
    node_spec("ordered_list", content="list_item+", group="block", attrs=[
      ("order", Some(AttrValue::Int(1))),
    ]),
    node_spec("list_item", content="paragraph block*", attrs=[
      ("checked", Some(AttrValue::Null)),
    ]),
    node_spec("table", content="table_row+", group="block", table_role="table"),
    node_spec(
      "table_row",
      content="(table_cell | table_header)+",
      table_role="row",
    ),
    node_spec(
      "table_cell",
      content="block+",
      isolating=true,
      table_role="cell",
      attrs=[
        ("colspan", Some(AttrValue::Int(1))),
        ("rowspan", Some(AttrValue::Int(1))),
        ("colwidth", Some(AttrValue::IntList([]))),
      ],
    ),
    node_spec(
      "table_header",
      content="block+",
      isolating=true,
      table_role="header_cell",
      attrs=[
        ("colspan", Some(AttrValue::Int(1))),
        ("rowspan", Some(AttrValue::Int(1))),
        ("colwidth", Some(AttrValue::IntList([]))),
      ],
    ),
    node_spec("hard_break", inline=true, group="inline", selectable=false),
    node_spec("math_inline", inline=true, atom=true, group="inline", attrs=[
      ("tex", Some(AttrValue::Str(""))),
    ]),
    node_spec("image", inline=true, atom=true, group="inline", attrs=[
      ("src", Some(AttrValue::Str(""))),
      ("alt", Some(AttrValue::Str(""))),
    ]),
    node_spec("text", inline=true, group="inline"),
  ]
  let marks = [
    mark_spec("bold"),
    mark_spec("italic"),
    mark_spec("code", excludes="_"),
    mark_spec("strike"),
    mark_spec("underline"),
    mark_spec("link", inclusive=false, attrs=[
      ("href", Some(AttrValue::Str(""))),
    ]),
  ]
  Schema::new(nodes, marks)
}
