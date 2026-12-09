///|
/// Styled display, layout, and desktop navigation components:
/// `avatar_group`, `link_view`, `aspect_ratio_box`, and `menubar` (`holt/components`).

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
pub fn avatar_group(
  items : Array[AvatarItem],
  max_visible~ : Int32 = 3,
  size~ : Double = 32.0,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-avatar-group",
) -> @view.ViewNode {
  let limit = if max_visible < 1 { 1 } else { max_visible }
  let visible_count = if items.length() > limit {
    limit
  } else {
    items.length()
  }
  let overflow = items.length() - visible_count
  let nodes : Array[@view.ViewNode] = []
  for i in 0..<visible_count {
    let item = items[i]
    let av = avatar(
      item.initials,
      size~,
      bg=item.bg,
      palette~,
      id="\{id}-item-\{i}",
    )
    let wrapper = @view.view(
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
      @view.view(
        id=id + "-overflow",
        class="rounded-full border-2 border-canvas bg-elevated items-center justify-center shrink-0 -ml-2",
        children=[
          @view.text("+\{overflow}", class="text-[12] font-bold text-label"),
        ],
      )
      .w(size)
      .h(size),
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
pub fn link_view(
  label : String,
  href~ : String = "",
  kind~ : LinkKind = Inline,
  disabled~ : Bool = false,
  current~ : Bool = false,
  on_press~ : (() -> Unit)? = None,
  id~ : String = "kit-link",
) -> @view.ViewNode {
  let text_cls = if disabled {
    "text-[12] text-muted opacity-40"
  } else if current {
    "text-[12] font-bold text-label"
  } else {
    match kind {
      Inline => "text-[12] font-medium text-accent underline"
      Route => "text-[12] font-semibold text-accent"
      External => "text-[12] font-semibold text-accent underline"
    }
  }
  let suffix = match kind {
    External => " ↗"
    Route => " ›"
    Inline => ""
  }
  let display = label + suffix
  let root_cls = if disabled {
    "flex-row items-center gap-1 px-1.5 py-0.5 rounded-[4] self-start opacity-40"
  } else {
    "flex-row items-center gap-1 px-1.5 py-0.5 rounded-[4] hover:bg-hover self-start"
  }
  @view.pressable(
    id~,
    class=root_cls,
    on_click=if disabled { None } else { on_press },
    children=[@view.text(display, class=text_cls)],
  )
  .str_prop("accessibilityRole", @a11y.normalize_role("link"))
  .str_prop("href", href)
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
pub fn aspect_ratio_box(
  ratio~ : AspectRatio = Ratio16x9,
  width~ : Double = 240.0,
  children~ : Array[@view.ViewNode] = [],
  class~ : String = "",
  id~ : String = "kit-aspect-ratio",
) -> @view.ViewNode {
  let w = if width > 16.0 { width } else { 16.0 }
  let h = (w / ratio.value()).round().max(16.0)
  @headless.aspect_ratio(
    id~,
    class="rounded-(--radius-control) border border-line bg-surface overflow-hidden items-center justify-center shrink-0 \{class}",
    children~,
  )
  .w(w)
  .h(h)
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
pub fn menubar(
  menus : Array[MenubarMenu],
  active_menu~ : @view.Signal[String]? = None,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-menubar",
) -> @view.ViewNode {
  let _ = palette
  let build = fn(active_sig : @view.Signal[String]) -> @view.ViewNode {
    let nodes : Array[@view.ViewNode] = []
    for menu in menus {
      let mid = menu.id
      let mitems = menu.items
      let trigger = @view.pressable(
        id="\{id}-\{mid}",
        class="h-[26] px-2.5 rounded-[5] items-center justify-center hover:bg-hover shrink-0",
        on_click=Some(fn() {
          active_sig.update(fn(cur) { if cur == mid { "" } else { mid } })
        }),
        children=[
          @view.text(menu.label, class="text-[12] font-semibold text-label"),
        ],
      ).dyn_class(fn() {
        if active_sig.get() == mid {
          "bg-selection"
        } else {
          ""
        }
      })
      nodes.push(
        @view.overlay_node(
          fn() { active_sig.get() == mid },
          fn() {
            render_menu_list(
              mitems,
              fn() { active_sig.set("") },
              "\{id}-\{mid}",
            )
          },
          trigger=Some(trigger),
          placement=@view.Bottom,
          align=@view.Start,
          offset=4.0,
          outside_press=true,
          escape_close=true,
          on_close=Some(fn() { active_sig.set("") }),
          id="\{id}-\{mid}-ov",
        ),
      )
    }
    // Do not reuse toolbar.root here — that part is w-full for app chrome.
    // Menubar is a compact label strip; size to its File/Edit/View triggers.
    @headless.menubar(
      id~,
      class="h-[34] px-2 gap-1 items-center rounded-(--radius-control) border border-line bg-surface self-start",
      children=nodes,
    )
  }
  match active_menu {
    Some(s) => build(s)
    None =>
      @view.scoped(tag="menubar:" + id, fn() { build(@view.create_signal("")) })
  }
}
