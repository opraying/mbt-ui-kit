///|
/// Styled edge sheet / drawer (`sheet_panel`) and high-risk confirmation dialog
/// (`alert_dialog`) components (`holt/ui/components`).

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
    Left =>
      "fixed inset-0 z-50 w-full h-full flex-row items-stretch justify-start"
    Right =>
      "fixed inset-0 z-50 w-full h-full flex-row items-stretch justify-end"
    Bottom =>
      "fixed inset-0 z-50 w-full h-full flex-col items-stretch justify-end"
  }
}

///|
fn sheet_panel_layout(side : SheetSide) -> String {
  match side {
    Left =>
      "w-[320px] max-w-full h-full p-5 gap-4 bg-card border-r border-border shadow-lg"
    Right =>
      "w-[320px] max-w-full h-full p-5 gap-4 bg-card border-l border-border shadow-lg"
    Bottom =>
      "w-full min-h-[220px] max-h-[420px] p-5 gap-4 bg-card border-t border-border rounded-t-[14px] shadow-lg"
  }
}

///|
/// Edge drawer / sheet supporting `Left`, `Right`, and `Bottom` placement with
/// backdrop dismiss and optional `OverlayStackController` coordination.
pub fn[Msg, R] sheet_panel(
  open : @Reactive.Signal[Bool],
  title~ : String = "",
  side~ : SheetSide = Right,
  body~ : () -> @Ui.ViewNode[Msg, R],
  close_on_backdrop~ : Bool = true,
  on_close~ : (() -> Unit)? = None,
  stack~ : OverlayStackController? = None,
  id~ : String = "kit-sheet",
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
      let header_children : Array[@Ui.ViewNode[Msg, R]] = []
      if title != "" {
        header_children.push(
          comp_text(title, class="text-base font-bold text-foreground"),
        )
      }
      header_children.push(
        styled_button(
          "Close",
          size=Sm,
          variant=Ghost,
          on_click=Some(close_cb),
          id=id + "-close",
        ),
      )
      let side_name = match side {
        Left => "left"
        Right => "right"
        Bottom => "bottom"
      }
      @UiKit.sheet(
        [
          comp_row(
            class="w-full items-center justify-between gap-4",
            children=header_children,
          ),
          body(),
        ],
        open=true,
        side=side_name,
        design=@UiKitSkinCore.default_design(),
        close_on_backdrop~,
        on_dismiss_cb=close_cb,
        extra_class=sheet_panel_layout(side),
        backdrop_extra_class=sheet_backdrop_layout(side),
        panel_testid=id,
        testid=id + "-backdrop",
      )
    },
    key="sheet-" + id,
  )
}

///|
/// High-risk / destructive confirmation dialog with explicit Cancel and Confirm
/// actions. Backdrop clicks do not accidentally dismiss by default.
pub fn[Msg, R] alert_dialog(
  open : @Reactive.Signal[Bool],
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
) -> @Ui.ViewNode[Msg, R] {
  let dismiss_cancel = fn() {
    match stack {
      Some(st) => st.remove(id)
      None => ()
    }
    ignore(open.set(false))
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
    ignore(open.set(false))
    match on_confirm {
      Some(cb) => cb()
      None => ()
    }
  }
  reactive_show(
    fn() { open.get() },
    fn() {
      match stack {
        Some(st) => st.push(id, close_on_escape=true, on_close=dismiss_cancel)
        None => ()
      }
      let panel_extra = if destructive {
        "w-[400px] max-w-full p-5 gap-3 border-destructive"
      } else {
        "w-[400px] max-w-full p-5 gap-3"
      }
      let body_nodes : Array[@Ui.ViewNode[Msg, R]] = [
        comp_text(
          title,
          class=if destructive {
            "text-base font-bold text-destructive"
          } else {
            "text-base font-bold text-foreground"
          },
        ),
      ]
      if description != "" {
        body_nodes.push(
          comp_text(
            description,
            class="text-[12px] text-muted-foreground leading-5",
          ),
        )
      }
      body_nodes.push(
        comp_row(class="w-full items-center justify-end gap-2 pt-2", children=[
          styled_button(
            cancel_label,
            size=Sm,
            variant=Secondary,
            on_click=Some(dismiss_cancel),
            id=id + "-cancel",
          ),
          styled_button(
            confirm_label,
            size=Sm,
            variant=if destructive { Destructive } else { Primary },
            on_click=Some(accept_confirm),
            id=id + "-confirm",
          ),
        ]),
      )
      let panel = comp_pressable(
        id~,
        class=part_class("dialog.panel", extra=panel_extra),
        role="alertdialog",
        on_click=Some(fn() { () }),
        children=body_nodes,
      )
      comp_pressable(
        id=id + "-backdrop",
        class=part_class(
          "dialog.backdrop",
          extra="fixed inset-0 z-50 w-full h-full items-center justify-center p-6",
        ),
        role="presentation",
        on_click=if close_on_backdrop { Some(dismiss_cancel) } else { None },
        children=[panel],
      )
    },
    key="alert-dialog-" + id,
  )
}
