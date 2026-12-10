///|
/// Pure MoonBit TeX math box layout (`width`, `ascent`, `descent`) and HDB1 renderer.
#derive(Eq, Debug)
pub(all) struct PlacedBox {
  x : Double
  y : Double // baseline offset relative to parent baseline (+y is down)
  box_ : MathBox
}

///|
#derive(Eq, Debug)
pub(all) enum MathBoxKind {
  Glyph(text~ : String, font_size~ : Double, italic~ : Bool)
  HBox(Array[PlacedBox])
  Rule(w~ : Double, h~ : Double)
  Radical(
    index~ : PlacedBox?,
    body~ : PlacedBox,
    bar_x~ : Double,
    bar_y~ : Double,
    bar_w~ : Double,
    thickness~ : Double,
  )
}

///|
#derive(Eq, Debug)
pub(all) struct MathBox {
  width : Double
  ascent : Double
  descent : Double
  kind : MathBoxKind
}

///|
pub fn MathBox::height(self : MathBox) -> Double {
  self.ascent + self.descent
}

///|
fn is_narrow_char(c : Char) -> Bool {
  c == 'i' ||
  c == 'l' ||
  c == 'j' ||
  c == '1' ||
  c == '.' ||
  c == ',' ||
  c == '|'
}

///|
fn is_wide_char(c : Char) -> Bool {
  let u = c.to_int()
  u >= 0x2E80 ||
  c == 'W' ||
  c == 'M' ||
  c == 'm' ||
  c == 'w' ||
  c == '∑' ||
  c == '∏'
}

///|
/// Deterministic cross-platform TeX glyph metrics `(width, ascent, descent)`.
pub fn measure_tex_text(
  text : String,
  font_size : Double,
) -> (Double, Double, Double) {
  let mut w = 0.0
  for c in text {
    if is_narrow_char(c) {
      w = w + font_size * 0.34
    } else if is_wide_char(c) {
      w = w + font_size * 0.85
    } else {
      w = w + font_size * 0.56
    }
  }
  (w, font_size * 0.78, font_size * 0.22)
}

///|
fn hbox(children : Array[PlacedBox]) -> MathBox {
  let mut max_x = 0.0
  let mut asc = 0.0
  let mut desc = 0.0
  for ch in children {
    let right = ch.x + ch.box_.width
    if right > max_x {
      max_x = right
    }
    let ch_asc = ch.box_.ascent - ch.y
    let ch_desc = ch.box_.descent + ch.y
    if ch_asc > asc {
      asc = ch_asc
    }
    if ch_desc > desc {
      desc = ch_desc
    }
  }
  { width: max_x, ascent: asc, descent: desc, kind: HBox(children), }
}

///|
fn layout_node(node : MathNode, font_size : Double, display : Bool) -> MathBox {
  match node {
    Text(t) => {
      let (w, a, d) = measure_tex_text(t, font_size)
      let italic = t.length() == 1 &&
        ((t >= "a" && t <= "z") || (t >= "A" && t <= "Z"))
      {
        width: w,
        ascent: a,
        descent: d,
        kind: Glyph(text=t, font_size~, italic~),
      }
    }
    Op(op) => {
      let pad = font_size * 0.22
      let (w, a, d) = measure_tex_text(op, font_size)
      let glyph : MathBox = {
        width: w,
        ascent: a,
        descent: d,
        kind: Glyph(text=op, font_size~, italic=false),
      }
      {
        width: w + pad * 2.0,
        ascent: a,
        descent: d,
        kind: HBox([{ x: pad, y: 0.0, box_: glyph, }]),
      }
    }
    Space(em) =>
      { width: font_size * em, ascent: 0.0, descent: 0.0, kind: HBox([]), }
    Row(items) => {
      let placed : Array[PlacedBox] = []
      let mut x = 0.0
      for it in items {
        let b = layout_node(it, font_size, display)
        placed.push({ x, y: 0.0, box_: b, })
        x = x + b.width
      }
      hbox(placed)
    }
    Frac(num~, den~) => {
      let child_size = if display { font_size * 0.85 } else { font_size * 0.72 }
      let nb = layout_node(num, child_size, false)
      let db = layout_node(den, child_size, false)
      let pad = font_size * 0.14
      let rule_w = nb.width.max(db.width) + pad * 2.0
      let thickness = (font_size * 0.06).max(1.0)
      let axis_y = -font_size * 0.26
      let gap = font_size * 0.14
      let nx = (rule_w - nb.width) / 2.0
      let ny = axis_y - gap - nb.descent
      let dx = (rule_w - db.width) / 2.0
      let dy = axis_y + thickness + gap + db.ascent
      let rule_box : MathBox = {
        width: rule_w,
        ascent: thickness / 2.0,
        descent: thickness / 2.0,
        kind: Rule(w=rule_w, h=thickness),
      }
      hbox([
        { x: nx, y: ny, box_: nb, },
        { x: 0.0, y: axis_y, box_: rule_box, },
        { x: dx, y: dy, box_: db, },
      ])
    }
    Sqrt(index~, body~) => {
      let bb = layout_node(body, font_size, display)
      let thickness = (font_size * 0.06).max(1.0)
      let radical_w = font_size * 0.55
      let pad_top = font_size * 0.14
      let idx_placed : PlacedBox? = match index {
        Some(ix) => {
          let ib = layout_node(ix, font_size * 0.6, false)
          Some({ x: 0.0, y: -font_size * 0.45, box_: ib, })
        }
        None => None
      }
      let idx_w = match idx_placed {
        Some(p) => p.box_.width + font_size * 0.08
        None => 0.0
      }
      let body_x = idx_w + radical_w
      let bar_y = -(bb.ascent + pad_top)
      let body_placed : PlacedBox = { x: body_x, y: 0.0, box_: bb, }
      let total_w = body_x + bb.width + font_size * 0.08
      let asc = bb.ascent + pad_top + thickness
      let desc = bb.descent
      {
        width: total_w,
        ascent: asc,
        descent: desc,
        kind: Radical(
          index=idx_placed,
          body=body_placed,
          bar_x=idx_w + radical_w * 0.72,
          bar_y~,
          bar_w=bb.width + radical_w * 0.28 + font_size * 0.08,
          thickness~,
        ),
      }
    }
    SupSub(base~, sup~, sub~) => {
      let bb = layout_node(base, font_size, display)
      let script_size = font_size * 0.7
      let children : Array[PlacedBox] = [{ x: 0.0, y: 0.0, box_: bb, }]
      let mut max_script_w = 0.0
      match sup {
        Some(s) => {
          let sb = layout_node(s, script_size, false)
          let sy = -(bb.ascent * 0.55 + sb.descent)
          children.push({ x: bb.width + font_size * 0.04, y: sy, box_: sb, })
          if sb.width > max_script_w {
            max_script_w = sb.width
          }
        }
        None => ()
      }
      match sub {
        Some(s) => {
          let sb = layout_node(s, script_size, false)
          let sy = bb.descent * 0.6 + sb.ascent * 0.55
          children.push({ x: bb.width + font_size * 0.04, y: sy, box_: sb, })
          if sb.width > max_script_w {
            max_script_w = sb.width
          }
        }
        None => ()
      }
      ignore(max_script_w)
      hbox(children)
    }
    BigOp(op~, lower~, upper~, ..) => {
      let op_size = if display { font_size * 1.4 } else { font_size * 1.1 }
      let (ow, oa, od) = measure_tex_text(op, op_size)
      let op_box : MathBox = {
        width: ow,
        ascent: oa,
        descent: od,
        kind: Glyph(text=op, font_size=op_size, italic=false),
      }
      let limit_size = font_size * 0.65
      let children : Array[PlacedBox] = []
      if display {
        let mut total_w = ow
        let ub = match upper {
          Some(u) => {
            let b = layout_node(u, limit_size, false)
            if b.width > total_w {
              total_w = b.width
            }
            Some(b)
          }
          None => None
        }
        let lb = match lower {
          Some(l) => {
            let b = layout_node(l, limit_size, false)
            if b.width > total_w {
              total_w = b.width
            }
            Some(b)
          }
          None => None
        }
        children.push({ x: (total_w - ow) / 2.0, y: 0.0, box_: op_box, })
        match ub {
          Some(b) =>
            children.push({
              x: (total_w - b.width) / 2.0,
              y: -(oa + font_size * 0.14 + b.descent),
              box_: b,
            })
          None => ()
        }
        match lb {
          Some(b) =>
            children.push({
              x: (total_w - b.width) / 2.0,
              y: od + font_size * 0.14 + b.ascent,
              box_: b,
            })
          None => ()
        }
        hbox(children)
      } else {
        // Inline limits behave like SupSub
        let dummy = SupSub(base=Text(op), sup=upper, sub=lower)
        ignore(op_box)
        layout_node(dummy, font_size, false)
      }
    }
    Delim(left~, right~, body~) => {
      let bb = layout_node(body, font_size, display)
      let target_h = bb.height().max(font_size)
      let delim_size = target_h * 0.88
      let children : Array[PlacedBox] = []
      let mut x = 0.0
      if left != "" {
        let (lw, la, ld) = measure_tex_text(left, delim_size)
        let lb : MathBox = {
          width: lw,
          ascent: la,
          descent: ld,
          kind: Glyph(text=left, font_size=delim_size, italic=false),
        }
        children.push({
          x,
          y: (bb.descent - bb.ascent) / 2.0 + (la - ld) / 2.0,
          box_: lb,
        })
        x = x + lw
      }
      children.push({ x, y: 0.0, box_: bb, })
      x = x + bb.width
      if right != "" {
        let (rw, ra, rd) = measure_tex_text(right, delim_size)
        let rb : MathBox = {
          width: rw,
          ascent: ra,
          descent: rd,
          kind: Glyph(text=right, font_size=delim_size, italic=false),
        }
        children.push({
          x,
          y: (bb.descent - bb.ascent) / 2.0 + (ra - rd) / 2.0,
          box_: rb,
        })
      }
      hbox(children)
    }
    Matrix(rows~, left~, right~) => {
      let col_gap = font_size * 0.6
      let row_gap = font_size * 0.35
      let mut num_cols = 0
      let laid : Array[Array[MathBox]] = []
      for row in rows {
        if row.length() > num_cols {
          num_cols = row.length()
        }
        let lrow : Array[MathBox] = []
        for cell in row {
          lrow.push(layout_node(cell, font_size * 0.88, false))
        }
        laid.push(lrow)
      }
      let col_w : Array[Double] = Array::make(num_cols, 0.0)
      for lrow in laid {
        let mut c = 0
        while c < lrow.length() {
          if lrow[c].width > col_w[c] {
            col_w[c] = lrow[c].width
          }
          c = c + 1
        }
      }
      let row_boxes : Array[(Double, Double, Array[MathBox])] = []
      let mut total_h = 0.0
      let mut r = 0
      while r < laid.length() {
        let mut asc = font_size * 0.65
        let mut desc = font_size * 0.2
        for b in laid[r] {
          if b.ascent > asc {
            asc = b.ascent
          }
          if b.descent > desc {
            desc = b.descent
          }
        }
        if r > 0 {
          total_h = total_h + row_gap
        }
        total_h = total_h + asc + desc
        row_boxes.push((asc, desc, laid[r]))
        r = r + 1
      }
      let children : Array[PlacedBox] = []
      let mut cur_y = -total_h / 2.0
      for rb in row_boxes {
        let (asc, desc, cells) = rb
        let base_y = cur_y + asc
        let mut cx = 0.0
        let mut c = 0
        while c < cells.length() {
          let cell_b = cells[c]
          children.push({
            x: cx + (col_w[c] - cell_b.width) / 2.0,
            y: base_y,
            box_: cell_b,
          })
          cx = cx + col_w[c] + col_gap
          c = c + 1
        }
        cur_y = cur_y + asc + desc + row_gap
      }
      let body_box = hbox(children)
      if left == "" && right == "" {
        body_box
      } else {
        let delim_size = body_box.height().max(font_size) * 0.92
        let wrapped : Array[PlacedBox] = []
        let mut x = 0.0
        if left != "" {
          let (lw, la, ld) = measure_tex_text(left, delim_size)
          wrapped.push({
            x,
            y: (la - ld) / 2.0,
            box_: {
              width: lw,
              ascent: la,
              descent: ld,
              kind: Glyph(text=left, font_size=delim_size, italic=false),
            },
          })
          x = x + lw
        }
        wrapped.push({ x, y: 0.0, box_: body_box, })
        x = x + body_box.width
        if right != "" {
          let (rw, ra, rd) = measure_tex_text(right, delim_size)
          wrapped.push({
            x,
            y: (ra - rd) / 2.0,
            box_: {
              width: rw,
              ascent: ra,
              descent: rd,
              kind: Glyph(text=right, font_size=delim_size, italic=false),
            },
          })
        }
        hbox(wrapped)
      }
    }
    Accent(kind~, body~) => {
      let bb = layout_node(body, font_size, display)
      let mark = match kind {
        "hat" => "^"
        "vec" => "→"
        "tilde" => "~"
        "dot" => "·"
        _ => "¯"
      }
      let (mw, ma, md) = measure_tex_text(mark, font_size * 0.75)
      let mb : MathBox = {
        width: mw,
        ascent: ma,
        descent: md,
        kind: Glyph(text=mark, font_size=font_size * 0.75, italic=false),
      }
      hbox([
        { x: 0.0, y: 0.0, box_: bb, },
        {
          x: (bb.width - mw) / 2.0,
          y: -(bb.ascent + font_size * 0.08),
          box_: mb,
        },
      ])
    }
  }
}

///|
/// Compute a box layout (`width`, `ascent`, `descent`) for `node`.
pub fn layout_math(
  node : MathNode,
  font_size~ : Double = 16.0,
  display~ : Bool = true,
) -> MathBox {
  layout_node(node, font_size, display)
}

///|
fn emit_box_ops(
  out : @UiCanvas.DrawBatchBuilder,
  box_ : MathBox,
  ox : Double,
  oy : Double,
  r : Double,
  g : Double,
  b : Double,
  a : Double,
) -> Unit {
  match box_.kind {
    Glyph(text~, font_size~, italic~) => {
      let _ = italic
      out.draw_text(text, ox, oy, font_size, r, g, b, a~)
    }
    Rule(w~, h~) => out.fill_rect(ox, oy - h / 2.0, w, h, r, g, b, a~)
    HBox(children) =>
      for ch in children {
        emit_box_ops(out, ch.box_, ox + ch.x, oy + ch.y, r, g, b, a)
      }
    Radical(index~, body~, bar_x~, bar_y~, bar_w~, thickness~) => {
      match index {
        Some(ix) => emit_box_ops(out, ix.box_, ox + ix.x, oy + ix.y, r, g, b, a)
        None => ()
      }
      emit_box_ops(out, body.box_, ox + body.x, oy + body.y, r, g, b, a)
      let start_x = ox + bar_x - thickness * 4.5
      let mid_y = oy + body.box_.descent * 0.6
      let p1x = start_x + thickness * 2.0
      let p2x = ox + bar_x
      let p2y = oy + bar_y
      out.draw_line(start_x, oy - 2.0, p1x, mid_y, thickness, r, g, b, a~)
      out.draw_line(p1x, mid_y, p2x, p2y, thickness, r, g, b, a~)
      out.draw_line(p2x, p2y, p2x + bar_w, p2y, thickness, r, g, b, a~)
    }
  }
}

///|
/// Emit laid-out `MathBox` directly into an HDB1 `@UiCanvas.DrawBatchBuilder`.
pub fn emit_math_ops(
  out : @UiCanvas.DrawBatchBuilder,
  box_ : MathBox,
  color~ : @color.Color = @color.Color::black(),
  ox~ : Double = 0.0,
  oy~ : Double = 0.0,
  padding~ : Double = 2.0,
) -> Unit {
  let r = color.r().to_double() / 255.0
  let g = color.g().to_double() / 255.0
  let b = color.b().to_double() / 255.0
  let a = color.a().to_double() / 255.0
  emit_box_ops(out, box_, ox + padding, oy + padding + box_.ascent, r, g, b, a)
}

///|
/// Compile a laid-out `MathBox` into canonical HDB1 `Bytes`.
pub fn render_math_batch(
  box_ : MathBox,
  color~ : @color.Color = @color.Color::black(),
  padding~ : Double = 2.0,
) -> Bytes {
  let out = @UiCanvas.DrawBatchBuilder::new()
  out.save()
  emit_math_ops(out, box_, color~, padding~)
  out.restore()
  out.to_bytes()
}
