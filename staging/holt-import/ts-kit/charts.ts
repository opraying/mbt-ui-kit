// Self-drawn charts for tool panes: metric cards, vertical bar charts
// (sparklines / histograms), horizontal meters, and waterfall bars. All are
// plain views (DrawList rects), so they scale with the theme, clip with
// their pane, and need no canvas surface.
//
// No JSX (the virtual-list.ts style), so the renderer tests mount them.

import { For, Show } from "@holt/jsx/reactive";
import { Text, View } from "@holt/jsx/primitives";
import { barWeights, fraction, type TimeRange, type TimedItem } from "./format.ts";
import type { ToolTone } from "./tool-classes.ts";
import {
  cardClass,
  cardDetailClass,
  cardHeadClass,
  cardLabelClass,
  cardValueClass,
  chartAxisClass,
  chartAxisTextClass,
  chartBarClass,
  chartClass,
  chartFrameClass,
  chartSlotClass,
  meterFillClass,
  meterLabelClass,
  meterRestClass,
  meterRowClass,
  meterTrackClass,
  meterValueClass,
  timelineBarClass,
  timelineClass,
  timelineGapClass,
  type SeriesTone,
} from "./viz-classes.ts";

export interface MetricCardProps {
  label: string;
  value: string;
  tone?: ToolTone | undefined;
  /** Second line under the value (peak, budget, count). */
  detail?: string | undefined;
  /** Take an equal share of the row. Default true. */
  flex?: boolean | undefined;
  hint?: string | undefined;
  /** Makes the card pressable (pick a series, open a detail). */
  onPress?: (() => void) | undefined;
  /** Selection fill for a pressable card. */
  selected?: boolean | undefined;
  /** Chart or extra content under the value. */
  children?: JSX.Element | undefined;
}

/** A labelled value with an optional detail line and chart. */
export function MetricCard(props: MetricCardProps): JSX.Element {
  return View({
    get class() {
      const state = props.selected ? "on" : props.onPress ? "press" : "static";
      return cardClass(props.flex !== false, state);
    },
    get hint() {
      return props.hint;
    },
    get focusable() {
      return props.onPress !== undefined;
    },
    get ariaLabel() {
      return props.onPress ? props.label : undefined;
    },
    get onPress() {
      const press = props.onPress;
      return press ? () => press() : undefined;
    },
    get children() {
      return [
        View({
          class: cardHeadClass(),
          get children() {
            return [
              Text({
                class: cardLabelClass(),
                get children() {
                  return props.label;
                },
              }),
              Text({
                get class() {
                  return cardValueClass(props.tone ?? "label");
                },
                get children() {
                  return props.value;
                },
              }),
            ];
          },
        }),
        Show({
          get when() {
            return props.detail;
          },
          get children() {
            return Text({
              class: cardDetailClass(),
              get children() {
                return props.detail;
              },
            });
          },
        }),
        props.children,
      ];
    },
  });
}

export interface BarChartProps {
  values: readonly (number | undefined)[];
  /** Scale top. Default: the largest value. */
  max?: number | undefined;
  /** Pixel height of the plot (bars + padding). Default 44. */
  height?: number | undefined;
  /** Pad on the left to this many slots so a short history sits right. */
  slots?: number | undefined;
  tone?: SeriesTone | ((value: number, index: number) => SeriesTone) | undefined;
  /** `log` keeps small values visible next to spikes. Default linear. */
  scale?: "linear" | "log" | undefined;
  /** Smallest visible bar for a non-zero value. Default 2. */
  minBar?: number | undefined;
  /** Axis labels under the plot: start, middle, end. */
  axis?: readonly [string, string, string] | undefined;
  ariaLabel?: string | undefined;
}

function scaled(value: number, max: number, scale: "linear" | "log" | undefined): number {
  if (scale === "log") {
    if (value <= 0 || max <= 0) return 0;
    return Math.log1p(value) / Math.log1p(max);
  }
  return fraction(value, max);
}

/** Bar heights in px for `values` (undefined slots are 0). */
export function barHeights(
  values: readonly (number | undefined)[],
  plot: number,
  options: {
    max?: number | undefined;
    scale?: "linear" | "log" | undefined;
    minBar?: number | undefined;
  } = {},
): number[] {
  let max = options.max ?? 0;
  if (options.max === undefined)
    for (const value of values) if (value !== undefined) max = Math.max(max, value);
  const min = options.minBar ?? 2;
  return values.map((value) => {
    if (value === undefined || !(value > 0)) return 0;
    return Math.max(min, Math.round(scaled(value, max, options.scale) * plot));
  });
}

/** Vertical bars (history sparkline or histogram). */
export function BarChart(props: BarChartProps): JSX.Element {
  const height = (): number => props.height ?? 44;
  const padded = (): readonly (number | undefined)[] => {
    const slots = props.slots ?? 0;
    if (props.values.length >= slots) return props.values;
    return [
      ...Array.from({ length: slots - props.values.length }, () => undefined),
      ...props.values,
    ];
  };
  const heights = (): number[] =>
    barHeights(padded(), Math.max(1, height() - 8), {
      max: props.max,
      scale: props.scale,
      minBar: props.minBar,
    });
  const toneAt = (index: number): SeriesTone => {
    const tone = props.tone;
    if (typeof tone === "function") return tone(padded()[index] ?? 0, index);
    return tone ?? "accent";
  };
  const plot = View({
    class: chartClass(),
    get ariaLabel() {
      return props.ariaLabel;
    },
    get style() {
      return { height: height() };
    },
    get children() {
      return For({
        get each() {
          return heights();
        },
        children: (px: number, index: () => number) =>
          View({
            class: chartSlotClass(),
            get children() {
              return View({
                get class() {
                  return chartBarClass(toneAt(index()));
                },
                get style() {
                  return { height: px };
                },
              });
            },
          }),
      });
    },
  });
  return View({
    class: chartFrameClass(),
    get children() {
      return [
        plot,
        Show({
          get when() {
            return props.axis;
          },
          get children() {
            return View({
              class: chartAxisClass(),
              get children() {
                return (props.axis ?? ["", "", ""]).map((label) =>
                  Text({ class: chartAxisTextClass(), children: label }),
                );
              },
            });
          },
        }),
      ];
    },
  });
}

export interface MeterProps {
  label: string;
  value: number;
  max: number;
  /** Shown at the right. Default the value. */
  text?: string | undefined;
  tone?: SeriesTone | undefined;
}

/** Label, proportional bar, value: one row of a breakdown. */
export function Meter(props: MeterProps): JSX.Element {
  const share = (): number => fraction(props.value, props.max);
  return View({
    class: meterRowClass(),
    get children() {
      return [
        Text({
          class: meterLabelClass(),
          get children() {
            return props.label;
          },
        }),
        View({
          class: meterTrackClass(),
          get children() {
            return [
              View({
                get class() {
                  return meterFillClass(props.tone ?? "accent");
                },
                get style() {
                  return { grow: share(), basis: 0 };
                },
              }),
              View({
                class: meterRestClass(),
                get style() {
                  return { grow: 1 - share(), basis: 0 };
                },
              }),
            ];
          },
        }),
        Text({
          class: meterValueClass(),
          get children() {
            return props.text ?? String(props.value);
          },
        }),
      ];
    },
  });
}

export interface TimelineBarProps {
  item: TimedItem;
  range: TimeRange;
  /** End for an item still in flight. */
  now?: number | undefined;
  tone?: SeriesTone | undefined;
}

/** One waterfall bar positioned inside `range` (fills its cell). */
export function TimelineBar(props: TimelineBarProps): JSX.Element {
  const weights = () => barWeights(props.item, props.range, props.now);
  return View({
    class: timelineClass(),
    get children() {
      return [
        View({
          class: timelineGapClass(),
          get style() {
            return { grow: weights().lead, basis: 0 };
          },
        }),
        View({
          get class() {
            return timelineBarClass(props.tone ?? "accent");
          },
          get style() {
            return { grow: weights().bar, basis: 0 };
          },
        }),
        View({
          class: timelineGapClass(),
          get style() {
            return { grow: weights().tail, basis: 0 };
          },
        }),
      ];
    },
  });
}
