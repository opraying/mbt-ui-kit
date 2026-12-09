// A signal whose value survives relaunches: settings, panel choices, split
// sizes. Apple hosts keep it in the app's UserDefaults suite (`defaults`
// binding, no grant); elsewhere it lives for the process (memory). Values
// are JSON. A stored value of the wrong shape falls back to `initial`, and
// a stored object is merged over `initial`, so a key added later gets its
// default.

import { createSignal, type Accessor } from "@holt/jsx/reactive";
import { readDefaultJson, writeDefaultJson } from "@holt/core/runtime/internal/defaults";

/** Where persisted values live. Tests swap it with `setPersistBackend`. */
export interface PersistBackend {
  /** JSON text, or `""` when nothing is stored. */
  read(key: string): string;
  write(key: string, json: string): void;
}

const memory = new Map<string, string>();

const hostBackend: PersistBackend = {
  read(key) {
    try {
      return readDefaultJson(key);
    } catch {
      return memory.get(key) ?? "";
    }
  },
  write(key, json) {
    memory.set(key, json);
    try {
      writeDefaultJson(key, json);
    } catch {
      // No host store: this process only.
    }
  },
};

let backend: PersistBackend = hostBackend;

/** Use `next` (tests), or the host store again with no argument. */
export function setPersistBackend(next?: PersistBackend): void {
  backend = next ?? hostBackend;
}

/** A map-backed store for tests and previews. */
export function memoryPersistBackend(seed: Record<string, unknown> = {}): PersistBackend & {
  readonly data: Map<string, string>;
} {
  const data = new Map(Object.entries(seed).map(([key, value]) => [key, JSON.stringify(value)]));
  return {
    data,
    read: (key) => data.get(key) ?? "",
    write: (key, json) => {
      data.set(key, json);
    },
  };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

/**
 * Decode stored JSON against `initial`: same primitive type, or for a plain
 * object every key of `initial` with a value of the same type (others keep
 * their default). `allowed`, when given, lists the accepted values.
 */
export function decodePersisted<T>(json: string, initial: T, allowed?: readonly T[]): T {
  if (json === "") return initial;
  let value: unknown;
  try {
    value = JSON.parse(json);
  } catch {
    return initial;
  }
  if (isRecord(initial)) {
    if (!isRecord(value)) return initial;
    const out: Record<string, unknown> = { ...initial };
    for (const [key, fallback] of Object.entries(initial)) {
      const stored = value[key];
      if (
        stored !== undefined &&
        typeof stored === typeof fallback &&
        Array.isArray(stored) === Array.isArray(fallback)
      ) {
        out[key] = stored;
      }
    }
    return out as T;
  }
  if (typeof value !== typeof initial || Array.isArray(value) !== Array.isArray(initial))
    return initial;
  if (allowed && !allowed.includes(value as T)) return initial;
  return value as T;
}

export interface PersistedOptions<T> {
  /** The only values accepted from the store (an enum setting). */
  allowed?: readonly T[] | undefined;
}

/**
 * `[value, setValue]` like `createSignal`, read once from the store under
 * `key` and written back on every change.
 */
export function createPersisted<T>(
  key: string,
  initial: T,
  options: PersistedOptions<T> = {},
): [Accessor<T>, (next: T | ((prev: T) => T)) => T] {
  const [value, setValue] = createSignal<T>(
    decodePersisted(backend.read(key), initial, options.allowed),
    {
      equals: false,
    },
  );
  const set = (next: T | ((prev: T) => T)): T => {
    const resolved = typeof next === "function" ? (next as (prev: T) => T)(value()) : next;
    setValue(() => resolved);
    backend.write(key, JSON.stringify(resolved));
    return resolved;
  };
  return [value, set];
}
