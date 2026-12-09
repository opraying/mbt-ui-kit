// Vector charts aligned with MoonBit `holt/components` chart family:
// LineChart, AreaChart, PieChart, and BandBarChart.
// Rendered via native Fabric `<Svg>` + semantic DesignSystem View/Text chrome.
// No JSX so Bun unit tests can import and verify directly.

import { For, Show } from "@holt/jsx/reactive";
import { Svg, Text, View } from "@holt/jsx/primitives";
import {
  chartAxisClass,
  chartAxisTextClass,
  chartFrameClass,
  type SeriesTone,
} from "./viz-classes.ts";

export type ChartCurve = "linear" | "monotone";

const TONE_HEX: Readonly<Record<SeriesTone, string>> = {
  accent: "#6366f1",
  success: "#22c55e",
  warning: "#f59e0b",
  danger: "#ef4444",
  info: "#38bdf8",
  muted: "#94a3b8",
};

const TONE_ORDER: readonly SeriesTone[] = [
  "accent",
  "info",
  "success",
  "warning",
  "danger",
  "muted",
];

const SWATCH_CLASS: Readonly<Record<SeriesTone, string>> = {
  accent: "w-[8] h-[8] shrink-0 rounded-full bg-accent",
  success: "w-[8] h-[8] shrink-0 rounded-full bg-success",
  warning: "w-[8] h-[8] shrink-0 rounded-full bg-warning",
  danger: "w-[8] h-[8] shrink-0 rounded-full bg-danger",
  info: "w-[8] h-[8] shrink-0 rounded-full bg-info",
  muted: "w-[8] h-[8] shrink-0 rounded-full bg-muted",
};

const SURFACE_CLASS =
  "w-full rounded-[6] corner-continuous bg-canvas overflow-hidden flex-col items-stretch";
const PIE_ROW_CLASS = "w-full flex-row items-center gap-3";
const LEGEND_COL_CLASS = "flex-1 flex-col gap-1 min-w-0";
const LEGEND_ITEM_CLASS = "w-full flex-row items-center justify-between gap-2 min-w-0";
const LEGEND_LEFT_CLASS = "flex-row items-center gap-1.5 min-w-0 flex-1";
const LEGEND_LABEL_CLASS = "text-xs text-label truncate";
const LEGEND_VAL_CLASS = "text-xs font-mono text-muted shrink-0";
const BAND_LABELS_CLASS = "w-full flex-row items-center justify-around px-2";
const BAND_LABEL_CLASS = "text-xs text-muted truncate";

function toneHex(tone: SeriesTone | undefined, fallbackIndex = 0): string {
  const resolved = tone ?? TONE_ORDER[fallbackIndex % TONE_ORDER.length]!;
  return TONE_HEX[resolved];
}

function resolveTone(tone: SeriesTone | undefined, fallbackIndex = 0): SeriesTone {
  return tone ?? TONE_ORDER[fallbackIndex % TONE_ORDER.length]!;
}

function fmt(n: number): string {
  return Number.isFinite(n) ? (Math.round(n * 100) / 100).toString() : "0";
}

function extent(values: readonly number[]): [number, number] {
  let lo = Infinity;
  let hi = -Infinity;
  for (const v of values) {
    if (!Number.isFinite(v)) continue;
    if (v < lo) lo = v;
    if (v > hi) hi = v;
  }
  if (!Number.isFinite(lo) || !Number.isFinite(hi)) return [0, 1];
  return [lo, hi];
}

interface Pt {
  x: number;
  y: number;
}

function mapSeriesPoints(
  xs: readonly number[] | undefined,
  ys: readonly number[],
  padX: number,
  padY: number,
  plotW: number,
  plotH: number,
  zeroBase: boolean,
): Pt[] {
  const n = ys.length;
  if (n === 0) return [];
  const xArr = xs && xs.length >= n ? xs.slice(0, n) : ys.map((_, i) => i);
  const [xlo, xhiRaw] = extent(xArr);
  const xSpan = xhiRaw > xlo ? xhiRaw - xlo : 1;
  const [yloRaw, yhiRaw] = extent(ys);
  const ylo = zeroBase ? Math.min(0, yloRaw) : yloRaw;
  const ySpan = yhiRaw > ylo ? yhiRaw - ylo : 1;
  const pts: Pt[] = [];
  for (let i = 0; i < n; i++) {
    const xv = Number.isFinite(xArr[i]!) ? xArr[i]! : i;
    const yv = Number.isFinite(ys[i]!) ? ys[i]! : ylo;
    const nx = n === 1 ? 0.5 : (xv - xlo) / xSpan;
    const ny = (yv - ylo) / ySpan;
    pts.push({
      x: padX + nx * plotW,
      y: padY + (1 - ny) * plotH,
    });
  }
  return pts;
}

function buildCurvePath(pts: readonly Pt[], curve: ChartCurve): string {
  if (pts.length === 0) return "";
  if (pts.length === 1) {
    const p = pts[0]!;
    return `M ${fmt(p.x)} ${fmt(p.y)} L ${fmt(p.x + 0.01)} ${fmt(p.y)}`;
  }
  let d = `M ${fmt(pts[0]!.x)} ${fmt(pts[0]!.y)}`;
  if (curve === "linear" || pts.length === 2) {
    for (let i = 1; i < pts.length; i++) {
      d += ` L ${fmt(pts[i]!.x)} ${fmt(pts[i]!.y)}`;
    }
    return d;
  }
  // Smooth monotone-like cubic Hermite interpolation (Fritsch-Carlson tangents).
  const n = pts.length;
  const slopes: number[] = [];
  for (let i = 0; i < n - 1; i++) {
    const dx = pts[i + 1]!.x - pts[i]!.x;
    slopes.push(Math.abs(dx) < 1e-6 ? 0 : (pts[i + 1]!.y - pts[i]!.y) / dx);
  }
  const tangents: number[] = Array.from({ length: n }, () => 0);
  tangents[0] = slopes[0]!;
  tangents[n - 1] = slopes[n - 2]!;
  for (let i = 1; i < n - 1; i++) {
    const s0 = slopes[i - 1]!;
    const s1 = slopes[i]!;
    tangents[i] = s0 * s1 <= 0 ? 0 : (s0 + s1) / 2;
  }
  for (let i = 0; i < n - 1; i++) {
    const p0 = pts[i]!;
    const p1 = pts[i + 1]!;
    const dx = (p1.x - p0.x) / 3;
    const c1x = p0.x + dx;
    const c1y = p0.y + tangents[i]! * dx;
    const c2x = p1.x - dx;
    const c2y = p1.y - tangents[i + 1]! * dx;
    d += ` C ${fmt(c1x)} ${fmt(c1y)} ${fmt(c2x)} ${fmt(c2y)} ${fmt(p1.x)} ${fmt(p1.y)}`;
  }
  return d;
}

function buildGridSvg(padX: number, padY: number, plotW: number, plotH: number): string {
  const lines: string[] = [];
  for (let i = 0; i <= 3; i++) {
    const y = padY + (plotH * i) / 3;
    lines.push(
      `<line x1="${fmt(padX)}" y1="${fmt(y)}" x2="${fmt(padX + plotW)}" y2="${fmt(y)}" stroke="#94a3b8" stroke-opacity="0.22" stroke-width="1" />`,
    );
  }
  return lines.join("");
}

export interface LineChartProps {
  /** Optional X coordinates. Defaults to `0, 1, ..., ys.length - 1`. */
  xs?: readonly number[] | undefined;
  /** Y values for the series. */
  ys: readonly number[];
  /** SVG canvas width in px. Default 320. */
  width?: number | undefined;
  /** SVG canvas height in px. Default 140. */
  height?: number | undefined;
  /** Curve interpolation. Default `"monotone"`. */
  curve?: ChartCurve | undefined;
  tone?: SeriesTone | undefined;
  strokeWidth?: number | undefined;
  showGrid?: boolean | undefined;
  showDots?: boolean | undefined;
  /** Optional axis labels under the plot: start, middle, end. */
  axis?: readonly [string, string, string] | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

export function buildLineChartSvg(props: LineChartProps): string {
  const width = Math.max(40, props.width ?? 320);
  const height = Math.max(32, props.height ?? 140);
  const padX = 12;
  const padY = 10;
  const plotW = Math.max(10, width - padX * 2);
  const plotH = Math.max(10, height - padY * 2);
  const pts = mapSeriesPoints(props.xs, props.ys, padX, padY, plotW, plotH, false);
  const stroke = toneHex(props.tone ?? "accent");
  const sw = props.strokeWidth ?? 2;
  const grid = props.showGrid !== false ? buildGridSvg(padX, padY, plotW, plotH) : "";
  const pathD = buildCurvePath(pts, props.curve ?? "monotone");
  const pathEl = pathD
    ? `<path d="${pathD}" fill="none" stroke="${stroke}" stroke-width="${fmt(sw)}" stroke-linecap="round" stroke-linejoin="round" />`
    : "";
  const dotsEl =
    props.showDots === true
      ? pts
          .map(
            (p) =>
              `<circle cx="${fmt(p.x)}" cy="${fmt(p.y)}" r="${fmt(Math.max(2.5, sw + 1))}" fill="${stroke}" />`,
          )
          .join("")
      : "";
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${fmt(width)} ${fmt(height)}" width="${fmt(width)}" height="${fmt(height)}">${grid}${pathEl}${dotsEl}</svg>`;
}

export function LineChart(props: LineChartProps): JSX.Element {
  const width = (): number => Math.max(40, props.width ?? 320);
  const height = (): number => Math.max(32, props.height ?? 140);
  return View({
    class: chartFrameClass(),
    get ariaLabel() {
      return props.ariaLabel ?? "LineChart";
    },
    get debugName() {
      return props.debugName ?? "LineChart";
    },
    get children() {
      return [
        View({
          class: SURFACE_CLASS,
          get children() {
            return Svg({
              get src() {
                return buildLineChartSvg(props);
              },
              get style() {
                return { width: width(), height: height() };
              },
            });
          },
        }),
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

export interface AreaChartProps {
  /** Optional X coordinates. Defaults to `0, 1, ..., ys.length - 1`. */
  xs?: readonly number[] | undefined;
  /** Y values for the series. */
  ys: readonly number[];
  /** SVG canvas width in px. Default 320. */
  width?: number | undefined;
  /** SVG canvas height in px. Default 140. */
  height?: number | undefined;
  /** Curve interpolation. Default `"monotone"`. */
  curve?: ChartCurve | undefined;
  tone?: SeriesTone | undefined;
  strokeWidth?: number | undefined;
  fillOpacity?: number | undefined;
  showGrid?: boolean | undefined;
  /** Optional axis labels under the plot: start, middle, end. */
  axis?: readonly [string, string, string] | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

export function buildAreaChartSvg(props: AreaChartProps): string {
  const width = Math.max(40, props.width ?? 320);
  const height = Math.max(32, props.height ?? 140);
  const padX = 12;
  const padY = 10;
  const plotW = Math.max(10, width - padX * 2);
  const plotH = Math.max(10, height - padY * 2);
  const pts = mapSeriesPoints(props.xs, props.ys, padX, padY, plotW, plotH, true);
  const stroke = toneHex(props.tone ?? "accent");
  const sw = props.strokeWidth ?? 2;
  const opacity = Math.max(0.05, Math.min(1, props.fillOpacity ?? 0.28));
  const grid = props.showGrid !== false ? buildGridSvg(padX, padY, plotW, plotH) : "";
  const lineD = buildCurvePath(pts, props.curve ?? "monotone");
  const baseY = padY + plotH;
  const areaD =
    pts.length >= 2
      ? `${lineD} L ${fmt(pts[pts.length - 1]!.x)} ${fmt(baseY)} L ${fmt(pts[0]!.x)} ${fmt(baseY)} Z`
      : "";
  const areaEl = areaD
    ? `<path d="${areaD}" fill="${stroke}" fill-opacity="${fmt(opacity)}" stroke="none" />`
    : "";
  const lineEl = lineD
    ? `<path d="${lineD}" fill="none" stroke="${stroke}" stroke-width="${fmt(sw)}" stroke-linecap="round" stroke-linejoin="round" />`
    : "";
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${fmt(width)} ${fmt(height)}" width="${fmt(width)}" height="${fmt(height)}">${grid}${areaEl}${lineEl}</svg>`;
}

export function AreaChart(props: AreaChartProps): JSX.Element {
  const width = (): number => Math.max(40, props.width ?? 320);
  const height = (): number => Math.max(32, props.height ?? 140);
  return View({
    class: chartFrameClass(),
    get ariaLabel() {
      return props.ariaLabel ?? "AreaChart";
    },
    get debugName() {
      return props.debugName ?? "AreaChart";
    },
    get children() {
      return [
        View({
          class: SURFACE_CLASS,
          get children() {
            return Svg({
              get src() {
                return buildAreaChartSvg(props);
              },
              get style() {
                return { width: width(), height: height() };
              },
            });
          },
        }),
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

export interface PieSlice {
  label: string;
  value: number;
  tone?: SeriesTone | undefined;
}

export interface PieChartProps {
  slices: readonly PieSlice[];
  /** Square SVG size in px. Default 140. */
  size?: number | undefined;
  /** Inner cutout ratio `0..0.9` (0 = pie, 0.55 = donut). Default 0.55. */
  innerRatio?: number | undefined;
  /** Show side legend. Default true. */
  legend?: boolean | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

function donutArcPath(
  cx: number,
  cy: number,
  rOut: number,
  rIn: number,
  startAngle: number,
  endAngle: number,
): string {
  const sweep = Math.min(Math.PI * 2 - 0.0001, Math.max(0.001, endAngle - startAngle));
  const end = startAngle + sweep;
  const large = sweep > Math.PI ? 1 : 0;
  const x0 = cx + rOut * Math.cos(startAngle);
  const y0 = cy + rOut * Math.sin(startAngle);
  const x1 = cx + rOut * Math.cos(end);
  const y1 = cy + rOut * Math.sin(end);
  if (rIn <= 0.5) {
    return `M ${fmt(cx)} ${fmt(cy)} L ${fmt(x0)} ${fmt(y0)} A ${fmt(rOut)} ${fmt(rOut)} 0 ${large} 1 ${fmt(x1)} ${fmt(y1)} Z`;
  }
  const ix0 = cx + rIn * Math.cos(end);
  const iy0 = cy + rIn * Math.sin(end);
  const ix1 = cx + rIn * Math.cos(startAngle);
  const iy1 = cy + rIn * Math.sin(startAngle);
  return `M ${fmt(x0)} ${fmt(y0)} A ${fmt(rOut)} ${fmt(rOut)} 0 ${large} 1 ${fmt(x1)} ${fmt(y1)} L ${fmt(ix0)} ${fmt(iy0)} A ${fmt(rIn)} ${fmt(rIn)} 0 ${large} 0 ${fmt(ix1)} ${fmt(iy1)} Z`;
}

export function buildPieChartSvg(props: PieChartProps): string {
  const size = Math.max(48, props.size ?? 140);
  const cx = size / 2;
  const cy = size / 2;
  const rOut = Math.max(8, size * 0.44);
  const ratio = Math.max(0, Math.min(0.9, props.innerRatio ?? 0.55));
  const rIn = rOut * ratio;
  const clean = props.slices.map((s) => (Number.isFinite(s.value) && s.value > 0 ? s.value : 0));
  const total = clean.reduce((a, b) => a + b, 0);
  if (total <= 0) {
    return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${fmt(size)} ${fmt(size)}" width="${fmt(size)}" height="${fmt(size)}"><circle cx="${fmt(cx)}" cy="${fmt(cy)}" r="${fmt(rOut)}" fill="none" stroke="#94a3b8" stroke-opacity="0.3" stroke-width="${fmt(Math.max(4, rOut - rIn))}" /></svg>`;
  }
  const pad = props.slices.filter((_, i) => clean[i]! > 0).length > 1 ? 0.025 : 0;
  let angle = -Math.PI / 2;
  const paths: string[] = [];
  for (let i = 0; i < props.slices.length; i++) {
    const val = clean[i]!;
    if (val <= 0) continue;
    const span = (val / total) * Math.PI * 2;
    const start = angle + pad / 2;
    const end = angle + Math.max(0.01, span - pad / 2);
    const fill = toneHex(props.slices[i]!.tone, i);
    paths.push(`<path d="${donutArcPath(cx, cy, rOut, rIn, start, end)}" fill="${fill}" />`);
    angle += span;
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${fmt(size)} ${fmt(size)}" width="${fmt(size)}" height="${fmt(size)}">${paths.join("")}</svg>`;
}

export function PieChart(props: PieChartProps): JSX.Element {
  const size = (): number => Math.max(48, props.size ?? 140);
  const total = (): number =>
    props.slices.reduce((sum, s) => sum + (Number.isFinite(s.value) && s.value > 0 ? s.value : 0), 0);

  return View({
    class: PIE_ROW_CLASS,
    get ariaLabel() {
      return props.ariaLabel ?? "PieChart";
    },
    get debugName() {
      return props.debugName ?? "PieChart";
    },
    get children() {
      return [
        Svg({
          get src() {
            return buildPieChartSvg(props);
          },
          get style() {
            return { width: size(), height: size(), shrink: 0 };
          },
        }),
        Show({
          get when() {
            return props.legend !== false;
          },
          get children() {
            return View({
              class: LEGEND_COL_CLASS,
              get children() {
                return For({
                  get each() {
                    return props.slices.map((slice, index) => ({ slice, index }));
                  },
                  children: (entry: { slice: PieSlice; index: number }) =>
                    View({
                      class: LEGEND_ITEM_CLASS,
                      get children() {
                        const pct = (): string => {
                          const t = total();
                          if (t <= 0) return "0%";
                          return `${Math.round((Math.max(0, entry.slice.value) / t) * 100)}%`;
                        };
                        return [
                          View({
                            class: LEGEND_LEFT_CLASS,
                            get children() {
                              return [
                                View({
                                  class: SWATCH_CLASS[resolveTone(entry.slice.tone, entry.index)],
                                }),
                                Text({
                                  class: LEGEND_LABEL_CLASS,
                                  children: entry.slice.label,
                                }),
                              ];
                            },
                          }),
                          Text({
                            class: LEGEND_VAL_CLASS,
                            get children() {
                              return pct();
                            },
                          }),
                        ];
                      },
                    }),
                });
              },
            });
          },
        }),
      ];
    },
  });
}

export interface BandBarDatum {
  label: string;
  value: number;
  tone?: SeriesTone | undefined;
}

export interface BandBarChartProps {
  bars: readonly BandBarDatum[];
  /** SVG canvas width in px. Default 320. */
  width?: number | undefined;
  /** SVG canvas height in px. Default 150. */
  height?: number | undefined;
  /** Explicit scale ceiling. Default: max bar value. */
  max?: number | undefined;
  /** Show category labels below the bars. Default true. */
  showLabels?: boolean | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

export function buildBandBarChartSvg(props: BandBarChartProps): string {
  const width = Math.max(48, props.width ?? 320);
  const height = Math.max(40, props.height ?? 150);
  const padX = 12;
  const padTop = 10;
  const padBottom = 10;
  const plotW = Math.max(12, width - padX * 2);
  const plotH = Math.max(12, height - padTop - padBottom);
  const n = props.bars.length;
  const grid = buildGridSvg(padX, padTop, plotW, plotH);
  const baseline = `<rect x="${fmt(padX)}" y="${fmt(padTop + plotH)}" width="${fmt(plotW)}" height="1" fill="#94a3b8" fill-opacity="0.4" />`;
  if (n === 0) {
    return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${fmt(width)} ${fmt(height)}" width="${fmt(width)}" height="${fmt(height)}">${grid}${baseline}</svg>`;
  }
  let top = props.max !== undefined && Number.isFinite(props.max) && props.max > 0 ? props.max : 0;
  if (top <= 0) {
    for (const b of props.bars) {
      if (Number.isFinite(b.value) && b.value > top) top = b.value;
    }
  }
  if (top <= 0) top = 1;
  const step = plotW / n;
  const innerPad = step * 0.22;
  const barW = Math.max(4, step - innerPad);
  const rects: string[] = [];
  for (let i = 0; i < n; i++) {
    const b = props.bars[i]!;
    const v = Number.isFinite(b.value) && b.value > 0 ? b.value : 0;
    const h = v > 0 ? Math.max(2, (v / top) * plotH) : 0;
    const x = padX + i * step + innerPad / 2;
    const y = padTop + plotH - h;
    const fill = toneHex(b.tone, i);
    rects.push(
      `<rect x="${fmt(x)}" y="${fmt(y)}" width="${fmt(barW)}" height="${fmt(h)}" rx="3" fill="${fill}" />`,
    );
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${fmt(width)} ${fmt(height)}" width="${fmt(width)}" height="${fmt(height)}">${grid}${rects.join("")}${baseline}</svg>`;
}

export function BandBarChart(props: BandBarChartProps): JSX.Element {
  const width = (): number => Math.max(48, props.width ?? 320);
  const height = (): number => Math.max(40, props.height ?? 150);
  return View({
    class: chartFrameClass(),
    get ariaLabel() {
      return props.ariaLabel ?? "BandBarChart";
    },
    get debugName() {
      return props.debugName ?? "BandBarChart";
    },
    get children() {
      return [
        View({
          class: SURFACE_CLASS,
          get children() {
            return Svg({
              get src() {
                return buildBandBarChartSvg(props);
              },
              get style() {
                return { width: width(), height: height() };
              },
            });
          },
        }),
        Show({
          get when() {
            return props.showLabels !== false && props.bars.length > 0;
          },
          get children() {
            return View({
              class: BAND_LABELS_CLASS,
              get children() {
                return For({
                  get each() {
                    return props.bars;
                  },
                  children: (bar: BandBarDatum) =>
                    Text({
                      class: BAND_LABEL_CLASS,
                      children: bar.label,
                    }),
                });
              },
            });
          },
        }),
      ];
    },
  });
}
