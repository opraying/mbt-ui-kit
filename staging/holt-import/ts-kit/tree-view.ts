// Virtualized tree: an expandable hierarchy flattened by tree-model.ts into
// fixed-height rows. Disclosure chevrons, indentation by depth, keyed
// selection, Finder keys (← collapses / climbs, → expands / descends),
// double-press activation, and per-row context menus. The caller renders
// each row's label; expansion is controlled or owned. No JSX (testable on
// the mock host).

import { createMemo, createSignal, Show } from "@holt/jsx/reactive";
import type { NodeMirror } from "@holt/core/host-tree";
import { getOps } from "@holt/core/runtime/host";
import { layoutSize } from "@holt/core/runtime/layout";
import { List, scrollToListIndex } from "@holt/jsx/list";
import { Text, View } from "@holt/jsx/primitives";
import type { MenuEntry } from "./data-table.ts";
import { createDoublePress, useListKeys } from "./list-keys.ts";
import { moveSelection, rowsPerPage } from "./table-model.ts";
import {
  flattenTree,
  treeKeyMove,
  type TreeId,
  type TreeRow,
  type TreeSource,
} from "./tree-model.ts";
import {
  rowClass,
  toolFillClass,
  treeDisclosureClass,
  treeDisclosureTextClass,
  treeIndentClass,
} from "./tool-classes.ts";

export interface TreeViewProps<N> {
  roots: readonly N[];
  source: TreeSource<N>;
  /** Controlled expansion. Omit to let the tree own it. */
  isExpanded?: ((id: TreeId, node: N, depth: number) => boolean) | undefined;
  onToggle?: ((id: TreeId, node: N) => void) | undefined;
  /** Owned expansion: rows shallower than this start open. Default 2. */
  openDepth?: number | undefined;
  /** Keep matching nodes and their ancestors (all kept branches open). */
  match?: ((node: N) => boolean) | undefined;
  selectedId?: TreeId | undefined;
  onSelect?: ((node: N, row: TreeRow<N>) => void) | undefined;
  /** Double press or Return. Without it a double press toggles. */
  onActivate?: ((node: N, row: TreeRow<N>) => void) | undefined;
  /** Pointer over a row (`undefined` when it leaves the rows). Desktop hosts. */
  onHover?: ((node: N | undefined, row?: TreeRow<N>) => void) | undefined;
  renderLabel: (row: TreeRow<N>) => JSX.Element;
  rowHeight?: number | undefined;
  /** Indent per depth level in px. Default 14. */
  indent?: number | undefined;
  rowMenu?: ((node: N) => readonly MenuEntry[]) | undefined;
  onRowMenu?: ((node: N, id: string) => void) | undefined;
  keyboard?: (() => boolean) | undefined;
  empty?: JSX.Element | undefined;
  ariaLabel?: string | undefined;
  ref?: ((handle: TreeViewHandle) => void) | undefined;
  debugName?: string | undefined;
}

export interface TreeViewHandle {
  /** Scroll a visible row into view. */
  scrollToId(id: TreeId): void;
}

export function TreeView<N>(props: TreeViewProps<N>): JSX.Element {
  const rowHeight = (): number => props.rowHeight ?? 22;
  const indent = (): number => props.indent ?? 14;
  const [opened, setOpened] = createSignal<ReadonlySet<TreeId>>(new Set());
  const [closed, setClosed] = createSignal<ReadonlySet<TreeId>>(new Set());
  const isOpen = (id: TreeId, node: N, depth: number): boolean => {
    if (props.isExpanded) return props.isExpanded(id, node, depth);
    if (closed().has(id)) return false;
    return opened().has(id) || depth < (props.openDepth ?? 2);
  };
  const toggle = (row: TreeRow<N>): void => {
    if (!row.expandable) return;
    if (!props.isExpanded) {
      const flip = (set: ReadonlySet<TreeId>, add: boolean): Set<TreeId> => {
        const next = new Set(set);
        if (add) next.add(row.id);
        else next.delete(row.id);
        return next;
      };
      setOpened((set) => flip(set, !row.expanded));
      setClosed((set) => flip(set, row.expanded));
    }
    props.onToggle?.(row.id, row.node);
  };

  const rows = createMemo(() => flattenTree(props.roots, props.source, isOpen, props.match));
  const selectedIndex = (): number =>
    props.selectedId === undefined ? -1 : rows().findIndex((row) => row.id === props.selectedId);
  let list: NodeMirror | undefined;
  const double = createDoublePress();
  const listViewport = (): number => {
    if (!list) return 0;
    return layoutSize(getOps(), list.id)?.h ?? 0;
  };

  const select = (index: number): void => {
    const row = rows()[index];
    if (!row) return;
    props.onSelect?.(row.node, row);
    if (list) scrollToListIndex(list, index, 0);
  };

  useListKeys(
    () => (props.keyboard ? props.keyboard() : true) && rows().length > 0,
    (key) => {
      const current = selectedIndex();
      if (key === "Enter") {
        const row = rows()[current];
        if (!row || !props.onActivate) return false;
        props.onActivate(row.node, row);
        return true;
      }
      if (key === "PageUp" || key === "PageDown") {
        const page = rowsPerPage(listViewport() || 240, rowHeight());
        select(moveSelection(current, key, rows().length, page));
        return true;
      }
      const move = treeKeyMove(rows(), current, key);
      if (move.toggle !== undefined) {
        const row = rows()[current];
        if (row) toggle(row);
      }
      if (move.select !== current) select(move.select);
      return true;
    },
  );

  props.ref?.({
    scrollToId(id) {
      const index = rows().findIndex((row) => row.id === id);
      if (index >= 0 && list) scrollToListIndex(list, index, 0);
    },
  });

  const renderRow = (index: number): JSX.Element => {
    const row = (): TreeRow<N> | undefined => rows()[index];
    const current = (): TreeRow<N> => row()!;
    return Show({
      get when() {
        return row() !== undefined;
      },
      get children() {
        return View({
          get class() {
            return rowClass(current().id === props.selectedId ? "selected" : "plain");
          },
          focusable: true,
          get menu() {
            return props.rowMenu ? props.rowMenu(current().node) : undefined;
          },
          get onMenu() {
            return props.onRowMenu
              ? (id: string) => props.onRowMenu?.(current().node, id)
              : undefined;
          },
          get onHoverIn() {
            const hover = props.onHover;
            return hover ? () => hover(current().node, current()) : undefined;
          },
          get onHoverOut() {
            const hover = props.onHover;
            return hover ? () => hover(undefined) : undefined;
          },
          onPress: () => {
            const value = current();
            props.onSelect?.(value.node, value);
            if (double(value.id)) {
              if (props.onActivate) props.onActivate(value.node, value);
              else toggle(value);
            }
          },
          onPressCount: (count: number) => {
            if (count !== 2) return;
            const value = current();
            if (props.onActivate) props.onActivate(value.node, value);
            else toggle(value);
          },
          get children() {
            return [
              View({
                class: treeIndentClass(),
                get style() {
                  return { width: 4 + current().depth * indent() };
                },
              }),
              View({
                class: treeDisclosureClass(),
                get focusable() {
                  return current().expandable;
                },
                onPress: () => toggle(current()),
                get children() {
                  return Show({
                    get when() {
                      return current().expandable;
                    },
                    get children() {
                      return Text({
                        class: treeDisclosureTextClass(),
                        get children() {
                          return current().expanded ? "▾" : "▸";
                        },
                      });
                    },
                  });
                },
              }),
              props.renderLabel(current()),
            ];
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
      return props.debugName ?? "TreeView";
    },
    get children() {
      return Show({
        get when() {
          return rows().length > 0;
        },
        get fallback() {
          return props.empty;
        },
        get children() {
          return List({
            class: toolFillClass(),
            get itemCount() {
              return rows().length;
            },
            get itemKeys() {
              return rows().map((row) => String(row.id));
            },
            get estimatedSize() {
              return rowHeight();
            },
            children: renderRow,
            ref: (node) => {
              list = node;
            },
          });
        },
      });
    },
  });
}
