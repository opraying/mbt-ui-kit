// Pure helpers for Select / Combobox: ranking and IME Enter guard.

import { fuzzyMatch } from "./command-model.ts";

export interface KitOption {
  readonly id: string;
  readonly label: string;
  readonly disabled?: boolean | undefined;
}

/**
 * Options matching `query` (subsequence fuzzy), best first. An empty query
 * keeps the given order and includes disabled rows. A non-empty query drops
 * options with no match; disabled matches stay listed but callers must not
 * commit them.
 */
export function rankOptions<T extends KitOption>(options: readonly T[], query: string): T[] {
  const q = query.trim();
  if (q === "") return [...options];
  const ranked: { option: T; score: number; index: number }[] = [];
  options.forEach((option, index) => {
    const match = fuzzyMatch(q, option.label);
    if (!match) return;
    ranked.push({ option, score: match.score, index });
  });
  return ranked.sort((a, b) => b.score - a.score || a.index - b.index).map((entry) => entry.option);
}

/** Enter must not commit/select while an IME preedit (marked text) is active. */
export function canCommitOnEnter(composing: boolean): boolean {
  return !composing;
}

/** Move a highlight by `step` within `count` rows, wrapping. Skips disabled. */
export function stepEnabledIndex(
  index: number,
  step: number,
  options: readonly KitOption[],
): number {
  const count = options.length;
  if (count <= 0) return 0;
  let next = index;
  for (let i = 0; i < count; i++) {
    next = (((next + step) % count) + count) % count;
    if (options[next]?.disabled !== true) return next;
  }
  return index;
}

/** First enabled index, or -1 when none. */
export function firstEnabledIndex(options: readonly KitOption[]): number {
  return options.findIndex((option) => option.disabled !== true);
}
