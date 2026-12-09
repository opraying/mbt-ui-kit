// Number formatting for tool panes: durations, byte sizes, counts, and the
// span a set of timed items covers (waterfalls, traces).

/** `0.42 ms`, `12.3 ms`, `845 ms`, `1.24 s`, `2m 05s`. */
export function formatDuration(ms: number | undefined): string {
  if (ms === undefined || !Number.isFinite(ms) || ms < 0) return "—";
  if (ms < 1) return `${ms.toFixed(2)} ms`;
  if (ms < 100) return `${ms.toFixed(1)} ms`;
  if (ms < 1000) return `${Math.round(ms)} ms`;
  if (ms < 60_000) return `${(ms / 1000).toFixed(2)} s`;
  const minutes = Math.floor(ms / 60_000);
  const seconds = Math.round((ms % 60_000) / 1000);
  return `${minutes}m ${String(seconds).padStart(2, "0")}s`;
}

/** `512 B`, `1.5 kB`, `2.25 MB`, `1.1 GB` (1000-based, like DevTools). */
export function formatBytes(bytes: number | undefined): string {
  if (bytes === undefined || !Number.isFinite(bytes) || bytes < 0) return "—";
  if (bytes < 1000) return `${Math.round(bytes)} B`;
  if (bytes < 1_000_000) return `${(bytes / 1000).toFixed(1)} kB`;
  if (bytes < 1_000_000_000) return `${(bytes / 1_000_000).toFixed(2)} MB`;
  return `${(bytes / 1_000_000_000).toFixed(1)} GB`;
}

/** `950`, `12.4k`, `3.2M`. */
export function formatCount(value: number | undefined): string {
  if (value === undefined || !Number.isFinite(value)) return "—";
  const abs = Math.abs(value);
  if (abs < 1000) return String(Math.round(value));
  if (abs < 1_000_000) return `${(value / 1000).toFixed(1)}k`;
  return `${(value / 1_000_000).toFixed(1)}M`;
}

export interface TimedItem {
  start: number;
  /** Absent while in flight: the item runs to `now`. */
  end?: number | undefined;
}

export interface TimeRange {
  start: number;
  end: number;
  /** end - start, at least 1 so ratios never divide by zero. */
  span: number;
}

/** The window a waterfall draws: earliest start to latest end (or `now`
 *  for items still in flight). */
export function timeRange(items: readonly TimedItem[], now?: number): TimeRange {
  let start = Infinity;
  let end = -Infinity;
  for (const item of items) {
    if (!Number.isFinite(item.start)) continue;
    start = Math.min(start, item.start);
    const stop = item.end ?? now ?? item.start;
    end = Math.max(end, stop, item.start);
  }
  if (!Number.isFinite(start)) return { start: 0, end: 1, span: 1 };
  return { start, end, span: Math.max(1, end - start) };
}

/** Bar geometry inside `range` as grow weights: lead gap, bar, tail gap. */
export function barWeights(
  item: TimedItem,
  range: TimeRange,
  now?: number,
): { lead: number; bar: number; tail: number } {
  const start = Math.max(range.start, Math.min(range.end, item.start));
  const stop = Math.max(start, Math.min(range.end, item.end ?? now ?? item.start));
  const lead = (start - range.start) / range.span;
  const bar = Math.max(0.004, (stop - start) / range.span);
  const tail = Math.max(0, 1 - lead - bar);
  return { lead, bar, tail };
}

/** `value / max` clamped to 0..1 (0 when max <= 0). */
export function fraction(value: number, max: number): number {
  if (!(max > 0) || !Number.isFinite(value)) return 0;
  return Math.max(0, Math.min(1, value / max));
}
