// Command palette model: commands, fuzzy ranking, shortcut labels. Pure.

export interface Command {
  readonly id: string;
  readonly title: string;
  /** Section heading: "Panel", "Console", "Settings", … */
  readonly group?: string | undefined;
  /** Keymap chord(s), e.g. `mod-shift-p`; shown as ⇧⌘P. */
  readonly keys?: string | undefined;
  /** Extra words that match (not shown). */
  readonly keywords?: string | undefined;
  readonly disabled?: boolean | undefined;
}

export interface FuzzyMatch {
  readonly score: number;
  /** Indexes of `text` that matched, ascending. */
  readonly hits: readonly number[];
}

const WORD_START = /[\s\-_/.:·(]/;

/**
 * Subsequence match, case-insensitive. Higher is better: consecutive hits,
 * hits at word starts and an early first hit score more. `undefined` when
 * some query character is missing. An empty query matches with score 0.
 */
export function fuzzyMatch(query: string, text: string): FuzzyMatch | undefined {
  const q = query.trim().toLowerCase();
  if (q === "") return { score: 0, hits: [] };
  const t = text.toLowerCase();
  const hits: number[] = [];
  let score = 0;
  let from = 0;
  let run = 0;
  for (const ch of q) {
    if (ch === " ") {
      run = 0;
      continue;
    }
    const at = t.indexOf(ch, from);
    if (at < 0) return undefined;
    const start = at === 0 || WORD_START.test(t[at - 1] ?? "");
    run = hits.length > 0 && hits[hits.length - 1] === at - 1 ? run + 1 : 0;
    score += 1 + run * 3 + (start ? 4 : 0);
    hits.push(at);
    from = at + 1;
  }
  score -= (hits[0] ?? 0) * 0.1;
  if (t.startsWith(q)) score += 10;
  return { score, hits };
}

export interface RankedCommand {
  readonly command: Command;
  readonly hits: readonly number[];
}

/**
 * Commands matching `query`, best first. With an empty query: `recent` ids
 * first (most recent first), then the rest in their given order. Disabled
 * commands are left out.
 */
export function rankCommands(
  commands: readonly Command[],
  query: string,
  recent: readonly string[] = [],
): RankedCommand[] {
  const enabled = commands.filter((command) => !command.disabled);
  if (query.trim() === "") {
    const order = new Map(recent.map((id, index) => [id, index]));
    return [...enabled]
      .map((command, index) => ({ command, index, recent: order.get(command.id) ?? Infinity }))
      .sort((a, b) => a.recent - b.recent || a.index - b.index)
      .map(({ command }) => ({ command, hits: [] }));
  }
  const ranked: { command: Command; hits: readonly number[]; score: number; index: number }[] = [];
  enabled.forEach((command, index) => {
    const title = fuzzyMatch(query, command.title);
    const extra = fuzzyMatch(query, `${command.group ?? ""} ${command.keywords ?? ""}`);
    const best = title ?? (extra ? { score: extra.score - 5, hits: [] } : undefined);
    if (!best) return;
    const boost = recent.includes(command.id) ? 2 : 0;
    ranked.push({ command, hits: title?.hits ?? [], score: best.score + boost, index });
  });
  return ranked
    .sort((a, b) => b.score - a.score || a.index - b.index)
    .map(({ command, hits }) => ({ command, hits }));
}

const KEY_GLYPH: Record<string, string> = {
  enter: "↩",
  return: "↩",
  escape: "⎋",
  esc: "⎋",
  tab: "⇥",
  space: "Space",
  backspace: "⌫",
  delete: "⌦",
  arrowup: "↑",
  arrowdown: "↓",
  arrowleft: "←",
  arrowright: "→",
  up: "↑",
  down: "↓",
  left: "←",
  right: "→",
};

/** `mod-shift-p` → `⇧⌘P` (Apple order: ⌃ ⌥ ⇧ ⌘). Several chords: `, `-joined. */
export function formatKeys(keys: string, apple = true): string {
  return (
    keys
      // Chords are comma separated; a comma right after "-" is the key ("mod-,").
      .split(/(?<!-),\s*/)
      .map((chord) => chord.trim())
      .filter((chord) => chord !== "")
      .map((chord) => {
        const parts = chord.split("-");
        // A trailing "-" is the minus key (`mod--`).
        const key = chord.endsWith("--") ? "-" : (parts.pop() ?? "");
        const mods = new Set(parts.filter((part) => part !== "").map((part) => part.toLowerCase()));
        const glyph = KEY_GLYPH[key.toLowerCase()] ?? (key.length === 1 ? key.toUpperCase() : key);
        if (!apple) {
          const names = [
            mods.has("ctrl") || mods.has("mod") ? "Ctrl" : "",
            mods.has("alt") ? "Alt" : "",
            mods.has("shift") ? "Shift" : "",
          ].filter((name) => name !== "");
          return [...names, glyph].join("+");
        }
        return `${mods.has("ctrl") ? "⌃" : ""}${mods.has("alt") ? "⌥" : ""}${mods.has("shift") ? "⇧" : ""}${mods.has("mod") || mods.has("cmd") ? "⌘" : ""}${glyph}`;
      })
      .join(", ")
  );
}

/** Move a highlight by `step` within `count` rows, wrapping. */
export function stepIndex(index: number, step: number, count: number): number {
  if (count <= 0) return 0;
  return (((index + step) % count) + count) % count;
}
