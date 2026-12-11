///|
/// Styled layout container helpers (`aspect_ratio_box`) and `UiKitBehaviors`
/// re-exports (`AvatarItem`, `LinkKind`, `AspectRatio`, `MenubarMenu`).
pub using @UiKitBehaviors {type AvatarItem}

///|
pub using @UiKitBehaviors {type LinkKind}

///|
pub using @UiKitBehaviors {type AspectRatio}

///|
/// Fixed aspect-ratio container (`16:9`, `4:3`, `1:1`, or `Custom(ratio)`).
pub fn[Msg, R] aspect_ratio_box(
  ratio~ : AspectRatio = Ratio16x9,
  width~ : Double = 240.0,
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  class~ : String = "",
  id~ : String = "kit-aspect-ratio",
) -> @Ui.ViewNode[Msg, R] {
  let w = if width > 16.0 { width } else { 16.0 }
  let h = (w / ratio.value()).round().max(16.0)
  let wi = w.round().to_int()
  let hi = h.round().to_int()
  @headless.aspect_ratio(
    id~,
    class="w-[\{wi}px] h-[\{hi}px] rounded-(--radius-control) border border-border bg-card overflow-hidden items-center justify-center shrink-0 \{class}",
    children~,
  )
}

///|
pub using @UiKitBehaviors {type MenubarMenu}
