// Chat wrap / height estimates (application-layer util).
// Host measureText + wrapText, grapheme-safe (UAX #29). Not SoftRaster.

import { getOps } from "@holt/core/runtime/host";
import {
  forEachGrapheme,
  graphemeSegmenterAvailable,
  snapUtf16BreaksToGraphemes,
} from "@holt/core/text/grapheme";

/** Default guest font slots (match lorca / kit text-sm). */
export const MESSAGE_SLOT_SM = 1;
export const MESSAGE_SLOT_MONO = 17;

/** Approx advance when host measure is unavailable (tests / early boot). */
function approxAdvance(text: string): number {
  let w = 0;
  forEachGrapheme(text, (g) => {
    const code = g.text.codePointAt(0) ?? 0;
    // One cluster ≈ one glyph: emoji/ZWJ and non-BMP get a wide advance.
    if (g.text.length > 2 || code > 0xffff) w += 16;
    else if (code >= 0x2e80) w += 14;
    else w += 8;
  });
  return Math.max(1, w);
}

function measureOf(slot: number): (text: string) => number {
  try {
    const measure = getOps().measureText;
    return (text) => measure(text.length > 0 ? text : " ", slot);
  } catch {
    return (text) => approxAdvance(text.length > 0 ? text : " ");
  }
}

/**
 * Greedy wrap breaks as UTF-16 offsets, advancing by grapheme cluster so a
 * ZWJ sequence (e.g. family emoji) is never split across lines.
 */
export function graphemeGreedyBreaks(
  para: string,
  max: number,
  measure: (text: string) => number,
): number[] {
  const breaks: number[] = [];
  let start = 0;
  let lastSpace = -1;

  forEachGrapheme(para, (g) => {
    if (g.text === " ") {
      lastSpace = g.start;
    }
    if (measure(para.slice(start, g.end)) > max && g.start > start) {
      const cut = lastSpace > start ? lastSpace : g.start;
      breaks.push(cut);
      start = para[cut] === " " ? cut + 1 : cut;
      lastSpace = -1;
    }
  });
  return breaks;
}

function applyUtf16Breaks(para: string, breaks: readonly number[]): string[] {
  if (breaks.length === 0) return [para];
  const marks = new Set(breaks);
  const out: string[] = [];
  let start = 0;
  let u16 = 0;
  for (let index = 0; index < para.length;) {
    const code = para.codePointAt(index) ?? 0;
    if (marks.has(u16) && index > start) {
      out.push(para.slice(start, index).trimEnd());
      start = para[index] === " " ? index + 1 : index;
    }
    u16 += code > 0xffff ? 2 : 1;
    index += code > 0xffff ? 2 : 1;
  }
  out.push(para.slice(start));
  return out;
}

/**
 * Wrap `text` to `maxW`. Prefers host `wrapText` (snapped to graphemes), else
 * grapheme-greedy measure. Preserves explicit newlines.
 */
export function messageWrapLines(text: string, maxW: number, slot = MESSAGE_SLOT_SM): string[] {
  if (maxW <= 0) return text.split("\n");
  const measure = measureOf(slot);
  let wrap: ((text: string, slot: number, maxW: number) => number[]) | undefined;
  try {
    wrap = getOps().wrapText;
  } catch {
    wrap = undefined;
  }
  const out: string[] = [];
  for (const para of text.split("\n")) {
    if (para.length === 0) {
      out.push("");
      continue;
    }
    if (measure(para) <= maxW) {
      out.push(para);
      continue;
    }
    const raw = wrap?.(para, slot, maxW) ?? graphemeGreedyBreaks(para, maxW, measure);
    const breaks = snapUtf16BreaksToGraphemes(para, raw);
    if (breaks.length === 0) {
      out.push(para);
      continue;
    }
    out.push(...applyUtf16Breaks(para, breaks));
  }
  return out.length > 0 ? out : [""];
}

/** Line count for height estimates from wrapped text. */
export function messageLineCount(text: string, maxW: number, slot = MESSAGE_SLOT_SM): number {
  return Math.max(1, messageWrapLines(text, maxW, slot).length);
}

export function messageEstimateTextHeight(
  text: string,
  maxW: number,
  opts?: { linePx?: number | undefined; slot?: number | undefined },
): number {
  const linePx = opts?.linePx ?? 20;
  return messageLineCount(text, maxW, opts?.slot ?? MESSAGE_SLOT_SM) * linePx;
}

/** Re-export for inventory / callers. */
export { graphemeSegmenterAvailable };
