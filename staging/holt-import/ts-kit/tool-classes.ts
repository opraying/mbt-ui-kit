// Closed class literals for the tool kit: dense panes for inspectors,
// DevTools, editors, and dashboards. Colors are `systemTheme` tokens
// (canvas, surface, elevated, hover, selection, line, label, muted, accent,
// warning, danger, success, info, code-*), so a light/dark or family switch
// repaints without per-mode literals. Callers never concatenate onto these.

import { recipe } from "@holt/core/theme/recipes";
import "./recipes-boot.ts";
import { ensureRecipePacksBooted } from "./recipes-boot.ts";

export type ToolTone = "label" | "muted" | "accent" | "warning" | "danger" | "success" | "info";
export type CodeTone = "plain" | "string" | "number" | "key" | "literal" | "tag" | "attr" | "muted";
export type StatusTone = "live" | "idle" | "warning" | "error" | "off";
export type RowState = "plain" | "hover" | "selected";
export type CellAlign = "start" | "end";

const TOOL_FILL = "flex-1 flex-col min-w-0 min-h-0 overflow-hidden";
const TOOL_COLUMN = "w-full flex-col";
const TOOL_ROW = "flex-row items-center gap-2 min-w-0";

const EMPTY_COLUMN = "flex-1 flex-col items-center justify-center gap-1 px-6 py-6";
const EMPTY_TITLE = "text-sm font-bold text-label";
const EMPTY_DETAIL = "text-xs text-muted";
const EMPTY_ACTIONS = "flex-row items-center gap-2 pt-2";

const STATUS_DOT = {
  live: "w-[8] h-[8] shrink-0 rounded-full bg-success",
  idle: "w-[8] h-[8] shrink-0 rounded-full bg-muted",
  warning: "w-[8] h-[8] shrink-0 rounded-full bg-warning",
  error: "w-[8] h-[8] shrink-0 rounded-full bg-danger",
  off: "w-[8] h-[8] shrink-0 rounded-full border-line border-[1]",
} as const;

const TONE_TEXT = {
  label: "text-xs text-label",
  muted: "text-xs text-muted",
  accent: "text-xs text-accent",
  warning: "text-xs text-warning",
  danger: "text-xs text-danger",
  success: "text-xs text-success",
  info: "text-xs text-info",
} as const;

const CODE_TEXT = {
  plain: "text-xs font-mono text-label",
  string: "text-xs font-mono text-code-string",
  number: "text-xs font-mono text-code-number",
  key: "text-xs font-mono text-code-key",
  literal: "text-xs font-mono text-code-literal",
  tag: "text-xs font-mono text-code-tag",
  attr: "text-xs font-mono text-code-attr",
  muted: "text-xs font-mono text-muted",
} as const;

/** One-line variants: cells and tree rows clip instead of wrapping. */
const CODE_CELL = {
  plain: "text-xs font-mono text-label truncate",
  string: "text-xs font-mono text-code-string truncate",
  number: "text-xs font-mono text-code-number truncate",
  key: "text-xs font-mono text-code-key truncate",
  literal: "text-xs font-mono text-code-literal truncate",
  tag: "text-xs font-mono text-code-tag truncate",
  attr: "text-xs font-mono text-code-attr truncate",
  muted: "text-xs font-mono text-muted truncate",
} as const;

const TONE_CELL = {
  label: "text-xs text-label truncate",
  muted: "text-xs text-muted truncate",
  accent: "text-xs text-accent truncate",
  warning: "text-xs text-warning truncate",
  danger: "text-xs text-danger truncate",
  success: "text-xs text-success truncate",
  info: "text-xs text-info truncate",
} as const;

const TABLE_HEAD = "h-[24] shrink-0 flex-row items-center bg-surface";
const TABLE_HEAD_CELL = "h-full flex-row items-center gap-1 px-2 min-w-0 overflow-hidden";
const TABLE_HEAD_CELL_FLEX =
  "flex-1 h-full flex-row items-center gap-1 px-2 min-w-0 overflow-hidden";
const TABLE_HEAD_TEXT = {
  idle: "text-xs text-muted truncate",
  sorted: "text-xs font-bold text-label truncate",
} as const;
const TABLE_GRIP = "w-[6] h-full shrink-0 flex-row justify-center";
const TABLE_GRIP_LINE = "w-[1] h-full bg-line";
const TABLE_CELL = "h-full flex-row items-center px-2 min-w-0 overflow-hidden";
const TABLE_CELL_FLEX = "flex-1 h-full flex-row items-center px-2 min-w-0 overflow-hidden";
const TABLE_CELL_END = "h-full flex-row items-center justify-end px-2 min-w-0 overflow-hidden";

/** Row faces. `stripe` alternates canvas/surface; selection wins. */
const ROW = {
  plain: "w-full h-full flex-row items-center bg-canvas hover:bg-hover",
  stripe: "w-full h-full flex-row items-center bg-surface hover:bg-hover",
  selected: "w-full h-full flex-row items-center bg-selection",
  warning: "w-full h-full flex-row items-center bg-warning-bg hover:bg-hover",
  danger: "w-full h-full flex-row items-center bg-danger-bg hover:bg-hover",
} as const;

const TREE_INDENT = "h-full shrink-0";
const TREE_DISCLOSURE = "w-[16] h-full shrink-0 flex-row items-center justify-center";
const TREE_DISCLOSURE_TEXT = "text-xs font-mono text-muted";

const SPLIT = {
  row: "flex-1 flex-row min-w-0 min-h-0 overflow-hidden",
  column: "flex-1 flex-col min-w-0 min-h-0 overflow-hidden",
} as const;
const SPLIT_PANE = "flex-1 flex-col min-w-0 min-h-0 overflow-hidden";
const SPLIT_FIXED = "shrink-0 flex-col min-w-0 min-h-0 overflow-hidden";
const SPLIT_HANDLE = {
  row: "w-[5] h-full shrink-0 flex-row justify-center",
  column: "h-[5] w-full shrink-0 flex-col justify-center",
} as const;
const SPLIT_LINE = {
  row: { idle: "w-[1] h-full bg-line", hot: "w-[1] h-full bg-accent" },
  column: { idle: "h-[1] w-full bg-line", hot: "h-[1] w-full bg-accent" },
} as const;

const PROPERTY_ROW = "w-full min-h-[22] flex-row items-start gap-3 px-3 py-[3] hover:bg-hover";
const PROPERTY_KEY = "w-[112] shrink-0 text-xs text-muted truncate";
const PROPERTY_VALUE = "flex-1 min-w-0 flex-row items-center";
const SECTION_HEAD =
  "h-[26] w-full shrink-0 flex-row items-center gap-1 px-2 bg-surface hover:bg-hover";
const SECTION_TITLE = "text-xs font-bold text-label";

/** Fills the parent column (tables, trees, panes). */
export function toolFillClass(): string {
  return TOOL_FILL;
}
/** Full-width, non-shrinking column (toolbar + rule). */
export function toolStripClass(): string {
  return recipe("toolbar.strip");
}
/** Full-width stacked rows (detail panes). */
export function toolColumnClass(): string {
  return TOOL_COLUMN;
}
/** Inline row of controls. */
export function toolRowClass(): string {
  return TOOL_ROW;
}
export function toolbarClass(): string {
  return recipe("toolbar.root");
}
export function toolbarTitleClass(): string {
  return recipe("toolbar.title");
}
export function toolbarMetaClass(): string {
  return recipe("toolbar.meta");
}
export function toolbarSpacerClass(): string {
  return recipe("toolbar.spacer");
}
export function ruleClass(): string {
  return recipe("toolbar.rule");
}
export function toolbarDividerClass(): string {
  return recipe("toolbar.divider");
}
export function toolButtonClass(_on?: boolean, _disabled?: boolean): string {
  return recipe("tool.button");
}
export function toolButtonTextClass(_on?: boolean, _disabled?: boolean): string {
  return recipe("tool.buttonLabel");
}
export function segmentTrackClass(): string {
  return recipe("segment.track");
}
export function segmentClass(_on?: boolean): string {
  return recipe("segment.root");
}
export function segmentTextClass(_on?: boolean): string {
  return recipe("segment.label");
}
export function segmentCountClass(): string {
  return recipe("segment.count");
}
export function searchRowClass(): string {
  ensureRecipePacksBooted();
  return recipe("search.row");
}
export function searchFieldClass(): string {
  ensureRecipePacksBooted();
  return recipe("search.field");
}
export function searchCountClass(): string {
  ensureRecipePacksBooted();
  return recipe("search.count");
}
export function emptyColumnClass(): string {
  return EMPTY_COLUMN;
}
export function emptyTitleClass(): string {
  return EMPTY_TITLE;
}
export function emptyDetailClass(): string {
  return EMPTY_DETAIL;
}
export function emptyActionsClass(): string {
  return EMPTY_ACTIONS;
}
export function statusDotClass(tone: StatusTone): string {
  return STATUS_DOT[tone];
}
export function toneTextClass(tone: ToolTone): string {
  return TONE_TEXT[tone];
}
export function toneCellClass(tone: ToolTone): string {
  return TONE_CELL[tone];
}
export function codeTextClass(tone: CodeTone): string {
  return CODE_TEXT[tone];
}
export function codeCellClass(tone: CodeTone): string {
  return CODE_CELL[tone];
}
export function tableHeadClass(): string {
  return TABLE_HEAD;
}
export function tableHeadCellClass(flex: boolean): string {
  return flex ? TABLE_HEAD_CELL_FLEX : TABLE_HEAD_CELL;
}
export function tableHeadTextClass(sorted: boolean): string {
  return sorted ? TABLE_HEAD_TEXT.sorted : TABLE_HEAD_TEXT.idle;
}
export function tableGripClass(): string {
  return TABLE_GRIP;
}
export function tableGripLineClass(): string {
  return TABLE_GRIP_LINE;
}
export function tableCellClass(flex: boolean, align: CellAlign): string {
  if (flex) return TABLE_CELL_FLEX;
  return align === "end" ? TABLE_CELL_END : TABLE_CELL;
}
export type RowFace = keyof typeof ROW;
export function rowClass(face: RowFace): string {
  return ROW[face];
}
export function treeIndentClass(): string {
  return TREE_INDENT;
}
export function treeDisclosureClass(): string {
  return TREE_DISCLOSURE;
}
export function treeDisclosureTextClass(): string {
  return TREE_DISCLOSURE_TEXT;
}
export function splitClass(direction: "row" | "column"): string {
  return SPLIT[direction];
}
export function splitPaneClass(fixed: boolean): string {
  return fixed ? SPLIT_FIXED : SPLIT_PANE;
}
export function splitHandleClass(direction: "row" | "column"): string {
  return SPLIT_HANDLE[direction];
}
export function splitLineClass(direction: "row" | "column", hot: boolean): string {
  return hot ? SPLIT_LINE[direction].hot : SPLIT_LINE[direction].idle;
}
export function propertyRowClass(): string {
  return PROPERTY_ROW;
}
export function propertyKeyClass(): string {
  return PROPERTY_KEY;
}
export function propertyValueClass(): string {
  return PROPERTY_VALUE;
}
export function sectionHeadClass(): string {
  return SECTION_HEAD;
}
export function sectionTitleClass(): string {
  return SECTION_TITLE;
}

function leaves(value: unknown): string[] {
  if (typeof value === "string") return [value];
  if (value && typeof value === "object") return Object.values(value).flatMap(leaves);
  return [];
}

/** Every non-recipe tool literal above, for compile tests. */
export function toolClassLiterals(): readonly string[] {
  return [
    TOOL_FILL,
    TOOL_COLUMN,
    TOOL_ROW,
    EMPTY_COLUMN,
    EMPTY_TITLE,
    EMPTY_DETAIL,
    EMPTY_ACTIONS,
    ...leaves(STATUS_DOT),
    ...leaves(TONE_TEXT),
    ...leaves(TONE_CELL),
    ...leaves(CODE_TEXT),
    ...leaves(CODE_CELL),
    TABLE_HEAD,
    TABLE_HEAD_CELL,
    TABLE_HEAD_CELL_FLEX,
    ...leaves(TABLE_HEAD_TEXT),
    TABLE_GRIP,
    TABLE_GRIP_LINE,
    TABLE_CELL,
    TABLE_CELL_FLEX,
    TABLE_CELL_END,
    ...leaves(ROW),
    TREE_INDENT,
    TREE_DISCLOSURE,
    TREE_DISCLOSURE_TEXT,
    ...leaves(SPLIT),
    SPLIT_PANE,
    SPLIT_FIXED,
    ...leaves(SPLIT_HANDLE),
    ...leaves(SPLIT_LINE),
    PROPERTY_ROW,
    PROPERTY_KEY,
    PROPERTY_VALUE,
    SECTION_HEAD,
    SECTION_TITLE,
  ];
}
