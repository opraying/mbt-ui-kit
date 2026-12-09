// Design-system EmojiPicker: categories, live search, and recents strip.
// No JSX so Bun unit tests can import directly.

import { createMemo, createSignal, For, Show } from "@holt/jsx/reactive";
import { TextField } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { useRecipeEpoch } from "./use-recipe.ts";

export type EmojiCategory = "recent" | "smileys" | "gestures" | "objects" | "symbols" | "nature";

export interface EmojiItem {
  emoji: string;
  name: string;
  category: Exclude<EmojiCategory, "recent">;
  keywords?: readonly string[] | undefined;
}

export interface EmojiPickerProps {
  onSelect: (emoji: string, item?: EmojiItem) => void;
  /** Initial or controlled recent emojis. */
  recents?: readonly string[] | undefined;
  onRecentsChange?: ((recents: readonly string[]) => void) | undefined;
  /** Maximum recent emojis retained. Default 8. */
  maxRecents?: number | undefined;
  /** Custom emoji catalog. Defaults to `DEFAULT_EMOJI_CATALOG`. */
  catalog?: readonly EmojiItem[] | undefined;
  searchPlaceholder?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

export const DEFAULT_EMOJI_CATALOG: readonly EmojiItem[] = [
  // Smileys
  { emoji: "😀", name: "grinning", category: "smileys", keywords: ["happy", "smile"] },
  { emoji: "😄", name: "smile", category: "smileys", keywords: ["joy", "laugh"] },
  { emoji: "😎", name: "sunglasses", category: "smileys", keywords: ["cool"] },
  { emoji: "🥳", name: "party", category: "smileys", keywords: ["celebrate"] },
  { emoji: "🤔", name: "thinking", category: "smileys", keywords: ["hmm", "wonder"] },
  { emoji: "😅", name: "sweat smile", category: "smileys", keywords: ["relief", "whew"] },
  { emoji: "🤩", name: "star struck", category: "smileys", keywords: ["wow", "amazing"] },
  { emoji: "😴", name: "sleeping", category: "smileys", keywords: ["tired", "zzz"] },
  // Gestures
  { emoji: "👍", name: "thumbs up", category: "gestures", keywords: ["ok", "approve", "yes"] },
  { emoji: "👏", name: "clap", category: "gestures", keywords: ["bravo", "applause"] },
  { emoji: "🙌", name: "raised hands", category: "gestures", keywords: ["hooray"] },
  { emoji: "👋", name: "wave", category: "gestures", keywords: ["hello", "hi"] },
  { emoji: "🤝", name: "handshake", category: "gestures", keywords: ["deal", "agree"] },
  { emoji: "🙏", name: "folded hands", category: "gestures", keywords: ["thanks", "please"] },
  // Objects
  { emoji: "🚀", name: "rocket", category: "objects", keywords: ["launch", "ship", "fast"] },
  { emoji: "💻", name: "laptop", category: "objects", keywords: ["code", "dev", "computer"] },
  { emoji: "📦", name: "package", category: "objects", keywords: ["box", "release"] },
  { emoji: "🔧", name: "wrench", category: "objects", keywords: ["fix", "tool", "config"] },
  { emoji: "📝", name: "memo", category: "objects", keywords: ["note", "docs"] },
  { emoji: "🎨", name: "palette", category: "objects", keywords: ["design", "art", "theme"] },
  // Symbols
  { emoji: "✨", name: "sparkles", category: "symbols", keywords: ["magic", "new", "clean"] },
  { emoji: "🔥", name: "fire", category: "symbols", keywords: ["hot", "lit", "flame"] },
  { emoji: "✅", name: "check mark", category: "symbols", keywords: ["done", "pass"] },
  { emoji: "⚡", name: "zap", category: "symbols", keywords: ["lightning", "fast", "bolt"] },
  { emoji: "💡", name: "bulb", category: "symbols", keywords: ["idea", "tip"] },
  { emoji: "❤️", name: "heart", category: "symbols", keywords: ["love", "like"] },
  // Nature
  { emoji: "🌱", name: "seedling", category: "nature", keywords: ["grow", "plant"] },
  { emoji: "🌊", name: "wave", category: "nature", keywords: ["ocean", "water"] },
  { emoji: "🌙", name: "moon", category: "nature", keywords: ["night", "dark"] },
  { emoji: "☀️", name: "sun", category: "nature", keywords: ["day", "light"] },
];

const CATEGORIES: readonly { id: EmojiCategory; label: string }[] = [
  { id: "recent", label: "Recent" },
  { id: "smileys", label: "Smileys" },
  { id: "gestures", label: "Gestures" },
  { id: "objects", label: "Objects" },
  { id: "symbols", label: "Symbols" },
  { id: "nature", label: "Nature" },
];

/** Add `emoji` to the front of `recents`, deduplicating and capping at `max`. */
export function pushRecentEmoji(recents: readonly string[], emoji: string, max = 8): string[] {
  const cap = Math.max(1, max);
  return [emoji, ...recents.filter((e) => e !== emoji)].slice(0, cap);
}

/** Filter `catalog` by search query or active category (including `"recent"`). */
export function filterEmojis(
  catalog: readonly EmojiItem[],
  query: string,
  category: EmojiCategory,
  recents: readonly string[],
): EmojiItem[] {
  const q = query.trim().toLowerCase();
  if (q.length > 0) {
    return catalog.filter(
      (item) =>
        item.name.toLowerCase().includes(q) ||
        item.emoji === q ||
        item.category.includes(q) ||
        (item.keywords?.some((kw) => kw.toLowerCase().includes(q)) ?? false),
    );
  }
  if (category === "recent") {
    const byEmoji = new Map<string, EmojiItem>();
    for (const item of catalog) byEmoji.set(item.emoji, item);
    return recents.map(
      (emoji) =>
        byEmoji.get(emoji) ?? {
          emoji,
          name: emoji,
          category: "smileys",
        },
    );
  }
  return catalog.filter((item) => item.category === category);
}

const ROOT_CLASS =
  "w-full flex-col gap-2 p-2.5 rounded-[8] corner-continuous border border-line bg-surface";
const TABS_CLASS = "w-full flex-row flex-wrap items-center gap-1";
const TAB_ON = "h-[24] px-2 flex-row items-center rounded-[6] bg-selection";
const TAB_OFF = "h-[24] px-2 flex-row items-center rounded-[6] bg-transparent hover:bg-hover";
const TAB_TEXT_ON = "text-xs font-medium text-label";
const TAB_TEXT_OFF = "text-xs text-muted";
const GRID_CLASS = "w-full flex-row flex-wrap items-center gap-1";
const CELL_CLASS =
  "w-[34] h-[34] flex-row items-center justify-center rounded-[6] bg-canvas hover:bg-hover";
const CELL_TEXT = "text-base text-label";
const EMPTY_TEXT = "text-xs text-muted py-2";
const SECTION_LABEL = "text-xs text-muted";

export function EmojiPicker(props: EmojiPickerProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const catalog = (): readonly EmojiItem[] => props.catalog ?? DEFAULT_EMOJI_CATALOG;
  const [query, setQuery] = createSignal("");
  const [category, setCategory] = createSignal<EmojiCategory>("smileys");
  const [localRecents, setLocalRecents] = createSignal<readonly string[]>(
    props.recents ?? ["🚀", "✨", "👍", "🔥"],
  );

  const recents = (): readonly string[] =>
    props.recents !== undefined && props.onRecentsChange !== undefined
      ? props.recents
      : localRecents();

  const fieldClass = (): string => {
    epoch();
    return recipe("field.single");
  };

  const visible = createMemo(() => filterEmojis(catalog(), query(), category(), recents()));

  const handlePick = (item: EmojiItem): void => {
    const next = pushRecentEmoji(recents(), item.emoji, props.maxRecents ?? 8);
    if (props.recents === undefined || props.onRecentsChange === undefined) {
      setLocalRecents(next);
    }
    props.onRecentsChange?.(next);
    props.onSelect(item.emoji, item);
  };

  return View({
    get class() {
      return props.class ? `${ROOT_CLASS} ${props.class}` : ROOT_CLASS;
    },
    get style() {
      return props.style;
    },
    get ariaLabel() {
      return props.ariaLabel ?? "EmojiPicker";
    },
    get debugName() {
      return props.debugName ?? "EmojiPicker";
    },
    get children() {
      return [
        TextField({
          get class() {
            return fieldClass();
          },
          get value() {
            return query();
          },
          get placeholder() {
            return props.searchPlaceholder ?? "Search emoji...";
          },
          accessibilityLabel: "Search emoji",
          onChange: (v: string) => setQuery(String(v)),
        }),
        Show({
          get when() {
            return query().trim().length === 0;
          },
          get children() {
            return View({
              class: TABS_CLASS,
              children: For({
                each: CATEGORIES,
                children: (cat) =>
                  View({
                    get class() {
                      return category() === cat.id ? TAB_ON : TAB_OFF;
                    },
                    focusable: true,
                    onPress: () => setCategory(cat.id),
                    children: Text({
                      get class() {
                        return category() === cat.id ? TAB_TEXT_ON : TAB_TEXT_OFF;
                      },
                      children: cat.label,
                    }),
                  }),
              }),
            });
          },
        }),
        Show({
          get when() {
            return query().trim().length === 0 && category() !== "recent" && recents().length > 0;
          },
          get children() {
            return [
              Text({ class: SECTION_LABEL, children: "Recents" }),
              View({
                class: GRID_CLASS,
                get children() {
                  return For({
                    get each() {
                      return recents();
                    },
                    children: (emoji: string) =>
                      View({
                        class: CELL_CLASS,
                        focusable: true,
                        ariaLabel: emoji,
                        onPress: () => {
                          const found = catalog().find((item) => item.emoji === emoji);
                          handlePick(found ?? { emoji, name: emoji, category: "smileys" });
                        },
                        children: Text({ class: CELL_TEXT, children: emoji }),
                      }),
                  });
                },
              }),
            ];
          },
        }),
        Show({
          get when() {
            return visible().length > 0;
          },
          fallback: Text({ class: EMPTY_TEXT, children: "No matching emoji." }),
          get children() {
            return View({
              class: GRID_CLASS,
              get children() {
                return For({
                  get each() {
                    return visible();
                  },
                  children: (item: EmojiItem) =>
                    View({
                      class: CELL_CLASS,
                      focusable: true,
                      ariaLabel: item.name,
                      onPress: () => handlePick(item),
                      children: Text({ class: CELL_TEXT, children: item.emoji }),
                    }),
                });
              },
            });
          },
        }),
      ];
    },
  });
}
