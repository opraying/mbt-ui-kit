// Pure value inspection for ObjectInspector: previews (`{a: 1, b: "x", …}`),
// expandable rows keyed by path, and a syntax tone per value kind.

import type { CodeTone } from "./tool-classes.ts";

export type ValueKind =
  | "string"
  | "number"
  | "bigint"
  | "boolean"
  | "null"
  | "undefined"
  | "symbol"
  | "function"
  | "array"
  | "object";

const LAZY = Symbol.for("holt.kit.lazyValue");

/**
 * A value whose children load on demand (a paused debugger's remote object,
 * a large server-side tree): its own kind and preview, and `children` once
 * they arrived (`undefined`: not loaded yet; the inspector shows "Loading…"
 * and asks its `load` callback). Rebuild it with children to show them.
 */
export interface LazyValue {
  readonly [LAZY]: true;
  readonly kind: ValueKind;
  readonly preview: string;
  readonly children: readonly (readonly [string, unknown])[] | undefined;
  /** The consumer's handle for loading (e.g. a remote object id). */
  readonly id: string;
}

export function lazyValue(
  kind: ValueKind,
  preview: string,
  id: string,
  children?: readonly (readonly [string, unknown])[] | undefined,
): LazyValue {
  return { [LAZY]: true, kind, preview, id, children };
}

export function isLazy(value: unknown): value is LazyValue {
  return typeof value === "object" && value !== null && LAZY in value;
}

export function kindOf(value: unknown): ValueKind {
  if (value === null) return "null";
  if (isLazy(value)) return value.kind;
  if (Array.isArray(value)) return "array";
  const type = typeof value;
  return type as ValueKind;
}

export function toneOf(kind: ValueKind): CodeTone {
  switch (kind) {
    case "string":
      return "string";
    case "number":
    case "bigint":
      return "number";
    case "boolean":
    case "null":
    case "undefined":
    case "symbol":
      return "literal";
    case "function":
      return "muted";
    default:
      return "plain";
  }
}

const IDENT = /^[A-Za-z_$][\w$]*$/;

function keyText(key: string): string {
  return IDENT.test(key) ? key : JSON.stringify(key);
}

function scalar(value: unknown, kind: ValueKind, quote: boolean): string {
  switch (kind) {
    case "string":
      return quote ? JSON.stringify(value) : String(value);
    case "bigint":
      return `${String(value)}n`;
    case "function": {
      const name = (value as { name?: string }).name;
      return name ? `ƒ ${name}()` : "ƒ ()";
    }
    case "symbol":
      return String(value);
    default:
      return String(value);
  }
}

/**
 * One-line preview within ~`budget` chars. Nested containers collapse to
 * `{…}` / `Array(n)`; truncation ends with `…`.
 */
export function previewValue(value: unknown, budget = 80): string {
  if (isLazy(value)) return value.preview;
  const kind = kindOf(value);
  if (kind === "array") {
    const items = value as readonly unknown[];
    const parts: string[] = [];
    let used = 0;
    for (const item of items) {
      const text = shortPreview(item);
      if (used + text.length > budget) {
        parts.push("…");
        break;
      }
      parts.push(text);
      used += text.length + 2;
    }
    return `(${items.length}) [${parts.join(", ")}]`;
  }
  if (kind === "object") {
    const entries = Object.entries(value as Record<string, unknown>);
    const parts: string[] = [];
    let used = 0;
    for (const [key, item] of entries) {
      const text = `${keyText(key)}: ${shortPreview(item)}`;
      if (used + text.length > budget) {
        parts.push("…");
        break;
      }
      parts.push(text);
      used += text.length + 2;
    }
    return `{${parts.join(", ")}}`;
  }
  return scalar(value, kind, true);
}

function shortPreview(value: unknown): string {
  if (isLazy(value))
    return value.preview.length > 40 ? `${value.preview.slice(0, 39)}…` : value.preview;
  const kind = kindOf(value);
  if (kind === "array") return `Array(${(value as readonly unknown[]).length})`;
  if (kind === "object") return Object.keys(value as object).length === 0 ? "{}" : "{…}";
  const text = scalar(value, kind, true);
  return text.length > 40 ? `${text.slice(0, 39)}…` : text;
}

export interface ValueRow {
  /** Stable key: "$" for the root, then `.key` / `[index]` segments. */
  path: string;
  depth: number;
  /** Property name or index; "" for the root. */
  key: string;
  kind: ValueKind;
  /** Collapsed preview for containers, the literal for scalars. */
  preview: string;
  expandable: boolean;
  expanded: boolean;
  /** Children count for containers. */
  size?: number | undefined;
  /** A synthetic "… n more" (or "Loading…") row under a container. */
  more?: boolean | undefined;
  /** A lazy container opened before its children arrived. */
  loading?: boolean | undefined;
  /** The inspected value at this row (for copy / reveal). */
  value?: unknown;
}

export interface ObjectRowsOptions {
  /** Children shown per container before a "… n more" row. Default 200. */
  limit?: number | undefined;
  /** Hide the root row and list its children at depth 0. */
  hideRoot?: boolean | undefined;
}

/** Display rows for `value`; containers open when `expanded` has their path. */
export function objectRows(
  value: unknown,
  expanded: ReadonlySet<string>,
  options: ObjectRowsOptions = {},
): ValueRow[] {
  const limit = options.limit ?? 200;
  const rows: ValueRow[] = [];
  const seen = new Set<object>();
  const visit = (
    current: unknown,
    key: string,
    path: string,
    depth: number,
    show: boolean,
  ): void => {
    const kind = kindOf(current);
    const lazy = isLazy(current);
    const pending = lazy && current.children === undefined;
    let container = kind === "array" || kind === "object";
    if (lazy) container = pending || current.children!.length > 0;
    const entries = container && !pending ? childEntries(current, kind) : [];
    const circular = container && !lazy && seen.has(current as object);
    const expandable = container && (pending || entries.length > 0) && !circular;
    const open = expandable && (!show || expanded.has(path));
    if (show) {
      rows.push({
        path,
        depth,
        key,
        kind,
        preview: lazy
          ? current.preview
          : circular
            ? "[Circular]"
            : container
              ? previewValue(current)
              : scalar(current, kind, true),
        expandable,
        expanded: open,
        value: current,
        ...(container && !pending ? { size: entries.length } : {}),
      });
    }
    if (!open) return;
    if (pending) {
      rows.push({
        path: `${path}…`,
        depth: show ? depth + 1 : depth,
        key: "",
        kind: "undefined",
        preview: "Loading…",
        expandable: false,
        expanded: false,
        more: true,
        loading: true,
      });
      return;
    }
    seen.add(current as object);
    const childDepth = show ? depth + 1 : depth;
    for (const [index, [childKey, child]] of entries.entries()) {
      if (index >= limit) {
        rows.push({
          path: `${path}…`,
          depth: childDepth,
          key: "",
          kind: "undefined",
          preview: `… ${entries.length - limit} more`,
          expandable: false,
          expanded: false,
          more: true,
        });
        break;
      }
      const childPath = kind === "array" ? `${path}[${childKey}]` : `${path}.${childKey}`;
      visit(child, childKey, childPath, childDepth, true);
    }
    seen.delete(current as object);
  };
  visit(value, "", "$", 0, options.hideRoot !== true);
  return rows;
}

function childEntries(value: unknown, kind: ValueKind): (readonly [string, unknown])[] {
  if (isLazy(value)) return value.children ? [...value.children] : [];
  if (kind === "array") return (value as readonly unknown[]).map((item, i) => [String(i), item]);
  return Object.entries(value as Record<string, unknown>);
}

/** Every container path down to `depth` levels, for "expand all". */
export function expandedPaths(value: unknown, depth: number): Set<string> {
  const out = new Set<string>();
  const visit = (current: unknown, path: string, level: number): void => {
    const kind = kindOf(current);
    if ((kind !== "array" && kind !== "object") || level >= depth) return;
    if (isLazy(current) && current.children === undefined) return;
    out.add(path);
    for (const [key, child] of childEntries(current, kind)) {
      visit(child, kind === "array" ? `${path}[${key}]` : `${path}.${key}`, level + 1);
    }
  };
  visit(value, "$", 0);
  return out;
}

/**
 * Structured value from console / eval text. JSON objects and arrays parse;
 * anything else stays a string. Never throws.
 */
export function parseValueText(text: string): { structured: boolean; value: unknown } {
  const trimmed = text.trim();
  const first = trimmed[0];
  if (first === "{" || first === "[") {
    try {
      return { structured: true, value: JSON.parse(trimmed) as unknown };
    } catch {
      return { structured: false, value: text };
    }
  }
  return { structured: false, value: text };
}

/** Copyable text for a value: pretty JSON for containers, raw for strings. */
export function copyableText(value: unknown): string {
  if (isLazy(value)) return value.preview;
  const kind = kindOf(value);
  if (kind === "string") return value as string;
  if (kind === "array" || kind === "object") {
    try {
      return JSON.stringify(value, null, 2);
    } catch {
      return previewValue(value);
    }
  }
  return scalar(value, kind, false);
}
