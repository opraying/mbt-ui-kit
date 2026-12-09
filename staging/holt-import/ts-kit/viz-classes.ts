// Closed class literals for data visualisation in tool panes: metric cards,
// bar charts, meters, waterfall bars, and the code view. Theme tokens only
// (see tool-classes.ts), so light / dark and family switches repaint.

import type { CodeTone, ToolTone } from "./tool-classes.ts";

export type SeriesTone = "accent" | "success" | "warning" | "danger" | "info" | "muted";

const CARD =
  "flex-col gap-1 px-3 py-2 rounded-[8] corner-continuous bg-surface min-w-0 overflow-hidden";
const CARD_FLEX =
  "flex-1 flex-col gap-1 px-3 py-2 rounded-[8] corner-continuous bg-surface min-w-0 overflow-hidden";
// Pressable cards: hover tint; the selected one takes the selection fill.
const CARD_PRESS =
  "flex-col gap-1 px-3 py-2 rounded-[8] corner-continuous bg-surface hover:bg-hover min-w-0 overflow-hidden";
const CARD_FLEX_PRESS =
  "flex-1 flex-col gap-1 px-3 py-2 rounded-[8] corner-continuous bg-surface hover:bg-hover min-w-0 overflow-hidden";
const CARD_ON =
  "flex-col gap-1 px-3 py-2 rounded-[8] corner-continuous bg-selection min-w-0 overflow-hidden";
const CARD_FLEX_ON =
  "flex-1 flex-col gap-1 px-3 py-2 rounded-[8] corner-continuous bg-selection min-w-0 overflow-hidden";
const CARD_HEAD = "w-full flex-row items-center gap-2 min-w-0";
const CARD_LABEL = "flex-1 text-xs text-muted truncate";
const CARD_VALUE = {
  label: "text-base font-bold text-label",
  muted: "text-base font-bold text-muted",
  accent: "text-base font-bold text-accent",
  warning: "text-base font-bold text-warning",
  danger: "text-base font-bold text-danger",
  success: "text-base font-bold text-success",
  info: "text-base font-bold text-info",
} as const satisfies Record<ToolTone, string>;
const CARD_DETAIL = "text-xs text-muted truncate";
const CARD_ROW = "w-full flex-row gap-2 min-w-0";

const CHART =
  "w-full flex-row items-end gap-[2] px-1 py-1 rounded-[6] corner-continuous bg-canvas overflow-hidden";
const CHART_SLOT = "flex-1 h-full flex-col justify-end min-w-0";
const CHART_BAR = {
  accent: "w-full rounded-[2] bg-accent",
  success: "w-full rounded-[2] bg-success",
  warning: "w-full rounded-[2] bg-warning",
  danger: "w-full rounded-[2] bg-danger",
  info: "w-full rounded-[2] bg-info",
  muted: "w-full rounded-[2] bg-muted",
} as const satisfies Record<SeriesTone, string>;
const CHART_FRAME = "w-full flex-col gap-1";
const CHART_AXIS = "w-full flex-row items-center justify-between";
const CHART_AXIS_TEXT = "text-xs text-muted";

const METER_TRACK = "h-[6] flex-1 flex-row rounded-full overflow-hidden bg-canvas";
const METER_FILL = {
  accent: "h-full rounded-full bg-accent",
  success: "h-full rounded-full bg-success",
  warning: "h-full rounded-full bg-warning",
  danger: "h-full rounded-full bg-danger",
  info: "h-full rounded-full bg-info",
  muted: "h-full rounded-full bg-muted",
} as const satisfies Record<SeriesTone, string>;
const METER_REST = "h-full";
const METER_ROW = "w-full h-[22] flex-row items-center gap-2 min-w-0";
const METER_LABEL = "w-[76] shrink-0 text-xs text-label truncate";
const METER_VALUE = "w-[64] shrink-0 text-xs font-mono text-muted text-right";

const TIMELINE = "flex-1 h-full flex-row items-center min-w-0 overflow-hidden";
const TIMELINE_GAP = "h-full";
const TIMELINE_BAR = {
  accent: "h-[8] min-w-[2] rounded-[2] bg-accent",
  success: "h-[8] min-w-[2] rounded-[2] bg-success",
  warning: "h-[8] min-w-[2] rounded-[2] bg-warning",
  danger: "h-[8] min-w-[2] rounded-[2] bg-danger",
  info: "h-[8] min-w-[2] rounded-[2] bg-info",
  muted: "h-[8] min-w-[2] rounded-[2] bg-muted",
} as const satisfies Record<SeriesTone, string>;

const CODE_ROW = {
  plain: "w-full h-full flex-row items-center bg-surface",
  current: "w-full h-full flex-row items-center bg-warning-bg",
  selected: "w-full h-full flex-row items-center bg-selection",
} as const;
const CODE_GUTTER = {
  off: "h-full shrink-0 flex-row items-center justify-end pr-2 hover:bg-hover",
  on: "h-full shrink-0 flex-row items-center justify-end pr-2 rounded-r-[4] bg-accent",
  condition: "h-full shrink-0 flex-row items-center justify-end pr-2 rounded-r-[4] bg-warning",
  log: "h-full shrink-0 flex-row items-center justify-end pr-2 rounded-r-[4] bg-info",
} as const;
const CODE_LINE_NO = {
  off: "text-xs font-mono text-muted",
  on: "text-xs font-mono font-bold text-on-accent",
  current: "text-xs font-mono font-bold text-label",
} as const;
const CODE_TEXT_CELL = "flex-1 h-full flex-row items-center pl-2 min-w-0 overflow-hidden";
const CODE_TOKEN = {
  plain: "shrink-0 text-xs font-mono text-label",
  string: "shrink-0 text-xs font-mono text-code-string",
  number: "shrink-0 text-xs font-mono text-code-number",
  key: "shrink-0 text-xs font-mono text-code-key",
  literal: "shrink-0 text-xs font-mono text-code-literal",
  tag: "shrink-0 text-xs font-mono text-code-tag",
  attr: "shrink-0 text-xs font-mono text-code-attr",
  muted: "shrink-0 text-xs font-mono text-muted",
} as const satisfies Record<CodeTone, string>;

export function cardClass(flex: boolean, state: "static" | "press" | "on" = "static"): string {
  if (state === "on") return flex ? CARD_FLEX_ON : CARD_ON;
  if (state === "press") return flex ? CARD_FLEX_PRESS : CARD_PRESS;
  return flex ? CARD_FLEX : CARD;
}
export function cardHeadClass(): string {
  return CARD_HEAD;
}
export function cardLabelClass(): string {
  return CARD_LABEL;
}
export function cardValueClass(tone: ToolTone): string {
  return CARD_VALUE[tone];
}
export function cardDetailClass(): string {
  return CARD_DETAIL;
}
export function cardRowClass(): string {
  return CARD_ROW;
}
export function chartClass(): string {
  return CHART;
}
export function chartFrameClass(): string {
  return CHART_FRAME;
}
export function chartSlotClass(): string {
  return CHART_SLOT;
}
export function chartBarClass(tone: SeriesTone): string {
  return CHART_BAR[tone];
}
export function chartAxisClass(): string {
  return CHART_AXIS;
}
export function chartAxisTextClass(): string {
  return CHART_AXIS_TEXT;
}
export function meterTrackClass(): string {
  return METER_TRACK;
}
export function meterFillClass(tone: SeriesTone): string {
  return METER_FILL[tone];
}
export function meterRestClass(): string {
  return METER_REST;
}
export function meterRowClass(): string {
  return METER_ROW;
}
export function meterLabelClass(): string {
  return METER_LABEL;
}
export function meterValueClass(): string {
  return METER_VALUE;
}
export function timelineClass(): string {
  return TIMELINE;
}
export function timelineGapClass(): string {
  return TIMELINE_GAP;
}
export function timelineBarClass(tone: SeriesTone): string {
  return TIMELINE_BAR[tone];
}
export type CodeRowFace = keyof typeof CODE_ROW;
export function codeRowClass(face: CodeRowFace): string {
  return CODE_ROW[face];
}
/** A gutter cell: no breakpoint, a breakpoint, a conditional one, a logpoint. */
export function codeGutterClass(on: boolean | "condition" | "log"): string {
  if (on === "condition" || on === "log") return CODE_GUTTER[on];
  return on ? CODE_GUTTER.on : CODE_GUTTER.off;
}
export function codeLineNoClass(state: "off" | "on" | "current"): string {
  return CODE_LINE_NO[state];
}
export function codeTextCellClass(): string {
  return CODE_TEXT_CELL;
}
export function codeTokenClass(tone: CodeTone): string {
  return CODE_TOKEN[tone];
}

function leaves(value: unknown): string[] {
  if (typeof value === "string") return [value];
  if (value && typeof value === "object") return Object.values(value).flatMap(leaves);
  return [];
}

/** Every literal above, for the compile test and the class harvest. */
export function vizClassLiterals(): readonly string[] {
  return [
    CARD,
    CARD_FLEX,
    CARD_PRESS,
    CARD_FLEX_PRESS,
    CARD_ON,
    CARD_FLEX_ON,
    CARD_HEAD,
    CARD_LABEL,
    ...leaves(CARD_VALUE),
    CARD_DETAIL,
    CARD_ROW,
    CHART,
    CHART_SLOT,
    CHART_FRAME,
    ...leaves(CHART_BAR),
    CHART_AXIS,
    CHART_AXIS_TEXT,
    METER_TRACK,
    ...leaves(METER_FILL),
    METER_REST,
    METER_ROW,
    METER_LABEL,
    METER_VALUE,
    TIMELINE,
    TIMELINE_GAP,
    ...leaves(TIMELINE_BAR),
    ...leaves(CODE_ROW),
    ...leaves(CODE_GUTTER),
    ...leaves(CODE_LINE_NO),
    CODE_TEXT_CELL,
    ...leaves(CODE_TOKEN),
  ];
}
