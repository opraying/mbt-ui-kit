// Bounded collections for tool UIs that run for hours (DevTools panels, logs,
// histories): every list fed by a stream keeps at most `limit` items, the
// oldest dropped first. Pure; no Solid.

/** `list` followed by `items`, keeping the newest `limit`. A new array, so it
 *  can feed a signal; `list` is not touched. */
export function appendBounded<T>(list: readonly T[], items: readonly T[], limit: number): T[] {
  const keep = Math.max(0, Math.floor(limit));
  const total = list.length + items.length;
  if (total <= keep) return [...list, ...items];
  if (items.length >= keep) return items.slice(items.length - keep);
  return [...list.slice(total - keep), ...items];
}

/** The newest `limit` items of `list` (a copy). */
export function newest<T>(list: readonly T[], limit: number): T[] {
  const keep = Math.max(0, Math.floor(limit));
  return list.length > keep ? list.slice(list.length - keep) : list.slice();
}

/** A fixed-capacity FIFO: `push` past `limit` drops the oldest (counted in
 *  `dropped`). For queues a consumer drains (`take`). */
export class Ring<T> {
  readonly limit: number;
  /** Items dropped since the last `take` (the consumer was too slow). */
  dropped = 0;
  private items: T[] = [];
  private head = 0;

  constructor(limit: number) {
    this.limit = Math.max(1, Math.floor(limit));
  }

  get size(): number {
    return this.items.length - this.head;
  }

  push(item: T): void {
    this.items.push(item);
    if (this.size > this.limit) {
      this.head += 1;
      this.dropped += 1;
    }
    // Compact now and then instead of shifting per push.
    if (this.head > this.limit) {
      this.items = this.items.slice(this.head);
      this.head = 0;
    }
  }

  /** Everything queued, oldest first; empties the ring. */
  take(): T[] {
    const out = this.head === 0 ? this.items : this.items.slice(this.head);
    this.items = [];
    this.head = 0;
    this.dropped = 0;
    return out;
  }

  clear(): void {
    this.items = [];
    this.head = 0;
    this.dropped = 0;
  }

  toArray(): T[] {
    return this.items.slice(this.head);
  }
}
