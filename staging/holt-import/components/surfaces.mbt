///|
/// Portable layout surfaces, progress indicators, and markdown rendering
/// (`holt/components`) styled via semantic tokens & `DesignSystemSpec`.

///|
pub fn card(
  title~ : String = "",
  subtitle~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let body : Array[@view.ViewNode] = []
  if title != "" {
    body.push(@view.text(title, class=part_class("card.title")))
  }
  if subtitle != "" {
    body.push(@view.text(subtitle, class=part_class("card.description")))
  }
  for c in children {
    body.push(c)
  }
  @headless.card(id~, class=part_class("card.root", extra=class), children=body)
}

///|
pub fn callout(
  title : String,
  body : String,
  tone~ : Tone = Info,
  id~ : String = "",
) -> @view.ViewNode {
  let tkey = tone_part_key(tone)
  @headless.alert(id~, class=part_class("callout.\{tkey}"), children=[
    @view.text(title, class=part_class("callout.title.\{tkey}")),
    @view.text(body, class=part_class("callout.detail")),
  ])
}

///|
pub fn divider(id~ : String = "") -> @view.ViewNode {
  @headless.separator(id~, class=part_class("separator.root", extra="shrink-0"))
}

///|
pub fn toolbar_header(
  title : String,
  actions~ : Array[@router.ToolbarAction] = [],
  id~ : String = "",
) -> @view.ViewNode {
  let right : Array[@view.ViewNode] = []
  for act in actions {
    right.push(
      kit_button(
        act.label,
        size=Sm,
        variant=Secondary,
        disabled=act.disabled,
        on_click=Some(act.on_press),
        id="hdr-\{act.id}",
      ),
    )
  }
  @view.row(
    id~,
    class=part_class(
      "toolbar.root",
      extra="w-full h-[44] px-4 border-b border-line justify-between",
    ),
    children=[
      @view.text(title, class=part_class("toolbar.title")),
      @view.row(class="items-center gap-2", children=right),
    ],
  )
}

///|
pub fn breadcrumb_bar(
  segments : Array[(String, () -> Unit)],
  id~ : String = "",
) -> @view.ViewNode {
  let items : Array[@view.ViewNode] = []
  for i in 0..<segments.length() {
    let (label, cb) = segments[i]
    if i > 0 {
      items.push(@view.text("/", class=part_class("breadcrumb.sep")))
    }
    let is_last = i == segments.length() - 1
    items.push(
      @view.pressable(
        id="crumb-\{i}",
        class=part_class(
          if is_last {
            "breadcrumb.item.current"
          } else {
            "breadcrumb.item.idle"
          },
        ),
        on_click=Some(cb),
        children=[
          @view.text(
            label,
            class=part_class(
              if is_last {
                "breadcrumb.label.current"
              } else {
                "breadcrumb.label.idle"
              },
            ),
          ),
        ],
      ),
    )
  }
  @view.row(id~, class=part_class("breadcrumb.row"), children=items)
}

///|
pub fn progress_bar(
  value : () -> Double,
  max~ : Double = 100.0,
  label~ : String = "",
  tone~ : Tone = Info,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-progress",
) -> @view.ViewNode {
  let pal = resolve_kit_palette(palette)
  let fill_color : UInt32 = match tone {
    Success => pal.success
    Danger => pal.danger
    Warning => 0xf59e0bU
    Info | Neutral => pal.accent
  }
  let ratio = fn() -> Double {
    let denom = if max > 0.0 { max } else { 100.0 }
    (value() / denom).max(0.0).min(1.0)
  }
  let track = @view.row(class="w-full h-2 rounded-full overflow-hidden", children=[
      @view.view(class="h-full rounded-full")
      .bg(fill_color)
      .dyn_prop(@core.PROP_GROW, ratio),
      @view.view(class="h-full").dyn_prop(@core.PROP_GROW, fn() {
        (1.0 - ratio()).max(0.0)
      }),
    ])
    .bg(pal.border)
    .str_prop("accessibilityRole", @a11y.normalize_role("progressbar"))
  if label == "" {
    @view.view(id~, class="w-[280] max-w-full self-start", children=[track])
  } else {
    @view.column(id~, class="w-[280] max-w-full gap-1.5 self-start", children=[
      @view.row(class="w-full items-center justify-between gap-2", children=[
        @view.text(label, class="text-[13] font-medium text-label"),
        @view.text_dyn(
          fn() { "\{(ratio() * 100.0).round().to_int()}%" },
          class="text-[12] font-mono tabular-nums text-muted",
        ),
      ]),
      track,
    ])
  }
}

///|
/// macOS 26 Liquid Glass container card (`NSGlassEffectView` when available).
pub fn glass_card(
  title~ : String = "",
  subtitle~ : String = "",
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let body : Array[@view.ViewNode] = []
  if title != "" {
    body.push(@view.text(title, class="text-sm font-bold text-label"))
  }
  if subtitle != "" {
    body.push(@view.text(subtitle, class="text-[12] text-muted"))
  }
  for c in children {
    body.push(c)
  }
  @headless.glass(
    id~,
    class="rounded-[16] p-4 gap-3 border border-line/50 \{class}",
    children=body,
  )
}

///|
fn render_ring_rgba(
  size : Int32,
  fraction : Double,
  fg : UInt32,
  track : UInt32,
) -> Bytes {
  let s = size.max(16)
  let buf = FixedArray::make(s * s * 4, b'\x00')
  let cx = s.to_double() / 2.0
  let cy = s.to_double() / 2.0
  let outer_r = cx - 2.0
  let inner_r = outer_r - (s.to_double() * 0.16).max(3.0)
  let fg_r = ((fg >> 16) & 0xFFU).to_byte()
  let fg_g = ((fg >> 8) & 0xFFU).to_byte()
  let fg_b = (fg & 0xFFU).to_byte()
  let tr_r = ((track >> 16) & 0xFFU).to_byte()
  let tr_g = ((track >> 8) & 0xFFU).to_byte()
  let tr_b = (track & 0xFFU).to_byte()
  let target_angle = fraction.max(0.0).min(1.0) * 2.0 * @math.PI
  for y in 0..<s {
    for x in 0..<s {
      let dx = x.to_double() + 0.5 - cx
      let dy = y.to_double() + 0.5 - cy
      let dist = (dx * dx + dy * dy).sqrt()
      if dist >= inner_r && dist <= outer_r {
        let mut ang = @math.atan2(dy, dx) + @math.PI / 2.0
        if ang < 0.0 {
          ang += 2.0 * @math.PI
        }
        let off = (y * s + x) * 4
        if ang <= target_angle {
          buf[off] = fg_r
          buf[off + 1] = fg_g
          buf[off + 2] = fg_b
          buf[off + 3] = b'\xff'
        } else {
          buf[off] = tr_r
          buf[off + 1] = tr_g
          buf[off + 2] = tr_b
          buf[off + 3] = b'\xff'
        }
      }
    }
  }
  Bytes::from_array(buf[:])
}

///|
pub fn progress_ring(
  value : () -> Double,
  max~ : Double = 100.0,
  size~ : Int32 = 40,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-progress-ring",
) -> @view.ViewNode {
  let pal = resolve_kit_palette(palette)
  @view.dyn_view(fn() {
    let denom = if max > 0.0 { max } else { 100.0 }
    let frac = (value() / denom).max(0.0).min(1.0)
    let rgba = render_ring_rgba(size, frac, pal.accent, pal.border)
    @view.canvas(id~, width=size, height=size, rgba=Some((size, size, rgba)))
  })
}

///|
pub fn spinner(
  label~ : String = "",
  size~ : Int32 = 24,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-spinner",
) -> @view.ViewNode {
  let pal = resolve_kit_palette(palette)
  let ring = @view.canvas(
    id=id + "-ring",
    width=size,
    height=size,
    rgba=Some(
      (size, size, render_ring_rgba(size, 0.35, pal.accent, pal.border)),
    ),
  )
  if label == "" {
    @view.view(id~, children=[ring])
  } else {
    @view.row(id~, class=part_class("spinner.row"), children=[
      ring,
      @view.text(label, class="text-[12] text-muted"),
    ])
  }
}

///|
pub fn stat_card(
  title : String,
  value_fn : () -> String,
  accent~ : UInt32? = None,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let pal = resolve_kit_palette(palette)
  let val_color = accent.unwrap_or(pal.label)
  @view.column(
    id~,
    class=part_class("card.root", extra="flex-1 w-auto gap-1"),
    children=[
      @view.text(
        title,
        class=part_class("card.description", extra="font-semibold"),
      ),
      @view.text_dyn(value_fn, class="text-2xl font-bold text-label").text_color(
        val_color,
      ),
    ],
  )
}

///|
pub fn key_value_table(
  rows : Array[(String, String)],
  id~ : String = "",
) -> @view.ViewNode {
  let row_nodes : Array[@view.ViewNode] = []
  for r in rows {
    row_nodes.push(
      @view.row(
        class="w-full items-center justify-between px-3 py-2 bg-surface border border-line rounded-[6]",
        children=[
          @view.text(r.0, class="text-[12] text-muted font-semibold"),
          @view.text(r.1, class="text-[12] text-label font-mono"),
        ],
      ),
    )
  }
  @view.column(id~, class="w-full gap-1", children=row_nodes)
}

///|
pub fn formatted_date_badge(
  locale : String,
  year : Int32,
  month : Int32,
  day : Int32,
  id~ : String = "",
) -> @view.ViewNode {
  let text = @i18n.date(locale, year, month, day)
  badge(text, tone=Neutral, id~)
}

///|
fn spans_plain_text(
  spans : Array[@markdown.Span],
  cjk_spacing : Bool,
) -> String {
  let sb = StringBuilder()
  for sp in spans {
    sb.write_string(sp.text)
  }
  let raw = sb.to_string()
  if cjk_spacing {
    let (marked, _) = @markdown.mark_cjk_flanks(raw)
    @markdown.strip_cjk_marks(marked)
  } else {
    raw
  }
}

///|
fn render_markdown_block_view(
  block : @markdown.Block,
  cjk_spacing : Bool,
) -> @view.ViewNode {
  match block {
    H1(spans~, ..) =>
      @view.text(
        spans_plain_text(spans, cjk_spacing),
        class="text-2xl font-bold text-label",
      )
    H2(spans~, ..) =>
      @view.text(
        spans_plain_text(spans, cjk_spacing),
        class="text-xl font-bold text-label",
      )
    H3(spans~, ..) =>
      @view.text(
        spans_plain_text(spans, cjk_spacing),
        class="text-lg font-semibold text-label",
      )
    P(spans~, ..) =>
      @view.text(
        spans_plain_text(spans, cjk_spacing),
        class="text-sm text-label",
      )
    Li(spans~, marker~, depth~, checked~, ..) => {
      let prefix = match checked {
        Some(true) => "[x] "
        Some(false) => "[ ] "
        None => marker + " "
      }
      let indent = (depth.to_double() * 14.0).max(0.0)
      @view.row(class="w-full gap-1", children=[
        @view.text(
          prefix + spans_plain_text(spans, cjk_spacing),
          class="text-sm text-label",
        ),
      ]).with_prop(@core.PROP_PADDING_L, indent)
    }
    Quote(spans~, ..) =>
      @view.column(
        class="bg-surface border-l-2 border-line rounded-[6] px-3 py-2",
        children=[
          @view.text(
            spans_plain_text(spans, cjk_spacing),
            class="text-sm text-muted",
          ),
        ],
      )
    Callout(callout=callout_kind, spans~, ..) => {
      let tone : Tone = match callout_kind {
        Note => Info
        Tip => Success
        Important | Warning => Warning
        Caution => Danger
      }
      callout(
        @markdown.callout_kind_name(callout_kind),
        spans_plain_text(spans, cjk_spacing),
        tone~,
      )
    }
    Code(text~, language~, ..) => {
      let lang = if language != "" { language } else { "plain" }
      @view.column(
        class="bg-surface border border-line rounded-[8] p-2.5 gap-1",
        children=[
          @view.text(lang, class="text-[12] text-muted font-semibold"),
          @view.text(text, class="text-[12] font-mono text-label"),
        ],
      )
    }
    Hr(..) => divider()
    Table(rows~, ..) => {
      let row_nodes : Array[@view.ViewNode] = []
      for row_cells in rows {
        let cell_nodes : Array[@view.ViewNode] = []
        for cell in row_cells {
          let cls = if cell.header {
            "flex-1 text-[12] font-bold text-label"
          } else {
            "flex-1 text-[12] text-muted"
          }
          cell_nodes.push(
            @view.text(spans_plain_text(cell.spans, cjk_spacing), class=cls),
          )
        }
        row_nodes.push(
          @view.row(
            class="w-full gap-2 px-2 py-1 bg-surface border border-line rounded-[6]",
            children=cell_nodes,
          ),
        )
      }
      @view.column(class="w-full gap-1", children=row_nodes)
    }
    Details(summary~, body~, ..) =>
      @view.column(
        class="bg-surface border border-line rounded-[8] p-3 gap-1",
        children=[
          @view.text(
            spans_plain_text(summary, cjk_spacing),
            class="text-sm font-semibold text-label",
          ),
          @view.text(body, class="text-[12] text-muted"),
        ],
      )
    Math(source~, ..) =>
      @view.text(
        source,
        class="text-sm font-mono text-label bg-surface px-2 py-1 rounded-[6]",
      )
  }
}

///|
pub fn markdown_document(
  source : String,
  streaming~ : Bool = false,
  cjk_spacing~ : Bool = true,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let effective = if streaming {
    @markdown.repair_streaming(source)
  } else {
    source
  }
  let blocks = @markdown.parse_markdown(effective)
  let children = blocks.map(fn(b) { render_markdown_block_view(b, cjk_spacing) })
  @view.column(id~, class="w-full gap-2 \{class}", children~)
}
