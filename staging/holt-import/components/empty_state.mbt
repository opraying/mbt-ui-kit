///|
/// Empty state placeholder card (`holt/components`):
/// optional icon badge, bold title, muted description, and primary/custom action row
/// styled through `DesignSystemSpec` `card.root` and semantic tokens.

///|
pub fn empty_state(
  title : String,
  description~ : String = "",
  icon~ : @icons.IconId? = None,
  action_label~ : String = "",
  on_action~ : (() -> Unit)? = None,
  children~ : Array[@view.ViewNode] = [],
  palette~ : @theme.SemanticPalette? = None,
  class~ : String = "",
  id~ : String = "kit-empty-state",
) -> @view.ViewNode {
  let pal = resolve_kit_palette(palette)
  let body : Array[@view.ViewNode] = []
  match icon {
    Some(ic) =>
      body.push(
        @view.view(
          class="w-10 h-10 shrink-0 rounded-(--radius-control) bg-elevated border-(length:--border-w-control) border-line items-center justify-center",
          children=[
            icon_view(
              ic,
              size=20.0,
              color=Some(pal.muted),
              palette=Some(pal),
              id=if id != "" { id + "-icon" } else { "" },
            ),
          ],
        ),
      )
    None => ()
  }
  body.push(
    @view.text(
      title,
      class="text-sm font-bold text-label text-center",
      id=if id != "" { id + "-title" } else { "" },
    ),
  )
  if description != "" {
    body.push(
      @view.text(
        description,
        class="text-[12] text-muted text-center",
        id=if id != "" { id + "-desc" } else { "" },
      ),
    )
  }
  let actions : Array[@view.ViewNode] = []
  if action_label != "" {
    actions.push(
      kit_button(
        action_label,
        variant=Primary,
        size=Sm,
        on_click=on_action,
        id=if id != "" { id + "-action" } else { "" },
      ),
    )
  }
  for c in children {
    actions.push(c)
  }
  if !actions.is_empty() {
    body.push(
      @view.row(
        class="items-center justify-center gap-2 pt-2 flex-wrap",
        children=actions,
      ),
    )
  }
  @headless.card(
    id~,
    class=part_class(
      "card.root",
      extra="items-center justify-center py-6 px-6 gap-2 \{class}",
    ),
    children=body,
  )
}
