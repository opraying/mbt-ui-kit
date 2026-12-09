// Streaming syntax highlight for markdown code blocks + CodeView (OX-205).
//
// Mirrors the frame-host / holt-highlight contract on the guest side:
//   - line-start resume cache keyed by (language, prefix-to-resume)
//   - ~2ms budget: over budget → plain monospace first, complete async
//   - TextMate-ish token classes mapped onto existing CodeTone
//
// Prefer the host mount (`hostSlot("highlight")` → syntect via @holt/highlight
// nativeLink → host_native_export), installed via `installHostHighlightProvider`
// or read on demand. Without one, the built-in multi-language tokenizer still
// resumes at line starts for streaming appends. MessageList highlights only
// through Markdown. Hermes never mounts highlight itself.

import { hostSlot } from "@holt/core/runtime/host-slot";
import type { CodeTone } from "./tool-classes.ts";
import { tokenizeLine, type CodeToken } from "./code-model.ts";

/** ~2ms engine-thread budget, matching holt-highlight::BUDGET_NS. */
export const HIGHLIGHT_BUDGET_MS = 2;

export type HighlightTokenClass =
  | "comment"
  | "keyword"
  | "string"
  | "number"
  | "title"
  | "attr"
  | "built"
  | "deletion"
  | "bold"
  | "italic"
  | "plain";

export interface HighlightSpan {
  /** Byte / UTF-16 start in `code` (JS string index). */
  start: number;
  end: number;
  tone: HighlightTokenClass;
}

export interface HighlightResult {
  spans: HighlightSpan[];
  /** True when this is a plain/partial paint and a complete pass is pending. */
  pending: boolean;
}

export type HighlightProvider = (language: string, code: string) => HighlightResult | null;

let provider: HighlightProvider | undefined;

/** Install a host/native highlighter (typically syntect via holt-highlight). */
export function setHighlightProvider(next: HighlightProvider | undefined): void {
  provider = next;
}

export function getHighlightProvider(): HighlightProvider | undefined {
  return provider;
}

type HostHighlight = {
  tokensNow?: ((language: string, code: string) => string) | undefined;
  tokens?: ((language: string, code: string) => string) | undefined;
  warm?: (() => void) | undefined;
};

function parseHostResult(raw: string): HighlightResult | null {
  try {
    const parsed = JSON.parse(raw) as {
      spans?: Array<{ start?: unknown; end?: unknown; tone?: unknown }>;
      pending?: unknown;
    };
    if (!parsed || !Array.isArray(parsed.spans)) return null;
    const spans: HighlightSpan[] = [];
    for (const span of parsed.spans) {
      const start = Number(span.start);
      const end = Number(span.end);
      if (!Number.isFinite(start) || !Number.isFinite(end) || end < start) continue;
      const tone = String(span.tone ?? "plain") as HighlightTokenClass;
      spans.push({ start, end, tone });
    }
    return { spans, pending: parsed.pending === true };
  } catch {
    return null;
  }
}

function mountedHighlight(): HostHighlight | undefined {
  const highlight = hostSlot("highlight") as HostHighlight | undefined;
  if (!highlight || typeof highlight !== "object") return undefined;
  return highlight;
}

/** Provider that calls `hostSlot("highlight")` (syntect when @holt/highlight linked). */
export function hostHighlightProvider(): HighlightProvider | undefined {
  const highlight = mountedHighlight();
  const tokensNow = highlight?.tokensNow;
  if (typeof tokensNow !== "function") return undefined;
  const bound = tokensNow.bind(highlight);
  return (language, code) => {
    try {
      return parseHostResult(String(bound(language, code)));
    } catch {
      return null;
    }
  };
}

/**
 * Install the host syntect provider when `hostSlot("highlight")` is mounted.
 * Returns true when a provider was installed. Safe to call repeatedly.
 */
export function installHostHighlightProvider(): boolean {
  const next = hostHighlightProvider();
  if (!next) return false;
  setHighlightProvider(next);
  try {
    mountedHighlight()?.warm?.();
  } catch {
    // warm is best-effort; tokensNow still works (may defer until warm).
  }
  return true;
}

/** Prefer an explicit provider; otherwise the host mount when present. */
function activeProvider(): HighlightProvider | undefined {
  if (provider) return provider;
  return hostHighlightProvider();
}

/** Map highlight classes onto the kit's CodeTone faces. */
export function toneFromClass(tone: HighlightTokenClass): CodeTone {
  switch (tone) {
    case "comment":
    case "deletion":
      return "muted";
    case "keyword":
    case "bold":
      return "literal";
    case "string":
      return "string";
    case "number":
      return "number";
    case "title":
    case "built":
      return "tag";
    case "attr":
      return "attr";
    case "italic":
    case "plain":
    default:
      return "plain";
  }
}

interface CacheEntry {
  language: string;
  /** Code prefix that was highlighted (resume point = last line start). */
  code: string;
  /** Byte offset of the last line start when this entry was finished. */
  resumeAt: number;
  spans: HighlightSpan[];
  /** Rough ns/byte rate for budget estimates. */
  rateNsPerByte: number;
}

const CACHE_SIZE = 64;
const cache: CacheEntry[] = [];
const rates = new Map<string, number>();

function plainLanguage(language: string): boolean {
  const l = language.trim().toLowerCase();
  return l === "" || l === "text" || l === "txt" || l === "plain" || l === "plaintext";
}

function lastLineStart(code: string): number {
  const i = code.lastIndexOf("\n");
  return i < 0 ? 0 : i + 1;
}

function findResume(language: string, code: string): CacheEntry | undefined {
  let best: CacheEntry | undefined;
  for (const entry of cache) {
    if (entry.language !== language) continue;
    if (!code.startsWith(entry.code.slice(0, entry.resumeAt))) continue;
    if (!best || entry.resumeAt > best.resumeAt) best = entry;
  }
  return best;
}

function remember(entry: CacheEntry): void {
  const i = cache.findIndex((e) => e.language === entry.language && entry.code.startsWith(e.code));
  if (i >= 0) cache.splice(i, 1);
  cache.push(entry);
  while (cache.length > CACHE_SIZE) cache.shift();
  if (entry.code.length - entry.resumeAt >= 256 || entry.code.length >= 256) {
    rates.set(entry.language, entry.rateNsPerByte || rates.get(entry.language) || 50);
  }
}

function tokenizeDocument(language: string, code: string, from: number): HighlightSpan[] {
  const spans: HighlightSpan[] = [];
  // Reuse prior spans before `from`.
  const prior = findResume(language, code);
  if (prior && prior.resumeAt <= from) {
    for (const span of prior.spans) {
      if (span.end <= from) spans.push({ ...span });
      else if (span.start < from) spans.push({ start: span.start, end: from, tone: span.tone });
    }
  }
  let offset = from;
  const rest = code.slice(from);
  const lines = rest.length === 0 ? [] : rest.split(/(\n)/);
  for (let i = 0; i < lines.length; i++) {
    const part = lines[i]!;
    if (part === "\n") {
      offset += 1;
      continue;
    }
    const tokens = tokenizeLine(part, Number.POSITIVE_INFINITY, language);
    let local = 0;
    for (const tok of tokens) {
      const start = offset + local;
      const end = start + tok.text.length;
      const tone = classFromCodeTone(tok.tone);
      const last = spans[spans.length - 1];
      if (last && last.end === start && last.tone === tone) last.end = end;
      else spans.push({ start, end, tone });
      local += tok.text.length;
    }
    offset += part.length;
  }
  return spans;
}

function classFromCodeTone(tone: CodeTone): HighlightTokenClass {
  switch (tone) {
    case "muted":
      return "comment";
    case "literal":
      return "keyword";
    case "string":
      return "string";
    case "number":
      return "number";
    case "tag":
    case "key":
      return "title";
    case "attr":
      return "attr";
    default:
      return "plain";
  }
}

function heuristicRate(language: string): number {
  // ns/byte stand-ins so budget estimates stay deterministic (no wall clock).
  const l = language.toLowerCase();
  if (l === "json" || l === "plain") return 20;
  if (l === "rs" || l === "rust" || l === "tsx" || l === "typescript") return 80;
  return 50;
}

function estimateCostNs(language: string, bytes: number): number {
  return (rates.get(language) ?? heuristicRate(language)) * bytes;
}

/**
 * Highlight `code` in `language`. When a native provider is mounted it wins.
 * Otherwise the guest tokenizer runs with resume + budget: over budget yields
 * plain text (`pending: true`) so the caller can paint monospace first and
 * refresh when `highlightComplete` finishes.
 */
export function highlightCode(language: string, code: string): HighlightResult {
  if (plainLanguage(language) || code.length === 0) {
    return { spans: [], pending: false };
  }
  const native = activeProvider()?.(language, code);
  if (native) return native;

  const lang = language.trim().toLowerCase() || "js";
  const cached = cache.find((e) => e.language === lang && e.code === code);
  if (cached) return { spans: cached.spans, pending: false };

  const resume = findResume(lang, code);
  const from =
    resume && code.startsWith(resume.code.slice(0, resume.resumeAt)) ? resume.resumeAt : 0;
  const remaining = code.length - from;
  const cost = estimateCostNs(lang, remaining);
  const overBudget = cost > HIGHLIGHT_BUDGET_MS * 1e6;

  if (overBudget) {
    return { spans: resume?.spans.filter((s) => s.end <= from) ?? [], pending: true };
  }

  const spans = tokenizeDocument(lang, code, from);
  const rate = rates.get(lang) ?? heuristicRate(lang);
  rates.set(lang, rate);
  remember({
    language: lang,
    code,
    resumeAt: lastLineStart(code),
    spans,
    rateNsPerByte: rate,
  });
  return { spans, pending: false };
}

/** Finish a deferred highlight (call from a microtask / idle callback). */
export function highlightComplete(language: string, code: string): HighlightResult {
  if (plainLanguage(language) || code.length === 0) {
    return { spans: [], pending: false };
  }
  const native = activeProvider()?.(language, code);
  if (native) return { ...native, pending: false };

  const lang = language.trim().toLowerCase() || "js";
  const resume = findResume(lang, code);
  const from =
    resume && code.startsWith(resume.code.slice(0, resume.resumeAt)) ? resume.resumeAt : 0;
  const spans = tokenizeDocument(lang, code, from);
  const rate = rates.get(lang) ?? heuristicRate(lang);
  rates.set(lang, rate);
  remember({
    language: lang,
    code,
    resumeAt: lastLineStart(code),
    spans,
    rateNsPerByte: rate,
  });
  return { spans, pending: false };
}

/** Build nested Text children tokens for a code block (same metrics when plain). */
export function codeBlockTokens(
  language: string,
  code: string,
): {
  tokens: CodeToken[];
  pending: boolean;
} {
  const result = highlightCode(language, code);
  if (result.spans.length === 0) {
    return {
      tokens: code.length > 0 ? [{ text: code, tone: "plain" }] : [],
      pending: result.pending,
    };
  }
  const tokens: CodeToken[] = [];
  let at = 0;
  for (const span of result.spans) {
    if (span.start > at) tokens.push({ text: code.slice(at, span.start), tone: "plain" });
    if (span.end > span.start) {
      tokens.push({ text: code.slice(span.start, span.end), tone: toneFromClass(span.tone) });
    }
    at = span.end;
  }
  if (at < code.length) tokens.push({ text: code.slice(at), tone: "plain" });
  return { tokens, pending: result.pending };
}

/** Test helper: drop resume / rate caches. */
export function __resetHighlightCache(): void {
  cache.length = 0;
  rates.clear();
}
