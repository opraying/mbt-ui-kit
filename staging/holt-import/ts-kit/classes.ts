// Closed class literals for the Solid UI kit. Every face that carries
// hover/focus/active is a complete string so the style table keeps those
// prefixes. Callers do not concatenate onto these strings.
//
// Select faces resolve through `recipe(part)` so packs (`default` / `cartoon`)
// can replace geometry without touching Select behavior.

import { recipe } from "@holt/core/theme/recipes";
import "./recipes-boot.ts";

export type ButtonVariant = "primary" | "secondary" | "ghost" | "danger" | "outline";
export type ButtonSize = "sm" | "md" | "lg";
export type BadgeVariant = "neutral" | "accent" | "danger" | "info" | "success" | "warning";
export type LabelTone = "label" | "muted" | "danger";
export type LabelSize = "xs" | "sm" | "base";
export type SeparatorOrientation = "horizontal" | "vertical";
export type AvatarTone =
  | "indigo"
  | "blue"
  | "teal"
  | "green"
  | "orange"
  | "pink"
  | "purple"
  | "red";
export type AvatarSize = "sm" | "md" | "lg";
export type SkeletonKind = "text" | "block" | "circle";
export type FieldLines = "single" | "multi";
export type MarkdownTone = "plain" | "inverse";
export type MarkdownSpan = "plain" | "bold" | "em" | "code" | "link";
export type MessageRole = "user" | "assistant" | "system";

const SLIDER_ROW = "flex-row items-center gap-2";
const SLIDER_TRACK_FILL = "absolute left-0 right-0 h-[4] rounded-full bg-line";
const SLIDER_TRACK_VALUE = "absolute left-0 h-[4] rounded-full bg-accent";
const SLIDER_THUMB = "absolute w-[20] h-[20] rounded-full bg-white border-line shadow-sm";

const MARKDOWN_COLUMN = "w-full min-w-0 flex-col gap-2";
const MARKDOWN_ROW = "w-full flex-row flex-wrap";
const MARKDOWN_HEADING = {
  plain: {
    h1: "w-full text-2xl font-bold text-label",
    h2: "w-full text-xl font-bold text-label",
    h3: "w-full text-lg font-bold text-label",
  },
  inverse: {
    h1: "w-full text-2xl font-bold text-on-accent",
    h2: "w-full text-xl font-bold text-on-accent",
    h3: "w-full text-lg font-bold text-on-accent",
  },
} as const;
const MARKDOWN_SPAN = {
  plain: {
    plain: "max-w-full text-sm leading-snug text-label",
    bold: "max-w-full text-sm leading-snug font-bold text-label",
    em: "max-w-full text-sm leading-snug text-label",
    code: "max-w-full text-sm leading-snug font-mono text-label",
    link: "max-w-full text-sm leading-snug text-label underline",
  },
  inverse: {
    plain: "max-w-full text-sm leading-snug text-on-accent",
    bold: "max-w-full text-sm leading-snug font-bold text-on-accent",
    em: "max-w-full text-sm leading-snug text-on-accent",
    code: "max-w-full text-sm leading-snug font-mono text-on-accent",
    link: "max-w-full text-sm leading-snug text-on-accent underline",
  },
} as const;
const MARKDOWN_CODE = {
  plain: "w-full rounded-[8] bg-surface overflow-hidden",
  inverse: "w-full rounded-[8] bg-canvas overflow-hidden",
} as const;
const MARKDOWN_CODE_SCROLL = "w-full";
const MARKDOWN_CODE_BODY = "flex-col px-2 py-2";
const MARKDOWN_CODE_TEXT = {
  plain: "text-sm font-mono text-label whitespace-pre",
  inverse: "text-sm font-mono text-on-accent whitespace-pre",
} as const;
const MARKDOWN_CODE_HEADER =
  "w-full h-[28] flex-row items-center justify-between px-2 bg-transparent";
const MARKDOWN_CODE_LANG = {
  plain: "text-xs text-muted",
  inverse: "text-xs text-on-accent",
} as const;
const MARKDOWN_CODE_COPY = {
  idle: "h-[22] px-2 flex-row items-center rounded-[6] bg-transparent hover:bg-canvas focus-visible:ring-2 focus-visible:ring-accent active:bg-canvas",
  done: "h-[22] px-2 flex-row items-center rounded-[6] bg-transparent",
} as const;
const MARKDOWN_CODE_COPY_TEXT = {
  idle: "text-xs text-muted",
  done: "text-xs text-accent",
} as const;
const MARKDOWN_QUOTE = "w-full border-l border-line pl-2";
const MARKDOWN_CALLOUT = {
  NOTE: "w-full flex-col gap-1 rounded-[8] border border-line bg-surface/30 p-2",
  TIP: "w-full flex-col gap-1 rounded-[8] border border-accent bg-accent/10 p-2",
  IMPORTANT: "w-full flex-col gap-1 rounded-[8] border border-accent bg-accent/10 p-2",
  WARNING: "w-full flex-col gap-1 rounded-[8] border border-danger bg-danger/10 p-2",
  CAUTION: "w-full flex-col gap-1 rounded-[8] border border-danger bg-danger/10 p-2",
} as const;
const MARKDOWN_CALLOUT_BADGE = {
  NOTE: "text-xs font-bold text-muted",
  TIP: "text-xs font-bold text-accent",
  IMPORTANT: "text-xs font-bold text-accent",
  WARNING: "text-xs font-bold text-danger",
  CAUTION: "text-xs font-bold text-danger",
} as const;
const MARKDOWN_ITEM = {
  0: "w-full flex-row gap-2",
  1: "w-full flex-row gap-2 pl-4",
} as const;
const MARKDOWN_MARKER = {
  plain: "text-sm text-muted",
  inverse: "text-sm text-on-accent",
} as const;
const MARKDOWN_TABLE_SCROLL = "w-full";
const MARKDOWN_TABLE = "flex-col border border-line rounded-[8] overflow-hidden";
const MARKDOWN_TABLE_ROW = {
  body: "flex-row border-b border-line",
  header: "flex-row border-b border-line bg-surface",
  zebra: "flex-row border-b border-line bg-canvas",
} as const;
const MARKDOWN_TABLE_CELL = {
  body: "px-2 py-1 flex-row items-center",
  header: "px-2 py-1 flex-row items-center",
} as const;
const MARKDOWN_DETAILS = "w-full flex-col gap-1 rounded-[8] border border-line p-2";
const MARKDOWN_DETAILS_SUMMARY =
  "w-full flex-row items-center gap-2 hover:bg-surface focus-visible:ring-2 focus-visible:ring-accent active:bg-surface rounded-[6] px-1 py-1";
const MARKDOWN_MATH = "w-full flex-row items-center px-2 py-1 rounded-[6] bg-surface";
const MARKDOWN_MATH_TEXT = {
  plain: "text-sm font-mono text-label",
  inverse: "text-sm font-mono text-on-accent",
} as const;

const MESSAGE_ROW = {
  user: "w-full flex-row justify-end",
  assistant: "w-full flex-row justify-start",
  system: "w-full flex-row justify-center",
} as const;
const MESSAGE_BUBBLE = {
  user: "w-full max-w-[480] rounded-[12] corner-continuous bg-accent px-3 py-2",
  assistant: "w-full max-w-[480] rounded-[12] corner-continuous bg-surface px-3 py-2",
  failed:
    "w-full max-w-[480] rounded-[12] corner-continuous bg-surface border border-danger px-3 py-2",
} as const;
const MESSAGE_SYSTEM = "w-full text-xs text-muted text-center";

// MessageList bubble faces — iMessage production chrome.
// Sent = accent blue; received = bubble gray (not surface/card).
// Large radius 18, cluster tail 5 (SoftRaster has no literal tails).
// Each entry is a FULL class literal (no runtime concat) so the Tailwind
// subset compiler can see it.
const MESSAGE_LIST_BUBBLE = {
  outgoing: {
    alone:
      "w-full corner-continuous bg-accent px-[14] py-[8] rounded-tl-[18] rounded-tr-[18] rounded-bl-[18] rounded-br-[18]",
    first:
      "w-full corner-continuous bg-accent px-[14] py-[8] rounded-tl-[18] rounded-tr-[18] rounded-bl-[18] rounded-br-[5]",
    middle:
      "w-full corner-continuous bg-accent px-[14] py-[8] rounded-tl-[18] rounded-tr-[5] rounded-bl-[18] rounded-br-[5]",
    last: "w-full corner-continuous bg-accent px-[14] py-[8] rounded-tl-[18] rounded-tr-[5] rounded-bl-[18] rounded-br-[18]",
  },
  incoming: {
    alone:
      "w-full corner-continuous bg-bubble px-[14] py-[8] rounded-tl-[18] rounded-tr-[18] rounded-bl-[18] rounded-br-[18]",
    first:
      "w-full corner-continuous bg-bubble px-[14] py-[8] rounded-tl-[18] rounded-tr-[18] rounded-bl-[5] rounded-br-[18]",
    middle:
      "w-full corner-continuous bg-bubble px-[14] py-[8] rounded-tl-[5] rounded-tr-[18] rounded-bl-[5] rounded-br-[18]",
    last: "w-full corner-continuous bg-bubble px-[14] py-[8] rounded-tl-[5] rounded-tr-[18] rounded-bl-[18] rounded-br-[18]",
  },
  failed: {
    alone:
      "w-full corner-continuous bg-bubble border border-danger px-[14] py-[8] rounded-tl-[18] rounded-tr-[18] rounded-bl-[18] rounded-br-[18]",
    first:
      "w-full corner-continuous bg-bubble border border-danger px-[14] py-[8] rounded-tl-[18] rounded-tr-[18] rounded-bl-[5] rounded-br-[18]",
    middle:
      "w-full corner-continuous bg-bubble border border-danger px-[14] py-[8] rounded-tl-[5] rounded-tr-[18] rounded-bl-[5] rounded-br-[18]",
    last: "w-full corner-continuous bg-bubble border border-danger px-[14] py-[8] rounded-tl-[5] rounded-tr-[18] rounded-bl-[18] rounded-br-[18]",
  },
} as const;

const MESSAGE_LIST_TRADITIONAL_BODY =
  "w-full min-w-0 flex-col items-start bg-transparent px-1 py-1";

const MESSAGE_LIST_ROW = {
  bubbleOutgoing: "w-full min-w-0 flex-row items-end justify-end",
  bubbleIncoming: "w-full min-w-0 flex-row items-end justify-start",
  traditional: "w-full min-w-0 flex-row items-start justify-start",
  system: "w-full flex-row items-center justify-center",
} as const;

const MESSAGE_LIST_DAY = "w-full flex-row items-center justify-center";
const MESSAGE_LIST_DAY_TEXT = "text-xs text-muted text-center";
const MESSAGE_LIST_META = "text-xs text-muted";
const MESSAGE_LIST_META_ON_ACCENT = "text-xs text-on-accent";

/** Prefer recipe packs; `disabled` / pressScale are host-driven (`disabled:` on the face). */
export function buttonClass(
  variant: ButtonVariant,
  size: ButtonSize,
  disabled: boolean,
  pressScale = false,
): string {
  void disabled;
  void pressScale;
  return recipe(`button.root.${variant}.${size}`);
}

export function buttonTextClass(variant: ButtonVariant, size: ButtonSize = "md"): string {
  return recipe(size === "lg" ? `button.label.${variant}.lg` : `button.label.${variant}`);
}

export function badgeClass(variant: BadgeVariant): string {
  return recipe(`badge.root.${variant}`);
}

export function badgeTextClass(variant: BadgeVariant): string {
  return recipe(`badge.label.${variant}`);
}

export function labelClass(tone: LabelTone, size: LabelSize, bold: boolean): string {
  return recipe(`label.${bold ? "bold" : "regular"}.${tone}.${size}`);
}

export function separatorClass(orientation: SeparatorOrientation): string {
  return recipe(orientation === "vertical" ? "separator.vertical" : "separator.root");
}

export function kbdClass(): string {
  return recipe("kbd.root");
}

export function kbdTextClass(): string {
  return recipe("kbd.label");
}

export function avatarClass(size: AvatarSize, tone: AvatarTone | "plain"): string {
  return recipe(`avatar.root.${size}.${tone}`);
}

export function avatarTextClass(): string {
  return recipe("avatar.initials");
}

/** Host `checked` / `disabled` drive `checked:` / `disabled:` on the track face. */
export function switchClass(_on?: boolean, _disabled?: boolean): string {
  return recipe("switch.track");
}

export function switchThumbClass(): string {
  return recipe("switch.thumb");
}

export function switchRowClass(): string {
  return recipe("switch.root");
}

export function sliderRowClass(): string {
  return SLIDER_ROW;
}

export function sliderTrackClass(_disabled?: boolean): string {
  return recipe("slider.root");
}

export function sliderTrackFillClass(): string {
  return SLIDER_TRACK_FILL;
}

export function sliderTrackValueClass(): string {
  return SLIDER_TRACK_VALUE;
}

export function sliderThumbClass(): string {
  return SLIDER_THUMB;
}

export function tabTrackClass(): string {
  return recipe("tabs.track");
}

export function tabClass(_selected?: boolean, _disabled?: boolean): string {
  return recipe("tab.root");
}

export function tabTextClass(_selected?: boolean): string {
  return recipe("tab.label");
}

export function skeletonClass(kind: SkeletonKind): string {
  return recipe(`skeleton.${kind}`);
}

export function fieldColumnClass(): string {
  return recipe("field.column");
}

export function fieldClass(lines: FieldLines): string {
  return recipe(lines === "multi" ? "field.multi" : "field.single");
}

export function fieldTextClass(): string {
  return recipe("label.regular.label.sm");
}

export function fieldPlaceholderClass(): string {
  return recipe("label.regular.muted.sm");
}

export function menuAnchorClass(): string {
  return recipe("menu.anchor");
}

export function menuPanelClass(): string {
  return recipe("menu.panel");
}

export function menuItemClass(_disabled?: boolean): string {
  return recipe("menu.item");
}

export function menuItemTextClass(): string {
  return recipe("menu.itemLabel");
}

export function optionItemClass(): string {
  return recipe("select.option");
}

export function optionItemTextClass(selected = false): string {
  return recipe(selected ? "select.optionTextSelected" : "select.optionText");
}

export function selectTriggerClass(): string {
  return recipe("select.trigger");
}

export function selectTriggerTextClass(placeholder: boolean): string {
  return recipe(placeholder ? "select.triggerTextPlaceholder" : "select.triggerText");
}

export function selectPanelClass(): string {
  return recipe("select.panel");
}

export function comboboxPanelClass(): string {
  return recipe("combobox.panel");
}

export function comboboxFieldClass(): string {
  return recipe("combobox.field");
}

export function comboboxListClass(): string {
  return recipe("combobox.list");
}

export type ToastRegionFace =
  | "top"
  | "bottom"
  | "top-start"
  | "top-end"
  | "bottom-start"
  | "bottom-end";

export function toastRegionClass(placement: ToastRegionFace = "bottom"): string {
  return recipe(`toast.region.${placement}`);
}

export function toastFaceClass(): string {
  return recipe("toast.root");
}

export function toastTitleClass(): string {
  return recipe("toast.title");
}

export function toastBodyClass(): string {
  return recipe("toast.body");
}

export function popoverPanelClass(): string {
  return recipe("popover.panel");
}

export function tooltipPanelClass(): string {
  return recipe("tooltip.panel");
}

export function tooltipTextClass(): string {
  return recipe("tooltip.label");
}

export function markdownColumnClass(): string {
  return MARKDOWN_COLUMN;
}

export function markdownRowClass(): string {
  return MARKDOWN_ROW;
}

export function markdownHeadingClass(tone: MarkdownTone, level: "h1" | "h2" | "h3"): string {
  return MARKDOWN_HEADING[tone][level];
}

export function markdownSpanClass(tone: MarkdownTone, style: MarkdownSpan): string {
  return MARKDOWN_SPAN[tone][style];
}

export function markdownCodeClass(tone: MarkdownTone): string {
  return MARKDOWN_CODE[tone];
}

export function markdownCodeScrollClass(): string {
  return MARKDOWN_CODE_SCROLL;
}

export function markdownCodeBodyClass(): string {
  return MARKDOWN_CODE_BODY;
}

export function markdownCodeTextClass(tone: MarkdownTone): string {
  return MARKDOWN_CODE_TEXT[tone];
}

export function markdownCodeHeaderClass(): string {
  return MARKDOWN_CODE_HEADER;
}

export function markdownCodeLangClass(tone: MarkdownTone): string {
  return MARKDOWN_CODE_LANG[tone];
}

export function markdownCodeCopyClass(done: boolean): string {
  return MARKDOWN_CODE_COPY[done ? "done" : "idle"];
}

export function markdownCodeCopyTextClass(done: boolean): string {
  return MARKDOWN_CODE_COPY_TEXT[done ? "done" : "idle"];
}

export function markdownQuoteClass(): string {
  return MARKDOWN_QUOTE;
}

export type MarkdownCallout = "NOTE" | "TIP" | "IMPORTANT" | "WARNING" | "CAUTION";

export function markdownCalloutClass(kind: MarkdownCallout): string {
  return MARKDOWN_CALLOUT[kind];
}

export function markdownCalloutBadgeClass(kind: MarkdownCallout): string {
  return MARKDOWN_CALLOUT_BADGE[kind];
}

export function markdownItemClass(depth: 0 | 1): string {
  return MARKDOWN_ITEM[depth];
}

export function markdownMarkerClass(tone: MarkdownTone): string {
  return MARKDOWN_MARKER[tone];
}

export function markdownTableScrollClass(): string {
  return MARKDOWN_TABLE_SCROLL;
}

export function markdownTableClass(): string {
  return MARKDOWN_TABLE;
}

export function markdownTableRowClass(face: "body" | "header" | "zebra"): string {
  return MARKDOWN_TABLE_ROW[face];
}

export function markdownTableCellClass(header: boolean): string {
  return MARKDOWN_TABLE_CELL[header ? "header" : "body"];
}

export function markdownDetailsClass(): string {
  return MARKDOWN_DETAILS;
}

export function markdownDetailsSummaryClass(): string {
  return MARKDOWN_DETAILS_SUMMARY;
}

export function markdownMathClass(): string {
  return MARKDOWN_MATH;
}

export function markdownMathTextClass(tone: MarkdownTone): string {
  return MARKDOWN_MATH_TEXT[tone];
}

export function messageRowClass(role: MessageRole): string {
  return MESSAGE_ROW[role];
}

export function messageBubbleClass(role: "user" | "assistant", failed: boolean): string {
  if (failed && role === "assistant") return MESSAGE_BUBBLE.failed;
  return MESSAGE_BUBBLE[role];
}

export function messageSystemClass(): string {
  return MESSAGE_SYSTEM;
}

export type MessageListSide = "outgoing" | "incoming";
export type MessageListGroupPos = "alone" | "first" | "middle" | "last";

/** Bubble face for MessageList (`preset: "bubble"`). Keeps legacy `messageBubbleClass` unchanged. */
export function messageListBubbleClass(
  side: MessageListSide,
  group: MessageListGroupPos,
  failed = false,
): string {
  if (failed && side === "incoming") return MESSAGE_LIST_BUBBLE.failed[group];
  return MESSAGE_LIST_BUBBLE[side][group];
}

/** Flatter body for `preset: "traditional"` (Slack-like). */
export function messageListTraditionalBodyClass(): string {
  return MESSAGE_LIST_TRADITIONAL_BODY;
}

export function messageListRowClass(
  preset: "bubble" | "traditional",
  side: MessageListSide | "system",
): string {
  if (side === "system") return MESSAGE_LIST_ROW.system;
  if (preset === "traditional") return MESSAGE_LIST_ROW.traditional;
  return side === "outgoing" ? MESSAGE_LIST_ROW.bubbleOutgoing : MESSAGE_LIST_ROW.bubbleIncoming;
}

export function messageListDayClass(): string {
  return MESSAGE_LIST_DAY;
}

export function messageListDayTextClass(): string {
  return MESSAGE_LIST_DAY_TEXT;
}

export function messageListMetaClass(onAccent = false): string {
  return onAccent ? MESSAGE_LIST_META_ON_ACCENT : MESSAGE_LIST_META;
}

export function threadScrollClass(): string {
  return recipe("thread.scroll");
}

export function threadShellClass(): string {
  return recipe("thread.shell");
}

export function threadListClass(): string {
  return recipe("thread.list");
}

export function composerBarClass(): string {
  return recipe("composer.bar");
}

export function composerFieldClass(): string {
  return recipe("composer.field");
}

export function threadListShellClass(): string {
  return recipe("threadList.shell");
}

export function threadListRowClass(selected: boolean, pressScale = false): string {
  if (pressScale) {
    return recipe(selected ? "threadList.row.selectedPressScale" : "threadList.row.idlePressScale");
  }
  return recipe(selected ? "threadList.row.selected" : "threadList.row.idle");
}

export function threadListTitleClass(selected = false): string {
  return recipe(selected ? "threadList.title.selected" : "threadList.title.idle");
}

export function threadListMetaClass(selected = false): string {
  return recipe(selected ? "threadList.meta.selected" : "threadList.meta.idle");
}
