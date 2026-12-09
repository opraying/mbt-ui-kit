// Frame timeline: one bar per frame, each split bottom-up into its stages
// (script, layout, submit ...), over a budget line. Shows a window of the
// frames (zoom / pan are the caller's `start` / `count`), and a press picks
// a frame. The selection (one frame or a range) is drawn behind its bars.
//
// No JSX (the charts.ts style), so the renderer tests mount it.

import { For } from "@holt/jsx/reactive";
import { View } from "@holt/jsx/primitives";
import type { SeriesTone } from "./viz-classes.ts";

export interface FrameBar {
  /** Stage times in ms, in `stageTones` order (bottom first). */
  stages: readonly number[];
}

export interface FrameWindow {
  start: number;
  count: number;
}

export interface FrameTimelineProps {
  frames: readonly FrameBar[];
  stageTones: readonly SeriesTone[];
  window: FrameWindow;
  /** Budget line in ms (16.7 for 60 Hz). */
  budget?: number | undefined;
  /** Inclusive frame index range. */
  selection?: { from: number; to: number } | undefined;
  onPick?: ((index: number) => void) | undefined;
  /** Bar area height in px. Default 120. */
  height?: number | undefined;
  ariaLabel?: string | undefined;
}

/** The widest window; more frames than this are zoomed in, not shrunk. */
export const MAX_FRAME_WINDOW = 300;
const MIN_WINDOW = 8;

/** Clamp a window to `total` frames. */
export function clampWindow(total: number, window: FrameWindow): FrameWindow {
  const count = Math.max(1, Math.min(total || 1, MAX_FRAME_WINDOW, Math.round(window.count)));
  const start = Math.max(0, Math.min(Math.max(0, total - count), Math.round(window.start)));
  return { start, count };
}

/** Zoom by `factor` (< 1 in, > 1 out) around frame `anchor`. */
export function zoomWindow(
  total: number,
  window: FrameWindow,
  factor: number,
  anchor?: number,
): FrameWindow {
  const now = clampWindow(total, window);
  const count = Math.max(Math.min(MIN_WINDOW, total || 1), Math.round(now.count * factor));
  const center = anchor ?? now.start + now.count / 2;
  const share = now.count > 0 ? (center - now.start) / now.count : 0.5;
  return clampWindow(total, { start: center - share * count, count });
}

/** Pan by `frames` (negative = earlier). */
export function panWindow(total: number, window: FrameWindow, frames: number): FrameWindow {
  return clampWindow(total, { start: window.start + frames, count: window.count });
}

/** The newest frames (follow while recording). */
export function tailWindow(total: number, count: number): FrameWindow {
  return clampWindow(total, { start: total - count, count });
}

/** Bar scale: the window's tallest frame, at least 1.5 budgets. */
export function frameScale(frames: readonly FrameBar[], window: FrameWindow, budget = 0): number {
  let top = 0;
  const end = Math.min(frames.length, window.start + window.count);
  for (let i = window.start; i < end; i++) {
    let sum = 0;
    for (const value of frames[i]!.stages) sum += value > 0 ? value : 0;
    top = Math.max(top, sum);
  }
  return Math.max(top, budget * 1.5, 0.001);
}

const FRAME = "w-full flex-col rounded-[6] corner-continuous bg-canvas overflow-hidden";
const BARS = "w-full flex-row items-end gap-[1] px-1";
const SLOT = {
  plain: "h-full flex-col justify-end rounded-[2] hover:bg-hover min-w-0",
  selected: "h-full flex-col justify-end rounded-[2] bg-selection min-w-0",
} as const;
const STAGE = {
  accent: "w-full shrink-0 bg-accent",
  success: "w-full shrink-0 bg-success",
  warning: "w-full shrink-0 bg-warning",
  danger: "w-full shrink-0 bg-danger",
  info: "w-full shrink-0 bg-info",
  muted: "w-full shrink-0 bg-muted",
} as const satisfies Record<SeriesTone, string>;
const BUDGET = "absolute left-0 right-0 h-[1] bg-danger";
const STACK = "w-full relative";

export function FrameTimeline(props: FrameTimelineProps): JSX.Element {
  const height = (): number => props.height ?? 120;
  const view = (): FrameWindow => clampWindow(props.frames.length, props.window);
  const scale = (): number => frameScale(props.frames, view(), props.budget ?? 0);
  const indices = (): number[] => {
    const { start, count } = view();
    const end = Math.min(props.frames.length, start + count);
    const out: number[] = [];
    for (let i = start; i < end; i++) out.push(i);
    return out;
  };
  const selected = (index: number): boolean => {
    const sel = props.selection;
    return (
      sel !== undefined &&
      index >= Math.min(sel.from, sel.to) &&
      index <= Math.max(sel.from, sel.to)
    );
  };
  const px = (ms: number): number =>
    Math.max(0, Math.round((ms / scale()) * (height() - 4) * 10) / 10);
  return View({
    class: FRAME,
    get ariaLabel() {
      return props.ariaLabel;
    },
    get children() {
      return View({
        class: STACK,
        get style() {
          return { height: height() };
        },
        get children() {
          return [
            View({
              class: BARS,
              get style() {
                return { height: height() };
              },
              get children() {
                return For({
                  get each() {
                    return indices();
                  },
                  children: (index: number) =>
                    View({
                      get class() {
                        return selected(index) ? SLOT.selected : SLOT.plain;
                      },
                      style: { grow: 1, basis: 0 },
                      focusable: true,
                      get ariaLabel() {
                        const total = (props.frames[index]?.stages ?? []).reduce(
                          (sum, ms) => sum + ms,
                          0,
                        );
                        return `Frame ${index + 1}, ${total.toFixed(1)} ms`;
                      },
                      onPress: () => props.onPick?.(index),
                      get children() {
                        return For({
                          get each() {
                            // Bottom first: a column lays out top-down.
                            return (props.frames[index]?.stages ?? [])
                              .map((ms, k) => ({ ms, k }))
                              .reverse();
                          },
                          children: (stage: { ms: number; k: number }) =>
                            View({
                              get class() {
                                return STAGE[props.stageTones[stage.k] ?? "muted"];
                              },
                              get style() {
                                return { height: px(stage.ms) };
                              },
                            }),
                        });
                      },
                    }),
                });
              },
            }),
            View({
              class: BUDGET,
              get style() {
                const budget = props.budget ?? 0;
                return { insetB: budget > 0 ? px(budget) : -10 };
              },
            }),
          ];
        },
      });
    },
  });
}

/** Every literal above, for the class harvest. */
export function frameTimelineClassLiterals(): readonly string[] {
  return [FRAME, BARS, ...Object.values(SLOT), ...Object.values(STAGE), BUDGET, STACK];
}
