// Pure table state for DataTable: sort cycling, stable sorted order, column
// width clamping, and keyboard selection. No Solid, no host — unit-tested.

export type SortDirection = "asc" | "desc";

export interface SortState {
  column: string;
  direction: SortDirection;
}

export type SortValue = string | number | boolean | undefined | null;

/** Header click: unsorted → ascending → descending → unsorted. */
export function nextSort(current: SortState | undefined, column: string): SortState | undefined {
  if (!current || current.column !== column) return { column, direction: "asc" };
  if (current.direction === "asc") return { column, direction: "desc" };
  return undefined;
}

function compareValues(a: SortValue, b: SortValue): number {
  const aMissing = a === undefined || a === null || a === "";
  const bMissing = b === undefined || b === null || b === "";
  // Missing values sort last in both directions' natural reading.
  if (aMissing || bMissing) return aMissing === bMissing ? 0 : aMissing ? 1 : -1;
  if (typeof a === "number" && typeof b === "number") return a - b;
  if (typeof a === "boolean" && typeof b === "boolean") return a === b ? 0 : a ? -1 : 1;
  return String(a).localeCompare(String(b), undefined, { numeric: true, sensitivity: "base" });
}

/**
 * Row indices in display order. Stable: equal keys keep source order, so a
 * live table that appends does not shuffle ties. Missing values stay last.
 */
export function sortedOrder<T>(
  rows: readonly T[],
  value: ((row: T) => SortValue) | undefined,
  direction: SortDirection | undefined,
): number[] {
  const order = rows.map((_, index) => index);
  if (!value || !direction) return order;
  const keys = rows.map(value);
  const sign = direction === "asc" ? 1 : -1;
  order.sort((a, b) => {
    const ka = keys[a];
    const kb = keys[b];
    const aMissing = ka === undefined || ka === null || ka === "";
    const bMissing = kb === undefined || kb === null || kb === "";
    if (aMissing || bMissing) {
      if (aMissing !== bMissing) return aMissing ? 1 : -1;
      return a - b;
    }
    const c = compareValues(ka, kb) * sign;
    return c !== 0 ? c : a - b;
  });
  return order;
}

export const MIN_COLUMN_WIDTH = 36;
export const MAX_COLUMN_WIDTH = 1200;

export function clampWidth(
  width: number,
  min: number = MIN_COLUMN_WIDTH,
  max: number = MAX_COLUMN_WIDTH,
): number {
  if (!Number.isFinite(width)) return min;
  return Math.round(Math.min(Math.max(width, min), Math.max(min, max)));
}

export type SelectionKey = "ArrowUp" | "ArrowDown" | "Home" | "End" | "PageUp" | "PageDown";

/**
 * Next selected display index for a navigation key. -1 means nothing is
 * selected; the first ArrowDown selects row 0 and the first ArrowUp the last.
 */
export function moveSelection(
  current: number,
  key: SelectionKey,
  count: number,
  page: number = 10,
): number {
  if (count <= 0) return -1;
  const last = count - 1;
  const step = Math.max(1, page);
  if (key === "Home") return 0;
  if (key === "End") return last;
  if (current < 0 || current > last) {
    return key === "ArrowUp" || key === "PageUp" ? last : 0;
  }
  if (key === "ArrowUp") return Math.max(0, current - 1);
  if (key === "ArrowDown") return Math.min(last, current + 1);
  if (key === "PageUp") return Math.max(0, current - step);
  return Math.min(last, current + step);
}

/** Rows that fit a viewport, at least one. */
export function rowsPerPage(viewport: number, rowHeight: number): number {
  if (rowHeight <= 0) return 1;
  return Math.max(1, Math.floor(viewport / rowHeight) - 1);
}

/** Case-insensitive substring match over a row's searchable text. */
export function matchesQuery(text: string, query: string): boolean {
  const q = query.trim().toLowerCase();
  if (q === "") return true;
  return text.toLowerCase().includes(q);
}
