///|
/// Portable layout surfaces, progress indicators, and markdown rendering
/// (`holt/ui/components`) styled via semantic tokens & `DesignSystemSpec`.

///|
pub fn[Msg, R] card(
  title~ : String = "",
  subtitle~ : String = "",
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  class~ : String = "",
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let body : Array[@Ui.ViewNode[Msg, R]] = []
  if title != "" {
    body.push(comp_text(title, class=part_class("card.title")))
  }
  if subtitle != "" {
    body.push(comp_text(subtitle, class=part_class("card.description")))
  }
  for c in children {
    body.push(c)
  }
  @headless.card(id~, class=part_class("card.root", extra=class), children=body)
}

///|
pub fn[Msg, R] callout(
  title : String,
  body : String,
  tone~ : Tone = Info,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let tkey = tone_part_key(tone)
  @headless.alert(id~, class=part_class("callout.\{tkey}"), children=[
    comp_text(title, class=part_class("callout.title.\{tkey}")),
    comp_text(body, class=part_class("callout.detail")),
  ])
}

///|
pub fn[Msg, R] divider(id~ : String = "") -> @Ui.ViewNode[Msg, R] {
  @headless.separator(id~, class=part_class("separator.root", extra="shrink-0"))
}

///|
pub fn[Msg, R] breadcrumb_bar(
  segments : Array[(String, () -> Unit)],
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let items : Array[@Ui.ViewNode[Msg, R]] = []
  for i in 0..<segments.length() {
    let (label, cb) = segments[i]
    if i > 0 {
      items.push(comp_text("/", class=part_class("breadcrumb.sep")))
    }
    let is_last = i == segments.length() - 1
    items.push(
      comp_pressable(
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
          comp_text(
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
  comp_row(id~, class=part_class("breadcrumb.row"), children=items)
}

///|
pub fn[Msg, R] progress_bar(
  value : () -> Double,
  max~ : Double = 100.0,
  label~ : String = "",
  tone~ : Tone = Info,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "kit-progress",
) -> @Ui.ViewNode[Msg, R] {
  let (fill_cls, track_cls) : (String, String) = match palette {
    Some(pal) => {
      let fill_color : UInt32 = match tone {
        Success => pal.success
        Danger => pal.danger
        Warning => 0xf59e0bU
        Info | Neutral => pal.accent
      }
      (kit_bg_class(Some(fill_color)), kit_bg_class(Some(pal.border)))
    }
    None => {
      let f = match tone {
        Success => "bg-success"
        Danger => "bg-destructive"
        Warning => "bg-warning"
        Info | Neutral => "bg-primary"
      }
      (f, "bg-border")
    }
  }
  let ratio = fn() -> Double {
    let denom = if max > 0.0 { max } else { 100.0 }
    (value() / denom).max(0.0).min(1.0)
  }
  let fill_bar = @Ui.ViewBuilder::make("ui:vstack")
    .prop_str("class", "h-full rounded-full " + fill_cls)
    .dyn_attr("ui_prop:flex_grow", fn() { ratio().to_string() })
    .to_node()
  let rest_bar = @Ui.ViewBuilder::make("ui:vstack")
    .prop_str("class", "h-full")
    .dyn_attr("ui_prop:flex_grow", fn() { (1.0 - ratio()).max(0.0).to_string() })
    .to_node()
  let track = comp_row(
    class="w-full h-2 rounded-full overflow-hidden " + track_cls,
    role="progressbar",
    children=[fill_bar, rest_bar],
  )
  if label == "" {
    comp_box(id~, class="w-[280px] max-w-full self-start", children=[track])
  } else {
    comp_col(id~, class="w-[280px] max-w-full gap-1.5 self-start", children=[
      comp_row(class="w-full items-center justify-between gap-2", children=[
        comp_text(label, class="text-[13px] font-medium text-foreground"),
        comp_dyn_text(
          fn() { "\{(ratio() * 100.0).round().to_int()}%" },
          class="text-[12px] font-mono tabular-nums text-muted-foreground",
        ),
      ]),
      track,
    ])
  }
}

///|
/// macOS 26 Liquid Glass container card (`NSGlassEffectView` when available).
pub fn[Msg, R] glass_card(
  title~ : String = "",
  subtitle~ : String = "",
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  class~ : String = "",
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let body : Array[@Ui.ViewNode[Msg, R]] = []
  if title != "" {
    body.push(comp_text(title, class="text-sm font-bold text-foreground"))
  }
  if subtitle != "" {
    body.push(comp_text(subtitle, class="text-[12px] text-muted-foreground"))
  }
  for c in children {
    body.push(c)
  }
  @headless.glass(
    id~,
    class="rounded-[16px] p-4 gap-3 border border-border/50 \{class}",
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
pub fn[Msg, R] progress_ring(
  value : () -> Double,
  max~ : Double = 100.0,
  size~ : Int32 = 40,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "kit-progress-ring",
) -> @Ui.ViewNode[Msg, R] {
  let pal = resolve_kit_palette(palette)
  reactive_dyn(key="ring-" + id, fn() {
    let denom = if max > 0.0 { max } else { 100.0 }
    let frac = (value() / denom).max(0.0).min(1.0)
    let rgba = render_ring_rgba(size, frac, pal.accent, pal.border)
    comp_canvas(size, size, rgba=Some((size, size, rgba)), id~)
  })
}

///|
pub fn[Msg, R] spinner(
  label~ : String = "",
  size~ : Int32 = 24,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "kit-spinner",
) -> @Ui.ViewNode[Msg, R] {
  let pal = resolve_kit_palette(palette)
  let ring = comp_canvas(
    size,
    size,
    rgba=Some(
      (size, size, render_ring_rgba(size, 0.35, pal.accent, pal.border)),
    ),
    id=id + "-ring",
  )
  if label == "" {
    comp_box(id~, children=[ring])
  } else {
    comp_row(id~, class=part_class("spinner.row"), children=[
      ring,
      comp_text(label, class="text-[12px] text-muted-foreground"),
    ])
  }
}

///|
pub fn[Msg, R] stat_card(
  title : String,
  value_fn : () -> String,
  accent~ : UInt32? = None,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let pal = resolve_kit_palette(palette)
  let val_color = accent.unwrap_or(pal.label)
  comp_col(id~, class=part_class("card.root", extra="flex-1 w-auto gap-1"), children=[
    comp_text(
      title,
      class=part_class("card.description", extra="font-semibold"),
    ),
    comp_dyn_text(
      value_fn,
      class="text-2xl font-bold text-foreground",
      color=Some(val_color),
    ),
  ])
}

///|
pub fn[Msg, R] key_value_table(
  rows : Array[(String, String)],
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let row_nodes : Array[@Ui.ViewNode[Msg, R]] = []
  for r in rows {
    row_nodes.push(
      comp_row(
        class="w-full items-center justify-between px-3 py-2 bg-card border border-border rounded-[6px]",
        children=[
          comp_text(
            r.0,
            class="text-[12px] text-muted-foreground font-semibold",
          ),
          comp_text(r.1, class="text-[12px] text-foreground font-mono"),
        ],
      ),
    )
  }
  comp_col(id~, class="w-full gap-1", children=row_nodes)
}
