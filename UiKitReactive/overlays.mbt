///|
/// Portable overlays, popovers, tooltips, menus, and stack dismissal (`holt/ui/components`)
/// delegating placement to `@UiKitBehaviors` over `@Ui.ViewNode[Msg, R]`.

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
  placement : OverlaySide
  x : Double
  y : Double
  flipped : Bool
  growth_origin_x : Double
}

///|
/// Compute multi-level submenu placement with viewport edge-flipping and
/// reversed animation growth origin (`0.0` when opening right, `1.0` when flipped left).
pub fn compute_submenu_flip(
  anchor : OverlayRect,
  submenu_w~ : Double,
  submenu_h~ : Double,
  viewport_w~ : Double,
  viewport_h~ : Double,
  preferred~ : OverlaySide = Right,
  offset~ : Double = 2.0,
  margin~ : Double = 8.0,
) -> SubmenuFlipResult {
  let right_x = anchor.x + anchor.width + offset
  let left_x = anchor.x - offset - submenu_w
  let fits_right = right_x + submenu_w <= viewport_w - margin
  let fits_left = left_x >= margin
  let (placement, raw_x, flipped) : (OverlaySide, Double, Bool) = match
    preferred {
    Left =>
      if fits_left || !fits_right {
        (Left, left_x, false)
      } else {
        (Right, right_x, true)
      }
    _ =>
      if fits_right || !fits_left {
        (Right, right_x, false)
      } else {
        (Left, left_x, true)
      }
  }
  let max_x = (viewport_w - margin - submenu_w).max(margin)
  let x = raw_x.clamp(min=margin, max=max_x)
  let max_y = (viewport_h - margin - submenu_h).max(margin)
  let y = anchor.y.clamp(min=margin, max=max_y)
  let growth_origin_x = match placement {
    Left => 1.0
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
fn[Msg, R] build_overlay_box(
  trigger : @Ui.ViewNode[Msg, R]?,
  panel : @Ui.ViewNode[Msg, R],
  placement : OverlaySide,
  align : OverlayAlign,
  offset : Double,
  on_close : () -> Unit,
  id : String,
) -> @Ui.ViewNode[Msg, R] {
  let pop = comp_with_identity(
      @Ui.ViewBuilder::make("ui:popover"),
      id + "-overlay",
      None,
      None,
    )
    .prop_bool("open", true)
    .prop_str("placement", placement.name())
    .prop_str("align", align.name())
    .prop_num("offset", offset)
    .on_ex("dismiss", fn(_) {
      on_close()
      None
    })
    .on_ex("keydown", fn(ev) {
      if ev.key() == "Escape" {
        on_close()
      }
      None
    })
    .children([panel])
  match trigger {
    Some(trig) => comp_col(children=[trig, pop])
    None => pop
  }
}

///|
pub fn[Msg, R] modal_dialog(
  open : @Reactive.Signal[Bool],
  title~ : String,
  body~ : () -> @Ui.ViewNode[Msg, R],
  on_close~ : (() -> Unit)? = None,
  stack~ : OverlayStackController? = None,
  id~ : String = "kit-modal",
) -> @Ui.ViewNode[Msg, R] {
  let close_cb = fn() {
    match stack {
      Some(st) => st.remove(id)
      None => ()
    }
    ignore(open.set(false))
    match on_close {
      Some(cb) => cb()
      None => ()
    }
  }
  reactive_show(
    fn() { open.get() },
    fn() {
      match stack {
        Some(st) => st.push(id, close_on_escape=true, on_close=close_cb)
        None => ()
      }
      let panel = comp_with_identity(
          @Ui.ViewBuilder::make("ui:row_button"),
          id,
          None,
          None,
        )
        .attr("role", normalize_role("dialog"))
        .attr("aria-modal", "true")
        .prop_str("class", part_class("dialog.panel"))
        .on_ex("keydown", fn(ev) {
          if ev.key() == "Escape" {
            close_cb()
          }
          None
        })
        .children([
          comp_row(class="w-full items-center justify-between gap-4", children=[
            comp_text(title, class="text-base font-bold text-foreground"),
            kit_button(
              "Close",
              size=Sm,
              variant=Ghost,
              on_click=Some(close_cb),
              id=id + "-close",
            ),
          ]),
          body(),
        ])
      comp_with_identity(
        @Ui.ViewBuilder::make("ui:row_button"),
        id + "-backdrop",
        None,
        None,
      )
      .attr("role", "presentation")
      .prop_str(
        "class",
        part_class(
          "dialog.backdrop",
          extra="fixed inset-0 z-50 w-full h-full items-center justify-center p-6",
        ),
      )
      .on_ex("click", fn(_) {
        close_cb()
        None
      })
      .children([panel])
    },
    key="modal-" + id,
  )
}

///|
pub fn[Msg, R] toast_banner(
  visible : @Reactive.Signal[Bool],
  message~ : () -> String,
  tone~ : Tone = Info,
  id~ : String = "kit-toast",
) -> @Ui.ViewNode[Msg, R] {
  let box_cls = tone_surface_class(tone)
  reactive_show(
    fn() { visible.get() },
    fn() {
      comp_row(
        id~,
        class=part_class(
          "toast.root",
          extra="w-auto max-w-none flex-row items-center justify-between gap-3 px-4 \{box_cls}",
        ),
        role="status",
        children=[
          comp_dyn_text(
            message,
            class=part_class("toast.title", extra="text-xs font-semibold"),
          ),
          kit_button(
            "Dismiss",
            size=Sm,
            variant=Ghost,
            on_click=Some(fn() { ignore(visible.set(false)) }),
            id=id + "-dismiss",
          ),
        ],
      )
    },
    key="toast-" + id,
  )
}

///|
pub fn[Msg, R] popover(
  open : @Reactive.Signal[Bool],
  trigger~ : @Ui.ViewNode[Msg, R],
  content~ : () -> @Ui.ViewNode[Msg, R],
  placement~ : OverlaySide = Bottom,
  align~ : OverlayAlign = Start,
  offset~ : Double = 6.0,
  match_anchor_width~ : Bool = false,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "kit-popover",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let _ = match_anchor_width
  comp_col(children=[
    trigger,
    reactive_show(
      fn() { open.get() },
      fn() {
        let panel = comp_col(
          id~,
          class=part_class("popover.panel"),
          role="dialog",
          children=[content()],
        )
        build_overlay_box(
          None,
          panel,
          placement,
          align,
          offset,
          fn() { ignore(open.set(false)) },
          id,
        )
      },
      key="popover-" + id,
    ),
  ])
}

///|
pub fn[Msg, R] hover_card(
  open : @Reactive.Signal[Bool],
  trigger~ : @Ui.ViewNode[Msg, R],
  title~ : String,
  description~ : String,
  placement~ : OverlaySide = Bottom,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "kit-hover-card",
) -> @Ui.ViewNode[Msg, R] {
  let pal = resolve_kit_palette(palette)
  popover(open, trigger~, placement~, palette=Some(pal), id~, content=fn() {
    comp_col(class="w-60 gap-1", children=[
      comp_text(title, class="text-[12px] font-bold text-foreground"),
      comp_text(description, class="text-[12px] text-muted-foreground"),
    ])
  })
}

///|
pub fn[Msg, R] tooltip(
  text : String,
  trigger~ : @Ui.ViewNode[Msg, R],
  open~ : @Reactive.Signal[Bool]? = None,
  group~ : @UiKitBehaviors.TooltipGroup? = None,
  placement~ : OverlaySide = Top,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "kit-tooltip",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let grp = match group {
    Some(g) => g
    None => @UiKitBehaviors.TooltipGroup::new()
  }
  let state = @UiKitBehaviors.TooltipState::new(id)
  let build_tooltip = fn(
    open_sig : @Reactive.Signal[Bool],
  ) -> @Ui.ViewNode[Msg, R] {
    let eff_trigger = match open {
      Some(_) => trigger
      None =>
        comp_pressable(
          id=id + "-trigger-wrap",
          class="self-start",
          on_click=Some(fn() { ignore(open_sig.set(!open_sig.peek())) }),
          children=[trigger],
        )
    }
    comp_col(children=[
      eff_trigger,
      reactive_show(
        fn() { open_sig.get() },
        fn() {
          let panel = comp_box(
            id~,
            class=part_class("tooltip.panel"),
            role="tooltip",
            children=[comp_text(text, class=part_class("tooltip.label"))],
          )
          build_overlay_box(
            None,
            panel,
            placement,
            Center,
            6.0,
            fn() {
              state.on_escape(grp, 0.0)
              ignore(open_sig.set(false))
            },
            id,
          )
        },
        key="tooltip-" + id,
      ),
    ])
  }
  match open {
    Some(s) => build_tooltip(s)
    None =>
      reactive_scoped(key="tooltip:" + id, fn() {
        build_tooltip(owned_signal(false))
      })
  }
}

///|
fn[Msg, R] render_menu_list(
  items : Array[MenuEntry],
  close_all : () -> Unit,
  prefix : String,
  preferred_dir~ : OverlaySide = Right,
  viewport_w~ : Double = 1024.0,
  viewport_h~ : Double = 768.0,
) -> @Ui.ViewNode[Msg, R] {
  let _aim = @UiKitBehaviors.MenuAimState::new()
  reactive_scoped(key="menu-list:" + prefix, fn() {
    let open_sub = owned_signal("")
    let rows : Array[@Ui.ViewNode[Msg, R]] = []
    for i in 0..<items.length() {
      match items[i] {
        Separator => rows.push(divider())
        Action(id~, label~, shortcut~, checked~, disabled~, on_select~) =>
          rows.push(
            comp_pressable(
              id="\{prefix}-\{id}",
              class=part_class("menu.item", extra="justify-between px-3 gap-4"),
              role="menuitem",
              disabled~,
              on_click=Some(fn() {
                close_all()
                on_select()
              }),
              children=[
                comp_row(class="items-center gap-2", children=[
                  comp_text(
                    if checked {
                      "✓"
                    } else {
                      " "
                    },
                    class="text-[12px] font-bold w-3 text-primary",
                  ),
                  comp_text(
                    label,
                    class=if disabled {
                      "text-[12px] text-muted-foreground"
                    } else {
                      "text-[12px] text-foreground"
                    },
                  ),
                ]),
                if shortcut != "" {
                  comp_text(
                    shortcut,
                    class="text-[12px] font-mono text-muted-foreground",
                  )
                } else {
                  @Ui.ViewNode::empty()
                },
              ],
            ),
          )
        Submenu(id~, label~, items=sub_items) => {
          let sub_id = id
          let flip_res = compute_submenu_flip(
            OverlayRect::new(viewport_w * 0.5, 0.0, 180.0, 32.0),
            submenu_w=180.0,
            submenu_h=160.0,
            viewport_w=if viewport_w > 0.0 { viewport_w } else { 1024.0 },
            viewport_h=if viewport_h > 0.0 { viewport_h } else { 768.0 },
            preferred=preferred_dir,
          )
          let sub_placement = flip_res.placement
          let trig = comp_pressable(
            id="\{prefix}-sub-\{sub_id}",
            class=part_class("menu.item", extra="justify-between px-3 gap-4"),
            role="menuitem",
            on_click=Some(fn() {
              let cur = open_sub.peek()
              ignore(open_sub.set(if cur == sub_id { "" } else { sub_id }))
            }),
            children=[
              comp_text("  " + label, class="text-[12px] text-foreground"),
              comp_text(
                match sub_placement {
                  Left => "◂"
                  _ => "▸"
                },
                class="text-[12px] text-muted-foreground",
              ),
            ],
          )
          rows.push(
            comp_col(children=[
              trig,
              reactive_show(
                fn() { open_sub.get() == sub_id },
                fn() {
                  build_overlay_box(
                    None,
                    render_menu_list(
                      sub_items,
                      close_all,
                      prefix + "-" + sub_id,
                      preferred_dir=sub_placement,
                      viewport_w~,
                      viewport_h~,
                    ),
                    sub_placement,
                    Start,
                    2.0,
                    fn() { ignore(open_sub.set("")) },
                    "\{prefix}-sub-ov-\{sub_id}",
                  )
                },
                key="sub-" + sub_id,
              ),
            ]),
          )
        }
      }
    }
    comp_col(
      class=part_class("menu.panel", extra="min-w-44"),
      role="menu",
      children=rows,
    )
  })
}

///|
pub fn[Msg, R] menu_popup(
  open : @Reactive.Signal[Bool],
  trigger~ : @Ui.ViewNode[Msg, R],
  items~ : Array[MenuEntry],
  placement~ : OverlaySide = Bottom,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "kit-menu",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  comp_col(children=[
    trigger,
    reactive_show(
      fn() { open.get() },
      fn() {
        build_overlay_box(
          None,
          render_menu_list(items, fn() { ignore(open.set(false)) }, id),
          placement,
          Start,
          4.0,
          fn() { ignore(open.set(false)) },
          id,
        )
      },
      key="menu-" + id,
    ),
  ])
}

///|
pub fn[Msg, R] context_menu(
  open : @Reactive.Signal[Bool],
  anchor_rect~ : () -> OverlayRect?,
  items~ : Array[MenuEntry],
  target~ : @Ui.ViewNode[Msg, R],
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "kit-context-menu",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let _ = anchor_rect
  comp_col(children=[
    target,
    reactive_show(
      fn() { open.get() },
      fn() {
        build_overlay_box(
          None,
          render_menu_list(items, fn() { ignore(open.set(false)) }, id),
          Bottom,
          Start,
          4.0,
          fn() { ignore(open.set(false)) },
          id,
        )
      },
      key="ctx-menu-" + id,
    ),
  ])
}
