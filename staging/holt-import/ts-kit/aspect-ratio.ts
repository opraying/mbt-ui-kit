// Fixed aspect ratio container (`16/9`, `4/3`, `1/1`, or numeric ratio).
// Uses native `aspect` style prop so layout computes height from width (or vice versa).

import { View, type ViewProps } from "@holt/jsx/primitives";

export type AspectRatioPreset = "16/9" | "4/3" | "1/1" | "3/2" | "21/9" | "9/16";

export interface AspectRatioProps {
  /** Aspect ratio as a positive number (e.g. `16 / 9`) or string (`"16/9"`, `"4/3"`, `"1/1"`). Default `16 / 9`. */
  ratio?: number | AspectRatioPreset | (string & {}) | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  children?: JSX.Element | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

const DEFAULT_RATIO = 16 / 9;
const ROOT_CLASS = "w-full relative overflow-hidden";

/** Parse a numeric or `"W/H"` / `"W:H"` aspect ratio into a positive number. */
export function parseAspectRatio(ratio: number | string | undefined): number {
  if (typeof ratio === "number") {
    return Number.isFinite(ratio) && ratio > 0 ? ratio : DEFAULT_RATIO;
  }
  if (typeof ratio === "string") {
    const trimmed = ratio.trim();
    const parts = trimmed.split(/[/:]/);
    if (parts.length === 2) {
      const w = Number(parts[0]!.trim());
      const h = Number(parts[1]!.trim());
      if (Number.isFinite(w) && Number.isFinite(h) && w > 0 && h > 0) {
        return w / h;
      }
    }
    const parsed = Number(trimmed);
    if (Number.isFinite(parsed) && parsed > 0) {
      return parsed;
    }
  }
  return DEFAULT_RATIO;
}

export function AspectRatio(props: AspectRatioProps): JSX.Element {
  return View({
    get class() {
      return props.class ? `${ROOT_CLASS} ${props.class}` : ROOT_CLASS;
    },
    get style() {
      const aspect = parseAspectRatio(props.ratio);
      return props.style ? { ...props.style, aspect } : { aspect };
    },
    get ariaLabel() {
      return props.ariaLabel;
    },
    get debugName() {
      return props.debugName ?? "AspectRatio";
    },
    get children() {
      return props.children;
    },
  });
}
