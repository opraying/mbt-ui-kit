///|
/// Styled ColorPicker built over `@state.ColorModel` (HSV/OKLCH hue-preserving
/// grays, preset swatches, hex readout, and channel steppers).

///|
pub fn color_picker(
  color : @view.Signal[UInt32],
  swatches~ : Array[UInt32] = [
    0xef4444U, 0xf59e0bU, 0x10b981U, 0x3b82f6U, 0x6366f1U, 0xec4899U, 0xf8fafcU,
    0x0f172aU,
  ],
  palette~ : @theme.SemanticPalette? = None,
  on_change~ : ((UInt32) -> Unit)? = None,
  id~ : String = "kit-color-picker",
) -> @view.ViewNode {
  let _pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  let _ = _pal
  let model_ref : Ref[@state.ColorModel] = {
    val: @state.ColorModel::from_u32(color.peek()),
  }
  @view.scoped(tag="color_picker:" + id, fn() {
    let hue_sig = @view.create_signal(model_ref.val.hsv.h)
    let sat_sig = @view.create_signal(model_ref.val.hsv.s)
    let val_sig = @view.create_signal(model_ref.val.hsv.v)
    let sync_from_hsv = fn() {
      let next = model_ref.val.with_hsv({
        h: hue_sig.peek(),
        s: sat_sig.peek(),
        v: val_sig.peek(),
        a: 1.0,
      })
      model_ref.val = next
      let u = next.rgb.to_u32()
      color.set(u)
      match on_change {
        Some(cb) => cb(u)
        None => ()
      }
    }
    let swatch_nodes : Array[@view.ViewNode] = []
    for i in 0..<swatches.length() {
      let sw = swatches[i]
      swatch_nodes.push(
        @view.pressable(
          id="\{id}-swatch-\{i}",
          class="w-6 h-6 rounded-md",
          on_click=Some(fn() {
            let next = model_ref.val.follow_rgb(@state.Rgb::from_u32(sw))
            model_ref.val = next
            hue_sig.set(next.hsv.h)
            sat_sig.set(next.hsv.s)
            val_sig.set(next.hsv.v)
            color.set(sw)
            match on_change {
              Some(cb) => cb(sw)
              None => ()
            }
          }),
          children=[],
        ).bg(sw),
      )
    }
    // Compact channel: label + stepper cluster. Not a full-width justify-between
    // row (that left a large empty stretch between the label and the controls).
    let channel_row = fn(
      lbl : String,
      sig : @view.Signal[Double],
      max_v : Double,
      step_v : Double,
      cid : String,
    ) {
      @view.row(class="items-center justify-start gap-2.5 shrink-0", children=[
        @view.text(
          lbl,
          class="text-[12] font-semibold text-muted w-4 shrink-0 text-center",
        ),
        @view.row(
          class="items-center gap-1 rounded-(--radius-control) border border-input bg-field px-1 py-0.5",
          children=[
            kit_button(
              "-",
              size=Sm,
              variant=Ghost,
              id=cid + "-dec",
              on_click=Some(fn() {
                sig.update(fn(x) { (x - step_v).max(0.0) })
                sync_from_hsv()
              }),
            ),
            @view.text_dyn(
              fn() { "\{sig.get().round().to_int()}" },
              class="text-[12] font-mono font-semibold tabular-nums min-w-[2.75rem] text-center text-label",
            ),
            kit_button(
              "+",
              size=Sm,
              variant=Ghost,
              id=cid + "-inc",
              on_click=Some(fn() {
                sig.update(fn(x) { (x + step_v).min(max_v) })
                sync_from_hsv()
              }),
            ),
          ],
        ),
      ])
    }
    @view.column(id~, class="max-w-[22rem] gap-2.5 self-start items-start", children=[
      @view.row(class="items-center justify-between gap-3 self-start min-w-0", children=[
        @view.row(class="items-center gap-2.5 min-w-0", children=[
          @view.view(
            id=id + "-preview",
            class="w-8 h-8 rounded-(--radius-control) border border-line shrink-0",
          ).dyn_bg(fn() { color.get() }),
          @view.text_dyn(
            fn() { @state.Rgb::from_u32(color.get()).to_hex() },
            class="text-[13] font-mono font-semibold text-label",
          ),
        ]),
        @view.text_dyn(
          fn() {
            let _ = color.get()
            let ok = model_ref.val.oklch
            let c3 = (ok.c * 1000.0).round() / 1000.0
            "oklch(\{ok.l.round().to_int()}% \{c3})"
          },
          class="text-[11] font-mono text-muted shrink-0",
        ),
      ]),
      @view.column(class="gap-1.5 self-start items-start", children=[
        @view.text(
          "Swatches",
          class="text-[11] font-semibold text-muted tracking-wide uppercase",
        ),
        @view.row(class="flex-wrap gap-1.5", children=swatch_nodes),
      ]),
      @view.column(class="gap-1.5 self-start items-start", children=[
        @view.text(
          "HSV",
          class="text-[11] font-semibold text-muted tracking-wide uppercase",
        ),
        channel_row("H", hue_sig, 360.0, 15.0, id + "-h"),
        channel_row("S", sat_sig, 100.0, 10.0, id + "-s"),
        channel_row("V", val_sig, 100.0, 10.0, id + "-v"),
      ]),
    ])
  })
}
