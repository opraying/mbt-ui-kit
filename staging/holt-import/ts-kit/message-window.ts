// Deterministic message-window / retain helpers for MessageList + apps.
// Pure: no Solid. Apps keep a sliding index window over a source array
// (full thread in memory, or a fetched page cache). Real network pagers
// feed the same expand/prepend path after fetch.

import type { MessageListItem } from "./message-list-model.ts";

export interface MessageWindowOpts {
  /** Keep at most this many messages (drop farthest from anchor). Default unlimited. */
  max?: number | undefined;
  /** Prefer retaining neighbors of this id when trimming. */
  anchorId?: string | undefined;
  /** How many messages to keep before the anchor when trimming. Default: half. */
  before?: number | undefined;
  /** How many messages to keep after the anchor when trimming. Default: rest. */
  after?: number | undefined;
}

export interface MessageWindow<T extends { id: string } = MessageListItem> {
  items: readonly T[];
  /** True when `max` dropped at least one item from the head. */
  trimmedStart: boolean;
  /** True when `max` dropped at least one item from the tail. */
  trimmedEnd: boolean;
  /** Index of anchor in the returned items, or -1. */
  anchorIndex: number;
}

/**
 * Bound a message array to `max`, preferring a window around `anchorId`.
 * Stable order preserved. When no anchor, keeps the tail (chat-live default).
 */
export function retainMessageWindow<T extends { id: string }>(
  items: readonly T[],
  opts: MessageWindowOpts = {},
): MessageWindow<T> {
  const max = opts.max;
  if (max === undefined || max <= 0 || items.length <= max) {
    const anchorIndex = opts.anchorId ? items.findIndex((m) => m.id === opts.anchorId) : -1;
    return {
      items,
      trimmedStart: false,
      trimmedEnd: false,
      anchorIndex,
    };
  }

  let anchorIndex = opts.anchorId ? items.findIndex((m) => m.id === opts.anchorId) : -1;
  if (anchorIndex < 0) {
    const start = items.length - max;
    return {
      items: items.slice(start),
      trimmedStart: start > 0,
      trimmedEnd: false,
      anchorIndex: -1,
    };
  }

  const before = opts.before ?? Math.floor(max / 2);
  const after = opts.after ?? max - before - 1;
  let start = Math.max(0, anchorIndex - before);
  let end = Math.min(items.length, anchorIndex + after + 1);
  if (end - start < max) {
    const missing = max - (end - start);
    start = Math.max(0, start - missing);
  }
  if (end - start < max) {
    end = Math.min(items.length, start + max);
  }
  if (end - start > max) {
    const roomBefore = anchorIndex - start;
    const roomAfter = end - anchorIndex - 1;
    if (roomBefore > roomAfter) start = end - max;
    else end = start + max;
  }

  const sliced = items.slice(start, end);
  const newAnchor = sliced.findIndex((m) => m.id === opts.anchorId);
  return {
    items: sliced,
    trimmedStart: start > 0,
    trimmedEnd: end < items.length,
    anchorIndex: newAnchor,
  };
}

/** Merge older page (prepend). Dedupes by id; `older` assumed sorted ascending. */
export function prependMessages<T extends { id: string }>(
  current: readonly T[],
  older: readonly T[],
): { items: T[]; added: number } {
  if (older.length === 0) return { items: current.slice(), added: 0 };
  const seen = new Set(current.map((m) => m.id));
  const lead: T[] = [];
  for (const m of older) {
    if (seen.has(m.id)) continue;
    seen.add(m.id);
    lead.push(m);
  }
  return { items: lead.concat(current as T[]), added: lead.length };
}

/** Merge newer page (append). Dedupes by id. */
export function appendMessages<T extends { id: string }>(
  current: readonly T[],
  newer: readonly T[],
): { items: T[]; added: number } {
  if (newer.length === 0) return { items: current.slice(), added: 0 };
  const seen = new Set(current.map((m) => m.id));
  const tail: T[] = [];
  for (const m of newer) {
    if (seen.has(m.id)) continue;
    seen.add(m.id);
    tail.push(m);
  }
  return { items: (current as T[]).concat(tail), added: tail.length };
}

/** Index of message id in a row id list (MessageList rows use item.id). */
export function indexOfMessageId(ids: readonly string[], id: string): number {
  return ids.indexOf(id);
}

// ---- Sliding index window (client-side pager over an in-memory source) ----

/** Inclusive-start / exclusive-end indices into a source message array. */
export interface SlidingMessageWindow {
  start: number;
  end: number;
}

export function slidingWindowSize(win: SlidingMessageWindow): number {
  return Math.max(0, win.end - win.start);
}

/** Open on the newest `pageSize` messages (live chat default). */
export function openTailWindow(sourceLen: number, pageSize: number): SlidingMessageWindow {
  const size = Math.max(0, Math.min(pageSize, sourceLen));
  return { start: sourceLen - size, end: sourceLen };
}

/** True when the window already includes the newest source message. */
export function windowAtLiveEnd(win: SlidingMessageWindow, sourceLen: number): boolean {
  return win.end >= sourceLen;
}

/** True when older source messages exist above the window. */
export function windowHasOlder(win: SlidingMessageWindow): boolean {
  return win.start > 0;
}

/** True when newer source messages exist below the window. */
export function windowHasNewer(win: SlidingMessageWindow, sourceLen: number): boolean {
  return win.end < sourceLen;
}

/**
 * Pull `pageSize` older messages into the window. If over `maxRetain`, drop
 * from the end (history browsing — user is not at the live tip).
 * `added` = message count prepended (for approximate rebase; prefer
 * `rowOffsetAfterPrepend` with enriched rows).
 */
export function expandWindowOlder(
  sourceLen: number,
  win: SlidingMessageWindow,
  pageSize: number,
  maxRetain: number,
): { window: SlidingMessageWindow; added: number } {
  if (sourceLen <= 0) return { window: { start: 0, end: 0 }, added: 0 };
  const take = Math.min(pageSize, win.start);
  if (take <= 0) return { window: clampWindow(win, sourceLen), added: 0 };
  let start = win.start - take;
  let end = win.end;
  if (end - start > maxRetain) {
    end = start + maxRetain;
  }
  return { window: clampWindow({ start, end }, sourceLen), added: take };
}

/** Pull `pageSize` newer messages. If over maxRetain, drop from the start. */
export function expandWindowNewer(
  sourceLen: number,
  win: SlidingMessageWindow,
  pageSize: number,
  maxRetain: number,
): { window: SlidingMessageWindow; added: number } {
  if (sourceLen <= 0) return { window: { start: 0, end: 0 }, added: 0 };
  const take = Math.min(pageSize, Math.max(0, sourceLen - win.end));
  if (take <= 0) return { window: clampWindow(win, sourceLen), added: 0 };
  let start = win.start;
  let end = win.end + take;
  if (end - start > maxRetain) {
    start = end - maxRetain;
  }
  return { window: clampWindow({ start, end }, sourceLen), added: take };
}

/**
 * Keep a live tail when the source grows (append) or shrinks.
 * If the window was at the previous live end, follow; otherwise leave start
 * fixed and only clamp end upward when the user already held newer rows.
 */
export function syncWindowToSource(
  sourceLen: number,
  win: SlidingMessageWindow,
  prevSourceLen: number,
  maxRetain: number,
): SlidingMessageWindow {
  if (sourceLen <= 0) return { start: 0, end: 0 };
  const wasLive = win.end >= prevSourceLen;
  if (wasLive) {
    return openTailWindow(
      sourceLen,
      Math.min(maxRetain, Math.max(slidingWindowSize(win), maxRetain)),
    );
  }
  // History mode: keep start sticky; extend end if source grew under us.
  let start = Math.min(win.start, sourceLen);
  let end = Math.min(Math.max(win.end, start), sourceLen);
  if (end - start > maxRetain) {
    end = start + maxRetain;
  }
  return clampWindow({ start, end }, sourceLen);
}

/** Center a window on `index` (mid-thread enter). */
export function openWindowAtIndex(
  sourceLen: number,
  index: number,
  pageSize: number,
  maxRetain: number,
): SlidingMessageWindow {
  if (sourceLen <= 0) return { start: 0, end: 0 };
  const size = Math.min(maxRetain, Math.max(pageSize, 1), sourceLen);
  const before = Math.floor(size / 2);
  let start = Math.max(0, Math.min(index, sourceLen - 1) - before);
  let end = start + size;
  if (end > sourceLen) {
    end = sourceLen;
    start = Math.max(0, end - size);
  }
  return { start, end };
}

export function sliceSlidingWindow<T>(
  source: readonly T[],
  win: SlidingMessageWindow,
): readonly T[] {
  const { start, end } = clampWindow(win, source.length);
  if (start === 0 && end === source.length) return source;
  return source.slice(start, end);
}

/**
 * After prepending messages into the visible list, how many enriched *rows*
 * sit above the previous first message id? Pass that to `rebaseRows`.
 */
export function rowOffsetAfterPrepend(
  rows: readonly { type: string; id: string }[],
  previousFirstMessageId: string | undefined,
): number {
  if (!previousFirstMessageId) return 0;
  const idx = rows.findIndex((r) => r.type === "message" && r.id === previousFirstMessageId);
  return idx < 0 ? 0 : idx;
}

function clampWindow(win: SlidingMessageWindow, sourceLen: number): SlidingMessageWindow {
  if (sourceLen <= 0) return { start: 0, end: 0 };
  const start = Math.max(0, Math.min(win.start, sourceLen));
  const end = Math.max(start, Math.min(win.end, sourceLen));
  return { start, end };
}
