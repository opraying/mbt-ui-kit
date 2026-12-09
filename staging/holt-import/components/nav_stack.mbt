///|
/// Holt-styled navigation stack (`holt/components`) over `@router.Router`
/// push / pop / replace. Not iOS `UINavigationController` chrome — kit Back
/// + title band + page body via `dyn_view`.

///|
fn[P] nav_stack_header(
  entry : @router.RouteEntry[P],
  can_pop : Bool,
  on_pop : () -> Unit,
  palette : @theme.SemanticPalette,
  id : String,
) -> @view.ViewNode {
  let leading : Array[@view.ViewNode] = []
  if can_pop {
    leading.push(
      kit_button(
        "Back",
        size=Sm,
        variant=Ghost,
        on_click=Some(on_pop),
        id=id + "-back",
      ),
    )
  } else {
    leading.push(
      @view.text("Stack", class="text-[11] font-semibold text-muted uppercase"),
    )
  }
  let titles : Array[@view.ViewNode] = [
    @view.text(
      entry.chrome.title,
      class="text-sm font-semibold text-label",
      id=id + "-title",
    ),
  ]
  if entry.chrome.subtitle != "" {
    titles.push(
      @view.text(
        entry.chrome.subtitle,
        class="text-[12] text-muted leading-snug",
        id=id + "-subtitle",
      ),
    )
  }
  let trailing : Array[@view.ViewNode] = []
  for act in entry.chrome.toolbar {
    trailing.push(
      kit_button(
        act.label,
        size=Sm,
        variant=Secondary,
        disabled=act.disabled,
        on_click=Some(act.on_press),
        id=id + "-act-" + act.id,
      ),
    )
  }
  @view.row(
    id=id + "-header",
    class="w-full px-3 py-2 items-center justify-between gap-2 border-b border-line bg-elevated shrink-0",
    children=[
      @view.row(class="items-center gap-2 min-w-0", children=[
        @view.row(class="items-center gap-1 shrink-0", children=leading),
        @view.column(class="gap-0.5 min-w-0", children=titles),
      ]),
      @view.row(class="items-center gap-1.5 shrink-0", children=trailing),
    ],
  ).bg(palette.raised)
}

///|
/// Declarative push/pop stack: header (Back when depth>1) + current page body.
/// Driven by `@router.Router` — same engine as `stack_view`, Holt chrome.
pub fn[P] nav_stack(
  router : @router.Router[P],
  render_page~ : (@router.RouteEntry[P]) -> @view.ViewNode,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-nav-stack",
) -> @view.ViewNode {
  let pal = resolve_kit_palette(palette)
  @view.column(
    id~,
    class="w-full rounded-lg border border-line overflow-hidden bg-canvas",
    children=[
      @view.dyn_view(
        fn() {
          let entry = router.current()
          let can_back = router.can_pop()
          @view.column(class="w-full", children=[
            nav_stack_header(
              entry,
              can_back,
              fn() { ignore(router.pop()) },
              pal,
              id,
            ),
            @view.column(class="w-full p-3 gap-2 bg-canvas", children=[
              @view.text_dyn(
                fn() {
                  "depth \{router.depth()} · key \{router.current().key}"
                },
                class="text-[11] font-mono text-muted",
              ),
              render_page(entry),
            ])
            // Same progress → transform channel as stack_view (no swipe host wired here).
            .dyn_prop(@core.PROP_TRANSLATE_X, fn() {
              router.interactive_pop_progress.get() * 120.0
            })
            .dyn_prop(@core.PROP_OPACITY, fn() {
              1.0 - router.interactive_pop_progress.get() * 0.25
            }),
          ])
        },
        tag=id + "-body",
      ),
    ],
  )
}
