// Box model from a class list: margin, border and padding per edge, read
// from the Tailwind spacing utilities Verx compiles (N = N × 4 px, `px` =
// 1, `[N]` = N px, `m-auto`). Inspectors draw it around a measured box when
// the host reports only the frame. Variant classes (hover:, dark:, md:) and
// colors are ignored; the last class for an edge wins.

export type EdgeValue = number | "auto";

export interface Edges {
  top: EdgeValue;
  right: EdgeValue;
  bottom: EdgeValue;
  left: EdgeValue;
}

export interface BoxSpacing {
  margin: Edges;
  border: Edges;
  padding: Edges;
}

const zero = (): Edges => ({ top: 0, right: 0, bottom: 0, left: 0 });

const SIDES: Record<string, readonly (keyof Edges)[]> = {
  "": ["top", "right", "bottom", "left"],
  x: ["left", "right"],
  y: ["top", "bottom"],
  t: ["top"],
  r: ["right"],
  b: ["bottom"],
  l: ["left"],
  s: ["left"],
  e: ["right"],
};

const SPACING = /^(-?)([mp])([xytrblse]?)-(\d+(?:\.\d+)?|px|auto|\[-?\d+(?:\.\d+)?(?:px)?\])$/;
const BORDER = /^border(?:-([xytrblse]))?(?:-(\d+|\[\d+(?:\.\d+)?(?:px)?\]))?$/;

function amount(token: string): EdgeValue | undefined {
  if (token === "auto") return "auto";
  if (token === "px") return 1;
  if (token.startsWith("[")) {
    const value = Number.parseFloat(token.slice(1, -1));
    return Number.isFinite(value) ? value : undefined;
  }
  const value = Number.parseFloat(token);
  return Number.isFinite(value) ? value * 4 : undefined;
}

/** Margin, border and padding per edge from `class` (unset edges are 0). */
export function spacingFromClasses(classList: string): BoxSpacing {
  const out: BoxSpacing = { margin: zero(), border: zero(), padding: zero() };
  for (const name of classList.trim().split(/\s+/)) {
    if (name === "" || name.includes(":")) continue;
    const spacing = SPACING.exec(name);
    if (spacing) {
      const [, negative, kind, side, token] = spacing;
      let value = amount(token!);
      if (value === undefined || (value === "auto" && kind === "p")) continue;
      if (negative && typeof value === "number") value = -value;
      for (const edge of SIDES[side!]!) (kind === "m" ? out.margin : out.padding)[edge] = value;
      continue;
    }
    const border = BORDER.exec(name);
    if (border) {
      const [, side, token] = border;
      // Border widths are pixels (border-2 = 2px), not the spacing scale.
      const value =
        token === undefined ? 1 : token.startsWith("[") ? amount(token) : Number.parseFloat(token);
      if (typeof value !== "number") continue;
      for (const edge of SIDES[side ?? ""]!) out.border[edge] = value;
    }
  }
  return out;
}

const num = (value: EdgeValue): number => (typeof value === "number" ? value : 0);

/** Content size inside a measured border box (never below 0). */
export function contentSize(
  spacing: BoxSpacing,
  width: number,
  height: number,
): { width: number; height: number } {
  const { border, padding } = spacing;
  return {
    width: Math.max(
      0,
      width - num(border.left) - num(border.right) - num(padding.left) - num(padding.right),
    ),
    height: Math.max(
      0,
      height - num(border.top) - num(border.bottom) - num(padding.top) - num(padding.bottom),
    ),
  };
}

/** An edge as inspectors print it: "–" for 0, rounded otherwise. */
export function formatEdge(value: EdgeValue): string {
  if (value === "auto") return "auto";
  if (value === 0) return "–";
  return String(Math.round(value * 100) / 100);
}
