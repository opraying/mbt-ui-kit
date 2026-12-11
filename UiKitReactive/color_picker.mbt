///|
/// Styled ColorPicker built over `@UiKitBehaviors.ColorModel` (HSV/OKLCH hue-preserving
/// grays, preset swatches, hex readout, and channel steppers) (`holt/ui/components`).

///|
pub fn[Msg, R] color_picker(
  color : @Reactive.Signal[UInt32],
  swatches~ : Array[UInt32] = [
    0xef4444U, 0xf59e0bU, 0x10b981U, 0x3b82f6U, 0x6366f1U, 0xec4899U, 0xf8fafcU,
    0x0f172aU,
  ],
  palette~ : @UiKitSkinCore.SemanticPalette? = None,
  on_change~ : ((UInt32) -> Unit)? = None,
  id~ : String = "kit-color-picker",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  reactive_scoped(key="color_picker:" + id, fn() {
    let model_ref : Ref[@UiKitBehaviors.ColorModel] = {
      val: @UiKitBehaviors.ColorModel::from_u32(color.peek()),
    }
    let hue_sig = owned_signal(model_ref.val.hsv.h)
    let sat_sig = owned_signal(model_ref.val.hsv.s)
    let val_sig = owned_signal(model_ref.val.hsv.v)
    let sync_from_hsv = fn() {
      let next = model_ref.val.with_hsv({
        h: hue_sig.peek(),
        s: sat_sig.peek(),
        v: val_sig.peek(),
        a: 1.0,
      })
      model_ref.val = next
      let u = next.rgb.to_u32()
      ignore(color.set(u))
      match on_change {
        Some(cb) => cb(u)
        None => ()
      }
    }
    let swatch_nodes : Array[@Ui.ViewNode[Msg, R]] = []
    for i in 0..<swatches.length() {
      let sw = swatches[i]
      swatch_nodes.push(
        comp_pressable(
          id="\{id}-swatch-\{i}",
          class="w-6 h-6 rounded-md",
          bg=Some(sw),
          on_click=Some(fn() {
            let next = model_ref.val.follow_rgb(
              @UiKitBehaviors.Rgb::from_u32(sw),
            )
            model_ref.val = next
            ignore(hue_sig.set(next.hsv.h))
            ignore(sat_sig.set(next.hsv.s))
            ignore(val_sig.set(next.hsv.v))
            ignore(color.set(sw))
            match on_change {
              Some(cb) => cb(sw)
              None => ()
            }
          }),
        ),
      )
    }
    let channel_row = fn(
      lbl : String,
      sig : @Reactive.Signal[Double],
      max_v : Double,
      step_v : Double,
      cid : String,
    ) {
      comp_row(class="items-center justify-start gap-2.5 shrink-0", children=[
        comp_text(
          lbl,
          class="text-[12px] font-semibold text-muted-foreground w-4 shrink-0 text-center",
        ),
        comp_row(
          class="items-center gap-1 rounded-(--radius-control) border border-input bg-field px-1 py-0.5",
          children=[
            styled_button(
              "-",
              size=Sm,
              variant=Ghost,
              id=cid + "-dec",
              on_click=Some(fn() {
                ignore(sig.set((sig.peek() - step_v).max(0.0)))
                sync_from_hsv()
              }),
            ),
            comp_dyn_text(
              fn() { "\{sig.get().round().to_int()}" },
              class="text-[12px] font-mono font-semibold tabular-nums min-w-[2.75rem] text-center text-foreground",
            ),
            styled_button(
              "+",
              size=Sm,
              variant=Ghost,
              id=cid + "-inc",
              on_click=Some(fn() {
                ignore(sig.set((sig.peek() + step_v).min(max_v)))
                sync_from_hsv()
              }),
            ),
          ],
        ),
      ])
    }
    let preview = comp_with_identity(
        @Ui.ViewBuilder::make("ui:vstack"),
        id + "-preview",
        None,
        None,
      )
      .dyn_attr("ui_prop:class", fn() {
        "w-8 h-8 rounded-(--radius-control) border border-border shrink-0 " +
        bg_class(Some(color.get()))
      })
      .to_node()
    comp_col(id~, class="max-w-[22rem] gap-2.5 self-start items-start", children=[
      comp_row(class="items-center justify-between gap-3 self-start min-w-0", children=[
        comp_row(class="items-center gap-2.5 min-w-0", children=[
          preview,
          comp_dyn_text(
            fn() { @UiKitBehaviors.Rgb::from_u32(color.get()).to_hex() },
            class="text-[13px] font-mono font-semibold text-foreground",
          ),
        ]),
        comp_dyn_text(
          fn() {
            let _ = color.get()
            let ok = model_ref.val.oklch
            let c3 = (ok.c * 1000.0).round() / 1000.0
            "oklch(\{ok.l.round().to_int()}% \{c3})"
          },
          class="text-[11px] font-mono text-muted-foreground shrink-0",
        ),
      ]),
      comp_col(class="gap-1.5 self-start items-start", children=[
        comp_text(
          "Swatches",
          class="text-[11px] font-semibold text-muted-foreground tracking-wide uppercase",
        ),
        comp_row(class="flex-wrap gap-1.5", children=swatch_nodes),
      ]),
      comp_col(class="gap-1.5 self-start items-start", children=[
        comp_text(
          "HSV",
          class="text-[11px] font-semibold text-muted-foreground tracking-wide uppercase",
        ),
        channel_row("H", hue_sig, 360.0, 15.0, id + "-h"),
        channel_row("S", sat_sig, 100.0, 10.0, id + "-s"),
        channel_row("V", val_sig, 100.0, 10.0, id + "-v"),
      ]),
    ])
  })
}
