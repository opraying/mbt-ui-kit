// Keyboard and press helpers shared by DataTable and TreeView.

import { onCleanup } from "@holt/jsx/reactive";
import { onKey, type KeyEvent } from "@holt/core/runtime/host";
import { simulationHz, virtualFrame } from "@holt/core/runtime/clock";
import { hostPressCounts } from "@holt/core/focus/focus";

export type ListKey =
  | "ArrowUp"
  | "ArrowDown"
  | "ArrowLeft"
  | "ArrowRight"
  | "Home"
  | "End"
  | "PageUp"
  | "PageDown"
  | "Enter";

const KEYS = new Set<string>([
  "ArrowUp",
  "ArrowDown",
  "ArrowLeft",
  "ArrowRight",
  "Home",
  "End",
  "PageUp",
  "PageDown",
  "Enter",
]);

/**
 * Navigation keys while `active()` holds. The handler returns true when it
 * used the key; the event is then consumed (no d-pad latch, no other list).
 * Keys with ⌘ / ⌃ / ⌥ pass through to menus and keymaps.
 */
export function useListKeys(
  active: () => boolean,
  handler: (key: ListKey, event: KeyEvent) => boolean,
): void {
  onCleanup(
    onKey((event) => {
      if (event.type !== "keydown" || !KEYS.has(event.key)) return;
      if (event.mods.meta || event.mods.ctrl || event.mods.alt) return;
      if (!active()) return;
      return handler(event.key as ListKey, event) ? true : undefined;
    }),
  );
}

/** Second press on the same key within `ms` of virtual time is an activation
 *  (double click). The window is the frame clock, compared in integers:
 *  350ms is 21 frames at 60Hz. A stalled frame does not expire it, so a
 *  replay sees the same interval. A fallback for hosts without click counts:
 *  once the host has sent one (`onPressCount`), this always answers false so
 *  activation fires once. */
export function createDoublePress(ms = 350): (key: string | number) => boolean {
  let lastKey: string | number | undefined;
  let lastAt = 0;
  return (key) => {
    if (hostPressCounts()) return false;
    const now = virtualFrame();
    const double = key === lastKey && (now - lastAt) * 1000 < ms * simulationHz();
    lastKey = double ? undefined : key;
    lastAt = double ? 0 : now;
    return double;
  };
}
