// Pure split-pane sizing: px / percent parsing, parent clamp, collapse snap.
// No Solid, no host — unit-tested.

import { clampWidth } from "./table-model.ts";

/** Pane size: CSS pixels, or a percent of the split parent (`"40%"`). */
export type SplitSize = number | `${number}%`;

/** Hit-target thickness of the divider (`w-[5]` / `h-[5]` in tool-classes). */
export const SPLIT_DIVIDER_PX = 5;

export function isPercentSize(size: SplitSize): size is `${number}%` {
  return typeof size === "string";
}

/** Ratio in `[0, ∞)` for a `"N%"` string; `undefined` if not a percent size. */
export function parsePercentRatio(size: string): number | undefined {
  const match = /^(\d+(?:\.\d+)?)%$/.exec(size.trim());
  if (!match) return undefined;
  const value = Number(match[1]);
  if (!Number.isFinite(value) || value < 0) return undefined;
  return value / 100;
}

export function formatPercentSize(ratio: number): `${number}%` {
  if (!Number.isFinite(ratio) || ratio <= 0) return "0%";
  const pct = Math.round(Math.min(100, ratio * 100) * 1000) / 1000;
  return `${pct}%` as `${number}%`;
}

/** Resolve a size against the parent extent. Percent of 0 parent is 0. */
export function splitSizeToPx(size: SplitSize, parentExtent: number): number {
  if (typeof size === "number") return size;
  const ratio = parsePercentRatio(size);
  if (ratio === undefined || !(parentExtent > 0)) return 0;
  return ratio * parentExtent;
}

/** Keep the caller's unit: percent stays percent, px stays px. */
export function pxToSplitSize(px: number, asPercent: boolean, parentExtent: number): SplitSize {
  if (!asPercent) return Math.round(px);
  if (!(parentExtent > 0)) return "0%";
  return formatPercentSize(px / parentExtent);
}

/**
 * Clamp a fixed (px) pane so the divider stays inside the parent. When the
 * parent is smaller than `min + divider`, the configured min yields to the
 * available space so the pane never overflows the split container.
 */
export function clampSplitPx(
  size: number,
  min: number,
  max: number,
  parentExtent: number,
  dividerPx: number = SPLIT_DIVIDER_PX,
): number {
  if (!(parentExtent > 0)) return clampWidth(size, min, max);
  const available = Math.max(0, parentExtent - dividerPx);
  const hi = Math.min(Math.max(min, max), available);
  const lo = Math.min(min, hi);
  return clampWidth(size, lo, hi);
}

/** Default snap threshold: half of `min`, floored at 24px. */
export function collapseThresholdPx(min: number, threshold?: number): number {
  if (threshold !== undefined && Number.isFinite(threshold) && threshold >= 0) {
    return threshold;
  }
  return Math.max(24, Math.floor(min / 2));
}

export function shouldSnapCollapse(
  sizePx: number,
  collapsible: boolean,
  threshold: number,
): boolean {
  return collapsible && sizePx < threshold;
}
