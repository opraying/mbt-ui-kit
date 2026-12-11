///|
/// Styled display, layout, and desktop navigation components:
/// `avatar_group`, `link_view`, `aspect_ratio_box`, and `menubar` (`holt/ui/components`).

///|
pub(all) struct AvatarItem {
  initials : String
  bg : UInt32?
}

///|
pub fn AvatarItem::new(initials : String, bg~ : UInt32? = None) -> AvatarItem {
  { initials, bg, }
}

///|
/// Stacked avatar group with a `+N` overflow badge when `items.length() > max_visible`.
pub fn[Msg, R] avatar_group(
  items : Array[AvatarItem],
  max_visible~ : Int32 = 3,
  size~ : Double = 32.0,
  palette~ : @UiKitSkinCore.SemanticPalette? = None,
  id~ : String = "kit-avatar-group",
) -> @Ui.ViewNode[Msg, R] {
  let limit = if max_visible < 1 { 1 } else { max_visible }
  let visible_count = if items.length() > limit {
    limit
  } else {
    items.length()
  }
  let overflow = items.length() - visible_count
  let nodes : Array[@Ui.ViewNode[Msg, R]] = []
  for i in 0..<visible_count {
    let item = items[i]
    let av = avatar(
      item.initials,
      size~,
      bg=item.bg,
      palette~,
      id="\{id}-item-\{i}",
    )
    let wrapper = comp_box(
      class=if i == 0 {
        "rounded-full border-2 border-canvas shrink-0"
      } else {
        "rounded-full border-2 border-canvas shrink-0 -ml-2"
      },
      children=[av],
    )
    nodes.push(wrapper)
  }
  if overflow > 0 {
    nodes.push(
      comp_box(
        id=id + "-overflow",
        class="rounded-full border-2 border-canvas bg-elevated items-center justify-center shrink-0 -ml-2",
        width=Some(size),
        height=Some(size),
        children=[
          comp_text(
            "+\{overflow}",
            class="text-[12px] font-bold text-foreground",
          ),
        ],
      ),
    )
  }
  @headless.avatar_group(
    limit~,
    total=items.length(),
    accessibility_label=Some("\{items.length()} avatars"),
    class="flex-row items-center self-start",
    id~,
    children=nodes,
  )
}

///|
#derive(Eq, Debug)
pub(all) enum LinkKind {
  Inline
  Route
  External
}

///|
/// Semantic link supporting `Inline`, `Route`, `External`, `current`, and `disabled` states.
pub fn[Msg, R] link_view(
  label : String,
  href~ : String = "",
  kind~ : LinkKind = Inline,
  disabled~ : Bool = false,
  current~ : Bool = false,
  on_press~ : (() -> Unit)? = None,
  id~ : String = "kit-link",
) -> @Ui.ViewNode[Msg, R] {
  let text_cls = if disabled {
    "text-[12px] text-muted-foreground opacity-40"
  } else if current {
    "text-[12px] font-bold text-foreground"
  } else {
    match kind {
      Inline => "text-[12px] font-medium text-primary underline"
      Route => "text-[12px] font-semibold text-primary"
      External => "text-[12px] font-semibold text-primary underline"
    }
  }
  let suffix = match kind {
    External => " ↗"
    Route => " ›"
    Inline => ""
  }
  let display = label + suffix
  let root_cls = if disabled {
    "flex-row items-center gap-1 px-1.5 py-0.5 rounded-[4px] self-start opacity-40"
  } else {
    "flex-row items-center gap-1 px-1.5 py-0.5 rounded-[4px] hover:bg-hover self-start"
  }
  let b = comp_with_identity(
      @Ui.ViewBuilder::make("ui:row_button"),
      id,
      None,
      None,
    )
    .attr("role", normalize_role("link"))
    .prop_str("class", root_cls)
    .prop_str("href", href)
  let b = if disabled {
    b.prop_bool("disabled", true).attr("aria-disabled", "true")
  } else {
    comp_with_click(b, false, on_press, None)
  }
  b.children([comp_text(display, class=text_cls)])
}

///|
#derive(Eq, Debug)
pub(all) enum AspectRatio {
  Ratio16x9
  Ratio4x3
  Ratio1x1
  Custom(Double)
}

///|
/// Numeric width-to-height ratio for `AspectRatio`.
pub fn AspectRatio::value(self : AspectRatio) -> Double {
  match self {
    Ratio16x9 => 16.0 / 9.0
    Ratio4x3 => 4.0 / 3.0
    Ratio1x1 => 1.0
    Custom(r) => if r > 0.01 { r } else { 1.0 }
  }
}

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
pub(all) struct MenubarMenu {
  id : String
  label : String
  items : Array[MenuEntry]
}

///|
pub fn MenubarMenu::new(
  id : String,
  label : String,
  items : Array[MenuEntry],
) -> MenubarMenu {
  { id, label, items, }
}

///|
/// Desktop top menu bar with interactive dropdown menus.
pub fn[Msg, R] menubar(
  menus : Array[MenubarMenu],
  active_menu~ : @Reactive.Signal[String]? = None,
  palette~ : @UiKitSkinCore.SemanticPalette? = None,
  id~ : String = "kit-menubar",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let build = fn(
    active_sig : @Reactive.Signal[String],
  ) -> @Ui.ViewNode[Msg, R] {
    let nodes : Array[@Ui.ViewNode[Msg, R]] = []
    for menu in menus {
      let mid = menu.id
      let mitems = menu.items
      let trigger = comp_with_identity(
          @Ui.ViewBuilder::make("ui:row_button"),
          "\{id}-\{mid}",
          None,
          None,
        )
        .attr("role", "menuitem")
        .dyn_attr("ui_prop:class", fn() {
          let base = "h-[26px] px-2.5 rounded-[5px] items-center justify-center hover:bg-hover shrink-0 "
          if active_sig.get() == mid {
            base + "bg-selection"
          } else {
            base
          }
        })
        .on_ex("click", fn(_) {
          let cur = active_sig.peek()
          ignore(active_sig.set(if cur == mid { "" } else { mid }))
          None
        })
        .children([
          comp_text(
            menu.label,
            class="text-[12px] font-semibold text-foreground",
          ),
        ])
      nodes.push(
        comp_col(children=[
          trigger,
          reactive_show(
            fn() { active_sig.get() == mid },
            fn() {
              build_overlay_box(
                None,
                render_menu_list(
                  mitems,
                  fn() { ignore(active_sig.set("")) },
                  "\{id}-\{mid}",
                ),
                Bottom,
                Start,
                4.0,
                fn() { ignore(active_sig.set("")) },
                "\{id}-\{mid}",
              )
            },
            key="mb-" + mid,
          ),
        ]),
      )
    }
    @headless.menubar(
      id~,
      class="h-[34px] px-2 gap-1 items-center rounded-(--radius-control) border border-border bg-card self-start",
      children=nodes,
    )
  }
  match active_menu {
    Some(s) => build(s)
    None =>
      reactive_scoped(key="menubar:" + id, fn() { build(owned_signal("")) })
  }
}
