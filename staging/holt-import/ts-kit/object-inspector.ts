// Expandable value inspector: `{a: 1, b: "x", …}` previews, syntax-toned
// keys and values, press to expand, and Copy Value / Copy Property Path
// context menus. Non-virtualized (detail panes); long containers end in a
// "… n more" row (object-model.ts `limit`). No JSX (mock-host testable).

import { createEffect, createMemo, createSignal, For, Show, untrack } from "@holt/jsx/reactive";
import { copyText } from "@holt/core/clipboard";
import { Text, View } from "@holt/jsx/primitives";
import {
  copyableText,
  expandedPaths,
  isLazy,
  objectRows,
  toneOf,
  type LazyValue,
  type ValueRow,
} from "./object-model.ts";
import {
  codeTextClass,
  rowClass,
  toolColumnClass,
  toolRowClass,
  treeDisclosureClass,
  treeDisclosureTextClass,
  treeIndentClass,
} from "./tool-classes.ts";

export interface ObjectInspectorProps {
  value: unknown;
  /** Levels open on first render. Default 1 (the root). */
  openDepth?: number | undefined;
  /** List the root's children without a root row. */
  hideRoot?: boolean | undefined;
  /** Root label, e.g. a variable name. */
  name?: string | undefined;
  limit?: number | undefined;
  rowHeight?: number | undefined;
  debugName?: string | undefined;
  /** Extra paths open on first render (e.g. `["$.Local"]`). */
  open?: readonly string[] | undefined;
  /** Called when a lazy value (object-model `lazyValue`) opens before its
   *  children arrived; supply them by rebuilding `value`. */
  load?: ((value: LazyValue) => void) | undefined;
}

const MENU = [
  { id: "copy-value", title: "Copy Value" },
  { id: "copy-path", title: "Copy Property Path" },
] as const;

function jsPath(path: string): string {
  if (path === "$") return "";
  return path.startsWith("$.") ? path.slice(2) : path.slice(1);
}

export function ObjectInspector(props: ObjectInspectorProps): JSX.Element {
  const [expanded, setExpanded] = createSignal<ReadonlySet<string>>(
    new Set([...expandedPaths(props.value, props.openDepth ?? 1), ...(props.open ?? [])]),
  );
  const rows = createMemo(() =>
    objectRows(props.value, expanded(), { limit: props.limit, hideRoot: props.hideRoot }),
  );
  // Lazy values open before their children arrived ask once per open.
  createEffect(() => {
    const list = rows();
    list.forEach((row, index) => {
      if (row.loading !== true) return;
      // A loading row follows its parent; a hidden root has no row.
      const value = index === 0 ? untrack(() => props.value) : list[index - 1]!.value;
      if (isLazy(value)) untrack(() => props.load?.(value));
    });
  });
  const toggle = (row: ValueRow): void => {
    if (!row.expandable) return;
    setExpanded((current) => {
      const next = new Set(current);
      if (next.has(row.path)) next.delete(row.path);
      else next.add(row.path);
      return next;
    });
  };
  const height = (): number => props.rowHeight ?? 20;
  const label = (row: ValueRow): string => (row.key !== "" ? row.key : (props.name ?? ""));

  const line = (row: ValueRow): JSX.Element =>
    View({
      class: rowClass("plain"),
      get style() {
        return { height: height(), minH: height() };
      },
      focusable: true,
      menu: row.more ? undefined : MENU,
      onMenu: (id: string) => {
        if (id === "copy-value") copyText(copyableText(row.value));
        else if (id === "copy-path") copyText(jsPath(row.path) || (props.name ?? ""));
      },
      onPress: () => toggle(row),
      children: [
        View({ class: treeIndentClass(), style: { width: 4 + row.depth * 14 } }),
        View({
          class: treeDisclosureClass(),
          children: row.expandable
            ? Text({ class: treeDisclosureTextClass(), children: row.expanded ? "▾" : "▸" })
            : undefined,
        }),
        View({
          class: toolRowClass(),
          children: [
            Show({
              get when() {
                return label(row) !== "";
              },
              get children() {
                const key = Text({ class: codeTextClass("key"), children: label(row) });
                // A heading-like row (a scope, a group) has no value to separate.
                return row.preview === ""
                  ? [key]
                  : [key, Text({ class: codeTextClass("muted"), children: ":" })];
              },
            }),
            Text({
              class: codeTextClass(row.more ? "muted" : toneOf(row.kind)),
              children: row.preview,
            }),
          ],
        }),
      ],
    });

  return View({
    class: toolColumnClass(),
    get debugName() {
      return props.debugName ?? "ObjectInspector";
    },
    get children() {
      return For({
        get each() {
          return rows();
        },
        children: line,
      });
    },
  });
}
