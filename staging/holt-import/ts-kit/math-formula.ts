// Math formula layout view: renders LaTeX / mathematical expressions with
// unicode shaping, stacked fractions in block mode, and optional caption / raw source.
// No JSX so Bun unit tests can import and verify directly.

import { Show } from "@holt/jsx/reactive";
import {
  normalizeLatexDelimiters,
  renderMath,
  shapedMathText,
  type MathDisplay,
} from "@holt/core/markdown/math";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";

export interface MathFormulaProps {
  /** LaTeX or plain math expression (e.g. `\\int_0^\\infty e^{-x^2}\\,dx = \\frac{\\sqrt{\\pi}}{2}`). */
  source: string;
  /** `"block"` (centered formula card) or `"inline"` (compact pill). Default `"block"`. */
  display?: MathDisplay | undefined;
  /** Optional caption shown below a block formula. */
  caption?: string | undefined;
  /** Show raw LaTeX source beneath the rendered formula. Default false. */
  showSource?: boolean | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

const BLOCK_CARD =
  "w-full flex-col items-center gap-1.5 px-4 py-3 rounded-[8] corner-continuous border border-line bg-surface";
const INLINE_PILL =
  "flex-row items-center px-1.5 py-0.5 rounded-[4] bg-canvas border border-line";
const FORMULA_ROW = "flex-row items-center justify-center flex-wrap gap-1";
const FORMULA_TEXT_BLOCK = "text-base font-mono text-label";
const FORMULA_TEXT_INLINE = "text-sm font-mono text-label";
const FRAC_COL = "flex-col items-center justify-center px-1";
const FRAC_NUM = "text-sm font-mono text-label px-1";
const FRAC_BAR = "w-full h-[1] bg-label my-[1]";
const FRAC_DEN = "text-sm font-mono text-label px-1";
const CAPTION_TEXT = "text-xs text-muted";
const RAW_SOURCE = "text-xs font-mono text-muted";

export interface MathFractionParts {
  prefix: string;
  numerator: string;
  denominator: string;
  suffix: string;
}

/** Extract a simple top-level `\frac{num}{den}` for stacked layout rendering. */
export function parseSimpleFraction(source: string): MathFractionParts | undefined {
  const idx = source.indexOf("\\frac{");
  if (idx < 0) return undefined;
  let depth = 0;
  let numEnd = -1;
  for (let i = idx + 5; i < source.length; i++) {
    const ch = source[i];
    if (ch === "{") depth++;
    else if (ch === "}") {
      depth--;
      if (depth === 0) {
        numEnd = i;
        break;
      }
    }
  }
  if (numEnd < 0 || source[numEnd + 1] !== "{") return undefined;
  depth = 0;
  let denEnd = -1;
  for (let i = numEnd + 1; i < source.length; i++) {
    const ch = source[i];
    if (ch === "{") depth++;
    else if (ch === "}") {
      depth--;
      if (depth === 0) {
        denEnd = i;
        break;
      }
    }
  }
  if (denEnd < 0) return undefined;
  return {
    prefix: source.slice(0, idx),
    numerator: source.slice(idx + 6, numEnd),
    denominator: source.slice(numEnd + 2, denEnd),
    suffix: source.slice(denEnd + 1),
  };
}

/** Format a math expression via the registered renderer or Unicode shaping. */
export function formatMathFormula(source: string, display: MathDisplay = "block"): string {
  const normalized = normalizeLatexDelimiters(source).trim();
  const custom = renderMath({ source: normalized, display });
  if (custom !== undefined && custom.length > 0) return custom;
  const shaped = shapedMathText({ source: normalized, display });
  return shaped
    .replace(/\\,/g, " ")
    .replace(/\\;/g, " ")
    .replace(/\\quad/g, "  ")
    .replace(/\\left/g, "")
    .replace(/\\right/g, "")
    .trim();
}

export function MathFormula(props: MathFormulaProps): JSX.Element {
  const display = (): MathDisplay => props.display ?? "block";
  const fraction = (): MathFractionParts | undefined =>
    display() === "block" ? parseSimpleFraction(props.source) : undefined;

  const body = (): JSX.Element => {
    const frac = fraction();
    if (frac) {
      return View({
        class: FORMULA_ROW,
        children: [
          Show({
            when: frac.prefix.trim().length > 0,
            children: Text({
              class: FORMULA_TEXT_BLOCK,
              children: formatMathFormula(frac.prefix, "inline"),
            }),
          }),
          View({
            class: FRAC_COL,
            children: [
              Text({ class: FRAC_NUM, children: formatMathFormula(frac.numerator, "inline") }),
              View({ class: FRAC_BAR }),
              Text({ class: FRAC_DEN, children: formatMathFormula(frac.denominator, "inline") }),
            ],
          }),
          Show({
            when: frac.suffix.trim().length > 0,
            children: Text({
              class: FORMULA_TEXT_BLOCK,
              children: formatMathFormula(frac.suffix, "inline"),
            }),
          }),
        ],
      });
    }
    return Text({
      get class() {
        return display() === "block" ? FORMULA_TEXT_BLOCK : FORMULA_TEXT_INLINE;
      },
      get children() {
        return formatMathFormula(props.source, display());
      },
    });
  };

  return View({
    get class() {
      const base = display() === "block" ? BLOCK_CARD : INLINE_PILL;
      return props.class ? `${base} ${props.class}` : base;
    },
    get style() {
      return props.style;
    },
    get ariaLabel() {
      return props.ariaLabel ?? props.source;
    },
    get debugName() {
      return props.debugName ?? "MathFormula";
    },
    get children() {
      return [
        body(),
        Show({
          get when() {
            return display() === "block" && props.caption !== undefined;
          },
          get children() {
            return Text({
              class: CAPTION_TEXT,
              get children() {
                return props.caption;
              },
            });
          },
        }),
        Show({
          get when() {
            return display() === "block" && props.showSource === true;
          },
          get children() {
            return Text({
              class: RAW_SOURCE,
              get children() {
                return props.source;
              },
            });
          },
        }),
      ];
    },
  });
}
