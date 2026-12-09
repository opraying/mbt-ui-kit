///|
/// Styled `emoji_picker` (`holt/components`) with category tabs
/// (`Smileys` / `Gestures` / `Objects` / `Symbols`), live keyword search filter,
/// recently-used bar, and `on_select` callback. Adapts to `Default` / `Shadcn` /
/// `8-bit` design systems via `part_class` and semantic tokens, and keeps all
/// internal reactive signals owned inside `@view.scoped`.

///|
#derive(Eq, Debug)
pub(all) enum EmojiCategory {
  Smileys
  Gestures
  Objects
  Symbols
}

///|
#derive(Eq, Debug)
pub(all) struct EmojiItem {
  glyph : String
  name : String
  category : EmojiCategory
  keywords : Array[String]
}

///|
pub fn EmojiItem::new(
  glyph : String,
  name : String,
  category : EmojiCategory,
  keywords~ : Array[String] = [],
) -> EmojiItem {
  { glyph, name, category, keywords, }
}

///|
pub fn all_emoji_categories() -> Array[EmojiCategory] {
  [Smileys, Gestures, Objects, Symbols]
}

///|
pub fn emoji_category_label(cat : EmojiCategory) -> String {
  match cat {
    Smileys => "Smileys"
    Gestures => "Gestures"
    Objects => "Objects"
    Symbols => "Symbols"
  }
}

///|
pub fn emoji_category_id(cat : EmojiCategory) -> String {
  match cat {
    Smileys => "smileys"
    Gestures => "gestures"
    Objects => "objects"
    Symbols => "symbols"
  }
}

///|
pub fn default_emoji_catalog() -> Array[EmojiItem] {
  [
    // Smileys
    EmojiItem::new("😀", "grinning", Smileys, keywords=[
      "happy", "smile", "face",
    ]),
    EmojiItem::new("😄", "smile", Smileys, keywords=["joy", "happy", "laugh"]),
    EmojiItem::new("😎", "sunglasses", Smileys, keywords=["cool", "chill"]),
    EmojiItem::new("🥳", "party", Smileys, keywords=["celebrate", "tada"]),
    EmojiItem::new("🤔", "thinking", Smileys, keywords=[
      "hmm", "idea", "wonder",
    ]),
    EmojiItem::new("🚀", "rocket", Smileys, keywords=[
      "launch", "ship", "fast",
    ]),
    EmojiItem::new("🔥", "fire", Smileys, keywords=["hot", "lit", "flame"]),
    EmojiItem::new("✨", "sparkles", Smileys, keywords=[
      "magic", "clean", "shine",
    ]),
    // Gestures
    EmojiItem::new("👍", "thumbs-up", Gestures, keywords=[
      "ok", "yes", "approve", "like",
    ]),
    EmojiItem::new("👏", "clap", Gestures, keywords=[
      "bravo", "applause", "nice",
    ]),
    EmojiItem::new("🙌", "raised-hands", Gestures, keywords=[
      "hooray", "celebrate",
    ]),
    EmojiItem::new("🤝", "handshake", Gestures, keywords=[
      "deal", "agree", "team",
    ]),
    EmojiItem::new("👋", "wave", Gestures, keywords=["hello", "hi", "bye"]),
    EmojiItem::new("🙏", "folded-hands", Gestures, keywords=[
      "thanks", "please",
    ]),
    EmojiItem::new("💪", "flex", Gestures, keywords=["strong", "power"]),
    EmojiItem::new("👀", "eyes", Gestures, keywords=[
      "look", "review", "watch",
    ]),
    // Objects
    EmojiItem::new("💻", "laptop", Objects, keywords=[
      "code", "dev", "computer",
    ]),
    EmojiItem::new("📦", "package", Objects, keywords=[
      "box", "build", "bundle",
    ]),
    EmojiItem::new("🔧", "wrench", Objects, keywords=["tool", "fix", "config"]),
    EmojiItem::new("📝", "memo", Objects, keywords=["note", "doc", "write"]),
    EmojiItem::new("🧪", "test-tube", Objects, keywords=[
      "lab", "test", "experiment",
    ]),
    EmojiItem::new("🔒", "lock", Objects, keywords=["secure", "auth", "key"]),
    EmojiItem::new("📌", "pushpin", Objects, keywords=["pin", "bookmark"]),
    EmojiItem::new("☕", "coffee", Objects, keywords=[
      "tea", "break", "morning",
    ]),
    // Symbols
    EmojiItem::new("✅", "check", Symbols, keywords=[
      "done", "pass", "ok", "green",
    ]),
    EmojiItem::new("⚠️", "warning", Symbols, keywords=[
      "warn", "alert", "caution",
    ]),
    EmojiItem::new("❌", "cross", Symbols, keywords=["fail", "error", "no"]),
    EmojiItem::new("ℹ️", "info", Symbols, keywords=[
      "help", "about", "details",
    ]),
    EmojiItem::new("⚡", "zap", Symbols, keywords=["fast", "bolt", "perf"]),
    EmojiItem::new("🎯", "target", Symbols, keywords=["goal", "focus", "hit"]),
    EmojiItem::new("🔁", "repeat", Symbols, keywords=["loop", "sync", "soak"]),
    EmojiItem::new("⭐", "star", Symbols, keywords=[
      "favorite", "top", "rating",
    ]),
  ]
}

///|
fn emoji_ascii_lower(s : String) -> String {
  let sb = StringBuilder()
  for ch in s {
    if ch >= 'A' && ch <= 'Z' {
      sb.write_char(Int32::unsafe_to_char(ch.to_int() + 32))
    } else {
      sb.write_char(ch)
    }
  }
  sb.to_string()
}

///|
/// Filter an emoji catalog by active category and optional keyword search query.
/// When `query` is non-empty, searches across all categories by name, glyph,
/// category label, and keywords.
pub fn filter_emojis(
  items : Array[EmojiItem],
  category : EmojiCategory,
  query : String,
) -> Array[EmojiItem] {
  let q = emoji_ascii_lower(query.trim().to_owned())
  let out : Array[EmojiItem] = []
  for item in items {
    if q == "" {
      if item.category == category {
        out.push(item)
      }
    } else {
      let mut matched = item.glyph.contains(q) ||
        emoji_ascii_lower(item.name).contains(q) ||
        emoji_ascii_lower(emoji_category_label(item.category)).contains(q)
      if !matched {
        for kw in item.keywords {
          if emoji_ascii_lower(kw).contains(q) {
            matched = true
            break
          }
        }
      }
      if matched {
        out.push(item)
      }
    }
  }
  out
}

///|
/// Prepend `glyph` to a recent-emoji list, deduplicating and capping at `limit`.
pub fn push_recent_emoji(
  recent : Array[String],
  glyph : String,
  limit~ : Int32 = 8,
) -> Array[String] {
  let cap = if limit < 1 { 1 } else { limit }
  let out : Array[String] = [glyph]
  for g in recent {
    if g != glyph && out.length() < cap {
      out.push(g)
    }
  }
  out
}

///|
/// Styled EmojiPicker with category tabs (`Smileys` / `Gestures` / `Objects` /
/// `Symbols`), keyword search filter, recently-used bar, and `on_select`.
pub fn emoji_picker(
  items~ : Array[EmojiItem] = default_emoji_catalog(),
  initial_recent~ : Array[String] = ["👍", "🚀", "✨", "✅"],
  selected~ : @view.Signal[String]? = None,
  placeholder~ : String = "Search emoji...",
  on_select~ : ((String) -> Unit)? = None,
  id~ : String = "kit-emoji-picker",
) -> @view.ViewNode {
  @view.scoped(tag="emoji_picker:" + id, fn() {
    let active_cat : @view.Signal[EmojiCategory] = @view.create_signal(Smileys)
    let query_sig : @view.Signal[String] = @view.create_signal("")
    let recent_sig : @view.Signal[Array[String]] = @view.create_signal(
      initial_recent.copy(),
    )
    let local_selected : @view.Signal[String] = match selected {
      Some(s) => s
      None => @view.create_signal("")
    }

    let handle_pick = fn(glyph : String) {
      local_selected.set(glyph)
      recent_sig.update(fn(prev) { push_recent_emoji(prev, glyph) })
      match on_select {
        Some(cb) => cb(glyph)
        None => ()
      }
    }

    let search_row = @view.row(class="w-full items-center gap-2", children=[
      @view.input(
        value="",
        placeholder~,
        class=part_class("input.root", extra="flex-1 min-w-0"),
        on_input=Some(fn(v) { query_sig.set(v) }),
        id=id + "-search",
      ).dyn_str_prop("value", fn() { query_sig.get() }),
      @view.dyn_view(
        fn() {
          if query_sig.get() == "" {
            @view.view(class="w-0 h-0", children=[])
          } else {
            kit_button(
              "Clear",
              size=Sm,
              variant=Ghost,
              on_click=Some(fn() { query_sig.set("") }),
              id=id + "-search-clear",
            )
          }
        },
        tag=id + "-search-clear-slot",
      ),
    ])

    let tabs_row = @view.dyn_view(
      fn() {
        let cur = active_cat.get()
        let tab_nodes : Array[@view.ViewNode] = []
        for cat in all_emoji_categories() {
          let is_active = cat == cur
          let cid = emoji_category_id(cat)
          let lbl = emoji_category_label(cat)
          let btn_cls = if is_active {
            part_class("button.root.primary.sm", extra="px-2.5 h-[28] shrink-0")
          } else {
            part_class("button.root.ghost.sm", extra="px-2.5 h-[28] shrink-0")
          }
          let txt_cls = if is_active {
            part_class("button.label.primary", extra="text-[12] font-semibold")
          } else {
            part_class("button.label.ghost", extra="text-[12] font-medium")
          }
          tab_nodes.push(
            @view.pressable(
              id="\{id}-tab-\{cid}",
              class=btn_cls,
              on_click=Some(fn() { active_cat.set(cat) }),
              children=[@view.text(lbl, class=txt_cls)],
            ).str_prop("accessibilityLabel", "Emoji category " + lbl),
          )
        }
        @view.row(
          class="w-full flex-wrap items-center gap-1.5",
          children=tab_nodes,
        )
      },
      tag=id + "-tabs",
    )

    let recent_bar = @view.dyn_view(
      fn() {
        let rec = recent_sig.get()
        if rec.length() == 0 {
          return @view.view(class="w-0 h-0", children=[])
        }
        let pills : Array[@view.ViewNode] = [
          @view.text(
            "Recent",
            class="text-[11px] font-semibold text-muted shrink-0",
          ),
        ]
        for i in 0..<rec.length() {
          let glyph = rec[i]
          pills.push(
            @view.pressable(
              id="\{id}-recent-\{i}",
              class="w-[30] h-[28] rounded-(--radius-control) bg-elevated border border-line items-center justify-center shrink-0",
              on_click=Some(fn() { handle_pick(glyph) }),
              children=[@view.text(glyph, class="text-sm text-label")],
            ).str_prop("accessibilityLabel", "Recent emoji " + glyph),
          )
        }
        @view.row(
          id=id + "-recent-bar",
          class="w-full flex-wrap items-center gap-1.5 pt-1 border-t border-line",
          children=pills,
        )
      },
      tag=id + "-recent",
    )

    let grid = @view.dyn_view(
      fn() {
        let filtered = filter_emojis(items, active_cat.get(), query_sig.get())
        let sel = local_selected.get()
        if filtered.length() == 0 {
          return @view.row(
            id=id + "-empty",
            class="w-full py-4 items-center justify-center",
            children=[
              @view.text("No matching emoji", class="text-[12] text-muted"),
            ],
          )
        }
        let cells : Array[@view.ViewNode] = []
        for item in filtered {
          let glyph = item.glyph
          let is_sel = sel == glyph
          let cell_cls = if is_sel {
            "w-[36] h-[34] rounded-(--radius-control) bg-accent items-center justify-center shrink-0"
          } else {
            "w-[36] h-[34] rounded-(--radius-control) bg-elevated border border-line items-center justify-center shrink-0"
          }
          cells.push(
            @view.pressable(
              id="\{id}-item-\{item.name}",
              class=cell_cls,
              on_click=Some(fn() { handle_pick(glyph) }),
              children=[@view.text(glyph, class="text-base")],
            ).str_prop("accessibilityLabel", item.name),
          )
        }
        @view.row(
          id=id + "-grid",
          class="w-full flex-wrap items-center gap-1.5",
          children=cells,
        )
      },
      tag=id + "-grid-slot",
    )

    @view.column(
      id~,
      class=part_class("card.root", extra="w-full p-3 gap-2.5"),
      children=[search_row, tabs_row, grid, recent_bar],
    )
  })
}
