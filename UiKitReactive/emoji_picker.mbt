///|
/// Styled `emoji_picker` (`holt/ui/components`) with category tabs
/// (`Smileys` / `Gestures` / `Objects` / `Symbols`), live keyword search filter,
/// recently-used bar, and `on_select` callback backed by `@Reactive.Signal`.
///
/// Emoji catalog types and data live in `UiKitBehaviors` (Ring-0) and are
/// re-exported here so existing `@UiKitReactive.EmojiItem` references keep
/// working until the registry entry replaces this component (P6a batch 2).

///|
pub using @UiKitBehaviors {
  type EmojiCategory,
  type EmojiItem,
  all_emoji_categories,
  emoji_category_label,
  emoji_category_id,
  default_emoji_catalog,
  filter_emojis,
  push_recent_emoji,
}

///|
/// Styled EmojiPicker with category tabs (`Smileys` / `Gestures` / `Objects` /
/// `Symbols`), keyword search filter, recently-used bar, and `on_select`.
pub fn[Msg, R] emoji_picker(
  items~ : Array[EmojiItem] = default_emoji_catalog(),
  initial_recent~ : Array[String] = ["👍", "🚀", "✨", "✅"],
  selected~ : @Reactive.Signal[String]? = None,
  placeholder~ : String = "Search emoji...",
  on_select~ : ((String) -> Unit)? = None,
  id~ : String = "kit-emoji-picker",
) -> @Ui.ViewNode[Msg, R] {
  reactive_scoped(key="emoji_picker:" + id, fn() {
    let active_cat : @Reactive.Signal[EmojiCategory] = owned_signal(Smileys)
    let query_sig : @Reactive.Signal[String] = owned_signal("")
    let recent_sig : @Reactive.Signal[Array[String]] = owned_signal(
      initial_recent.copy(),
    )
    let local_selected : @Reactive.Signal[String] = match selected {
      Some(s) => s
      None => owned_signal("")
    }

    let handle_pick = fn(glyph : String) {
      ignore(local_selected.set(glyph))
      ignore(recent_sig.set(push_recent_emoji(recent_sig.peek(), glyph)))
      match on_select {
        Some(cb) => cb(glyph)
        None => ()
      }
    }

    let search_row = comp_row(class="w-full items-center gap-2", children=[
      comp_input(
        value="",
        placeholder~,
        class=part_class("input.root", extra="flex-1 min-w-0"),
        on_input=Some(fn(v) { ignore(query_sig.set(v)) }),
        value_fn=Some(fn() { query_sig.get() }),
        id=id + "-search",
      ),
      reactive_show(
        fn() { query_sig.get() != "" },
        fn() {
          styled_button(
            "Clear",
            size=Sm,
            variant=Ghost,
            on_click=Some(fn() { ignore(query_sig.set("")) }),
            id=id + "-search-clear",
          )
        },
        key=id + "-search-clear-slot",
      ),
    ])

    let tabs_row = reactive_dyn(key=id + "-tabs", fn() {
      let cur = active_cat.get()
      let tab_nodes : Array[@Ui.ViewNode[Msg, R]] = []
      for cat in all_emoji_categories() {
        let is_active = cat == cur
        let cid = emoji_category_id(cat)
        let lbl = emoji_category_label(cat)
        let btn_cls = if is_active {
          part_class("button.root.primary.sm", extra="px-2.5 h-[28px] shrink-0")
        } else {
          part_class("button.root.ghost.sm", extra="px-2.5 h-[28px] shrink-0")
        }
        let txt_cls = if is_active {
          part_class("button.label.primary", extra="text-[12px] font-semibold")
        } else {
          part_class("button.label.ghost", extra="text-[12px] font-medium")
        }
        tab_nodes.push(
          comp_pressable(
            id="\{id}-tab-\{cid}",
            class=btn_cls,
            accessibility_label=Some("Emoji category " + lbl),
            on_click=Some(fn() { ignore(active_cat.set(cat)) }),
            children=[comp_text(lbl, class=txt_cls)],
          ),
        )
      }
      comp_row(
        class="w-full flex-wrap items-center gap-1.5",
        children=tab_nodes,
      )
    })

    let recent_bar = reactive_dyn(key=id + "-recent", fn() {
      let rec = recent_sig.get()
      if rec.is_empty() {
        return @Ui.ViewNode::empty()
      }
      let pills : Array[@Ui.ViewNode[Msg, R]] = [
        comp_text(
          "Recent",
          class="text-[11px] font-semibold text-muted-foreground shrink-0",
        ),
      ]
      for i in 0..<rec.length() {
        let glyph = rec[i]
        pills.push(
          comp_pressable(
            id="\{id}-recent-\{i}",
            class="w-[30px] h-[28px] rounded-(--radius-control) bg-elevated border border-border items-center justify-center shrink-0",
            accessibility_label=Some("Recent emoji " + glyph),
            on_click=Some(fn() { handle_pick(glyph) }),
            children=[comp_text(glyph, class="text-sm text-foreground")],
          ),
        )
      }
      comp_row(
        id=id + "-recent-bar",
        class="w-full flex-wrap items-center gap-1.5 pt-1 border-t border-border",
        children=pills,
      )
    })

    let grid = reactive_dyn(key=id + "-grid-slot", fn() {
      let filtered = filter_emojis(items, active_cat.get(), query_sig.get())
      let sel = local_selected.get()
      if filtered.is_empty() {
        return comp_row(
          id=id + "-empty",
          class="w-full py-4 items-center justify-center",
          children=[
            comp_text(
              "No matching emoji",
              class="text-[12px] text-muted-foreground",
            ),
          ],
        )
      }
      let cells : Array[@Ui.ViewNode[Msg, R]] = []
      for item in filtered {
        let glyph = item.glyph
        let is_sel = sel == glyph
        let cell_cls = if is_sel {
          "w-[36px] h-[34px] rounded-(--radius-control) bg-primary items-center justify-center shrink-0"
        } else {
          "w-[36px] h-[34px] rounded-(--radius-control) bg-elevated border border-border items-center justify-center shrink-0"
        }
        cells.push(
          comp_pressable(
            id="\{id}-item-\{item.name}",
            class=cell_cls,
            accessibility_label=Some(item.name),
            on_click=Some(fn() { handle_pick(glyph) }),
            children=[comp_text(glyph, class="text-base")],
          ),
        )
      }
      comp_row(
        id=id + "-grid",
        class="w-full flex-wrap items-center gap-1.5",
        children=cells,
      )
    })

    comp_col(id~, class=part_class("card.root", extra="w-full p-3 gap-2.5"), children=[
      search_row, tabs_row, grid, recent_bar,
    ])
  })
}
