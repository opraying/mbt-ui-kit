///|
/// Vector Icon & DrawingStub Canvas Renderer (`holt/icons` + `holt/core` -> `@view.ViewNode`)
/// supporting native `RingCore` drawing AND direct HTML5 2D `<canvas>` serialization.

///|
fn canvas_css_rgba(r : Double, g : Double, b : Double, a : Double) -> String {
  let ri = (r * 255.0).round().to_int().max(0).min(255)
  let gi = (g * 255.0).round().to_int().max(0).min(255)
  let bi = (b * 255.0).round().to_int().max(0).min(255)
  "rgba(\{ri},\{gi},\{bi},\{a})"
}

///|
fn canvas_css_rgba_bytes(
  r : Double,
  g : Double,
  b : Double,
  a : Double,
) -> String {
  let ri = r.round().to_int().max(0).min(255)
  let gi = g.round().to_int().max(0).min(255)
  let bi = b.round().to_int().max(0).min(255)
  let af = a / 255.0
  "rgba(\{ri},\{gi},\{bi},\{af})"
}

///|
fn json_escape_str(s : String) -> String {
  let sb = StringBuilder()
  sb.write_char('"')
  for ch in s {
    match ch {
      '"' => sb.write_string("\\\"")
      '\\' => sb.write_string("\\\\")
      '\n' => sb.write_string("\\n")
      '\r' => sb.write_string("\\r")
      '\t' => sb.write_string("\\t")
      _ => sb.write_char(ch)
    }
  }
  sb.write_char('"')
  sb.to_string()
}

///|
/// Serialize a `@core.DrawingStub` into lightweight JSON ops consumed by
/// `app/web`'s `CanvasRenderingContext2D` direct 2D path/rect/arc/text driver.
pub fn serialize_drawing_2d(
  width : Double,
  height : Double,
  drawing : @core.DrawingStub,
) -> String {
  let args = drawing.args
  let items : Array[String] = []
  let mut fill_css = "rgba(255,255,255,1)"
  let mut stroke_css = "rgba(255,255,255,1)"
  let mut fill_grad_json : String? = None
  let grad_stops : Array[(Double, String)] = []
  let mut line_width = 1.5
  let mut font_css = "12px system-ui"
  let mut text_align = "left"
  let mut text_baseline = "alphabetic"
  let path_buf = StringBuilder()
  let mut has_path = false
  let mut cur_x = 0.0
  let mut cur_y = 0.0
  let mut img_src : (Double, Double, Double, Double)? = None
  for op in drawing.ops {
    match op {
      Save => items.push("[\"save\"]")
      Restore => items.push("[\"restore\"]")
      Translate(x, y) => {
        let xv = x.resolve(args)
        let yv = y.resolve(args)
        items.push("[\"translate\",\{xv},\{yv}]")
      }
      Scale(sx, sy) => {
        let sxv = sx.resolve(args)
        let syv = sy.resolve(args)
        items.push("[\"scale\",\{sxv},\{syv}]")
      }
      Rotate(ang) => {
        let av = ang.resolve(args)
        items.push("[\"rotate\",\{av}]")
      }
      SetAlpha(a) => {
        let av = a.resolve(args)
        items.push("[\"alpha\",\{av}]")
      }
      SetFill(r, g, b, a) => {
        fill_css = canvas_css_rgba(
          r.resolve(args),
          g.resolve(args),
          b.resolve(args),
          a.resolve(args),
        )
        fill_grad_json = None
        grad_stops.clear()
      }
      SetFillB(r, g, b, a) =>
        fill_css = canvas_css_rgba_bytes(
          r.resolve(args),
          g.resolve(args),
          b.resolve(args),
          a.resolve(args),
        )
      AddGradientStop(off, r, g, b, a) =>
        grad_stops.push(
          (
            off.resolve(args),
            canvas_css_rgba(
              r.resolve(args),
              g.resolve(args),
              b.resolve(args),
              a.resolve(args),
            ),
          ),
        )
      SetLinear(x0, y0, x1, y1) => {
        let stops_s = if grad_stops.length() >= 2 {
          grad_stops.map(fn(s) { "[\{s.0},\{json_escape_str(s.1)}]" }).join(",")
        } else {
          "[0,\{json_escape_str(fill_css)}],[1,\{json_escape_str(fill_css)}]"
        }
        fill_grad_json = Some(
          "{\"type\":\"linear\",\"x0\":\{x0.resolve(args)},\"y0\":\{y0.resolve(args)},\"x1\":\{x1.resolve(args)},\"y1\":\{y1.resolve(args)},\"stops\":[\{stops_s}]}",
        )
      }
      SetRadial(x0, y0, r0, x1, y1, r1) => {
        let stops_s = if grad_stops.length() >= 2 {
          grad_stops.map(fn(s) { "[\{s.0},\{json_escape_str(s.1)}]" }).join(",")
        } else {
          "[0,\{json_escape_str(fill_css)}],[1,\{json_escape_str(fill_css)}]"
        }
        fill_grad_json = Some(
          "{\"type\":\"radial\",\"x0\":\{x0.resolve(args)},\"y0\":\{y0.resolve(args)},\"r0\":\{r0.resolve(args)},\"x1\":\{x1.resolve(args)},\"y1\":\{y1.resolve(args)},\"r1\":\{r1.resolve(args)},\"stops\":[\{stops_s}]}",
        )
      }
      SetConic(ang, cx, cy) => {
        let stops_s = if grad_stops.length() >= 2 {
          grad_stops.map(fn(s) { "[\{s.0},\{json_escape_str(s.1)}]" }).join(",")
        } else {
          "[0,\{json_escape_str(fill_css)}],[1,\{json_escape_str(fill_css)}]"
        }
        fill_grad_json = Some(
          "{\"type\":\"conic\",\"angle\":\{ang.resolve(args)},\"cx\":\{cx.resolve(args)},\"cy\":\{cy.resolve(args)},\"stops\":[\{stops_s}]}",
        )
      }
      SetStroke(r, g, b, a) =>
        stroke_css = canvas_css_rgba(
          r.resolve(args),
          g.resolve(args),
          b.resolve(args),
          a.resolve(args),
        )
      SetStrokeB(r, g, b, a) =>
        stroke_css = canvas_css_rgba_bytes(
          r.resolve(args),
          g.resolve(args),
          b.resolve(args),
          a.resolve(args),
        )
      SetLineWidth(w) => line_width = w.resolve(args)
      SetLineDash(count, d0, d1, d2, d3) => {
        let ds : Array[String] = []
        if count >= 1 {
          ds.push(d0.resolve(args).to_string())
        }
        if count >= 2 {
          ds.push(d1.resolve(args).to_string())
        }
        if count >= 3 {
          ds.push(d2.resolve(args).to_string())
        }
        if count >= 4 {
          ds.push(d3.resolve(args).to_string())
        }
        let arr_s = ds.join(",")
        items.push("[\"lineDash\",[\{arr_s}]]")
      }
      SetLineDashOffset(off) =>
        items.push("[\"lineDash\",[],\{off.resolve(args)}]")
      SetShadowColor(r, g, b, a) => {
        let sc = json_escape_str(
          canvas_css_rgba(
            r.resolve(args),
            g.resolve(args),
            b.resolve(args),
            a.resolve(args),
          ),
        )
        items.push("[\"shadow\",\{sc},0,0,0]")
      }
      SetShadowBlur(blur) =>
        items.push(
          "[\"shadow\",\"rgba(0,0,0,0.25)\",\{blur.resolve(args)},0,0]",
        )
      SetFont(family, sz, weight) => {
        let fsz = sz.resolve(args).max(1.0)
        let fam = if family == "" { "system-ui" } else { family }
        let wt = weight.resolve(args).round().to_int()
        let wt_prefix = if wt >= 600 { "bold " } else { "" }
        font_css = "\{wt_prefix}\{fsz}px \{fam}"
      }
      SetTextAlign(ord) =>
        text_align = match ord {
          1 => "center"
          2 => "right"
          _ => "left"
        }
      SetTextBaseline(ord) =>
        text_baseline = match ord {
          1 => "top"
          2 => "middle"
          3 => "bottom"
          4 => "hanging"
          5 => "ideographic"
          _ => "alphabetic"
        }
      ClearRect(x, y, w, h) =>
        items.push(
          "[\"clear\",\{x.resolve(args)},\{y.resolve(args)},\{w.resolve(args)},\{h.resolve(args)}]",
        )
      FillRect(x, y, w, h) => {
        let xv = x.resolve(args)
        let yv = y.resolve(args)
        let wv = w.resolve(args)
        let hv = h.resolve(args)
        let paint = fill_grad_json.unwrap_or(json_escape_str(fill_css))
        items.push("[\"rect\",\{xv},\{yv},\{wv},\{hv},\{paint}]")
      }
      StrokeRect(x, y, w, h) => {
        let xv = x.resolve(args)
        let yv = y.resolve(args)
        let wv = w.resolve(args)
        let hv = h.resolve(args)
        let sc = json_escape_str(stroke_css)
        items.push(
          "[\"strokeRect\",\{xv},\{yv},\{wv},\{hv},\{sc},\{line_width}]",
        )
      }
      SetImageSrc(sx, sy, sw, sh) =>
        img_src = Some(
          (
            sx.resolve(args),
            sy.resolve(args),
            sw.resolve(args),
            sh.resolve(args),
          ),
        )
      DrawImage(idx, dx, dy, dw, dh) => {
        let uri = if idx >= 0 && idx < drawing.image_uris.length() {
          drawing.image_uris[idx]
        } else {
          ""
        }
        if uri != "" {
          let u_j = json_escape_str(uri)
          let dxv = dx.resolve(args)
          let dyv = dy.resolve(args)
          let dwv = dw.resolve(args)
          let dhv = dh.resolve(args)
          match img_src {
            Some((sx, sy, sw, sh)) => {
              items.push(
                "[\"image\",\{u_j},\{dxv},\{dyv},\{dwv},\{dhv},\{sx},\{sy},\{sw},\{sh}]",
              )
              img_src = None
            }
            None => items.push("[\"image\",\{u_j},\{dxv},\{dyv},\{dwv},\{dhv}]")
          }
        }
      }
      BeginPath => {
        path_buf.reset()
        has_path = false
      }
      ClosePath => if has_path { path_buf.write_string("Z") }
      Clip =>
        if has_path {
          let d = json_escape_str(path_buf.to_string())
          items.push("[\"clipPath\",\{d}]")
        }
      MoveTo(x, y) => {
        cur_x = x.resolve(args)
        cur_y = y.resolve(args)
        if has_path {
          path_buf.write_char(' ')
        }
        path_buf.write_string("M\{cur_x} \{cur_y}")
        has_path = true
      }
      LineTo(x, y) => {
        cur_x = x.resolve(args)
        cur_y = y.resolve(args)
        if has_path {
          path_buf.write_char(' ')
        }
        path_buf.write_string("L\{cur_x} \{cur_y}")
        has_path = true
      }
      Rect(x, y, w, h) => {
        let xv = x.resolve(args)
        let yv = y.resolve(args)
        let wv = w.resolve(args)
        let hv = h.resolve(args)
        if has_path {
          path_buf.write_char(' ')
        }
        path_buf.write_string("M\{xv} \{yv} h\{wv} v\{hv} h\{-wv} Z")
        has_path = true
      }
      Arc(cx, cy, r, start_ang, end_ang) => {
        let cxv = cx.resolve(args)
        let cyv = cy.resolve(args)
        let rv = r.resolve(args)
        let sa = start_ang.resolve(args)
        let ea = end_ang.resolve(args)
        let span = (ea - sa).abs()
        if span >= 6.28 {
          let fc = fill_grad_json.unwrap_or(json_escape_str(fill_css))
          let sc = json_escape_str(stroke_css)
          items.push(
            "[\"circle\",\{cxv},\{cyv},\{rv},\{fc},\{sc},\{line_width}]",
          )
        } else if rv > 0.0 {
          let sx = cxv + rv * @math.cos(sa)
          let sy = cyv + rv * @math.sin(sa)
          let ex = cxv + rv * @math.cos(ea)
          let ey = cyv + rv * @math.sin(ea)
          let large = if span > @math.PI { 1 } else { 0 }
          let sweep = if ea >= sa { 1 } else { 0 }
          if !has_path {
            path_buf.write_string("M\{sx} \{sy}")
            has_path = true
          } else {
            path_buf.write_string(" L\{sx} \{sy}")
          }
          path_buf.write_string(" A\{rv} \{rv} 0 \{large} \{sweep} \{ex} \{ey}")
        }
      }
      Ellipse(cx, cy, rx, ry, rot, sa, ea) =>
        items.push(
          "[\"ellipse\",\{cx.resolve(args)},\{cy.resolve(args)},\{rx.resolve(args)},\{ry.resolve(args)},\{rot.resolve(args)},\{sa.resolve(args)},\{ea.resolve(args)}]",
        )
      Fill =>
        if has_path {
          let d = json_escape_str(path_buf.to_string())
          let paint = fill_grad_json.unwrap_or(json_escape_str(fill_css))
          items.push("[\"path\",\{d},\{paint},null,\{line_width}]")
        }
      Stroke =>
        if has_path {
          let d = json_escape_str(path_buf.to_string())
          let sc = json_escape_str(stroke_css)
          items.push("[\"path\",\{d},null,\{sc},\{line_width}]")
        }
      FillText(txt, x, y, max_w) => {
        let xv = x.resolve(args)
        let yv = y.resolve(args)
        let mw = max_w.resolve(args)
        let mw_n = if mw.is_nan() || mw <= 0.0 { 0.0 } else { mw }
        let tj = json_escape_str(txt)
        let paint = fill_grad_json.unwrap_or(json_escape_str(fill_css))
        let fj = json_escape_str(font_css)
        let taj = json_escape_str(text_align)
        let tbj = json_escape_str(text_baseline)
        items.push(
          "[\"text\",\{tj},\{xv},\{yv},\{paint},\{fj},\{taj},\{tbj},\{mw_n}]",
        )
      }
      StrokeText(txt, x, y, _max_w) => {
        let xv = x.resolve(args)
        let yv = y.resolve(args)
        let tj = json_escape_str(txt)
        let sc = json_escape_str(stroke_css)
        let fj = json_escape_str(font_css)
        items.push(
          "[\"strokeText\",\{tj},\{xv},\{yv},\{sc},\{fj},\{line_width}]",
        )
      }
      _ => {
        ignore(cur_x)
        ignore(cur_y)
      }
    }
  }
  let joined = items.join(",")
  "{\"w\":\{width},\"h\":\{height},\"ops\":[\{joined}]}"
}

///|
/// Mount a `@core.DrawingStub` into an `@view.ViewNode` canvas that renders natively on
/// `RingCore` AND serializes to `app/web`'s direct 2D `<canvas>` driver.
pub fn drawing_canvas(
  drawing : @core.DrawingStub,
  width : Double,
  height : Double,
  class~ : String = "",
  on_click~ : (() -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let wi = width.round().to_int().max(1)
  let hi = height.round().to_int().max(1)
  let node = @view.canvas(
    class~,
    width=wi,
    height=hi,
    drawing=Some(drawing),
    on_click~,
    id~,
  )
  node.str_props.push(
    ("canvas2dOps", serialize_drawing_2d(width, height, drawing)),
  )
  node
}

///|
fn kit_color_from_argb(hex : UInt32) -> @color.Color {
  let rgb = if hex <= 0xFFFFFFU { hex } else { hex & 0xFFFFFFU }
  @color.Color::from_rgb_hex(rgb)
}

///|
/// Render a crisp Lucide / SF-Symbol vector icon backed by `holt/icons`.
pub fn icon_view(
  icon : @icons.IconId,
  size~ : Double = 16.0,
  color~ : UInt32? = None,
  stroke_width~ : Double = 1.75,
  prefer_native_symbol~ : Bool = false,
  palette~ : @theme.SemanticPalette? = None,
  on_click~ : (() -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let c_hex = color.unwrap_or(pal.label)
  let spec = @icons.icon_view_spec(
    icon,
    size~,
    color=kit_color_from_argb(c_hex),
    stroke_width~,
    prefer_native_symbol~,
  )
  let node = drawing_canvas(
    spec.drawing,
    size,
    size,
    class="shrink-0",
    on_click~,
    id~,
  )
  node.str_props.push(("iconName", icon.name()))
  match spec.sf_symbol {
    Some(sym) if prefer_native_symbol => node.str_props.push(("sfSymbol", sym))
    _ => ()
  }
  node
}

///|
/// Look up an icon by string name (e.g. `"search"`, `"settings"`, `"check"`).
pub fn icon_by_name(
  name : String,
  size~ : Double = 16.0,
  color~ : UInt32? = None,
  fallback~ : @icons.IconId = @icons.Info,
  prefer_native_symbol~ : Bool = false,
  palette~ : @theme.SemanticPalette? = None,
  on_click~ : (() -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let icon = @icons.IconId::from_name(name).unwrap_or(fallback)
  icon_view(
    icon,
    size~,
    color~,
    prefer_native_symbol~,
    palette~,
    on_click~,
    id~,
  )
}
