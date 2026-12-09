///|
/// Tier 1 Display & Feedback Primitives (`separator`, `callout`, `skeleton`, `avatar`, `kbd`).

///|
/// Horizontal or vertical hairline separator.
pub fn[Msg, R] separator(
  vertical~ : Bool = false,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let part = if vertical { "separator.vertical" } else { "separator.root" }
  let cls = part_class(design, part, extra=extra_class)
  styled_el("div", "separator-root", cls, role="separator", key?)
  .attr("aria-orientation", if vertical { "vertical" } else { "horizontal" })
  .to_node()
}

///|
/// Semantic Callout banner (`tone`: `"neutral"|"info"|"success"|"warning"|"danger"`).
pub fn[Msg, R] callout(
  children : ArrayView[@ui.ViewNode[Msg, R]],
  title~ : String = "",
  tone~ : String = "neutral",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "callout.\{tone}", extra=extra_class)
  let items : Array[@ui.ViewNode[Msg, R]] = []
  if !title.is_empty() {
    let title_cls = part_class(design, "callout.title.\{tone}")
    items.push(styled_el("div", "callout-title", title_cls).text_child(title))
  }
  for child in children {
    items.push(child)
  }
  styled_el("aside", "callout-root", root_cls, role="note", key?).children(
    items,
  )
}

///|
/// Loading Skeleton placeholder (`variant`: `"text"|"block"|"circle"`).
pub fn[Msg, R] skeleton(
  variant~ : String = "block",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let cls = part_class(design, "skeleton.\{variant}", extra=extra_class)
  styled_el("div", "skeleton-root", cls, role="presentation", key?)
  .attr("aria-hidden", "true")
  .to_node()
}

///|
/// Avatar badge (`size`: `"sm"|"md"|"lg"`, `tone`: `"accent"|"neutral"|"success"|"warning"|"danger"`).
pub fn[Msg, R] avatar(
  initials : String,
  size~ : String = "md",
  tone~ : String = "accent",
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(
    design,
    "avatar.root.\{size}.\{tone}",
    extra=extra_class,
  )
  let text_cls = part_class(design, "avatar.initials")
  styled_el("div", "avatar-root", root_cls, role="img", key?)
  .attr("aria-label", initials)
  .children([
    styled_el("span", "avatar-initials", text_cls).text_child(initials),
  ])
}

///|
/// Keyboard shortcut keycap (`kbd`).
pub fn[Msg, R] kbd(
  text : String,
  design~ : @tw.DesignSystemSpec = kit_design_system(Default),
  extra_class~ : String = "",
  key? : String,
) -> @ui.ViewNode[Msg, R] {
  let root_cls = part_class(design, "kbd.root", extra=extra_class)
  let lbl_cls = part_class(design, "kbd.label")
  styled_el("kbd", "kbd-root", root_cls, key?).children([
    styled_el("span", "kbd-label", lbl_cls).text_child(text),
  ])
}
