///|
/// Bidirectional Markdown <-> document `Node` codec for `holt/richtext/kernel`.
fn spans_to_nodes(
  schema : Schema,
  spans : Array[@markdown.Span],
) -> Array[Node] {
  let out : Array[Node] = []
  for sp in spans {
    let segs = @markdown.split_math_segments(sp.text)
    if segs.length() > 1 ||
      (segs.length() == 1 && segs[0] is @markdown.MathSegment::Math(_)) {
      for seg in segs {
        match seg {
          @markdown.MathSegment::Math(source~, ..) =>
            out.push(
              Node::create(
                schema,
                "math_inline",
                attrs=Attrs::from_pairs([("tex", AttrValue::Str(source))]),
              ),
            )
          @markdown.MathSegment::Text(t) =>
            if t != "" {
              out.push(span_node(t, sp.style, sp.href))
            }
        }
      }
    } else if sp.text != "" {
      out.push(span_node(sp.text, sp.style, sp.href))
    }
  }
  out
}

///|
fn span_node(
  text : String,
  style : @markdown.SpanStyle,
  href : String?,
) -> Node {
  match style {
    @markdown.SpanStyle::Plain => Node::text(text)
    @markdown.SpanStyle::Bold => Node::text(text, marks=[Mark::new("bold")])
    @markdown.SpanStyle::Em => Node::text(text, marks=[Mark::new("italic")])
    @markdown.SpanStyle::Code => {
      let clean = text.replace_all(old=@markdown.CODE_PAD, new="")
      Node::text(clean, marks=[Mark::new("code")])
    }
    @markdown.SpanStyle::Link =>
      Node::text(text, marks=[
        Mark::new(
          "link",
          attrs=Attrs::from_pairs([("href", AttrValue::Str(href.unwrap_or("")))]),
        ),
      ])
  }
}

///|
/// Parse Markdown into a `doc` `Node` conforming to `schema`.
pub fn doc_from_markdown(schema : Schema, source : String) -> Node {
  let md_blocks = @markdown.parse_markdown(source)
  let blocks : Array[Node] = []
  let mut i = 0
  while i < md_blocks.length() {
    match md_blocks[i] {
      @markdown.Block::H1(spans~, ..) =>
        blocks.push(
          Node::create(
            schema,
            "heading",
            attrs=Attrs::from_pairs([("level", AttrValue::Int(1))]),
            content=Fragment::from_array(spans_to_nodes(schema, spans)),
          ),
        )
      @markdown.Block::H2(spans~, ..) =>
        blocks.push(
          Node::create(
            schema,
            "heading",
            attrs=Attrs::from_pairs([("level", AttrValue::Int(2))]),
            content=Fragment::from_array(spans_to_nodes(schema, spans)),
          ),
        )
      @markdown.Block::H3(spans~, ..) =>
        blocks.push(
          Node::create(
            schema,
            "heading",
            attrs=Attrs::from_pairs([("level", AttrValue::Int(3))]),
            content=Fragment::from_array(spans_to_nodes(schema, spans)),
          ),
        )
      @markdown.Block::P(spans~, ..) =>
        blocks.push(
          Node::create(
            schema,
            "paragraph",
            content=Fragment::from_array(spans_to_nodes(schema, spans)),
          ),
        )
      @markdown.Block::Code(text~, language~, ..) => {
        let content = if text == "" {
          Fragment::empty()
        } else {
          Fragment::from_array([Node::text(text)])
        }
        blocks.push(
          Node::create(
            schema,
            "code_block",
            attrs=Attrs::from_pairs([("language", AttrValue::Str(language))]),
            content~,
          ),
        )
      }
      @markdown.Block::Hr(..) =>
        blocks.push(Node::create(schema, "horizontal_rule"))
      @markdown.Block::Quote(spans~, ..)
      | @markdown.Block::Callout(spans~, ..) =>
        blocks.push(
          Node::create(
            schema,
            "blockquote",
            content=Fragment::from_array([
              Node::create(
                schema,
                "paragraph",
                content=Fragment::from_array(spans_to_nodes(schema, spans)),
              ),
            ]),
          ),
        )
      @markdown.Block::Table(rows~, ..) => {
        let row_nodes : Array[Node] = []
        for row in rows {
          let cell_nodes : Array[Node] = []
          for cell in row {
            let role = if cell.header { "table_header" } else { "table_cell" }
            let para = Node::create(
              schema,
              "paragraph",
              content=Fragment::from_array(spans_to_nodes(schema, cell.spans)),
            )
            cell_nodes.push(
              Node::create(schema, role, content=Fragment::from_array([para])),
            )
          }
          row_nodes.push(
            Node::create(
              schema,
              "table_row",
              content=Fragment::from_array(cell_nodes),
            ),
          )
        }
        blocks.push(
          Node::create(schema, "table", content=Fragment::from_array(row_nodes)),
        )
      }
      @markdown.Block::Li(marker~, ..) => {
        let ordered = marker.has_suffix(".")
        let items : Array[Node] = []
        while i < md_blocks.length() {
          match md_blocks[i] {
            @markdown.Block::Li(spans=s2, marker=m2, checked=c2, ..) if m2.has_suffix(
                ".",
              ) ==
              ordered => {
              let para = Node::create(
                schema,
                "paragraph",
                content=Fragment::from_array(spans_to_nodes(schema, s2)),
              )
              let attrs = match c2 {
                Some(b) => Attrs::from_pairs([("checked", AttrValue::Bool(b))])
                None => Attrs::empty()
              }
              items.push(
                Node::create(
                  schema,
                  "list_item",
                  attrs~,
                  content=Fragment::from_array([para]),
                ),
              )
              i = i + 1
            }
            _ => break
          }
        }
        let list_type = if ordered { "ordered_list" } else { "bullet_list" }
        blocks.push(
          Node::create(schema, list_type, content=Fragment::from_array(items)),
        )
        continue
      }
      @markdown.Block::Math(source=tex, ..) =>
        blocks.push(
          Node::create(
            schema,
            "paragraph",
            content=Fragment::from_array([
              Node::create(
                schema,
                "math_inline",
                attrs=Attrs::from_pairs([("tex", AttrValue::Str(tex))]),
              ),
            ]),
          ),
        )
      @markdown.Block::Details(summary~, ..) =>
        blocks.push(
          Node::create(
            schema,
            "paragraph",
            content=Fragment::from_array(spans_to_nodes(schema, summary)),
          ),
        )
    }
    i = i + 1
  }
  if blocks.length() == 0 {
    blocks.push(Node::create(schema, "paragraph"))
  }
  Node::create(schema, schema.top_node, content=Fragment::from_array(blocks))
}

///|
fn write_inline_node_md(node : Node, sb : StringBuilder) -> Unit {
  match node.type_name {
    "text" => {
      let t = node.text.unwrap_or("")
      let mut prefix = ""
      let mut suffix = ""
      for m in node.marks {
        match m.type_name {
          "bold" => {
            prefix = prefix + "**"
            suffix = "**" + suffix
          }
          "italic" => {
            prefix = prefix + "*"
            suffix = "*" + suffix
          }
          "code" => {
            prefix = prefix + "`"
            suffix = "`" + suffix
          }
          "strike" => {
            prefix = prefix + "~~"
            suffix = "~~" + suffix
          }
          "link" => {
            let href = m.attrs.get_string("href", "")
            prefix = prefix + "["
            suffix = "](" + href + ")" + suffix
          }
          _ => ()
        }
      }
      sb.write_string(prefix)
      sb.write_string(t)
      sb.write_string(suffix)
    }
    "hard_break" => sb.write_string("  \n")
    "math_inline" => {
      sb.write_string("$$")
      sb.write_string(node.attrs.get_string("tex", ""))
      sb.write_string("$$")
    }
    "image" => {
      sb.write_string("![")
      sb.write_string(node.attrs.get_string("alt", ""))
      sb.write_string("](")
      sb.write_string(node.attrs.get_string("src", ""))
      sb.write_char(')')
    }
    _ => ()
  }
}

///|
fn write_fragment_inline_md(frag : Fragment, sb : StringBuilder) -> Unit {
  for c in frag.children {
    write_inline_node_md(c, sb)
  }
}

///|
/// Serialize a `doc` `Node` back into Markdown.
pub fn doc_to_markdown(doc : Node) -> String {
  let sb = StringBuilder()
  let mut idx = 0
  while idx < doc.child_count() {
    if idx > 0 {
      sb.write_string("\n\n")
    }
    let blk = doc.child(idx)
    match blk.type_name {
      "paragraph" => write_fragment_inline_md(blk.content, sb)
      "heading" => {
        let lvl = blk.attrs.get_int("level", 1)
        let mut h = 0
        while h < lvl {
          sb.write_char('#')
          h = h + 1
        }
        sb.write_char(' ')
        write_fragment_inline_md(blk.content, sb)
      }
      "code_block" => {
        let lang = blk.attrs.get_string("language", "")
        sb.write_string("```")
        sb.write_string(lang)
        sb.write_char('\n')
        sb.write_string(blk.text_content())
        sb.write_string("\n```")
      }
      "horizontal_rule" => sb.write_string("---")
      "blockquote" => {
        let inner = doc_to_markdown(blk)
        let lines = inner.split("\n").map(v => v.to_owned()).to_array()
        let mut k = 0
        while k < lines.length() {
          if k > 0 {
            sb.write_char('\n')
          }
          sb.write_string("> ")
          sb.write_string(lines[k])
          k = k + 1
        }
      }
      "bullet_list" | "ordered_list" => {
        let ordered = blk.type_name == "ordered_list"
        let mut num = blk.attrs.get_int("order", 1)
        let mut k = 0
        while k < blk.child_count() {
          if k > 0 {
            sb.write_char('\n')
          }
          let item = blk.child(k)
          if ordered {
            sb.write_string("\{num}. ")
            num = num + 1
          } else {
            match item.attrs.get("checked") {
              Some(AttrValue::Bool(true)) => sb.write_string("- [x] ")
              Some(AttrValue::Bool(false)) => sb.write_string("- [ ] ")
              _ => sb.write_string("- ")
            }
          }
          sb.write_string(doc_to_markdown(item))
          k = k + 1
        }
      }
      "table" => {
        let mut r = 0
        while r < blk.child_count() {
          if r > 0 {
            sb.write_char('\n')
          }
          let row = blk.child(r)
          sb.write_char('|')
          let mut is_header_row = false
          let mut c = 0
          while c < row.child_count() {
            let cell = row.child(c)
            if cell.type_name == "table_header" {
              is_header_row = true
            }
            sb.write_char(' ')
            sb.write_string(doc_to_markdown(cell))
            sb.write_string(" |")
            c = c + 1
          }
          if r == 0 && is_header_row {
            sb.write_string("\n|")
            let mut c2 = 0
            while c2 < row.child_count() {
              sb.write_string(" --- |")
              c2 = c2 + 1
            }
          }
          r = r + 1
        }
      }
      _ => write_fragment_inline_md(blk.content, sb)
    }
    idx = idx + 1
  }
  sb.to_string()
}
