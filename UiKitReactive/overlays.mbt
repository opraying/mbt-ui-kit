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
pub using @UiKitBehaviors {
  type MenuEntry,
  menu_item,
  menu_separator,
  menu_submenu,
}
