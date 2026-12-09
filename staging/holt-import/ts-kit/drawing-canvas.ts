// Interactive 2D / vector drawing canvas with freehand pointer strokes,
// color & width toolbar, undo, clear, and sample preset.
// No JSX so Bun unit tests can import and verify directly.

import { createSignal, For, Show } from "@holt/jsx/reactive";
import { Svg, Text, View, type ViewProps } from "@holt/jsx/primitives";

export interface DrawingPoint {
  x: number;
  y: number;
}

export interface DrawingStroke {
  id: string;
  color: string;
  width: number;
  points: readonly DrawingPoint[];
}

export interface DrawingCanvasProps {
  /** Canvas width in px. Default 320. */
  width?: number | undefined;
  /** Canvas height in px. Default 180. */
  height?: number | undefined;
  /** Initial strokes when uncontrolled. */
  initialStrokes?: readonly DrawingStroke[] | undefined;
  /** Controlled strokes. */
  strokes?: readonly DrawingStroke[] | undefined;
  onStrokesChange?: ((strokes: readonly DrawingStroke[]) => void) | undefined;
  /** Initial / default stroke color. Default `"#6366f1"`. */
  strokeColor?: string | undefined;
  /** Initial / default stroke width in px. Default 2.5. */
  strokeWidth?: number | undefined;
  /** Swatch colors for the toolbar. */
  palette?: readonly string[] | undefined;
  /** Show color swatches, stroke width, Undo and Clear controls. Default true. */
  showToolbar?: boolean | undefined;
  /** Draw a subtle background dot/line grid. Default true. */
  showGrid?: boolean | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

const DEFAULT_PALETTE = ["#6366f1", "#22c55e", "#f59e0b", "#ef4444", "#38bdf8"] as const;
const DEFAULT_WIDTHS = [2, 4, 7] as const;

const ROOT_CLASS =
  "w-full flex-col gap-2 p-2 rounded-[8] corner-continuous border border-line bg-surface";
const TOOLBAR_CLASS = "w-full flex-row items-center justify-between gap-2 flex-wrap";
const GROUP_CLASS = "flex-row items-center gap-1.5";
const SWATCH_IDLE = "w-[18] h-[18] rounded-full border border-line";
const SWATCH_ACTIVE = "w-[18] h-[18] rounded-full ring-2 ring-accent";
const ACTION_BTN =
  "h-[24] px-2 flex-row items-center rounded-[5] border border-line bg-canvas hover:bg-hover";
const ACTION_BTN_ACTIVE =
  "h-[24] px-2 flex-row items-center rounded-[5] border border-accent bg-selection";
const ACTION_TEXT = "text-xs text-label";
const STAGE_CLASS =
  "rounded-[6] corner-continuous border border-line bg-canvas overflow-hidden relative";
const FOOTER_TEXT = "text-xs text-muted";

function fmt(n: number): string {
  return Number.isFinite(n) ? (Math.round(n * 10) / 10).toString() : "0";
}

function strokeToPath(points: readonly DrawingPoint[]): string {
  if (points.length === 0) return "";
  const first = points[0]!;
  if (points.length === 1) {
    return `M ${fmt(first.x)} ${fmt(first.y)} L ${fmt(first.x + 0.1)} ${fmt(first.y)}`;
  }
  let d = `M ${fmt(first.x)} ${fmt(first.y)}`;
  for (let i = 1; i < points.length; i++) {
    const p = points[i]!;
    d += ` L ${fmt(p.x)} ${fmt(p.y)}`;
  }
  return d;
}

/** Build the inline SVG markup for a set of vector strokes. */
export function buildDrawingCanvasSvg(
  width: number,
  height: number,
  strokes: readonly DrawingStroke[],
  showGrid = true,
): string {
  const w = Math.max(40, width);
  const h = Math.max(40, height);
  const gridParts: string[] = [];
  if (showGrid) {
    const step = 24;
    for (let x = step; x < w; x += step) {
      gridParts.push(
        `<line x1="${fmt(x)}" y1="0" x2="${fmt(x)}" y2="${fmt(h)}" stroke="#94a3b8" stroke-opacity="0.16" stroke-width="1" />`,
      );
    }
    for (let y = step; y < h; y += step) {
      gridParts.push(
        `<line x1="0" y1="${fmt(y)}" x2="${fmt(w)}" y2="${fmt(y)}" stroke="#94a3b8" stroke-opacity="0.16" stroke-width="1" />`,
      );
    }
  }
  const paths = strokes
    .map((s) => {
      const d = strokeToPath(s.points);
      if (!d) return "";
      return `<path d="${d}" fill="none" stroke="${s.color}" stroke-width="${fmt(s.width)}" stroke-linecap="round" stroke-linejoin="round" />`;
    })
    .join("");
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${fmt(w)} ${fmt(h)}" width="${fmt(w)}" height="${fmt(h)}">${gridParts.join("")}${paths}</svg>`;
}

export function DrawingCanvas(props: DrawingCanvasProps): JSX.Element {
  const width = (): number => Math.max(40, props.width ?? 320);
  const height = (): number => Math.max(40, props.height ?? 180);
  const palette = (): readonly string[] => props.palette ?? DEFAULT_PALETTE;

  const [localStrokes, setLocalStrokes] = createSignal<readonly DrawingStroke[]>(
    props.initialStrokes ?? [],
  );
  const [activeStroke, setActiveStroke] = createSignal<DrawingStroke | null>(null);
  const [color, setColor] = createSignal<string>(props.strokeColor ?? DEFAULT_PALETTE[0]);
  const [brushWidth, setBrushWidth] = createSignal<number>(props.strokeWidth ?? 2.5);
  let nextId = 1;

  const committedStrokes = (): readonly DrawingStroke[] => props.strokes ?? localStrokes();

  const allStrokes = (): readonly DrawingStroke[] => {
    const active = activeStroke();
    const base = committedStrokes();
    return active ? [...base, active] : base;
  };

  const commit = (next: readonly DrawingStroke[]): void => {
    if (props.strokes === undefined) setLocalStrokes(next);
    props.onStrokesChange?.(next);
  };

  const handlePressIn = (ev: { x: number; y: number }): void => {
    setActiveStroke({
      id: `stroke-${nextId++}`,
      color: color(),
      width: brushWidth(),
      points: [{ x: ev.x, y: ev.y }],
    });
  };

  const handleMove = (ev: { x: number; y: number }): void => {
    const cur = activeStroke();
    if (!cur) return;
    const last = cur.points[cur.points.length - 1];
    if (last && Math.hypot(ev.x - last.x, ev.y - last.y) < 1.5) return;
    setActiveStroke({
      ...cur,
      points: [...cur.points, { x: ev.x, y: ev.y }],
    });
  };

  const handlePressOut = (): void => {
    const cur = activeStroke();
    if (!cur) return;
    setActiveStroke(null);
    commit([...committedStrokes(), cur]);
  };

  const handleUndo = (): void => {
    const base = committedStrokes();
    if (base.length === 0) return;
    commit(base.slice(0, -1));
  };

  const handleClear = (): void => {
    setActiveStroke(null);
    commit([]);
  };

  return View({
    get class() {
      return props.class ? `${ROOT_CLASS} ${props.class}` : ROOT_CLASS;
    },
    get style() {
      return props.style;
    },
    get ariaLabel() {
      return props.ariaLabel ?? "DrawingCanvas";
    },
    get debugName() {
      return props.debugName ?? "DrawingCanvas";
    },
    get children() {
      return [
        Show({
          get when() {
            return props.showToolbar !== false;
          },
          get children() {
            return View({
              class: TOOLBAR_CLASS,
              get children() {
                return [
                  View({
                    class: GROUP_CLASS,
                    get children() {
                      return For({
                        get each() {
                          return palette();
                        },
                        children: (swatch: string) =>
                          View({
                            get class() {
                              return color() === swatch ? SWATCH_ACTIVE : SWATCH_IDLE;
                            },
                            style: { bgColor: swatch },
                            focusable: true,
                            ariaLabel: `Color ${swatch}`,
                            onPress: () => setColor(swatch),
                          }),
                      });
                    },
                  }),
                  View({
                    class: GROUP_CLASS,
                    get children() {
                      return For({
                        get each() {
                          return DEFAULT_WIDTHS;
                        },
                        children: (w: number) =>
                          View({
                            get class() {
                              return Math.abs(brushWidth() - w) < 0.6
                                ? ACTION_BTN_ACTIVE
                                : ACTION_BTN;
                            },
                            focusable: true,
                            onPress: () => setBrushWidth(w),
                            children: Text({ class: ACTION_TEXT, children: `${w}px` }),
                          }),
                      });
                    },
                  }),
                  View({
                    class: GROUP_CLASS,
                    get children() {
                      return [
                        View({
                          class: ACTION_BTN,
                          focusable: true,
                          onPress: handleUndo,
                          children: Text({ class: ACTION_TEXT, children: "Undo" }),
                        }),
                        View({
                          class: ACTION_BTN,
                          focusable: true,
                          onPress: handleClear,
                          children: Text({ class: ACTION_TEXT, children: "Clear" }),
                        }),
                      ];
                    },
                  }),
                ];
              },
            });
          },
        }),
        View({
          class: STAGE_CLASS,
          cursor: "crosshair",
          get style() {
            return { width: width(), height: height() };
          },
          onPressIn: handlePressIn,
          onMouseMove: handleMove,
          onPressOut: handlePressOut,
          get children() {
            return Svg({
              get src() {
                return buildDrawingCanvasSvg(
                  width(),
                  height(),
                  allStrokes(),
                  props.showGrid !== false,
                );
              },
              get style() {
                return { width: width(), height: height() };
              },
            });
          },
        }),
        Text({
          class: FOOTER_TEXT,
          get children() {
            const count = allStrokes().length;
            return count === 0
              ? "Drag on the canvas to draw vector strokes."
              : `${count} stroke${count === 1 ? "" : "s"}`;
          },
        }),
      ];
    },
  });
}
