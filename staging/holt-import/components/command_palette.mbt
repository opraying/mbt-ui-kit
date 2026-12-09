///|
/// Styled `command_palette` and `shortcut_sheet` built over `@state.CommandPaletteState`
/// and `@view.overlay_node`.

///|
pub fn command_palette(
  state : @state.CommandPaletteState,
  open : @view.Signal[Bool],
  on_execute~ : ((@state.CommandItem) -> Unit)? = None,
  palette~ : @theme.SemanticPalette? = None,
  placeholder~ : String = "Type a command or search...",
  id~ : String = "kit-command-palette",
) -> @view.ViewNode {
  let _ = palette
  @view.scoped(tag="command_palette:" + id, fn() {
    let query_sig = @view.create_signal(state.query)
    @view.overlay_node(
      fn() { open.get() },
      fn() {
        let filtered = @view.create_computed(fn() {
          let q = query_sig.get()
          state.set_query(q)
          state.filter_commands()
        })
        @view.column(
          id~,
          class="w-96 rounded-(--radius-card) p-3 gap-2 bg-surface border-(length:--border-w-card) border-line shadow-(--shadow-card)",
          children=[
            @view.input(
              value=query_sig.peek(),
              placeholder~,
              class=part_class("input.root", extra="h-9 text-sm"),
              on_input=Some(fn(v) { query_sig.set(v) }),
              on_submit=Some(fn(_) {
                match state.execute_highlighted() {
                  Some(it) => {
                    open.set(false)
                    match on_execute {
                      Some(cb) => cb(it)
                      None => ()
                    }
                  }
                  None => ()
                }
              }),
              id=id + "-input",
            ),
            divider(),
            @view.scroll(class="w-full max-h-72 gap-1", children=[
              @view.for_each(
                fn() { filtered.get() },
                key=fn(sc) { sc.item.id },
                render=fn(sc, idx_fn) {
                  let it = sc.item
                  let is_hi = idx_fn() == state.highlighted
                  @view.pressable(
                    id="\{id}-item-\{it.id}",
                    class=if is_hi {
                      "w-full px-3 py-2 rounded-(--radius-control) flex-row items-center justify-between bg-selection"
                    } else {
                      "w-full px-3 py-2 rounded-(--radius-control) flex-row items-center justify-between bg-transparent hover:bg-hover"
                    },
                    on_click=if it.disabled {
                      None
                    } else {
                      Some(fn() {
                        state.record_recent(it.id)
                        open.set(false)
                        match on_execute {
                          Some(cb) => cb(it)
                          None => ()
                        }
                      })
                    },
                    children=[
                      @view.column(class="gap-0.5", children=[
                        @view.text(
                          it.title,
                          class="text-[12] font-semibold text-label",
                        ),
                        if it.subtitle != "" {
                          @view.text(it.subtitle, class="text-[12] text-muted")
                        } else {
                          @view.view()
                        },
                      ]),
                      if it.shortcut != "" {
                        badge(it.shortcut, tone=Neutral)
                      } else {
                        @view.view()
                      },
                    ],
                  )
                },
                fallback=Some(fn() {
                  @view.text(
                    "No matching commands.",
                    class="text-[12] p-2 text-muted",
                  )
                }),
              ),
            ]),
          ],
        )
      },
      outside_press=true,
      escape_close=true,
      on_close=Some(fn() { open.set(false) }),
      id=id + "-overlay",
    )
  })
}

///|
#derive(Eq, Debug)
pub(all) struct ShortcutEntry {
  keys : String
  description : String
  group : String
}

///|
pub fn ShortcutEntry::new(
  keys : String,
  description : String,
  group~ : String = "General",
) -> ShortcutEntry {
  { keys, description, group, }
}

///|
/// Modal keyboard shortcut reference sheet.
pub fn shortcut_sheet(
  open : @view.Signal[Bool],
  entries : Array[ShortcutEntry],
  title~ : String = "Keyboard Shortcuts",
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "kit-shortcut-sheet",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  modal_dialog(open, title~, id~, body=fn() {
    let rows : Array[@view.ViewNode] = []
    for e in entries {
      rows.push(
        @view.row(
          class="w-full px-3 py-1.5 rounded-md items-center justify-between gap-4",
          children=[
            @view.text(e.description, class="text-[12]").text_color(pal.label),
            badge(e.keys, tone=Info),
          ],
        ).bg(pal.surface),
      )
    }
    @view.column(class="w-80 gap-1", children=rows)
  })
}
