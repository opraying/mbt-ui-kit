///|
/// Portable semantic buttons, badges, chips, and avatars (`holt/components`)
/// styled via `@style.DesignSystemSpec::part_class` and semantic tokens.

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
pub fn kit_button(
  label : String,
  variant~ : ButtonVariant = Primary,
  size~ : ButtonSize = Md,
  disabled~ : Bool = false,
  on_click~ : (() -> Unit)? = None,
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let vkey = variant_part_key(variant)
  let skey = size_part_key(size)
  let root_extra = match (disabled, class != "") {
    (true, true) => "opacity-40 \{class}"
    (true, false) => "opacity-40"
    (false, true) => class
    (false, false) => ""
  }
  let root_cls = part_class("button.root.\{vkey}.\{skey}", extra=root_extra)
  let label_key = match size {
    Lg => "button.label.\{vkey}.lg"
    _ => "button.label.\{vkey}"
  }
  let label_cls = part_class(label_key)
  let cb = if disabled { None } else { on_click }
  @headless.button(
    id~,
    class=root_cls,
    disabled~,
    accessibility_label=Some(label),
    on_press=cb,
    children=[@view.text(label, class=label_cls)],
  )
}

///|
pub fn badge(
  label : String,
  tone~ : Tone = Neutral,
  id~ : String = "",
) -> @view.ViewNode {
  let tkey = tone_part_key(tone)
  @headless.badge(
    label,
    label_class=part_class("badge.label.\{tkey}"),
    accessibility_label=Some(label),
    class=part_class("badge.root.\{tkey}", extra="shrink-0"),
    id~,
  )
}

///|
pub fn chip(
  label : String,
  selected~ : Bool = false,
  on_click~ : (() -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let cls = if selected {
    part_class("chip.root", extra="self-start bg-accent border-accent")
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
    children=[@view.text(label, class=txt)],
  )
}

///|
pub fn avatar(
  initials : String,
  size~ : Double = 36.0,
  bg~ : UInt32? = None,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let label = if initials == "" { "?" } else { initials }
  let pal = resolve_kit_palette(palette)
  let fill = bg.unwrap_or(pal.accent)
  @headless.avatar(
    name=label,
    show_initials=false,
    fallback=[
      @view.text(label, class="text-[12] font-bold").text_color(pal.on_accent),
    ],
    class="items-center justify-center rounded-full shrink-0",
    id~,
  )
  .w(size)
  .h(size)
  .bg(fill)
}
