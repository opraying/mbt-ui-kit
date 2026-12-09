// Virtualized table: fixed-height rows through native List (fills its
// parent), sortable and resizable columns, keyed selection with keyboard
// navigation, double-press activation, per-row context menus, mono / tone
// cells, and an empty slot. Pure state lives in table-model.ts.
//
// No JSX (hyperscript style): direct component calls with live getters, so
// the renderer tests mount it on a mock host.

import { createMemo, createSignal, For, Show, untrack } from "@holt/jsx/reactive";
import { createGesture } from "@holt/core/gesture/gesture";
import type { NodeMirror } from "@holt/core/host-tree";
import { getOps } from "@holt/core/runtime/host";
import { layoutSize } from "@holt/core/runtime/layout";
import { List, scrollListToEnd, scrollToListIndex } from "@holt/jsx/list";
import { Text, View } from "@holt/jsx/primitives";
import { createDoublePress, useListKeys } from "./list-keys.ts";
import {
  clampWidth,
  moveSelection,
  nextSort,
  rowsPerPage,
  sortedOrder,
  type SortState,
  type SortValue,
} from "./table-model.ts";
import {
  codeCellClass,
  ruleClass,
  rowClass,
  tableCellClass,
  tableGripClass,
  tableGripLineClass,
  tableHeadCellClass,
  tableHeadClass,
  tableHeadTextClass,
  toneCellClass,
  toolFillClass,
  type CellAlign,
  type CodeTone,
  type RowFace,
  type ToolTone,
} from "./tool-classes.ts";

export type MenuEntry = {
  id: string;
  title: string;
  disabled?: boolean | undefined;
  /** `destructive` is drawn red; `separator` is a divider (title ignored). */
  role?: "destructive" | "separator" | undefined;
  /** SF Symbol name. The host draws it as a template image on the left. */
  icon?: string | undefined;
  /** Checkmark on the left. */
  checked?: boolean | undefined;
};

export interface TableColumn<T> {
  id: string;
  title: string;
  /** Width in px for a sized column. Default 120. */
  width?: number | undefined;
  /** Take the remaining width (one per table is typical). */
  flex?: boolean | undefined;
  /** Resize floor; on a flex column, the width it keeps when space runs out
   *  (the row clips instead of squeezing the column to nothing). */
  min?: number | undefined;
  max?: number | undefined;
  align?: CellAlign | undefined;
  /** Enables header sorting. */
  sortValue?: ((row: T) => SortValue) | undefined;
  /** Cell text (default renderer). */
  text?: ((row: T) => string) | undefined;
  /** Monospace syntax tone for the default renderer. */
  code?: ((row: T) => CodeTone) | CodeTone | undefined;
  /** Proportional tone for the default renderer. Ignored with `code`. */
  tone?: ((row: T) => ToolTone) | ToolTone | undefined;
  /** Custom cell content. Wins over `text`. */
  cell?: ((row: T) => JSX.Element) | undefined;
  /** Default true for sized columns. */
  resizable?: boolean | undefined;
}

export interface DataTableProps<T> {
  rows: readonly T[];
  columns: readonly TableColumn<T>[];
  rowKey: (row: T) => string | number;
  rowHeight?: number | undefined;
  selectedKey?: string | number | undefined;
  onSelect?: ((row: T) => void) | undefined;
  /** Double press or Return on the selected row. */
  onActivate?: ((row: T) => void) | undefined;
  /** Row background: `warning` / `danger` tint, else zebra stripes. */
  rowFace?: ((row: T) => "warning" | "danger" | undefined) | undefined;
  striped?: boolean | undefined;
  rowMenu?: ((row: T) => readonly MenuEntry[]) | undefined;
  onRowMenu?: ((row: T, id: string) => void) | undefined;
  /** Controlled sort. Omit to let the table own it. */
  sort?: SortState | undefined;
  onSort?: ((sort: SortState | undefined) => void) | undefined;
  /** Arrow keys move the selection while this holds. Default true. */
  keyboard?: (() => boolean) | undefined;
  /** Follow appends while scrolled to the end (logs). */
  stickToBottom?: boolean | undefined;
  header?: boolean | undefined;
  /** Shown instead of the rows when `rows` is empty. */
  empty?: JSX.Element | undefined;
  ariaLabel?: string | undefined;
  ref?: ((handle: DataTableHandle) => void) | undefined;
  debugName?: string | undefined;
}

export interface DataTableHandle {
  scrollToKey(key: string | number): void;
  scrollToEnd(): void;
}

function resolve<T, V>(value: ((row: T) => V) | V | undefined, row: T): V | undefined {
  return typeof value === "function" ? (value as (row: T) => V)(row) : value;
}

export function DataTable<T>(props: DataTableProps<T>): JSX.Element {
  const rowHeight = (): number => props.rowHeight ?? 24;
  const [ownSort, setOwnSort] = createSignal<SortState | undefined>(undefined);
  const sort = (): SortState | undefined => (props.onSort ? props.sort : ownSort());
  const [widths, setWidths] = createSignal<Record<string, number>>({});
  const widthOf = (column: TableColumn<T>): number =>
    widths()[column.id] ?? clampWidth(column.width ?? 120, column.min, column.max);
  const sizedStyle = (column: TableColumn<T>): Record<string, number> | undefined =>
    column.flex
      ? column.min !== undefined
        ? { minW: column.min }
        : undefined
      : { width: widthOf(column), minW: widthOf(column) };
  let list: NodeMirror | undefined;
  const double = createDoublePress();
  const listViewport = (): number => {
    if (!list) return 0;
    return layoutSize(getOps(), list.id)?.h ?? 0;
  };

  const order = createMemo(() => {
    const current = sort();
    const column = current ? props.columns.find((c) => c.id === current.column) : undefined;
    return sortedOrder(props.rows, column?.sortValue, current?.direction);
  });
  const rowAt = (display: number): T | undefined => {
    const source = order()[display];
    return source === undefined ? undefined : props.rows[source];
  };
  const displayOf = (key: string | number | undefined): number => {
    if (key === undefined) return -1;
    const rows = props.rows;
    return order().findIndex((source) => props.rowKey(rows[source]!) === key);
  };

  const setSort = (column: TableColumn<T>): void => {
    const next = nextSort(sort(), column.id);
    if (props.onSort) props.onSort(next);
    else setOwnSort(next);
  };

  useListKeys(
    () => (props.keyboard ? props.keyboard() : true) && props.rows.length > 0,
    (key) => {
      if (key === "ArrowLeft" || key === "ArrowRight") return false;
      const current = displayOf(props.selectedKey);
      if (key === "Enter") {
        const row = current >= 0 ? rowAt(current) : undefined;
        if (!row || !props.onActivate) return false;
        props.onActivate(row);
        return true;
      }
      const page = rowsPerPage(listViewport() || 240, rowHeight());
      const next = moveSelection(current, key, order().length, page);
      const row = rowAt(next);
      if (!row) return false;
      props.onSelect?.(row);
      if (list) scrollToListIndex(list, next, 0);
      return true;
    },
  );

  props.ref?.({
    scrollToKey(key) {
      const index = displayOf(key);
      if (index >= 0 && list) scrollToListIndex(list, index, 0);
    },
    scrollToEnd() {
      if (list) scrollListToEnd(list);
    },
  });

  const headCell = (column: TableColumn<T>): JSX.Element => {
    let grip: NodeMirror | undefined;
    let origin = 0;
    const resizable = !column.flex && column.resizable !== false;
    if (resizable) {
      createGesture({
        region: { node: () => grip },
        axis: "x",
        panSlop: 1,
        onPanStart() {
          origin = widthOf(column);
        },
        onPanMove(contact) {
          const next = clampWidth(origin + contact.dx, column.min, column.max);
          setWidths((current) => ({ ...current, [column.id]: next }));
        },
      });
    }
    const sorted = (): boolean => sort()?.column === column.id;
    const children: JSX.Element[] = [
      Text({
        get class() {
          return tableHeadTextClass(sorted());
        },
        children: column.title,
      }),
      Show({
        get when() {
          return sorted();
        },
        get children() {
          return Text({
            class: tableHeadTextClass(true),
            get children() {
              return sort()?.direction === "desc" ? "▼" : "▲";
            },
          });
        },
      }),
    ];
    if (resizable) {
      children.push(
        View({
          class: tableGripClass(),
          style: { posType: 1, insetR: 0, insetT: 0, insetB: 0 },
          cursor: "col-resize",
          ref: (node: NodeMirror) => {
            grip = node;
          },
          children: View({ class: tableGripLineClass() }),
        }),
      );
    }
    return View({
      class: tableHeadCellClass(column.flex === true),
      get style() {
        return sizedStyle(column);
      },
      focusable: column.sortValue !== undefined,
      onPress: column.sortValue ? () => setSort(column) : undefined,
      hint: column.sortValue ? `Sort by ${column.title}` : undefined,
      children,
    });
  };

  const cell = (column: TableColumn<T>, row: () => T): JSX.Element =>
    View({
      class: tableCellClass(column.flex === true, column.align ?? "start"),
      get style() {
        return sizedStyle(column);
      },
      get children() {
        if (column.cell) return column.cell(row());
        return Text({
          get class() {
            const value = row();
            const code = resolve<T, CodeTone>(column.code, value);
            if (code) return codeCellClass(code);
            return toneCellClass(resolve<T, ToolTone>(column.tone, value) ?? "label");
          },
          get children() {
            return column.text ? column.text(row()) : "";
          },
        });
      },
    });

  const renderRow = (display: number): JSX.Element => {
    const row = (): T => rowAt(display)!;
    const key = (): string | number => props.rowKey(row());
    const face = (): RowFace => {
      if (props.selectedKey !== undefined && key() === props.selectedKey) return "selected";
      const tint = props.rowFace?.(row());
      if (tint) return tint;
      return props.striped !== false && display % 2 === 1 ? "stripe" : "plain";
    };
    return Show({
      get when() {
        return rowAt(display) !== undefined;
      },
      get children() {
        return View({
          get class() {
            return rowClass(face());
          },
          focusable: true,
          get menu() {
            return props.rowMenu ? props.rowMenu(row()) : undefined;
          },
          get onMenu() {
            return props.onRowMenu ? (id: string) => props.onRowMenu?.(row(), id) : undefined;
          },
          onPress: () => {
            const current = row();
            props.onSelect?.(current);
            if (double(key()) && props.onActivate) props.onActivate(current);
          },
          onPressCount: (count: number) => {
            if (count !== 2) return;
            const current = row();
            props.onSelect?.(current);
            props.onActivate?.(current);
          },
          get children() {
            return For({
              get each() {
                return props.columns;
              },
              children: (column: TableColumn<T>) => cell(column, row),
            });
          },
        });
      },
    });
  };

  return View({
    class: toolFillClass(),
    get accessibilityLabel() {
      return props.ariaLabel;
    },
    get debugName() {
      return props.debugName ?? "DataTable";
    },
    get children() {
      return [
        Show({
          get when() {
            return props.header !== false;
          },
          get children() {
            return [
              View({
                class: tableHeadClass(),
                get children() {
                  return For({
                    get each() {
                      return props.columns;
                    },
                    children: headCell,
                  });
                },
              }),
              View({ class: ruleClass() }),
            ];
          },
        }),
        Show({
          get when() {
            return props.rows.length > 0;
          },
          get fallback() {
            return props.empty;
          },
          get children() {
            // Built untracked: this getter runs inside Show's memo, and the
            // list's setup reads `itemCount` (the rows). Tracked, every rows
            // change rebuilt the list, its scroller and every visible row.
            return untrack(() =>
              List({
                class: toolFillClass(),
                get itemCount() {
                  return order().length;
                },
                get itemKeys() {
                  return order().map((source) => String(props.rowKey(props.rows[source]!)));
                },
                get estimatedSize() {
                  return rowHeight();
                },
                get followEnd() {
                  return props.stickToBottom;
                },
                children: renderRow,
                ref: (node) => {
                  list = node;
                },
              }),
            );
          },
        }),
      ];
    },
  });
}
