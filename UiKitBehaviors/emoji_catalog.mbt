///|
/// Emoji catalog data and filtering (Ring-0): moved from `UiKitReactive`
/// as part of the P6a batch-2 registry migration so both the reactive
/// component and the `UiKitAuthoring` registry entry share one catalog.
/// `UiKitReactive` re-exports these names for compatibility.

///|
#derive(Eq, Debug)
pub(all) enum EmojiCategory {
  Smileys
  Gestures
  Nature
  Food
  Activity
  Travel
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
  [Smileys, Gestures, Nature, Food, Activity, Travel, Objects, Symbols]
}

///|
pub fn emoji_category_label(cat : EmojiCategory) -> String {
  match cat {
    Smileys => "Smileys"
    Gestures => "Gestures"
    Nature => "Nature"
    Food => "Food"
    Activity => "Activity"
    Travel => "Travel"
    Objects => "Objects"
    Symbols => "Symbols"
  }
}

///|
pub fn emoji_category_id(cat : EmojiCategory) -> String {
  match cat {
    Smileys => "smileys"
    Gestures => "gestures"
    Nature => "nature"
    Food => "food"
    Activity => "activity"
    Travel => "travel"
    Objects => "objects"
    Symbols => "symbols"
  }
}

///|
/// The picture that stands for a group on its tab.
pub fn emoji_category_glyph(cat : EmojiCategory) -> String {
  match cat {
    Smileys => "😀"
    Gestures => "👋"
    Nature => "🐻"
    Food => "🍎"
    Activity => "⚽"
    Travel => "🚗"
    Objects => "💡"
    Symbols => "❤️"
  }
}

///|
/// Some 500 common emoji, grouped. The same array each time.
pub fn default_emoji_catalog() -> Array[EmojiItem] {
  emoji_catalog
}

///|
let emoji_catalog : Array[EmojiItem] = {
  let items : Array[EmojiItem] = []
  for group in emoji_table {
    for line in group.1.split("\n") {
      let words = line.split(" ").map(fn(w) { w.to_owned() }).to_array()
      if words is [glyph, name, .. keywords] {
        items.push(
          EmojiItem::new(glyph, name, group.0, keywords=keywords.to_owned()),
        )
      }
    }
  }
  items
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
/// Where an arrow key goes in a grid of `count` pictures in rows of `columns`
/// (`at` -1: none is lit yet): `Some(-1)` leaves the grid upwards, `None` is a
/// key for somebody else.
pub fn emoji_grid_step(
  key : String,
  at : Int32,
  count : Int32,
  columns : Int32,
) -> Int32? {
  if count == 0 {
    return None
  }
  match key {
    "ArrowDown" if at < 0 => Some(0)
    _ if at < 0 => None
    "ArrowDown" =>
      if at + columns < count {
        Some(at + columns)
      } else if at / columns < (count - 1) / columns {
        Some(count - 1)
      } else {
        Some(at)
      }
    "ArrowUp" => Some(if at < columns { -1 } else { at - columns })
    "ArrowLeft" => Some((at - 1).max(0))
    "ArrowRight" => Some((at + 1).min(count - 1))
    _ => None
  }
}
