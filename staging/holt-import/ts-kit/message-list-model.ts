// MessageList enrich + types. Pure data: group consecutive authors, optional
// day-separator rows. UI lives in message-list-model.tsx / message-item.tsx.
//
// Grouping (stream-inspired defaults):
// - Same authorId, consecutive, both groupable (not system/notice).
// - Optional maxGroupGapMs splits when the gap exceeds the cutoff.
// - Calendar-day change always splits (and may insert a day row).
// - Attachments or reactions on a message force it alone and break cluster
//   with neighbors (stream treats any attachment as single).

import type { MessagePart } from "./message-parts.ts";

export type MessageListPreset = "bubble" | "traditional";

/** Cluster position inside a same-author run. */
export type MessageGroupPos = "alone" | "first" | "middle" | "last";

export interface MessageReaction {
  emoji: string;
  count: number;
  mine?: boolean | undefined;
}

export interface MessageAttachment {
  id?: string | undefined;
  kind?: string | undefined;
  name?: string | undefined;
  url?: string | undefined;
  mime?: string | undefined;
}

export interface MessageLinkPreview {
  url: string;
  title?: string | undefined;
  description?: string | undefined;
  imageUrl?: string | undefined;
}

export interface MessageListItem {
  id: string;
  authorId: string;
  /**
   * Legacy / copy / height-estimate body. When `parts` is set, rendering uses
   * parts (`effectiveParts`); keep `text` mirrored from primary text part(s).
   */
  text: string;
  /** Structured body. When present (including `[]`), wins over shimming `text`. */
  parts?: readonly MessagePart[] | undefined;
  /** Epoch ms. */
  at: number;
  state?: "idle" | "streaming" | "failed" | undefined;
  kind?: "text" | "system" | "notice" | "handoff" | undefined;
  reply?: string | undefined;
  tags?: readonly string[] | undefined;
  reactions?: readonly MessageReaction[] | undefined;
  attachments?: readonly MessageAttachment[] | undefined;
  linkPreview?: MessageLinkPreview | undefined;
}

export type MessageListRow =
  | { type: "day"; id: string; at: number }
  | {
      type: "message";
      id: string;
      item: MessageListItem;
      group: MessageGroupPos;
      /** First in group (or alone): show avatar / name chrome. */
      showLeading: boolean;
      showHeader: boolean;
    };

export interface EnrichMessageListOptions {
  /** Default true. When false every message is `alone`. */
  groupByAuthor?: boolean | undefined;
  /** Split a run when consecutive timestamps differ by more than this (ms). */
  maxGroupGapMs?: number | undefined;
  /** Insert `{ type: "day" }` rows before the first message of each calendar day. */
  daySeparators?: boolean | undefined;
  /**
   * Day bucket key. Default: local Y-M-D. Tests may pass UTC or a stub.
   * Returning the same key keeps messages on one day.
   */
  dayKey?: ((at: number) => string) | undefined;
}

/** Local calendar day key `YYYY-M-D` (no zero-pad; stable for equality). */
export function defaultDayKey(at: number): string {
  const d = new Date(at);
  return `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`;
}

function isSystemItem(item: MessageListItem): boolean {
  return item.authorId === "system" || item.kind === "system" || item.kind === "notice";
}

/** Stream-inspired: attachments or reactions refuse clustering. */
function breaksCluster(item: MessageListItem): boolean {
  if (isSystemItem(item)) return true;
  if (item.attachments !== undefined && item.attachments.length > 0) return true;
  if (item.reactions !== undefined && item.reactions.length > 0) return true;
  return false;
}

function canGroupPair(
  a: MessageListItem,
  b: MessageListItem,
  opts: {
    groupByAuthor: boolean;
    maxGroupGapMs: number | undefined;
    dayKeyOf: (at: number) => string;
  },
): boolean {
  if (!opts.groupByAuthor) return false;
  if (breaksCluster(a) || breaksCluster(b)) return false;
  if (a.authorId !== b.authorId) return false;
  if (opts.dayKeyOf(a.at) !== opts.dayKeyOf(b.at)) return false;
  if (opts.maxGroupGapMs !== undefined) {
    if (Math.abs(b.at - a.at) > opts.maxGroupGapMs) return false;
  }
  return true;
}

function groupPos(hasPrev: boolean, hasNext: boolean): MessageGroupPos {
  if (!hasPrev && !hasNext) return "alone";
  if (!hasPrev && hasNext) return "first";
  if (hasPrev && hasNext) return "middle";
  return "last";
}

/**
 * Turn a flat message list into List rows: optional day separators plus
 * per-message group metadata. Input order is kept (oldest → newest assumed).
 */
export function enrichMessageList(
  messages: readonly MessageListItem[],
  options: EnrichMessageListOptions = {},
): MessageListRow[] {
  const groupByAuthor = options.groupByAuthor !== false;
  const maxGroupGapMs = options.maxGroupGapMs;
  const daySeparators = options.daySeparators === true;
  const dayKeyOf = options.dayKey ?? defaultDayKey;

  const pairOpts = { groupByAuthor, maxGroupGapMs, dayKeyOf };
  const rows: MessageListRow[] = [];
  let lastDay: string | undefined;

  for (let i = 0; i < messages.length; i++) {
    const item = messages[i]!;
    const key = dayKeyOf(item.at);
    if (daySeparators && key !== lastDay) {
      rows.push({ type: "day", id: `day:${key}`, at: item.at });
      lastDay = key;
    }

    const prev = i > 0 ? messages[i - 1] : undefined;
    const next = i + 1 < messages.length ? messages[i + 1] : undefined;
    const withPrev = prev !== undefined && canGroupPair(prev, item, pairOpts);
    const withNext = next !== undefined && canGroupPair(item, next, pairOpts);
    const group = groupPos(withPrev, withNext);
    // Leading/header on the start of a cluster (alone or first).
    const showLeading = !withPrev;
    const showHeader = !withPrev;

    rows.push({
      type: "message",
      id: item.id,
      item,
      group,
      showLeading,
      showHeader,
    });
  }

  return rows;
}

/**
 * Stagger indices for newly entering message rows (opacity enter).
 * Rows are oldest→newest in `rows`. **Newest** of the capped window get
 * index 0 (appear first / no delay); older get 1, 2, … so stick-to-bottom
 * chats commit what is on screen immediately and cascade upward. Unseen
 * older than `max` share index 0 (no extra delay).
 */
export function messageEnterStaggerById(
  rows: readonly MessageListRow[],
  seen: ReadonlySet<string>,
  max: number = 8,
): Map<string, number> {
  const unseen: string[] = [];
  for (const row of rows) {
    if (row.type !== "message") continue;
    if (seen.has(row.id)) continue;
    unseen.push(row.id);
  }
  const map = new Map<string, number>();
  if (unseen.length === 0) return map;
  const cap = Math.max(0, Math.floor(max));
  const start = cap <= 0 ? unseen.length : Math.max(0, unseen.length - cap);
  const last = unseen.length - 1;
  for (let i = 0; i < unseen.length; i++) {
    const id = unseen[i]!;
    if (i < start) {
      map.set(id, 0);
    } else {
      // newest (last) → 0; next older → 1; …
      map.set(id, last - i);
    }
  }
  return map;
}
