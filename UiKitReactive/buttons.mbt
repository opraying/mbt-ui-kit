///|
/// Portable semantic buttons, badges, chips, and avatars (`holt/ui/components`)
/// delegating rendering directly to `@UiKit` + `@UiKitRecipes` over `@Ui.ViewNode[Msg, R]`.

///|
#derive(Eq)
pub(all) enum ButtonVariant {
  Primary
  Secondary
  Outline
  Ghost
  Destructive
}

///|
#derive(Eq)
pub(all) enum ButtonSize {
  Sm
  Md
  Lg
}

///|
fn variant_part_key(variant : ButtonVariant) -> String {
  match variant {
    Primary => "primary"
    Secondary => "secondary"
    Outline => "outline"
    Ghost => "ghost"
    Destructive => "danger"
  }
}

///|
fn size_part_key(size : ButtonSize) -> String {
  match size {
    Sm => "sm"
    Md => "md"
    Lg => "lg"
  }
}

///|
pub fn[Msg, R] kit_button(
  label : String,
  variant~ : ButtonVariant = Primary,
  size~ : ButtonSize = Md,
  disabled~ : Bool = false,
  on_click~ : (() -> Unit)? = None,
  on_press? : Msg,
  class~ : String = "",
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let vkey = variant_part_key(variant)
  let skey = size_part_key(size)
  let extra = if disabled && !class.is_empty() {
    "opacity-40 \{class}"
  } else if disabled {
    "opacity-40"
  } else {
    class
  }
  let tid = if id.is_empty() { None } else { Some(id) }
  let press_msg = if disabled { None } else { on_press }
  let press_cb = if disabled { None } else { on_click }
  @UiKit.button(
    label,
    design=@UiKitRecipes.active_design_system(),
    variant=vkey,
    size=skey,
    disabled~,
    on_press?=press_msg,
    on_press_cb?=press_cb,
    extra_class=extra,
    testid?=tid,
  )
}

///|
pub fn[Msg, R] badge(
  label : String,
  tone~ : Tone = Neutral,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let tkey = tone_part_key(tone)
  let tid = if id.is_empty() { None } else { Some(id) }
  @UiKit.badge(
    label,
    design=@UiKitRecipes.active_design_system(),
    tone=tkey,
    label_class=part_class("badge.label.\{tkey}"),
    extra_class="shrink-0",
    testid?=tid,
  )
}

///|
pub fn[Msg, R] chip(
  label : String,
  selected~ : Bool = false,
  on_click~ : (() -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let cls = if selected {
    part_class("chip.root", extra="self-start bg-primary border-primary")
  } else {
    part_class("chip.root", extra="self-start")
  }
  let txt = if selected {
    part_class("chip.labelOn")
  } else {
    part_class("chip.label")
  }
  @headless.toggle(
    fn() { selected },
    value=label,
    on_change=match on_click {
      Some(cb) => Some(fn(_) { cb() })
      None => None
    },
    accessibility_label=Some(label),
    class=cls,
    id~,
    children=[comp_text(label, class=txt)],
  )
}

///|
pub fn[Msg, R] avatar(
  initials : String,
  size~ : Double = 36.0,
  bg~ : UInt32? = None,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let label = if initials == "" { "?" } else { initials }
  let sz = size.round().to_int().max(16)
  match (bg, palette) {
    (None, None) => {
      let tid = if id.is_empty() { None } else { Some(id) }
      @UiKit.avatar(
        label,
        design=@UiKitRecipes.active_design_system(),
        extra_class="w-[\{sz}px] h-[\{sz}px] shrink-0",
        testid?=tid,
      )
    }
    _ => {
      let (fill_cls, text_cls, text_color) : (String, String, UInt32?) = match
        (bg, palette) {
        (Some(c), _) => {
          let fg : UInt32? = match palette {
            Some(p) => Some(p.on_accent)
            None => None
          }
          let cls = match fg {
            Some(_) => "text-[12px] font-bold"
            None => "text-[12px] font-bold text-primary-foreground"
          }
          (kit_bg_class(Some(c)), cls, fg)
        }
        (None, Some(p)) =>
          (
            kit_bg_class(Some(p.accent)),
            "text-[12px] font-bold",
            Some(p.on_accent),
          )
        (None, None) =>
          ("bg-primary", "text-[12px] font-bold text-primary-foreground", None)
      }
      @headless.avatar(
        name=label,
        show_initials=false,
        fallback=[comp_text(label, class=text_cls, color=text_color)],
        class="w-[\{sz}px] h-[\{sz}px] items-center justify-center rounded-full shrink-0 " +
          fill_cls,
        id~,
      )
    }
  }
}
