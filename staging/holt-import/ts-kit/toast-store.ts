// Guest toast queue (Phase 2 lite): timeouts + max visible.
// Placement stays on host ToastStack via ToastRegion.
// Full MoonBit ToastManager (pause-on-expand, springs) is still deferred —
// see private/migration/toast-host-plan.md Phase 2.

import { createSignal, onCleanup } from "@holt/jsx/reactive";
import type { ToastItem } from "./toast.tsx";

export interface ToastPushInput {
  title: string;
  description?: string | undefined;
  /** Auto-dismiss after ms. `0` / omit = no timeout. Default 4000. */
  durationMs?: number | undefined;
  id?: string | undefined;
}

export interface ToastStoreOptions {
  /** Cap visible toasts; older ones are dropped from the head. Default 3. */
  maxVisible?: number | undefined;
  /** Default auto-dismiss for pushes without durationMs. Default 4000. */
  defaultDurationMs?: number | undefined;
}

export interface ToastStore {
  readonly getToasts: () => readonly ToastItem[];
  readonly subscribe: (listener: () => void) => () => void;
  readonly push: (input: ToastPushInput) => string;
  readonly dismiss: (id: string) => void;
  readonly clear: () => void;
}

let seq = 0;

/** Headless ordered toast list with optional per-item timeouts. */
export function createToastStore(options: ToastStoreOptions = {}): ToastStore {
  const maxVisible = Math.max(1, options.maxVisible ?? 3);
  const defaultDurationMs = options.defaultDurationMs ?? 4000;
  let toasts: ToastItem[] = [];
  const timers = new Map<string, ReturnType<typeof setTimeout>>();
  const listeners = new Set<() => void>();

  const emit = (): void => {
    for (const listener of listeners) listener();
  };

  const clearTimer = (id: string): void => {
    const handle = timers.get(id);
    if (handle !== undefined) {
      clearTimeout(handle);
      timers.delete(id);
    }
  };

  const trim = (): void => {
    while (toasts.length > maxVisible) {
      const dropped = toasts[0];
      toasts = toasts.slice(1);
      if (dropped) clearTimer(dropped.id);
    }
  };

  return {
    getToasts: () => toasts,
    subscribe: (listener) => {
      listeners.add(listener);
      return () => {
        listeners.delete(listener);
      };
    },
    push: (input) => {
      seq += 1;
      const id = input.id ?? `toast-${seq}`;
      const item: ToastItem = {
        id,
        title: input.title,
        description: input.description,
      };
      toasts = [...toasts.filter((t) => t.id !== id), item];
      trim();
      clearTimer(id);
      const duration =
        input.durationMs === undefined ? defaultDurationMs : Math.max(0, input.durationMs);
      if (duration > 0) {
        timers.set(
          id,
          setTimeout(() => {
            timers.delete(id);
            toasts = toasts.filter((t) => t.id !== id);
            emit();
          }, duration),
        );
      }
      emit();
      return id;
    },
    dismiss: (id) => {
      clearTimer(id);
      const next = toasts.filter((t) => t.id !== id);
      if (next.length === toasts.length) return;
      toasts = next;
      emit();
    },
    clear: () => {
      for (const id of timers.keys()) clearTimer(id);
      if (toasts.length === 0) return;
      toasts = [];
      emit();
    },
  };
}

/** Solid accessor over a toast store (re-renders on push/dismiss). */
export function useToastStore(store: ToastStore): () => readonly ToastItem[] {
  const [list, setList] = createSignal(store.getToasts());
  onCleanup(
    store.subscribe(() => {
      setList(store.getToasts());
    }),
  );
  return list;
}
