import { findPane, makePane, panesOf, replaceNode, uid } from "./layout.ts";
import type { Node, Tab } from "./types.ts";

/** Split the focused pane. Returns the new pane id, or null. */
export function splitFocused(tab: Tab, vertical: boolean): number | null {
  const found = findPane(tab.root, tab.focus);
  if (!found) return null;
  const pane = panesOf(tab.root).find((item) => item.id === tab.focus);
  if (!pane) return null;
  const created = makePane();
  const splitNode: Node = {
    kind: "split",
    id: uid(),
    vertical,
    ratio: 0.5,
    a: { kind: "pane", pane },
    b: { kind: "pane", pane: created },
  };
  tab.root = found.parent ? replaceNode(tab.root, found.node, splitNode) : splitNode;
  tab.focus = created.id;
  tab.zoom = null;
  return created.id;
}

/**
 * Close the focused pane. Sibling replaces the split.
 * Returns false when the tab has a single pane (caller decides tab close).
 */
export function closeFocused(tab: Tab): boolean {
  const found = findPane(tab.root, tab.focus);
  if (!found?.parent || !found.side || found.node.kind !== "pane") return false;
  const sibling = found.side === "a" ? found.parent.b : found.parent.a;
  tab.root = replaceNode(tab.root, found.parent as Node, sibling);
  tab.zoom = null;
  tab.focus = panesOf(tab.root)[0]?.id ?? tab.focus;
  return true;
}
