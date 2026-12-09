///|
/// Portable overlays, popovers, tooltips, menus, and icon helpers (`holt/components`).

///|
priv struct StackOverlayItem {
  id : String
  close_on_escape : Bool
  on_close : () -> Unit
}

///|
/// Component-layer `OverlayStackController` coordinating top-of-stack `Escape`
/// dismissal and `@fabric.ModalOutsidePressGuard` double-check outside-click
/// dismissal across stacked modals, popovers, and multi-level submenus.
pub struct OverlayStackController {
  priv entries : Array[StackOverlayItem]
  priv outside_guard : @fabric.ModalOutsidePressGuard
}

///|
/// Create an empty `OverlayStackController`.
pub fn OverlayStackController::new() -> OverlayStackController {
  { entries: [], outside_guard: @fabric.ModalOutsidePressGuard::new(), }
}

///|
/// Push (or promote to top) an open overlay `id` onto the stack.
pub fn OverlayStackController::push(
  self : OverlayStackController,
  id : String,
  close_on_escape~ : Bool = true,
  on_close~ : () -> Unit = fn() { () },
) -> Unit {
  self.entries.retain(fn(e) { e.id != id })
  self.entries.push({ id, close_on_escape, on_close, })
}

///|
/// Remove an overlay `id` from the stack.
pub fn OverlayStackController::remove(
  self : OverlayStackController,
  id : String,
) -> Unit {
  self.entries.retain(fn(e) { e.id != id })
}

///|
/// Return the current number of open overlays on the stack.
pub fn OverlayStackController::depth(self : OverlayStackController) -> Int32 {
  self.entries.length()
}

///|
/// Return the topmost open overlay ID, if any.
pub fn OverlayStackController::top_id(self : OverlayStackController) -> String? {
  let n = self.entries.length()
  if n == 0 {
    None
  } else {
    Some(self.entries[n - 1].id)
  }
}

///|
/// Return `true` if `id` is currently the topmost overlay on the stack.
pub fn OverlayStackController::is_top(
  self : OverlayStackController,
  id : String,
) -> Bool {
  self.top_id() == Some(id)
}

///|
/// Return `true` if `ModalOutsidePressGuard` is currently armed.
pub fn OverlayStackController::is_outside_press_armed(
  self : OverlayStackController,
) -> Bool {
  self.outside_guard.is_armed()
}

///|
/// Dismiss ONLY the topmost overlay on `Escape` (if `close_on_escape` is enabled),
/// disarming `ModalOutsidePressGuard` so lower overlays are unaffected.
pub fn OverlayStackController::handle_escape(
  self : OverlayStackController,
) -> Bool {
  let n = self.entries.length()
  if n == 0 {
    return false
  }
  let top = self.entries[n - 1]
  if !top.close_on_escape {
    return false
  }
  ignore(self.entries.pop())
  self.outside_guard.reset()
  (top.on_close)()
  true
}

///|
/// Record a pointer-down against `ModalOutsidePressGuard` for the topmost overlay.
pub fn OverlayStackController::on_pointer_down_outside(
  self : OverlayStackController,
  inside_top : Bool,
  window_x~ : Double = 0.0,
  window_y~ : Double = 0.0,
  ctrl_click~ : Bool = false,
) -> Unit {
  if self.entries.is_empty() {
    self.outside_guard.reset()
    return
  }
  self.outside_guard.on_pointer_down(
    inside_top,
    window_x~,
    window_y~,
    ctrl_click~,
  )
}

///|
/// Record a pointer-up against `ModalOutsidePressGuard`; dismisses ONLY the
/// topmost overlay if both down & up were outside with stationary window.
pub fn OverlayStackController::on_pointer_up_outside(
  self : OverlayStackController,
  inside_top : Bool,
  window_x~ : Double = 0.0,
  window_y~ : Double = 0.0,
) -> Bool {
  if self.entries.is_empty() {
    self.outside_guard.reset()
    return false
  }
  if self.outside_guard.on_pointer_up(inside_top, window_x~, window_y~) {
    match self.entries.pop() {
      Some(top) => {
        (top.on_close)()
        true
      }
      None => false
    }
  } else {
    false
  }
}

///|
/// Edge-flipping placement result for multi-level submenus.
#derive(Eq, Debug)
pub(all) struct SubmenuFlipResult {
  placement : @view.OverlayPlacement
  x : Double
  y : Double
  flipped : Bool
  growth_origin_x : Double
}

///|
/// Compute multi-level submenu placement with viewport edge-flipping and
/// reversed animation growth origin (`0.0` when opening right, `1.0` when flipped left).
pub fn compute_submenu_flip(
  anchor : @view.AnchorRect,
  submenu_w~ : Double,
  submenu_h~ : Double,
  viewport_w~ : Double,
  viewport_h~ : Double,
  preferred~ : @view.OverlayPlacement = @view.Right,
  offset~ : Double = 2.0,
  margin~ : Double = 8.0,
) -> SubmenuFlipResult {
  let right_x = anchor.x + anchor.w + offset
  let left_x = anchor.x - offset - submenu_w
  let fits_right = right_x + submenu_w <= viewport_w - margin
  let fits_left = left_x >= margin
  let (placement, raw_x, flipped) : (@view.OverlayPlacement, Double, Bool) = match
    preferred {
    @view.OverlayPlacement::Left =>
      if fits_left || !fits_right {
        (@view.OverlayPlacement::Left, left_x, false)
      } else {
        (@view.OverlayPlacement::Right, right_x, true)
      }
    _ =>
      if fits_right || !fits_left {
        (@view.OverlayPlacement::Right, right_x, false)
      } else {
        (@view.OverlayPlacement::Left, left_x, true)
      }
  }
  let max_x = (viewport_w - margin - submenu_w).max(margin)
  let x = raw_x.clamp(min=margin, max=max_x)
  let max_y = (viewport_h - margin - submenu_h).max(margin)
  let y = anchor.y.clamp(min=margin, max=max_y)
  let growth_origin_x = match placement {
    @view.OverlayPlacement::Left => 1.0
    _ => 0.0
  }
  { placement, x, y, flipped, growth_origin_x, }
}

///|
pub(all) enum MenuEntry {
  Action(
    id~ : String,
    label~ : String,
    shortcut~ : String,
    checked~ : Bool,
    disabled~ : Bool,
    on_select~ : () -> Unit,
  )
  Separator
  Submenu(id~ : String, label~ : String, items~ : Array[MenuEntry])
}

///|
pub fn menu_item(
  id : String,
  label : String,
  shortcut~ : String = "",
  checked~ : Bool = false,
  disabled~ : Bool = false,
  on_select~ : () -> Unit = fn() { () },
) -> MenuEntry {
  Action(id~, label~, shortcut~, checked~, disabled~, on_select~)
}

///|
pub fn menu_separator() -> MenuEntry {
  Separator
}

///|
pub fn menu_submenu(
  id : String,
  label : String,
  items : Array[MenuEntry],
) -> MenuEntry {
  Submenu(id~, label~, items~)
}

///|
pub fn modal_dialog(
  open : @view.Signal[Bool],
  title~ : String,
  body~ : () -> @view.ViewNode,
  on_close~ : (() -> Unit)? = None,
  stack~ : OverlayStackController? = None,
  id~ : String = "kit-modal",
) -> @view.ViewNode {
  let close_cb = fn() {
    match stack {
      Some(st) => st.remove(id)
      None => ()
    }
    open.set(false)
    match on_close {
      Some(cb) => cb()
      None => ()
    }
  }
  @view.show(fn() { open.get() }, fn() {
    match stack {
      Some(st) => st.push(id, close_on_escape=true, on_close=close_cb)
      None => ()
    }
    let backdrop = @view.pressable(
        id=id + "-backdrop",
        class=part_class(
          "dialog.backdrop",
          extra="w-full h-full items-center justify-center p-6",
        ),
        on_click=Some(close_cb),
        children=[
          @view.pressable(
            id~,
            class=part_class("dialog.panel"),
            on_click=Some(fn() { () }),
            children=[
              @view.row(class="w-full items-center justify-between gap-4", children=[
                @view.text(title, class="text-base font-bold text-label"),
                kit_button(
                  "Close",
                  size=Sm,
                  variant=Ghost,
                  on_click=Some(close_cb),
                  id=id + "-close",
                ),
              ]),
              body(),
            ],
          ),
        ],
      )
      .with_prop(@core.PROP_POS_TYPE, 1.0)
      .with_prop(@core.PROP_INSET_T, 0.0)
      .with_prop(@core.PROP_INSET_R, 0.0)
      .with_prop(@core.PROP_INSET_B, 0.0)
      .with_prop(@core.PROP_INSET_L, 0.0)
      .with_prop(@core.PROP_Z_INDEX, 1000.0)
    @view.portal([backdrop])
  }).stable_dyn("modal")
}

///|
pub fn toast_banner(
  visible : @view.Signal[Bool],
  message~ : () -> String,
  tone~ : Tone = Info,
  id~ : String = "kit-toast",
) -> @view.ViewNode {
  let box_cls = tone_surface_class(tone)
  @view.show(fn() { visible.get() }, fn() {
    @view.row(
      id~,
      class=part_class(
        "toast.root",
        extra="w-auto max-w-none flex-row items-center justify-between gap-3 px-4 \{box_cls}",
      ),
      children=[
        @view.text_dyn(
          message,
          class=part_class("toast.title", extra="text-xs font-semibold"),
        ),
        kit_button(
          "Dismiss",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() { visible.set(false) }),
          id=id + "-dismiss",
        ),
      ],
    )
  }).stable_dyn("toast")
}

///|
pub fn popover(
  open : @view.Signal[Bool],
  trigger~ : @view.ViewNode,
  content~ : () -> @view.ViewNode,
  placement~ : @view.OverlayPlacement = @view.Bottom,
  align~ : @view.OverlayAlign = @view.Start,
  offset~ : Double = 6.0,
  match_anchor_width~ : Bool = false,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-popover",
) -> @view.ViewNode {
  let _ = palette
  @view.overlay_node(
    fn() { open.get() },
    fn() {
      @view.column(id~, class=part_class("popover.panel"), children=[content()])
    },
    trigger=Some(trigger),
    placement~,
    align~,
    offset~,
    match_anchor_width~,
    outside_press=true,
    escape_close=true,
    on_close=Some(fn() { open.set(false) }),
    id=id + "-overlay",
  )
}

///|
pub fn hover_card(
  open : @view.Signal[Bool],
  trigger~ : @view.ViewNode,
  title~ : String,
  description~ : String,
  placement~ : @view.OverlayPlacement = @view.Bottom,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-hover-card",
) -> @view.ViewNode {
  let pal = resolve_kit_palette(palette)
  popover(open, trigger~, placement~, palette=Some(pal), id~, content=fn() {
    @view.column(class="w-60 gap-1", children=[
      @view.text(title, class="text-[12] font-bold text-label"),
      @view.text(description, class="text-[12] text-muted"),
    ])
  })
}

///|
pub fn tooltip(
  text : String,
  trigger~ : @view.ViewNode,
  open~ : @view.Signal[Bool]? = None,
  group~ : @state.TooltipGroup? = None,
  placement~ : @view.OverlayPlacement = @view.Top,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-tooltip",
) -> @view.ViewNode {
  let _ = palette
  let grp = match group {
    Some(g) => g
    None => @state.TooltipGroup::new()
  }
  let state = @state.TooltipState::new(id)
  let build_tooltip = fn(open_sig : @view.Signal[Bool]) -> @view.ViewNode {
    let eff_trigger = match open {
      Some(_) => trigger
      None =>
        @view.pressable(
          id=id + "-trigger-wrap",
          class="self-start",
          on_click=Some(fn() { open_sig.update(fn(b) { !b }) }),
          children=[trigger],
        )
    }
    @view.overlay_node(
      fn() { open_sig.get() },
      fn() {
        @view.view(id~, class=part_class("tooltip.panel"), children=[
          @view.text(text, class=part_class("tooltip.label")),
        ]).str_prop("accessibilityRole", @a11y.normalize_role("tooltip"))
      },
      trigger=Some(eff_trigger),
      placement~,
      align=@view.Center,
      offset=6.0,
      outside_press=true,
      escape_close=true,
      on_close=Some(fn() {
        state.on_escape(grp, 0.0)
        open_sig.set(false)
      }),
      id=id + "-overlay",
    )
  }
  match open {
    Some(s) => build_tooltip(s)
    None =>
      @view.scoped(tag="tooltip:" + id, fn() {
        build_tooltip(@view.create_signal(false))
      })
  }
}

///|
fn render_menu_list(
  items : Array[MenuEntry],
  close_all : () -> Unit,
  prefix : String,
  preferred_dir~ : @view.OverlayPlacement = @view.Right,
) -> @view.ViewNode {
  let _aim = @state.MenuAimState::new()
  let open_sub = @view.create_signal("")
  let (vw, _vh) = @view.viewport_size()
  let rows : Array[@view.ViewNode] = []
  for i in 0..<items.length() {
    match items[i] {
      Separator => rows.push(divider())
      Action(id~, label~, shortcut~, checked~, disabled~, on_select~) =>
        rows.push(
          @view.pressable(
            id="\{prefix}-\{id}",
            class=part_class("menu.item", extra="justify-between px-3 gap-4"),
            on_click=if disabled {
              None
            } else {
              Some(fn() {
                close_all()
                on_select()
              })
            },
            children=[
              @view.row(class="items-center gap-2", children=[
                @view.text(
                  if checked {
                    "✓"
                  } else {
                    " "
                  },
                  class="text-[12] font-bold w-3 text-accent",
                ),
                @view.text(
                  label,
                  class=if disabled {
                    "text-[12] text-muted"
                  } else {
                    "text-[12] text-label"
                  },
                ),
              ]),
              if shortcut != "" {
                @view.text(shortcut, class="text-[12] font-mono text-muted")
              } else {
                @view.view()
              },
            ],
          ),
        )
      Submenu(id~, label~, items=sub_items) => {
        let sub_id = id
        // Estimate edge flip direction for nested submenus when viewport is narrow.
        let flip_res = compute_submenu_flip(
          { x: vw * 0.5, y: 0.0, w: 180.0, h: 32.0, },
          submenu_w=180.0,
          submenu_h=160.0,
          viewport_w=if vw > 0.0 { vw } else { 1024.0 },
          viewport_h=768.0,
          preferred=preferred_dir,
        )
        let sub_placement = flip_res.placement
        let trig = @view.pressable(
          id="\{prefix}-sub-\{sub_id}",
          class=part_class("menu.item", extra="justify-between px-3 gap-4"),
          on_click=Some(fn() {
            open_sub.update(fn(cur) { if cur == sub_id { "" } else { sub_id } })
          }),
          children=[
            @view.text("  " + label, class="text-[12] text-label"),
            @view.text(
              match sub_placement {
                @view.OverlayPlacement::Left => "◂"
                _ => "▸"
              },
              class="text-[12] text-muted",
            ),
          ],
        )
        rows.push(
          @view.overlay_node(
            fn() { open_sub.get() == sub_id },
            fn() {
              render_menu_list(
                sub_items,
                close_all,
                prefix + "-" + sub_id,
                preferred_dir=sub_placement,
              )
            },
            trigger=Some(trig),
            placement=sub_placement,
            align=@view.Start,
            offset=2.0,
            outside_press=false,
            escape_close=true,
            on_close=Some(fn() { open_sub.set("") }),
            id="\{prefix}-sub-ov-\{sub_id}",
          ),
        )
      }
    }
  }
  @view.column(class=part_class("menu.panel", extra="min-w-44"), children=rows).str_prop(
    "accessibilityRole",
    @a11y.normalize_role("menu"),
  )
}

///|
pub fn menu_popup(
  open : @view.Signal[Bool],
  trigger~ : @view.ViewNode,
  items~ : Array[MenuEntry],
  placement~ : @view.OverlayPlacement = @view.Bottom,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-menu",
) -> @view.ViewNode {
  let _ = palette
  @view.overlay_node(
    fn() { open.get() },
    fn() { render_menu_list(items, fn() { open.set(false) }, id) },
    trigger=Some(trigger),
    placement~,
    align=@view.Start,
    offset=4.0,
    outside_press=true,
    escape_close=true,
    on_close=Some(fn() { open.set(false) }),
    id=id + "-overlay",
  )
}

///|
pub fn context_menu(
  open : @view.Signal[Bool],
  anchor_rect~ : () -> @view.AnchorRect?,
  items~ : Array[MenuEntry],
  target~ : @view.ViewNode,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-context-menu",
) -> @view.ViewNode {
  let _ = palette
  @view.overlay_node(
    fn() { open.get() },
    fn() { render_menu_list(items, fn() { open.set(false) }, id) },
    trigger=Some(target),
    anchor_rect=Some(anchor_rect),
    placement=@view.Bottom,
    align=@view.Start,
    offset=4.0,
    outside_press=true,
    escape_close=true,
    on_close=Some(fn() { open.set(false) }),
    id=id + "-overlay",
  )
}
