// Pure tree state for TreeView: flatten an expandable tree into display rows
// and resolve the Finder/DevTools keyboard model. Ids are the caller's keys.

export type TreeId = string | number;

export interface TreeSource<N> {
  id(node: N): TreeId;
  children(node: N): readonly N[];
}

export interface TreeRow<N> {
  node: N;
  id: TreeId;
  depth: number;
  expandable: boolean;
  expanded: boolean;
  /** Display index of the parent row, -1 for a root. */
  parent: number;
}

/**
 * Visible rows, depth-first. A node is open when `expanded` has its id
 * (or, with `collapsed` semantics, when the set lacks it). `match` keeps a
 * node and its ancestors; descendants of a hidden branch do not show.
 */
export function flattenTree<N>(
  roots: readonly N[],
  source: TreeSource<N>,
  open: (id: TreeId, node: N, depth: number) => boolean,
  match?: ((node: N) => boolean) | undefined,
): TreeRow<N>[] {
  const rows: TreeRow<N>[] = [];
  const keep = match ? keepSet(roots, source, match) : undefined;
  const walk = (node: N, depth: number, parent: number): void => {
    const id = source.id(node);
    if (keep && !keep.has(id)) return;
    const children = source.children(node);
    const expandable = children.length > 0;
    // A filter opens every kept branch so matches are visible.
    const expanded = expandable && (keep ? true : open(id, node, depth));
    const index = rows.length;
    rows.push({ node, id, depth, expandable, expanded, parent });
    if (!expanded) return;
    for (const child of children) walk(child, depth + 1, index);
  };
  for (const root of roots) walk(root, 0, -1);
  return rows;
}

function keepSet<N>(
  roots: readonly N[],
  source: TreeSource<N>,
  match: (node: N) => boolean,
): Set<TreeId> {
  const keep = new Set<TreeId>();
  const visit = (node: N): boolean => {
    let any = match(node);
    for (const child of source.children(node)) {
      if (visit(child)) any = true;
    }
    if (any) keep.add(source.id(node));
    return any;
  };
  for (const root of roots) visit(root);
  return keep;
}

export type TreeKey = "ArrowUp" | "ArrowDown" | "ArrowLeft" | "ArrowRight" | "Home" | "End";

export interface TreeMove {
  /** New selected display index. */
  select: number;
  /** Id whose expansion flips. */
  toggle?: TreeId | undefined;
}

/**
 * Left collapses an open row, else moves to the parent. Right expands a
 * closed row, else moves to the first child. Up / Down / Home / End walk.
 */
export function treeKeyMove<N>(
  rows: readonly TreeRow<N>[],
  current: number,
  key: TreeKey,
): TreeMove {
  const last = rows.length - 1;
  if (last < 0) return { select: -1 };
  if (current < 0 || current > last) {
    return { select: key === "ArrowUp" || key === "End" ? last : 0 };
  }
  const row = rows[current]!;
  switch (key) {
    case "ArrowUp":
      return { select: Math.max(0, current - 1) };
    case "ArrowDown":
      return { select: Math.min(last, current + 1) };
    case "Home":
      return { select: 0 };
    case "End":
      return { select: last };
    case "ArrowLeft":
      if (row.expandable && row.expanded) return { select: current, toggle: row.id };
      return { select: row.parent >= 0 ? row.parent : current };
    case "ArrowRight":
      if (row.expandable && !row.expanded) return { select: current, toggle: row.id };
      if (row.expandable && current < last && rows[current + 1]!.parent === current) {
        return { select: current + 1 };
      }
      return { select: current };
  }
}

/** Every id from the root down to `id` (inclusive), or [] when absent. */
export function pathTo<N>(roots: readonly N[], source: TreeSource<N>, id: TreeId): TreeId[] {
  const path: TreeId[] = [];
  const visit = (node: N): boolean => {
    path.push(source.id(node));
    if (source.id(node) === id) return true;
    for (const child of source.children(node)) {
      if (visit(child)) return true;
    }
    path.pop();
    return false;
  };
  for (const root of roots) {
    if (visit(root)) return path;
  }
  return [];
}
