// A horizontal stacked bar: one track split into tone-colored segments by
// value (a request's timing phases, a frame's stages), with an optional
// legend of label, swatch and value. Plain views, no canvas.
//
// No JSX (the charts.ts style), so the renderer tests mount it.

import { For, Show } from "@holt/jsx/reactive";
import { Text, View } from "@holt/jsx/primitives";
import type { SeriesTone } from "./viz-classes.ts";

export interface StackedSegment {
  label: string;
  value: number;
  tone: SeriesTone;
  /** Legend value text. Default: the number. */
  text?: string | undefined;
}

export interface StackedBarProps {
  segments: readonly StackedSegment[];
  /** Track total. Default: the sum (the bar is full). A larger max leaves a rest. */
  max?: number | undefined;
  legend?: boolean | undefined;
  ariaLabel?: string | undefined;
}

const TRACK = "w-full h-[10] flex-row rounded-[3] overflow-hidden bg-canvas";
const FILL = {
  accent: "h-full bg-accent",
  success: "h-full bg-success",
  warning: "h-full bg-warning",
  danger: "h-full bg-danger",
  info: "h-full bg-info",
  muted: "h-full bg-muted",
} as const satisfies Record<SeriesTone, string>;
const SWATCH = {
  accent: "w-[8] h-[8] shrink-0 rounded-[2] bg-accent",
  success: "w-[8] h-[8] shrink-0 rounded-[2] bg-success",
  warning: "w-[8] h-[8] shrink-0 rounded-[2] bg-warning",
  danger: "w-[8] h-[8] shrink-0 rounded-[2] bg-danger",
  info: "w-[8] h-[8] shrink-0 rounded-[2] bg-info",
  muted: "w-[8] h-[8] shrink-0 rounded-[2] bg-muted",
} as const satisfies Record<SeriesTone, string>;
const REST = "h-full";
const FRAME = "w-full flex-col gap-2";
const LEGEND_ROW = "w-full h-[20] flex-row items-center gap-2 min-w-0";
const LEGEND_LABEL = "flex-1 text-xs text-label truncate";
const LEGEND_VALUE = "shrink-0 text-xs font-mono text-muted";

/** Flex weights for the segments plus the rest of the track. A non-zero
 *  segment keeps at least `minShare` of the track so it stays visible. */
export function segmentWeights(
  values: readonly number[],
  max?: number,
  minShare = 0.006,
): { segments: number[]; rest: number } {
  const clean = values.map((v) => (Number.isFinite(v) && v > 0 ? v : 0));
  const sum = clean.reduce((a, b) => a + b, 0);
  const total = Math.max(sum, max !== undefined && Number.isFinite(max) ? max : 0);
  if (total <= 0) return { segments: clean.map(() => 0), rest: 1 };
  const floor = total * minShare;
  const segments = clean.map((v) => (v > 0 ? Math.max(v, floor) : 0));
  const used = segments.reduce((a, b) => a + b, 0);
  return { segments, rest: Math.max(0, total - used) };
}

export function StackedBar(props: StackedBarProps): JSX.Element {
  const weights = () =>
    segmentWeights(
      props.segments.map((s) => s.value),
      props.max,
    );
  return View({
    class: FRAME,
    get ariaLabel() {
      return props.ariaLabel;
    },
    get children() {
      return [
        View({
          class: TRACK,
          get children() {
            return [
              For({
                get each() {
                  return props.segments.map((segment, index) => ({ segment, index }));
                },
                children: (item: { segment: StackedSegment; index: number }) =>
                  View({
                    get class() {
                      return FILL[item.segment.tone];
                    },
                    get style() {
                      return { grow: weights().segments[item.index] ?? 0, basis: 0 };
                    },
                  }),
              }),
              View({
                class: REST,
                get style() {
                  return { grow: weights().rest, basis: 0 };
                },
              }),
            ];
          },
        }),
        Show({
          get when() {
            return props.legend !== false;
          },
          get children() {
            return For({
              get each() {
                return props.segments;
              },
              children: (segment: StackedSegment) =>
                View({
                  class: LEGEND_ROW,
                  get children() {
                    return [
                      View({ class: SWATCH[segment.tone] }),
                      Text({ class: LEGEND_LABEL, children: segment.label }),
                      Text({
                        class: LEGEND_VALUE,
                        get children() {
                          return segment.text ?? String(segment.value);
                        },
                      }),
                    ];
                  },
                }),
            });
          },
        }),
      ];
    },
  });
}

/** Every literal above, for the class harvest. */
export function stackedBarClassLiterals(): readonly string[] {
  return [
    TRACK,
    ...Object.values(FILL),
    ...Object.values(SWATCH),
    REST,
    FRAME,
    LEGEND_ROW,
    LEGEND_LABEL,
    LEGEND_VALUE,
  ];
}
