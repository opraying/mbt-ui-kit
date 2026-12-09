///|
/// Styled edge sheet / drawer (`sheet_panel`) and high-risk confirmation dialog
/// (`alert_dialog`) components (`holt/components`).

///|
#derive(Eq, Debug)
pub(all) enum SheetSide {
  Left
  Right
  Bottom
}

///|
fn sheet_backdrop_layout(side : SheetSide) -> String {
  match side {
    Left => "w-full h-full flex-row items-stretch justify-start"
    Right => "w-full h-full flex-row items-stretch justify-end"
    Bottom => "w-full h-full flex-col items-stretch justify-end"
  }
}

///|
fn sheet_panel_layout(side : SheetSide) -> String {
  match side {
    Left =>
      "w-[320] max-w-full h-full p-5 gap-4 bg-surface border-r border-line shadow-lg"
    Right =>
      "w-[320] max-w-full h-full p-5 gap-4 bg-surface border-l border-line shadow-lg"
    Bottom =>
      "w-full min-h-[220] max-h-[420] p-5 gap-4 bg-surface border-t border-line rounded-t-[14] shadow-lg"
  }
}

///|
/// Edge drawer / sheet supporting `Left`, `Right`, and `Bottom` placement with
/// backdrop dismiss and optional `OverlayStackController` coordination.
pub fn sheet_panel(
  open : @view.Signal[Bool],
  title~ : String = "",
  side~ : SheetSide = Right,
  body~ : () -> @view.ViewNode,
  close_on_backdrop~ : Bool = true,
  on_close~ : (() -> Unit)? = None,
  stack~ : OverlayStackController? = None,
  id~ : String = "kit-sheet",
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
    let header_children : Array[@view.ViewNode] = []
    if title != "" {
      header_children.push(
        @view.text(title, class="text-base font-bold text-label"),
      )
    }
    header_children.push(
      kit_button(
        "Close",
        size=Sm,
        variant=Ghost,
        on_click=Some(close_cb),
        id=id + "-close",
      ),
    )
    let panel = @view.pressable(
      id~,
      class=part_class("sheet.panel", extra=sheet_panel_layout(side)),
      on_click=Some(fn() { () }),
      children=[
        @view.row(
          class="w-full items-center justify-between gap-4",
          children=header_children,
        ),
        body(),
      ],
    ).str_prop("accessibilityRole", @a11y.normalize_role("dialog"))
    let backdrop = @view.pressable(
        id=id + "-backdrop",
        class=part_class("sheet.backdrop", extra=sheet_backdrop_layout(side)),
        on_click=if close_on_backdrop { Some(close_cb) } else { None },
        children=[panel],
      )
      .with_prop(@core.PROP_POS_TYPE, 1.0)
      .with_prop(@core.PROP_INSET_T, 0.0)
      .with_prop(@core.PROP_INSET_R, 0.0)
      .with_prop(@core.PROP_INSET_B, 0.0)
      .with_prop(@core.PROP_INSET_L, 0.0)
      .with_prop(@core.PROP_Z_INDEX, 1000.0)
    @view.portal([backdrop])
  }).stable_dyn("sheet")
}

///|
/// High-risk / destructive confirmation dialog with explicit Cancel and Confirm
/// actions. Backdrop clicks do not accidentally dismiss by default.
pub fn alert_dialog(
  open : @view.Signal[Bool],
  title~ : String,
  description~ : String = "",
  confirm_label~ : String = "Confirm",
  cancel_label~ : String = "Cancel",
  destructive~ : Bool = true,
  close_on_backdrop~ : Bool = false,
  on_confirm~ : (() -> Unit)? = None,
  on_cancel~ : (() -> Unit)? = None,
  stack~ : OverlayStackController? = None,
  id~ : String = "kit-alert-dialog",
) -> @view.ViewNode {
  let dismiss_cancel = fn() {
    match stack {
      Some(st) => st.remove(id)
      None => ()
    }
    open.set(false)
    match on_cancel {
      Some(cb) => cb()
      None => ()
    }
  }
  let accept_confirm = fn() {
    match stack {
      Some(st) => st.remove(id)
      None => ()
    }
    open.set(false)
    match on_confirm {
      Some(cb) => cb()
      None => ()
    }
  }
  @view.show(fn() { open.get() }, fn() {
    match stack {
      Some(st) => st.push(id, close_on_escape=true, on_close=dismiss_cancel)
      None => ()
    }
    let panel_extra = if destructive {
      "w-[400] max-w-full p-5 gap-3 border-danger"
    } else {
      "w-[400] max-w-full p-5 gap-3"
    }
    let body_nodes : Array[@view.ViewNode] = [
      @view.text(
        title,
        class=if destructive {
          "text-base font-bold text-danger"
        } else {
          "text-base font-bold text-label"
        },
      ),
    ]
    if description != "" {
      body_nodes.push(
        @view.text(description, class="text-[12] text-muted leading-5"),
      )
    }
    body_nodes.push(
      @view.row(class="w-full items-center justify-end gap-2 pt-2", children=[
        kit_button(
          cancel_label,
          size=Sm,
          variant=Secondary,
          on_click=Some(dismiss_cancel),
          id=id + "-cancel",
        ),
        kit_button(
          confirm_label,
          size=Sm,
          variant=if destructive { Destructive } else { Primary },
          on_click=Some(accept_confirm),
          id=id + "-confirm",
        ),
      ]),
    )
    let backdrop = @view.pressable(
        id=id + "-backdrop",
        class=part_class(
          "dialog.backdrop",
          extra="w-full h-full items-center justify-center p-6",
        ),
        on_click=if close_on_backdrop { Some(dismiss_cancel) } else { None },
        children=[
          @view.pressable(
            id~,
            class=part_class("dialog.panel", extra=panel_extra),
            on_click=Some(fn() { () }),
            children=body_nodes,
          ).str_prop("accessibilityRole", @a11y.normalize_role("alertdialog")),
        ],
      )
      .with_prop(@core.PROP_POS_TYPE, 1.0)
      .with_prop(@core.PROP_INSET_T, 0.0)
      .with_prop(@core.PROP_INSET_R, 0.0)
      .with_prop(@core.PROP_INSET_B, 0.0)
      .with_prop(@core.PROP_INSET_L, 0.0)
      .with_prop(@core.PROP_Z_INDEX, 1020.0)
    @view.portal([backdrop])
  }).stable_dyn("alert-dialog")
}
