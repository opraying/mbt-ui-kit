/** Nestable split layout math. Content-agnostic. */

import type { Gap, Node, Pane, Rect, Split, SplitMotion, Tab } from "./types.ts";

export const PAD = 8;
export const GAP = 8;
export const HIT = 14;
export const HEADER = 52;
/** Per-frame fraction toward the target rect (3DS shell step). */
export const EASE = 0.18;

let nextId = 1;
export const uid = (): number => nextId++;

export const makePane = (): Pane => ({ id: uid(), bounds: { x: 0, y: 0, w: 0, h: 0 } });

export const makeTab = (): Tab => {
  const pane = makePane();
  return { id: uid(), root: { kind: "pane", pane }, focus: pane.id, zoom: null };
};

export function clamp(value: number): number {
  return Math.min(0.82, Math.max(0.18, value));
}

export function lerp(from: number, to: number): number {
  const next = from + (to - from) * EASE;
  return Math.abs(to - next) < 0.5 ? to : next;
}

export function shrink(rect: Rect, by: number): Rect {
  return {
    x: rect.x + rect.w * by * 0.5,
    y: rect.y + rect.h * by * 0.5,
    w: rect.w * (1 - by),
    h: rect.h * (1 - by),
  };
}

export function sameRect(a: Rect, b: Rect): boolean {
  return a.x === b.x && a.y === b.y && a.w === b.w && a.h === b.h;
}

export function panesOf(node: Node, out: Pane[] = []): Pane[] {
  if (node.kind === "pane") out.push(node.pane);
  else {
    panesOf(node.a, out);
    panesOf(node.b, out);
  }
  return out;
}

export function splitsOf(node: Node, out: Split[] = []): Split[] {
  if (node.kind === "pane") return out;
  out.push(node);
  splitsOf(node.a, out);
  splitsOf(node.b, out);
  return out;
}

export function findPane(
  node: Node,
  id: number,
  parent: Split | null = null,
  side: "a" | "b" | null = null,
): { node: Node; parent: Split | null; side: "a" | "b" | null } | null {
  if (node.kind === "pane") return node.pane.id === id ? { node, parent, side } : null;
  return findPane(node.a, id, node, "a") ?? findPane(node.b, id, node, "b");
}

export function findSplit(node: Node, id: number): Split | null {
  if (node.kind === "pane") return null;
  if (node.id === id) return node;
  return findSplit(node.a, id) ?? findSplit(node.b, id);
}

export function replaceNode(node: Node, target: Node, next: Node): Node {
  if (node === target) return next;
  if (node.kind === "pane") return node;
  return { ...node, a: replaceNode(node.a, target, next), b: replaceNode(node.b, target, next) };
}

export function place(
  node: Node,
  rect: Rect,
  geom: Map<number, Gap>,
  motion?: Map<number, SplitMotion>,
): void {
  if (node.kind === "pane") {
    node.pane.bounds = rect;
    return;
  }
  if (rect.w < 1 || rect.h < 1) return;
  const live = motion?.get(node.id);
  const ratio = live?.ratio ?? node.ratio;
  const gap = live?.gap ?? GAP;
  if (node.vertical) {
    const inner = Math.max(0, rect.h - gap);
    const ah = inner * ratio;
    place(node.a, { x: rect.x, y: rect.y, w: rect.w, h: ah }, geom, motion);
    place(
      node.b,
      { x: rect.x, y: rect.y + ah + gap, w: rect.w, h: Math.max(0, inner - ah) },
      geom,
      motion,
    );
    geom.set(node.id, { axis: "y", span: Math.max(inner, 1) });
    return;
  }
  const inner = Math.max(0, rect.w - gap);
  const aw = inner * ratio;
  place(node.a, { x: rect.x, y: rect.y, w: aw, h: rect.h }, geom, motion);
  place(
    node.b,
    { x: rect.x + aw + gap, y: rect.y, w: Math.max(0, inner - aw), h: rect.h },
    geom,
    motion,
  );
  geom.set(node.id, { axis: "x", span: Math.max(inner, 1) });
}

export function layoutBox(viewport: { w: number; h: number }, band: number): Rect {
  return {
    x: PAD,
    y: PAD,
    w: Math.max(1, viewport.w - PAD * 2),
    h: Math.max(1, viewport.h - band - PAD * 2),
  };
}

export function gridFor(bounds: Rect): { w: number; h: number } {
  return {
    w: Math.max(1, Math.round(bounds.w - 8)),
    h: Math.max(1, Math.round(bounds.h - 36)),
  };
}

export function tileClass(index: number): string {
  switch (index % 3) {
    case 0:
      return "h-4 w-4 shrink-0 rounded bg-[#1d2420]";
    case 1:
      return "h-4 w-4 shrink-0 rounded bg-[#245c3a]";
    default:
      return "h-4 w-4 shrink-0 rounded bg-[#3d4f34]";
  }
}
