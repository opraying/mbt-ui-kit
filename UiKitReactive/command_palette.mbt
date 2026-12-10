///|
/// Styled `command_palette` and `shortcut_sheet` built over `@UiKitBehaviors.CommandPaletteState`,
/// `@Reactive.Signal`, and `modal_dialog` (`holt/ui/components`).

///|
pub fn[Msg, R] command_palette(
  state : @UiKitBehaviors.CommandPaletteState,
  open : @Reactive.Signal[Bool],
  on_execute~ : ((@UiKitBehaviors.CommandItem) -> Unit)? = None,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  placeholder~ : String = "Type a command or search...",
  id~ : String = "kit-command-palette",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  reactive_scoped(key="command_palette:" + id, fn() {
    let query_sig = owned_signal(state.query)
    reactive_show(
      fn() { open.get() },
      fn() {
        let list_node = reactive_dyn(key="cp-list-" + id, fn() {
          state.set_query(query_sig.get())
          let filtered = state.filter_commands()
          if filtered.is_empty() {
            return comp_text(
              "No matching commands.",
              class="text-[12px] p-2 text-muted-foreground",
            )
          }
          let menu_items : Array[@UiKit.MenuItemSpec] = []
          let subtitles : Map[String, String] = Map([])
          let by_id : Map[String, @UiKitBehaviors.CommandItem] = Map([])
          let mut highlighted_id = ""
          for i in 0..<filtered.length() {
            let it = filtered[i].item
            menu_items.push(
              @UiKit.MenuItemSpec::new(
                it.id,
                it.title,
                disabled=it.disabled,
                shortcut=it.shortcut,
              ),
            )
            if !it.subtitle.is_empty() {
              subtitles.set(it.id, it.subtitle)
            }
            by_id.set(it.id, it)
            if i == state.highlighted {
              highlighted_id = it.id
            }
          }
          comp_scroll(
            class=part_class("command.list", extra="w-full max-h-72 gap-1"),
            children=[
              @UiKit.menu(
                menu_items[:],
                open=true,
                highlighted=highlighted_id,
                subtitles~,
                design=@UiKitRecipes.active_design_system(),
                on_select_cb=fn(cmd_id) {
                  match by_id.get(cmd_id) {
                    Some(it) => {
                      state.record_recent(it.id)
                      ignore(open.set(false))
                      match on_execute {
                        Some(cb) => cb(it)
                        None => ()
                      }
                    }
                    None => ()
                  }
                },
                extra_class="w-full border-0 shadow-none p-0 bg-transparent",
                item_extra_class="w-full justify-between px-3 py-2",
                item_testid_prefix="\{id}-item-",
              ),
            ],
          )
        })
        comp_col(
          id~,
          class=part_class("command.panel", extra="w-96"),
          role="dialog",
          children=[
            comp_input(
              value=query_sig.peek(),
              placeholder~,
              class=part_class("input.root", extra="h-9 text-sm"),
              on_input=Some(fn(v) { ignore(query_sig.set(v)) }),
              on_submit=Some(fn(_) {
                match state.execute_highlighted() {
                  Some(it) => {
                    ignore(open.set(false))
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
            list_node,
          ],
        )
      },
      key="cmd-pal-" + id,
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
pub fn[Msg, R] shortcut_sheet(
  open : @Reactive.Signal[Bool],
  entries : Array[ShortcutEntry],
  title~ : String = "Keyboard Shortcuts",
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  id~ : String = "kit-shortcut-sheet",
) -> @Ui.ViewNode[Msg, R] {
  modal_dialog(open, title~, id~, body=fn() {
    let rows : Array[@Ui.ViewNode[Msg, R]] = []
    for e in entries {
      let (row_cls, row_bg, desc_cls, desc_color) : (
        String,
        UInt32?,
        String,
        UInt32?,
      ) = match palette {
        Some(pal) =>
          (
            "w-full px-3 py-1.5 rounded-md items-center justify-between gap-4",
            Some(pal.surface),
            "text-[12px]",
            Some(pal.label),
          )
        None =>
          (
            "w-full px-3 py-1.5 rounded-md items-center justify-between gap-4 bg-card",
            None,
            "text-[12px] text-foreground",
            None,
          )
      }
      rows.push(
        comp_row(class=row_cls, bg=row_bg, children=[
          comp_text(e.description, class=desc_cls, color=desc_color),
          badge(e.keys, tone=Info),
        ]),
      )
    }
    comp_col(class="w-80 gap-1", children=rows)
  })
}
