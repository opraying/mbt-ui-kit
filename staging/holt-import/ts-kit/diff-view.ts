// Unified / Split diff highlighting view with LCS line diffing.
// No JSX so Bun unit tests can import and verify directly.

import { createMemo, createSignal, For, Show } from "@holt/jsx/reactive";
import { Text, View } from "@holt/jsx/primitives";

export type DiffMode = "unified" | "split";
export type DiffLineKind = "context" | "add" | "remove";

export interface DiffLine {
  kind: DiffLineKind;
  text: string;
  oldLine?: number | undefined;
  newLine?: number | undefined;
}

export interface DiffSplitRow {
  left?: DiffLine | undefined;
  right?: DiffLine | undefined;
}

export interface DiffViewProps {
  /** Original text (ignored when `lines` is provided). */
  before?: string | undefined;
  /** Updated text (ignored when `lines` is provided). */
  after?: string | undefined;
  /** Precomputed diff lines (takes precedence over `before` / `after`). */
  lines?: readonly DiffLine[] | undefined;
  /** Controlled or initial display mode. Default `"unified"`. */
  mode?: DiffMode | undefined;
  onModeChange?: ((mode: DiffMode) => void) | undefined;
  /** Optional file path or title in the header bar. */
  title?: string | undefined;
  /** Show header with stats (+N / -M) and Unified/Split switcher. Default true. */
  showHeader?: boolean | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

function splitTextLines(text: string): string[] {
  if (text.length === 0) return [];
  return text.replace(/\r\n/g, "\n").split("\n");
}

/** Compute a line-by-line LCS diff between `before` and `after`. */
export function computeLineDiff(before: string, after: string): DiffLine[] {
  const a = splitTextLines(before);
  const b = splitTextLines(after);
  const m = a.length;
  const n = b.length;

  // DP table of LCS lengths (bounded cleanly for typical snippet sizes).
  const dp: number[][] = Array.from({ length: m + 1 }, () =>
    Array.from({ length: n + 1 }, () => 0),
  );
  for (let i = m - 1; i >= 0; i--) {
    const row = dp[i]!;
    const nextRow = dp[i + 1]!;
    for (let j = n - 1; j >= 0; j--) {
      if (a[i] === b[j]) {
        row[j] = nextRow[j + 1]! + 1;
      } else {
        row[j] = Math.max(nextRow[j]!, row[j + 1]!);
      }
    }
  }

  const out: DiffLine[] = [];
  let i = 0;
  let j = 0;
  let oldLine = 1;
  let newLine = 1;
  while (i < m && j < n) {
    if (a[i] === b[j]) {
      out.push({ kind: "context", text: a[i]!, oldLine, newLine });
      i++;
      j++;
      oldLine++;
      newLine++;
    } else if (dp[i + 1]![j]! >= dp[i]![j + 1]!) {
      out.push({ kind: "remove", text: a[i]!, oldLine });
      i++;
      oldLine++;
    } else {
      out.push({ kind: "add", text: b[j]!, newLine });
      j++;
      newLine++;
    }
  }
  while (i < m) {
    out.push({ kind: "remove", text: a[i]!, oldLine });
    i++;
    oldLine++;
  }
  while (j < n) {
    out.push({ kind: "add", text: b[j]!, newLine });
    j++;
    newLine++;
  }
  return out;
}

/** Pair consecutive remove/add runs side-by-side for split diff view. */
export function pairSplitRows(lines: readonly DiffLine[]): DiffSplitRow[] {
  const rows: DiffSplitRow[] = [];
  let idx = 0;
  while (idx < lines.length) {
    const cur = lines[idx]!;
    if (cur.kind === "context") {
      rows.push({ left: cur, right: cur });
      idx++;
      continue;
    }
    const removes: DiffLine[] = [];
    const adds: DiffLine[] = [];
    while (idx < lines.length && lines[idx]!.kind !== "context") {
      const item = lines[idx]!;
      if (item.kind === "remove") removes.push(item);
      else adds.push(item);
      idx++;
    }
    const count = Math.max(removes.length, adds.length);
    for (let k = 0; k < count; k++) {
      rows.push({ left: removes[k], right: adds[k] });
    }
  }
  return rows;
}

const ROOT_CLASS =
  "w-full flex-col rounded-[8] corner-continuous border border-line bg-surface overflow-hidden";
const HEADER_CLASS =
  "w-full h-[32] flex-row items-center justify-between gap-2 px-2.5 border-b border-line bg-canvas";
const HEADER_LEFT = "flex-row items-center gap-2 min-w-0 flex-1";
const TITLE_CLASS = "text-xs font-mono font-medium text-label truncate";
const STAT_ADD = "text-xs font-mono font-bold text-success";
const STAT_REM = "text-xs font-mono font-bold text-danger";
const MODE_GROUP = "flex-row items-center gap-1 shrink-0";
const MODE_BTN_ON = "h-[22] px-2 flex-row items-center rounded-[5] bg-selection";
const MODE_BTN_OFF = "h-[22] px-2 flex-row items-center rounded-[5] bg-transparent hover:bg-hover";
const MODE_TEXT_ON = "text-xs font-medium text-label";
const MODE_TEXT_OFF = "text-xs text-muted";

const BODY_CLASS = "w-full flex-col";
const ROW_CLASS: Readonly<Record<DiffLineKind, string>> = {
  context: "w-full flex-row items-center min-h-[20] px-1.5 bg-surface",
  add: "w-full flex-row items-center min-h-[20] px-1.5 bg-success/15",
  remove: "w-full flex-row items-center min-h-[20] px-1.5 bg-danger/15",
};
const SPLIT_ROW_CLASS = "w-full flex-row items-stretch min-h-[20]";
const SPLIT_CELL_CLASS: Readonly<Record<DiffLineKind | "empty", string>> = {
  context: "flex-1 flex-row items-center px-1.5 min-w-0 bg-surface border-r border-line",
  add: "flex-1 flex-row items-center px-1.5 min-w-0 bg-success/15 border-r border-line",
  remove: "flex-1 flex-row items-center px-1.5 min-w-0 bg-danger/15 border-r border-line",
  empty: "flex-1 flex-row items-center px-1.5 min-w-0 bg-canvas/50 border-r border-line",
};
const LINE_NO = "w-[26] shrink-0 text-xs font-mono text-muted text-right pr-1.5";
const MARKER: Readonly<Record<DiffLineKind, string>> = {
  context: "w-[14] shrink-0 text-xs font-mono text-muted text-center",
  add: "w-[14] shrink-0 text-xs font-mono font-bold text-success text-center",
  remove: "w-[14] shrink-0 text-xs font-mono font-bold text-danger text-center",
};
const CODE_TEXT: Readonly<Record<DiffLineKind, string>> = {
  context: "flex-1 text-xs font-mono text-label truncate",
  add: "flex-1 text-xs font-mono text-label truncate",
  remove: "flex-1 text-xs font-mono text-label truncate",
};

function markerChar(kind: DiffLineKind): string {
  if (kind === "add") return "+";
  if (kind === "remove") return "-";
  return " ";
}

function renderSplitCell(line: DiffLine | undefined, side: "left" | "right"): JSX.Element {
  if (!line) {
    return View({ class: SPLIT_CELL_CLASS.empty });
  }
  const num = side === "left" ? line.oldLine : line.newLine;
  return View({
    class: SPLIT_CELL_CLASS[line.kind],
    children: [
      Text({ class: LINE_NO, children: num !== undefined ? String(num) : "" }),
      Text({ class: MARKER[line.kind], children: markerChar(line.kind) }),
      Text({ class: CODE_TEXT[line.kind], children: line.text }),
    ],
  });
}

export function DiffView(props: DiffViewProps): JSX.Element {
  const [localMode, setLocalMode] = createSignal<DiffMode>(props.mode ?? "unified");
  const activeMode = (): DiffMode => (props.onModeChange && props.mode ? props.mode : localMode());

  const setMode = (next: DiffMode): void => {
    setLocalMode(next);
    props.onModeChange?.(next);
  };

  const lines = createMemo<readonly DiffLine[]>(() => {
    if (props.lines !== undefined) return props.lines;
    return computeLineDiff(props.before ?? "", props.after ?? "");
  });

  const stats = createMemo(() => {
    let added = 0;
    let removed = 0;
    for (const line of lines()) {
      if (line.kind === "add") added++;
      else if (line.kind === "remove") removed++;
    }
    return { added, removed };
  });

  const splitRows = createMemo(() => pairSplitRows(lines()));

  return View({
    class: ROOT_CLASS,
    get ariaLabel() {
      return props.ariaLabel ?? props.title ?? "DiffView";
    },
    get debugName() {
      return props.debugName ?? "DiffView";
    },
    get children() {
      return [
        Show({
          get when() {
            return props.showHeader !== false;
          },
          get children() {
            return View({
              class: HEADER_CLASS,
              get children() {
                return [
                  View({
                    class: HEADER_LEFT,
                    get children() {
                      return [
                        Text({
                          class: TITLE_CLASS,
                          get children() {
                            return props.title ?? "Diff";
                          },
                        }),
                        Text({
                          class: STAT_ADD,
                          get children() {
                            return `+${stats().added}`;
                          },
                        }),
                        Text({
                          class: STAT_REM,
                          get children() {
                            return `-${stats().removed}`;
                          },
                        }),
                      ];
                    },
                  }),
                  View({
                    class: MODE_GROUP,
                    get children() {
                      return [
                        View({
                          get class() {
                            return activeMode() === "unified" ? MODE_BTN_ON : MODE_BTN_OFF;
                          },
                          focusable: true,
                          onPress: () => setMode("unified"),
                          get children() {
                            return Text({
                              get class() {
                                return activeMode() === "unified" ? MODE_TEXT_ON : MODE_TEXT_OFF;
                              },
                              children: "Unified",
                            });
                          },
                        }),
                        View({
                          get class() {
                            return activeMode() === "split" ? MODE_BTN_ON : MODE_BTN_OFF;
                          },
                          focusable: true,
                          onPress: () => setMode("split"),
                          get children() {
                            return Text({
                              get class() {
                                return activeMode() === "split" ? MODE_TEXT_ON : MODE_TEXT_OFF;
                              },
                              children: "Split",
                            });
                          },
                        }),
                      ];
                    },
                  }),
                ];
              },
            });
          },
        }),
        Show({
          get when() {
            return activeMode() === "unified";
          },
          get children() {
            return View({
              class: BODY_CLASS,
              get children() {
                return For({
                  get each() {
                    return lines();
                  },
                  children: (line: DiffLine) =>
                    View({
                      class: ROW_CLASS[line.kind],
                      children: [
                        Text({
                          class: LINE_NO,
                          children: line.oldLine !== undefined ? String(line.oldLine) : "",
                        }),
                        Text({
                          class: LINE_NO,
                          children: line.newLine !== undefined ? String(line.newLine) : "",
                        }),
                        Text({ class: MARKER[line.kind], children: markerChar(line.kind) }),
                        Text({ class: CODE_TEXT[line.kind], children: line.text }),
                      ],
                    }),
                });
              },
            });
          },
        }),
        Show({
          get when() {
            return activeMode() === "split";
          },
          get children() {
            return View({
              class: BODY_CLASS,
              get children() {
                return For({
                  get each() {
                    return splitRows();
                  },
                  children: (row: DiffSplitRow) =>
                    View({
                      class: SPLIT_ROW_CLASS,
                      children: [
                        renderSplitCell(row.left, "left"),
                        renderSplitCell(row.right, "right"),
                      ],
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
