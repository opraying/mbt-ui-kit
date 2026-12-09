// Virtualized source view: a line-number gutter that toggles breakpoints,
// the paused / current line highlight, a selected line, and per-line syntax
// tones (code-model.ts). Rows are fixed height through native List (fills
// its parent), so a 300k-line bundle mounts only the visible lines.
//
// No JSX (hyperscript style), so the renderer tests mount it.

import { createMemo, For } from "@holt/jsx/reactive";
import type { NodeMirror } from "@holt/core/host-tree";
import { getOps } from "@holt/core/runtime/host";
import { layoutSize } from "@holt/core/runtime/layout";
import { List, scrollToListIndex } from "@holt/jsx/list";
import { Text, View } from "@holt/jsx/primitives";
import type { MenuEntry } from "./data-table.ts";
import { gutterDigits, tokenizeLine, type CodeToken } from "./code-model.ts";
import { useListKeys } from "./list-keys.ts";
import { rowsPerPage } from "./table-model.ts";
import { toolFillClass } from "./tool-classes.ts";
import {
  codeGutterClass,
  codeLineNoClass,
  codeRowClass,
  codeTextCellClass,
  codeTokenClass,
} from "./viz-classes.ts";

export interface CodeViewProps {
  /** Source lines (see `splitLines`). */
  lines: readonly string[];
  /** 1-based line with an execution marker (paused, current frame). */
  currentLine?: number | undefined;
  /** 1-based selected line (keyboard, search hit). */
  selectedLine?: number | undefined;
  onSelectLine?: ((line: number) => void) | undefined;
  /** Pointer over a line (`undefined` when it leaves the lines). Desktop hosts. */
  onHoverLine?: ((line: number | undefined) => void) | undefined;
  /** 1-based lines with a breakpoint. */
  hasBreakpoint?: ((line: number) => boolean) | undefined;
  /**
   * A marked line's kind: `condition` (pauses when an expression holds) or
   * `log` (a logpoint). Absent or `undefined`: a plain breakpoint.
   */
  breakpointKind?: ((line: number) => "condition" | "log" | undefined) | undefined;
  /** Gutter press. Without it the gutter is not pressable. */
  onToggleBreakpoint?: ((line: number) => void) | undefined;
  /** Fence language (js/ts/rust/…). `plain` skips highlighting. Default `js`. */
  language?: string | undefined;
  rowHeight?: number | undefined;
  /** Columns tokenized per line; the rest shows as `…`. Default 400.
   *  Pass `Infinity` when a horizontal scroller owns overflow (markdown). */
  maxColumns?: number | undefined;
  /** Arrow keys move the selected line while this holds. Default true. */
  keyboard?: (() => boolean) | undefined;
  lineMenu?: ((line: number) => readonly MenuEntry[]) | undefined;
  onLineMenu?: ((line: number, id: string) => void) | undefined;
  ariaLabel?: string | undefined;
  ref?: ((handle: CodeViewHandle) => void) | undefined;
}

export interface CodeViewHandle {
  /** Bring a 1-based line into view (centered unless already visible). */
  revealLine(line: number): void;
}

export function CodeView(props: CodeViewProps): JSX.Element {
  const rowHeight = (): number => props.rowHeight ?? 18;
  const gutterWidth = createMemo(() => 18 + gutterDigits(props.lines.length) * 7);
  let list: NodeMirror | undefined;
  const listViewport = (): number => {
    if (!list) return 0;
    return layoutSize(getOps(), list.id)?.h ?? 0;
  };

  useListKeys(
    () =>
      (props.keyboard ? props.keyboard() : true) && props.lines.length > 0 && !!props.onSelectLine,
    (key) => {
      const count = props.lines.length;
      const current = props.selectedLine ?? props.currentLine ?? 0;
      const page = rowsPerPage(listViewport() || 240, rowHeight());
      let next = current;
      if (key === "ArrowUp") next = current - 1;
      else if (key === "ArrowDown") next = current + 1;
      else if (key === "PageUp") next = current - page;
      else if (key === "PageDown") next = current + page;
      else if (key === "Home") next = 1;
      else if (key === "End") next = count;
      else return false;
      next = Math.max(1, Math.min(count, next));
      props.onSelectLine?.(next);
      if (list) scrollToListIndex(list, next - 1, 0);
      return true;
    },
  );

  props.ref?.({
    revealLine(line) {
      if (line >= 1 && line <= props.lines.length && list) scrollToListIndex(list, line - 1, 0.5);
    },
  });

  const renderRow = (index: number): JSX.Element => {
    const line = index + 1;
    const marked = (): boolean => props.hasBreakpoint?.(line) === true;
    const kind = (): "condition" | "log" | undefined =>
      marked() ? props.breakpointKind?.(line) : undefined;
    const tokens = createMemo((): CodeToken[] => {
      const text = props.lines[index] ?? "";
      const language = props.language ?? "js";
      if (language === "plain") return text.length > 0 ? [{ text, tone: "plain" }] : [];
      return tokenizeLine(text, props.maxColumns ?? 400, language);
    });
    return View({
      get class() {
        if (line === props.currentLine) return codeRowClass("current");
        if (line === props.selectedLine) return codeRowClass("selected");
        return codeRowClass("plain");
      },
      focusable: true,
      onPress: () => props.onSelectLine?.(line),
      get onHoverIn() {
        const hover = props.onHoverLine;
        return hover ? () => hover(line) : undefined;
      },
      get onHoverOut() {
        const hover = props.onHoverLine;
        return hover ? () => hover(undefined) : undefined;
      },
      get menu() {
        return props.lineMenu ? props.lineMenu(line) : undefined;
      },
      get onMenu() {
        return props.onLineMenu ? (id: string) => props.onLineMenu?.(line, id) : undefined;
      },
      get children() {
        return [
          View({
            get class() {
              return codeGutterClass(kind() ?? marked());
            },
            get style() {
              return { width: gutterWidth(), minW: gutterWidth() };
            },
            get focusable() {
              return props.onToggleBreakpoint !== undefined;
            },
            get hint() {
              return props.onToggleBreakpoint
                ? marked()
                  ? `Remove ${kind() === "log" ? "logpoint" : kind() === "condition" ? "conditional breakpoint" : "breakpoint"} on line ${line}`
                  : `Add breakpoint on line ${line}`
                : undefined;
            },
            onPress: () => props.onToggleBreakpoint?.(line),
            get children() {
              return Text({
                get class() {
                  return codeLineNoClass(
                    marked() ? "on" : line === props.currentLine ? "current" : "off",
                  );
                },
                children: String(line),
              });
            },
          }),
          View({
            class: codeTextCellClass(),
            get children() {
              return For({
                get each() {
                  return tokens();
                },
                children: (token: CodeToken) =>
                  Text({ class: codeTokenClass(token.tone), children: token.text }),
              });
            },
          }),
        ];
      },
    });
  };

  return View({
    class: toolFillClass(),
    get accessibilityLabel() {
      return props.ariaLabel;
    },
    children: List({
      class: toolFillClass(),
      get itemCount() {
        return props.lines.length;
      },
      get estimatedSize() {
        return rowHeight();
      },
      children: renderRow,
      ref: (node) => {
        list = node;
      },
    }),
  });
}
