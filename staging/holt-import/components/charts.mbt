///|
/// Pure-View charts for tool panes (`metric_card`, `bar_chart`, `stacked_bar`,
/// `frame_timeline`) modeled on `ui/default/src/kit/{charts,stacked-bar,frame-timeline}.ts`.

///|
#derive(Eq, Debug)
pub(all) enum SeriesTone {
  SeriesAccent
  SeriesSuccess
  SeriesWarning
  SeriesDanger
  SeriesInfo
  SeriesMuted
}

///|
fn series_tone_color(tone : SeriesTone, pal : @theme.SemanticPalette) -> UInt32 {
  match tone {
    SeriesAccent => pal.accent
    SeriesSuccess => pal.success
    SeriesWarning => 0xf59e0bU
    SeriesDanger => pal.danger
    SeriesInfo => 0x38bdf8U
    SeriesMuted => pal.muted
  }
}

///|
pub fn metric_card(
  label : String,
  value : () -> String,
  detail~ : String = "",
  tone~ : SeriesTone = SeriesAccent,
  palette~ : @theme.SemanticPalette? = None,
  on_press~ : (() -> Unit)? = None,
  selected~ : Bool = false,
  children~ : Array[@view.ViewNode] = [],
  id~ : String = "",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let body : Array[@view.ViewNode] = [
    @view.row(class="w-full items-center justify-between gap-2", children=[
      @view.text(label, class="text-[12] font-semibold").text_color(pal.muted),
      @view.text_dyn(value, class="text-sm font-bold font-mono").text_color(
        series_tone_color(tone, pal),
      ),
    ]),
  ]
  if detail != "" {
    body.push(@view.text(detail, class="text-[12]").text_color(pal.muted))
  }
  for c in children {
    body.push(c)
  }
  let bg = if selected { pal.raised } else { pal.panel }
  @view.pressable(
    id~,
    class="flex-1 p-3 rounded-xl gap-1.5",
    on_click=on_press,
    children=body,
  ).bg(bg)
}

///|
pub fn bar_heights(
  values : Array[Double?],
  plot_px : Double,
  max_val~ : Double? = None,
  log_scale~ : Bool = false,
  min_bar~ : Double = 2.0,
) -> Array[Double] {
  let mut top = match max_val {
    Some(m) => m
    None => 0.0
  }
  if max_val is None {
    for v in values {
      match v {
        Some(n) if n > top => top = n
        _ => ()
      }
    }
  }
  let out : Array[Double] = []
  for v in values {
    match v {
      Some(n) if n > 0.0 && top > 0.0 => {
        let ratio = if log_scale {
          @math.ln(1.0 + n) / @math.ln(1.0 + top)
        } else {
          (n / top).max(0.0).min(1.0)
        }
        out.push((ratio * plot_px).round().max(min_bar))
      }
      _ => out.push(0.0)
    }
  }
  out
}

///|
pub fn bar_chart(
  values : Array[Double?],
  max_val~ : Double? = None,
  height~ : Double = 48.0,
  slots~ : Int32 = 0,
  tone~ : SeriesTone = SeriesAccent,
  log_scale~ : Bool = false,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-bar-chart",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let padded : Array[Double?] = []
  if values.length() < slots {
    for _ in 0..<(slots - values.length()) {
      padded.push(None)
    }
  }
  for v in values {
    padded.push(v)
  }
  let heights = bar_heights(
    padded,
    (height - 8.0).max(1.0),
    max_val~,
    log_scale~,
  )
  let color = series_tone_color(tone, pal)
  let bars : Array[@view.ViewNode] = []
  for h_px in heights {
    bars.push(
      @view.column(class="flex-1 h-full justify-end", children=[
        @view.view(class="w-full rounded-t").h(h_px).bg(color),
      ]),
    )
  }
  @view.row(
    id~,
    class="w-full items-end gap-0.5 px-1 rounded-lg",
    children=bars,
  )
  .h(height)
  .bg(pal.surface)
}

///|
pub(all) struct StackedSegment {
  label : String
  value : Double
  tone : SeriesTone
  text : String
}

///|
pub fn StackedSegment::new(
  label : String,
  value : Double,
  tone : SeriesTone,
  text~ : String = "",
) -> StackedSegment {
  { label, value, tone, text, }
}

///|
pub fn segment_weights(
  values : Array[Double],
  max_val~ : Double? = None,
  min_share~ : Double = 0.006,
) -> (Array[Double], Double) {
  let clean : Array[Double] = []
  let mut sum = 0.0
  for v in values {
    let c = if v > 0.0 { v } else { 0.0 }
    clean.push(c)
    sum += c
  }
  let max_v = match max_val {
    Some(m) if m > 0.0 => m
    _ => 0.0
  }
  let total = sum.max(max_v)
  if total <= 0.0 {
    return (clean.map(fn(_) { 0.0 }), 1.0)
  }
  let floor = total * min_share
  let segs : Array[Double] = []
  let mut used = 0.0
  for v in clean {
    let w = if v > 0.0 { v.max(floor) } else { 0.0 }
    segs.push(w)
    used += w
  }
  (segs, (total - used).max(0.0))
}

///|
pub fn stacked_bar(
  segments : Array[StackedSegment],
  max_val~ : Double? = None,
  legend~ : Bool = true,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-stacked-bar",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let (weights, rest) = segment_weights(
    segments.map(fn(s) { s.value }),
    max_val~,
  )
  let track_kids : Array[@view.ViewNode] = []
  for i in 0..<segments.length() {
    let c = series_tone_color(segments[i].tone, pal)
    track_kids.push(
      @view.view(class="h-full").bg(c).with_prop(@core.PROP_GROW, weights[i]),
    )
  }
  track_kids.push(@view.view(class="h-full").with_prop(@core.PROP_GROW, rest))
  let children : Array[@view.ViewNode] = [
    @view.row(class="w-full h-3 rounded overflow-hidden", children=track_kids).bg(
      pal.canvas,
    ),
  ]
  if legend {
    for seg in segments {
      let val_txt = if seg.text != "" { seg.text } else { "\{seg.value}" }
      children.push(
        @view.row(class="w-full items-center justify-between gap-2", children=[
          @view.row(class="items-center gap-1.5", children=[
            @view.view(class="w-2 h-2 rounded-sm").bg(
              series_tone_color(seg.tone, pal),
            ),
            @view.text(seg.label, class="text-[12]").text_color(pal.label),
          ]),
          @view.text(val_txt, class="text-[12] font-mono").text_color(pal.muted),
        ]),
      )
    }
  }
  @view.column(id~, class="w-full gap-1.5", children~)
}

///|
pub const MAX_FRAME_WINDOW : Int32 = 300

///|
#derive(Eq, Debug)
pub(all) struct FrameBar {
  stages : Array[Double]
}

///|
#derive(Eq, Debug)
pub(all) struct FrameWindow {
  start : Int32
  count : Int32
}

///|
pub fn clamp_frame_window(total : Int32, win : FrameWindow) -> FrameWindow {
  let cap = if total > 0 { total } else { 1 }
  let count = win.count.max(1).min(cap.min(MAX_FRAME_WINDOW))
  let max_start = (total - count).max(0)
  let start = win.start.max(0).min(max_start)
  { start, count, }
}

///|
pub fn zoom_frame_window(
  total : Int32,
  win : FrameWindow,
  factor : Double,
  anchor~ : Int32? = None,
) -> FrameWindow {
  let now = clamp_frame_window(total, win)
  let min_w = (8).min(if total > 0 { total } else { 1 })
  let count = (now.count.to_double() * factor).round().to_int().max(min_w)
  let center = match anchor {
    Some(a) => a.to_double()
    None => now.start.to_double() + now.count.to_double() / 2.0
  }
  let share = if now.count > 0 {
    (center - now.start.to_double()) / now.count.to_double()
  } else {
    0.5
  }
  let next_start = (center - share * count.to_double()).round().to_int()
  clamp_frame_window(total, { start: next_start, count, })
}

///|
pub fn pan_frame_window(
  total : Int32,
  win : FrameWindow,
  frames : Int32,
) -> FrameWindow {
  clamp_frame_window(total, { start: win.start + frames, count: win.count, })
}

///|
pub fn frame_scale(
  frames : Array[FrameBar],
  win : FrameWindow,
  budget~ : Double = 0.0,
) -> Double {
  let mut top = 0.0
  let end = (win.start + win.count).min(frames.length())
  for i in win.start..<end {
    let mut sum = 0.0
    for ms in frames[i].stages {
      if ms > 0.0 {
        sum += ms
      }
    }
    if sum > top {
      top = sum
    }
  }
  top.max(budget * 1.5).max(0.001)
}

///|
pub fn frame_timeline(
  frames : Array[FrameBar],
  stage_tones : Array[SeriesTone],
  window : FrameWindow,
  budget~ : Double = 16.7,
  selected_index~ : Int32? = None,
  on_pick~ : ((Int32) -> Unit)? = None,
  height~ : Double = 120.0,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-frame-timeline",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let view = clamp_frame_window(frames.length(), window)
  let scale = frame_scale(frames, view, budget~)
  let px_of = fn(ms : Double) -> Double {
    (ms / scale * (height - 4.0)).max(0.0)
  }
  let end = (view.start + view.count).min(frames.length())
  let bar_nodes : Array[@view.ViewNode] = []
  for idx in view.start..<end {
    let frame_idx = idx
    let stages = frames[idx].stages
    let stage_views : Array[@view.ViewNode] = []
    for rev in 0..<stages.length() {
      let k = stages.length() - 1 - rev
      let tone = if k < stage_tones.length() {
        stage_tones[k]
      } else {
        SeriesMuted
      }
      stage_views.push(
        @view.view(class="w-full shrink-0")
        .h(px_of(stages[k]))
        .bg(series_tone_color(tone, pal)),
      )
    }
    let is_sel = selected_index == Some(frame_idx)
    bar_nodes.push(
      @view.pressable(
        id="\{id}-frame-\{frame_idx}",
        class="flex-1 h-full flex-col justify-end rounded-sm",
        on_click=match on_pick {
          Some(cb) => Some(fn() { cb(frame_idx) })
          None => None
        },
        children=stage_views,
      ).bg(if is_sel { pal.raised } else { pal.canvas }),
    )
  }
  @view.column(id~, class="w-full rounded-lg p-1 overflow-hidden", children=[
    @view.row(class="w-full items-end gap-0.5", children=bar_nodes).h(height),
  ]).bg(pal.canvas)
}

///|

///|
/// Save / rect / Clip / … / Restore so monotone overshoot cannot paint past the bitmap.
fn clip_to_canvas(
  drawing : @core.DrawingStub,
  width : Double,
  height : Double,
) -> @core.DrawingStub {
  let ops : Array[@core.CanvasOpStub] = [
    @core.CanvasOpStub::Save,
    @core.CanvasOpStub::BeginPath,
    @core.CanvasOpStub::Rect(
      @core.cn(0.0),
      @core.cn(0.0),
      @core.cn(width),
      @core.cn(height),
    ),
    @core.CanvasOpStub::Clip,
  ]
  for op in drawing.ops {
    ops.push(op)
  }
  ops.push(@core.CanvasOpStub::Restore)
  {
    ops,
    image_uris: drawing.image_uris,
    args: drawing.args,
    prefix_split: drawing.prefix_split,
  }
}

///|
fn merge_drawings(
  base : @core.DrawingStub,
  extra : @core.DrawingStub,
) -> @core.DrawingStub {
  let ops = base.ops.copy()
  for op in extra.ops {
    ops.push(op)
  }
  { ops, image_uris: [], args: [], prefix_split: 0, }
}

///|
/// High-density line chart powered by `holt/chart` (`downsample_lttb`, grid ops,
/// axis ticks, and `build_line_drawing`).
pub fn line_chart(
  xs : Array[Double],
  ys : Array[Double],
  width~ : Double = 320.0,
  height~ : Double = 140.0,
  curve~ : @chart.CurveKind = @chart.Monotone,
  max_points~ : Int32 = 200,
  tone~ : SeriesTone = SeriesAccent,
  stroke_width~ : Double = 2.0,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-line-chart",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let (dxs, dys) = if xs.length() > max_points && max_points >= 3 {
    @chart.downsample_lttb(xs, ys, max_points)
  } else {
    (xs, ys)
  }
  let rect : @chart.PlotRect = {
    x: 28.0,
    y: 12.0,
    w: (width - 40.0).max(20.0),
    h: (height - 36.0).max(20.0),
  }
  let (xlo, xhi) = @chart.extent(dxs)
  let (ylo, yhi) = @chart.extent(dys)
  let xs_scale = @chart.LinearScale::new(
    xlo,
    if xhi > xlo {
      xhi
    } else {
      xlo + 1.0
    },
  )
  let ys_scale = @chart.LinearScale::new(
    ylo,
    if yhi > ylo {
      yhi
    } else {
      ylo + 1.0
    },
  )
  let bg_ops : Array[@core.CanvasOpStub] = []
  @chart.emit_grid_ops(
    bg_ops,
    rect,
    xs_scale.ticks(4),
    ys_scale.ticks(4),
    kit_color_from_argb(pal.surface),
  )
  @chart.emit_axis_ops(bg_ops, rect, @chart.Bottom, xs_scale.ticks(4), style={
    ..@chart.AxisStyle::default(),
    stroke_color: kit_color_from_argb(pal.muted),
    text_color: kit_color_from_argb(pal.muted),
  })
  @chart.emit_axis_ops(bg_ops, rect, @chart.Left, ys_scale.ticks(4), style={
    ..@chart.AxisStyle::default(),
    stroke_color: kit_color_from_argb(pal.muted),
    text_color: kit_color_from_argb(pal.muted),
  })
  let norm_xs = dxs.map(fn(x) { xs_scale.at(x) })
  let norm_ys = dys.map(fn(y) { ys_scale.at(y) })
  let line_d = @chart.build_line_drawing(
    rect,
    norm_xs,
    norm_ys,
    curve~,
    stroke_color=kit_color_from_argb(series_tone_color(tone, pal)),
    stroke_width~,
  )
  let combined = merge_drawings(
    { ops: bg_ops, image_uris: [], args: [], prefix_split: 0, },
    line_d,
  )
  // Bound the canvas so stroke/fill cannot paint into neighboring gallery cards.
  @view.column(id~, class="overflow-hidden rounded-md bg-canvas shrink-0", children=[
    drawing_canvas(
      clip_to_canvas(combined, width, height),
      width,
      height,
      id=id + "-canvas",
    ),
  ])
  .w(width)
  .h(height)
}

///|
/// High-density area chart powered by `holt/chart`.
pub fn area_chart(
  xs : Array[Double],
  ys : Array[Double],
  width~ : Double = 320.0,
  height~ : Double = 140.0,
  curve~ : @chart.CurveKind = @chart.Monotone,
  max_points~ : Int32 = 200,
  tone~ : SeriesTone = SeriesAccent,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-area-chart",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let (dxs, dys) = if xs.length() > max_points && max_points >= 3 {
    @chart.downsample_lttb(xs, ys, max_points)
  } else {
    (xs, ys)
  }
  let rect : @chart.PlotRect = {
    x: 16.0,
    y: 12.0,
    w: (width - 32.0).max(20.0),
    h: (height - 28.0).max(20.0),
  }
  let (xlo, xhi) = @chart.extent(dxs)
  let (ylo, yhi) = @chart.extent(dys)
  let xs_scale = @chart.LinearScale::new(
    xlo,
    if xhi > xlo {
      xhi
    } else {
      xlo + 1.0
    },
  )
  let y_base = ylo.min(0.0)
  let ys_scale = @chart.LinearScale::new(
    y_base,
    if yhi > y_base {
      yhi
    } else {
      y_base + 1.0
    },
  )
  let norm_xs = dxs.map(fn(x) { xs_scale.at(x) })
  let norm_ys = dys.map(fn(y) { ys_scale.at(y) })
  let fill_c = kit_color_from_argb(series_tone_color(tone, pal)).with_alpha(
    0.32,
  )
  let stroke_c = kit_color_from_argb(series_tone_color(tone, pal))
  let area_d = @chart.build_area_drawing(
    rect,
    norm_xs,
    None,
    norm_ys,
    curve~,
    fill_color=fill_c,
  )
  let line_d = @chart.build_line_drawing(
    rect,
    norm_xs,
    norm_ys,
    curve~,
    stroke_color=stroke_c,
    stroke_width=2.0,
  )
  // Clip area fill / stroke to the chart viewport (no spill under sibling cards).
  @view.column(id~, class="overflow-hidden rounded-md bg-canvas shrink-0", children=[
    drawing_canvas(
      clip_to_canvas(merge_drawings(area_d, line_d), width, height),
      width,
      height,
      id=id + "-canvas",
    ),
  ])
  .w(width)
  .h(height)
}

///|
/// Band-scaled bar chart powered by `holt/chart` (`BandScale` + `LinearScale` + `build_bar_drawing`).
pub fn band_bar_chart(
  bars : Array[(String, Double, SeriesTone)],
  width~ : Double = 320.0,
  height~ : Double = 150.0,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-band-bar-chart",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let labels : Array[String] = []
  let vals : Array[Double] = []
  let data : Array[@chart.BarDatum] = []
  for item in bars {
    labels.push(item.0)
    vals.push(item.1)
    data.push({
      label: item.0,
      value: item.1,
      color: kit_color_from_argb(series_tone_color(item.2, pal)),
    })
  }
  let (_, yhi) = @chart.extent(vals)
  let band = @chart.BandScale::new(labels, inner=0.2)
  let linear = @chart.LinearScale::new(0.0, if yhi > 0.0 { yhi } else { 1.0 })
  let rect : @chart.PlotRect = {
    x: 24.0,
    y: 8.0,
    w: (width - 32.0).max(20.0),
    h: (height - 28.0).max(20.0),
  }
  let d = @chart.build_bar_drawing(rect, data, band, linear)
  let base_c = kit_color_from_argb(pal.muted).with_alpha(0.35)
  let base_ops : Array[@core.CanvasOpStub] = [
    @core.CanvasOpStub::SetFill(
      @core.cn(base_c.r().to_double() / 255.0),
      @core.cn(base_c.g().to_double() / 255.0),
      @core.cn(base_c.b().to_double() / 255.0),
      @core.cn(base_c.a().to_double() / 255.0),
    ),
    @core.CanvasOpStub::FillRect(
      @core.cn(rect.x),
      @core.cn(rect.y + rect.h),
      @core.cn(rect.w),
      @core.cn(1.0),
    ),
  ]
  let combined = merge_drawings(d, {
    ops: base_ops,
    image_uris: [],
    args: [],
    prefix_split: 0,
  })
  @view.column(id~, class="overflow-hidden rounded-md bg-canvas shrink-0", children=[
    drawing_canvas(
      clip_to_canvas(combined, width, height),
      width,
      height,
      id=id + "-canvas",
    ),
  ])
  .w(width)
  .h(height)
}

///|
/// Pie / donut chart powered by `holt/chart` (`pie_layout` + `build_pie_drawing`).
pub fn pie_chart(
  slices : Array[(String, Double, SeriesTone)],
  size~ : Double = 140.0,
  inner_ratio~ : Double = 0.55,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-pie-chart",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let values : Array[Double] = []
  let colors : Array[@color.Color] = []
  let legend : Array[@view.ViewNode] = []
  for item in slices {
    values.push(item.1)
    let c_hex = series_tone_color(item.2, pal)
    colors.push(kit_color_from_argb(c_hex))
    legend.push(
      @view.row(class="items-center gap-1.5", children=[
        @view.view(class="rounded-full").w(8.0).h(8.0).bg(c_hex),
        @view.text(item.0, class="text-[12]").text_color(pal.muted),
      ]),
    )
  }
  let layout = @chart.pie_layout(values, colors, pad=0.02)
  let r_out = (size * 0.44).max(8.0)
  let r_in = r_out * inner_ratio.max(0.0).min(0.95)
  let d = @chart.build_pie_drawing(size / 2.0, size / 2.0, r_in, r_out, layout)
  @view.row(id~, class="items-center gap-3 shrink-0", children=[
    @view.column(class="overflow-hidden rounded-full shrink-0", children=[
      drawing_canvas(
        clip_to_canvas(d, size, size),
        size,
        size,
        id="\{id}-canvas",
      ),
    ])
    .w(size)
    .h(size),
    @view.column(class="gap-1", children=legend),
  ])
}
