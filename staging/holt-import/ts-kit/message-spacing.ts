// Stable MessageList vertical rhythm.
// Row pad stacks between neighbors (padB(n) + padT(n+1)). Within an author
// group, middle rows use a tighter pad so clusters read as one unit; alone /
// cluster edges keep the open rhythm.

import type { MessageGroupPos } from "./message-list-model.ts";

/** Open rhythm between unrelated messages (alone / cluster edge). */
export const MESSAGE_ROW_PAD_OPEN = 6;
/** Tighter rhythm inside a same-author group. */
export const MESSAGE_ROW_PAD_TIGHT = 2;
/** Day separator vertical pad (matches `py-2` ≈ 8). */
export const MESSAGE_DAY_PAD_Y = 8;
/** Bubble face vertical padding (py-2). */
export const MESSAGE_BUBBLE_PAD_Y = 8;
/** Approx line advance used by default estimates. */
export const MESSAGE_LINE_PX = 20;
/** Header / name line. */
export const MESSAGE_HEADER_H = 16;

export interface MessageRowPad {
  paddingT: number;
  paddingB: number;
}

/**
 * Per-row vertical padding from group position.
 * alone: open/open · first: open/tight · middle: tight/tight · last: tight/open
 */
export function messageRowPad(group: MessageGroupPos | "system" | "day"): MessageRowPad {
  if (group === "day") {
    return { paddingT: MESSAGE_DAY_PAD_Y, paddingB: MESSAGE_DAY_PAD_Y };
  }
  if (group === "system") {
    return { paddingT: MESSAGE_ROW_PAD_OPEN - 2, paddingB: MESSAGE_ROW_PAD_OPEN - 2 };
  }
  switch (group) {
    case "first":
      return { paddingT: MESSAGE_ROW_PAD_OPEN, paddingB: MESSAGE_ROW_PAD_TIGHT };
    case "middle":
      return { paddingT: MESSAGE_ROW_PAD_TIGHT, paddingB: MESSAGE_ROW_PAD_TIGHT };
    case "last":
      return { paddingT: MESSAGE_ROW_PAD_TIGHT, paddingB: MESSAGE_ROW_PAD_OPEN };
    default:
      return { paddingT: MESSAGE_ROW_PAD_OPEN, paddingB: MESSAGE_ROW_PAD_OPEN };
  }
}

/** Gap between two consecutive message rows (sum of facing pads). */
export function messageInterItemGap(
  upper: MessageGroupPos | "system" | "day",
  lower: MessageGroupPos | "system" | "day",
): number {
  return messageRowPad(upper).paddingB + messageRowPad(lower).paddingT;
}
