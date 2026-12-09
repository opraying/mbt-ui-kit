// MessageList / MessageItem gesture surface (Slice C).
// Context menu (right-click) + long-press + optional hover. Preset-agnostic.
// Platform iOS long-press → menu presentation is OX-229; until then the default
// long-press path calls onLongPress or a host present hook when available.

import type { ContextMenuItem, DragOutPayload } from "@holt/jsx/primitives";
import type { MessageListItem } from "./message-list-model.ts";

export type MessageGestureTarget = "row" | "bubble";

export interface MessageGesturePoint {
  x: number;
  y: number;
}

export interface MessageGestures {
  menu?: ((item: MessageListItem) => readonly ContextMenuItem[]) | undefined;
  onMenu?: ((item: MessageListItem, id: string) => void) | undefined;
  /** Touch / trackpad hold. Prefer this over relying on host menu present. */
  onLongPress?: ((item: MessageListItem, point: MessageGesturePoint) => void) | undefined;
  /** Hold duration in virtual seconds. Default: gesture core (~0.5). */
  longPressSeconds?: number | undefined;
  /** Fires with the item on hover in, `undefined` on leave (desktop). */
  onHoverChange?: ((item: MessageListItem | undefined) => void) | undefined;
  /** Optional chrome while hovered; apps supply the UI. */
  actionBar?: ((item: MessageListItem) => JSX.Element | null) | undefined;
  /** Where menu + long-press bind. Default `"row"`. */
  target?: MessageGestureTarget | undefined;
  /** Payload for host drag-out (Finder / other apps). Bound on `target`. */
  dragOut?: ((item: MessageListItem) => DragOutPayload | undefined) | undefined;
  onDragOutStart?: ((item: MessageListItem) => void) | undefined;
}

/** Resolved per-row menu items + handlers (list folds item into closures). */
export interface ResolvedMessageGestures {
  menu?: readonly ContextMenuItem[] | undefined;
  onMenu?: ((id: string) => void) | undefined;
  onLongPress?: ((item: MessageListItem, point: MessageGesturePoint) => void) | undefined;
  longPressSeconds?: number | undefined;
  onHoverChange?: ((item: MessageListItem | undefined) => void) | undefined;
  actionBar?: ((item: MessageListItem) => JSX.Element | null) | undefined;
  target: MessageGestureTarget;
  dragOut?: DragOutPayload | undefined;
  onDragOutStart?: (() => void) | undefined;
}

/** True when the host exposes a point-present context menu (OX-229+). */
export function canPresentContextMenu(): boolean {
  const host = globalThis as {
    __holtPresentContextMenu?: ((nodeId: number, x: number, y: number) => void) | undefined;
  };
  return typeof host.__holtPresentContextMenu === "function";
}

/**
 * Default long-press: app `onLongPress` first; else present the bound platform
 * menu at the contact when the host supports it. Returns whether anything ran.
 */
export function defaultMessageLongPress(
  item: MessageListItem,
  point: MessageGesturePoint,
  gestures: ResolvedMessageGestures,
  nodeId: number | undefined,
): boolean {
  if (gestures.onLongPress) {
    gestures.onLongPress(item, point);
    return true;
  }
  const items = gestures.menu;
  if (!items || items.length === 0 || !gestures.onMenu || nodeId === undefined || nodeId <= 0) {
    return false;
  }
  const host = globalThis as {
    __holtPresentContextMenu?: ((nodeId: number, x: number, y: number) => void) | undefined;
  };
  if (typeof host.__holtPresentContextMenu !== "function") return false;
  host.__holtPresentContextMenu(nodeId, point.x, point.y);
  return true;
}

/** Normalize list-level gestures (default target `"row"`). */
export function mergeMessageGestures(gestures: MessageGestures | undefined): MessageGestures {
  return {
    menu: gestures?.menu,
    onMenu: gestures?.onMenu,
    onLongPress: gestures?.onLongPress,
    longPressSeconds: gestures?.longPressSeconds,
    onHoverChange: gestures?.onHoverChange,
    actionBar: gestures?.actionBar,
    target: gestures?.target ?? "row",
    dragOut: gestures?.dragOut,
    onDragOutStart: gestures?.onDragOutStart,
  };
}

/** Fold list-level gestures down to per-item props for MessageItem. */
export function resolveMessageGestures(
  item: MessageListItem,
  gestures: MessageGestures | undefined,
): ResolvedMessageGestures {
  const target = gestures?.target ?? "row";
  const menu = gestures?.menu?.(item);
  const onMenu = gestures?.onMenu ? (id: string) => gestures.onMenu!(item, id) : undefined;
  return {
    menu,
    onMenu,
    onLongPress: gestures?.onLongPress,
    longPressSeconds: gestures?.longPressSeconds,
    onHoverChange: gestures?.onHoverChange,
    actionBar: gestures?.actionBar,
    target,
    dragOut: gestures?.dragOut?.(item),
    onDragOutStart: gestures?.onDragOutStart ? () => gestures.onDragOutStart!(item) : undefined,
  };
}
