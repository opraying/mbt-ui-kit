// Sidebar session list on native `List` (frame-host ListState) + optional pan/keyboard reorder.

import { Show, createMemo, createSignal, onCleanup, type Accessor } from "@holt/jsx/reactive";
import { createGesture } from "@holt/core/gesture/gesture";
import { focusNode, getFocused } from "@holt/core/focus/focus";
import type { NodeMirror } from "@holt/core/host-tree";
import { onKey } from "@holt/core/runtime/host";
import { List, scrollToListIndex } from "@holt/jsx/list";
import { Text, View, type ContextMenuItem } from "@holt/jsx/primitives";
import {
  threadListMetaClass,
  threadListRowClass,
  threadListShellClass,
  threadListTitleClass,
  threadScrollClass,
} from "./classes.ts";
import { moveSelection } from "./table-model.ts";
import { useListKeys } from "./list-keys.ts";

export interface ThreadListItem {
  id: string;
  title: string;
  meta?: string | undefined;
}

/** Optional reorder configuration. Fixed row stride. */
export interface ThreadListReorder {
  rowHeight: number;
  rowGap?: number | undefined;
  canDrop?: ((from: number, to: number) => boolean) | undefined;
  onReorder: (from: number, to: number) => void;
  active?: (() => boolean) | undefined;
}

export interface ThreadListProps<T extends { id: string } = ThreadListItem> {
  items: readonly T[];
  selected?: string | undefined;
  onSelect: (id: string) => void;
  rowMenu?: ((item: T) => readonly ContextMenuItem[]) | undefined;
  onRowMenu?: ((item: T, id: string) => void) | undefined;
  /**
   * Pan/keyboard reorder within the list. Omit to disable.
   */
  reorder?: ThreadListReorder | undefined;
  children?: ((item: Accessor<T>, selected: Accessor<boolean>) => JSX.Element) | undefined;
  accessibilityLabel?: ((item: T) => string) | undefined;
  ariaLabel?: string | undefined;
  /** Row height in px. Default 44; lorca sidebar uses 56. */
  rowHeight?: number | undefined;
  rowGap?: number | undefined;
  pageSize?: number | undefined;
  class?: string | undefined;
  debugName?: string | undefined;
  /** Deprecated press-scale class. Default off. */
  pressScale?: boolean | undefined;
}

const CONTENT_PAD_TOP = 4;
const CONTENT_PAD_BOTTOM = 8;

function defaultTitle(item: { id: string }): string {
  const row = item as { title?: unknown };
  return typeof row.title === "string" ? row.title : item.id;
}

function defaultMeta(item: { id: string }): string | undefined {
  const row = item as { meta?: unknown };
  return typeof row.meta === "string" ? row.meta : undefined;
}

function clampSlot(index: number, count: number): number {
  if (count <= 0) return -1;
  return Math.max(0, Math.min(count - 1, index));
}

export function ThreadList<T extends { id: string } = ThreadListItem>(
  props: ThreadListProps<T>,
): JSX.Element {
  const rowNodes = new Map<string, NodeMirror>();
  let listNode: NodeMirror | undefined;
  const [dragState, setDragState] = createSignal<{
    fromIndex: number;
    overIndex: number;
    dy: number;
  } | null>(null);

  const items = (): readonly T[] => props.items;
  const itemIds = createMemo(() => items().map((item) => item.id));
  const itemMap = createMemo(() => new Map(items().map((item) => [item.id, item] as const)));
  const itemById = (id: string): T | undefined => itemMap().get(id);
  const rowItemFor = (id: string): Accessor<T> =>
    createMemo<T>((prev) => itemById(id) ?? (prev as T), itemById(id) as T);
  const rowHeight = (): number => props.rowHeight ?? props.reorder?.rowHeight ?? 44;
  const rowGap = (): number => props.rowGap ?? props.reorder?.rowGap ?? 0;
  const rowStride = (): number => Math.max(1, rowHeight() + rowGap());
  const pageSize = (): number => props.pageSize ?? 8;
  const reorderActive = (): boolean => {
    const r = props.reorder;
    if (!r) return false;
    return r.active ? r.active() : true;
  };

  const focusedRowId = (): string | undefined => {
    const focused = getFocused();
    if (!focused) return undefined;
    for (const [id, node] of rowNodes) {
      let cur: NodeMirror | null = focused;
      while (cur) {
        if (cur === node) return id;
        cur = cur.parent;
      }
    }
    return undefined;
  };

  const choose = (id: string, keyboard: boolean): void => {
    props.onSelect(id);
    const node = rowNodes.get(id);
    if (node) focusNode(node, keyboard);
  };

  useListKeys(
    () => focusedRowId() !== undefined && items().length > 0,
    (key) => {
      if (key === "ArrowLeft" || key === "ArrowRight") return false;
      const listItems = items();
      const currentId = focusedRowId();
      const current =
        currentId === undefined ? -1 : listItems.findIndex((item) => item.id === currentId);
      if (key === "Enter") {
        const item = current >= 0 ? listItems[current] : undefined;
        if (!item) return false;
        choose(item.id, true);
        return true;
      }
      if (
        key !== "ArrowUp" &&
        key !== "ArrowDown" &&
        key !== "Home" &&
        key !== "End" &&
        key !== "PageUp" &&
        key !== "PageDown"
      ) {
        return false;
      }
      const next = moveSelection(current, key, listItems.length, pageSize());
      const item = listItems[next];
      if (!item) return false;
      choose(item.id, true);
      if (listNode) scrollToListIndex(listNode, next, 0.5);
      return true;
    },
  );

  onCleanup(
    onKey((event) => {
      if (event.type !== "keydown" || !event.mods.alt || event.mods.meta || event.mods.ctrl) return;
      if (event.key !== "ArrowUp" && event.key !== "ArrowDown") return;
      if (!reorderActive()) return;
      const r = props.reorder;
      const currentId = focusedRowId();
      if (!r || currentId === undefined) return;
      const listItems = items();
      const from = listItems.findIndex((item) => item.id === currentId);
      if (from < 0) return;
      const to = clampSlot(from + (event.key === "ArrowUp" ? -1 : 1), listItems.length);
      if (to === from || (r.canDrop && !r.canDrop(from, to))) return;
      r.onReorder(from, to);
      choose(currentId, true);
      return true;
    }),
  );

  const defaultBody = (item: Accessor<T>, selected: Accessor<boolean>): JSX.Element => (
    <View class="flex-col flex-1 justify-center overflow-hidden" style={{ minW: 0, gap: 2 }}>
      <Text class={threadListTitleClass(selected())}>{defaultTitle(item())}</Text>
      <Show when={defaultMeta(item()) !== undefined}>
        <Text class={threadListMetaClass(selected())}>{defaultMeta(item())}</Text>
      </Show>
    </View>
  );
  const rowBody = (item: Accessor<T>, selected: Accessor<boolean>): JSX.Element =>
    props.children ? props.children(item, selected) : defaultBody(item, selected);

  const rowShift = (index: number): number => {
    const state = dragState();
    if (!state) return 0;
    if (index === state.fromIndex) return state.dy;
    const { fromIndex, overIndex } = state;
    if (fromIndex < overIndex && index > fromIndex && index <= overIndex) return -rowStride();
    if (overIndex < fromIndex && index >= overIndex && index < fromIndex) return rowStride();
    return 0;
  };

  const renderRow = (id: string, index: number): JSX.Element => {
    const rowItem = rowItemFor(id);
    const selected = (): boolean => props.selected === id;
    let row: NodeMirror | undefined;
    createGesture({
      region: { node: () => row },
      panSlop: 6,
      onDown: () => choose(id, false),
      onPanStart: () => {
        if (!reorderActive()) return;
        const fromIndex = itemIds().indexOf(id);
        if (fromIndex < 0) return;
        setDragState({ fromIndex, overIndex: fromIndex, dy: 0 });
      },
      onPanMove: (contact) => {
        const cur = dragState();
        if (!cur || !reorderActive()) return;
        const overIndex = clampSlot(
          cur.fromIndex + Math.round(contact.dy / rowStride()),
          itemIds().length,
        );
        setDragState({ fromIndex: cur.fromIndex, overIndex, dy: contact.dy });
      },
      onPanEnd: () => {
        const cur = dragState();
        setDragState(null);
        if (!cur || cur.fromIndex === cur.overIndex) return;
        const r = props.reorder;
        if (!r || (r.canDrop && !r.canDrop(cur.fromIndex, cur.overIndex))) return;
        r.onReorder(cur.fromIndex, cur.overIndex);
      },
      onCancel: () => {
        setDragState(null);
      },
    });
    const menu = (): readonly ContextMenuItem[] | undefined =>
      props.rowMenu ? props.rowMenu(rowItem()) : undefined;
    const isActive = (): boolean => dragState()?.fromIndex === index;
    return (
      <View
        debugName="ThreadListLift"
        class="w-full"
        style={{
          height: rowHeight(),
          translateY: rowShift(index),
          zIndex: isActive() ? 10 : 0,
        }}
      >
        <View
          focusable
          selected={selected()}
          layoutTransition={dragState() !== null ? false : { mode: "position" }}
          nodeRef={(node) => {
            row = node;
            rowNodes.set(id, node);
            onCleanup(() => {
              if (rowNodes.get(id) === node) rowNodes.delete(id);
            });
          }}
          onPress={() => choose(id, false)}
          menu={menu()}
          onMenu={props.onRowMenu ? (menuId) => props.onRowMenu?.(rowItem(), menuId) : undefined}
          accessibilityLabel={
            props.accessibilityLabel ? props.accessibilityLabel(rowItem()) : defaultTitle(rowItem())
          }
          ariaRole="listitem"
          class={threadListRowClass(selected(), props.pressScale === true)}
          style={{
            height: rowHeight(),
            marginL: 8,
            marginR: 8,
            opacity: isActive() ? 0.92 : 1,
          }}
        >
          {rowBody(rowItem, selected)}
        </View>
      </View>
    );
  };

  return (
    <View class={props.class ?? threadListShellClass()} debugName={props.debugName ?? "ThreadList"}>
      <List
        class={`${threadScrollClass()} h-full w-full min-h-0`}
        itemCount={itemIds().length}
        itemKeys={itemIds()}
        estimatedSize={rowStride()}
        gap={rowGap()}
        paddingStart={CONTENT_PAD_TOP}
        paddingEnd={CONTENT_PAD_BOTTOM}
        ref={(node) => {
          listNode = node;
        }}
      >
        {(index) => {
          const id = itemIds()[index];
          return id !== undefined ? renderRow(id, index) : null;
        }}
      </List>
    </View>
  );
}
