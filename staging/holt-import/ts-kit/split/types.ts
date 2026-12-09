/** Nestable split-pane layout graph. Pane content is opaque to this package. */

export type Rect = { x: number; y: number; w: number; h: number };
export type Pane = { id: number; bounds: Rect };
export type Split = { id: number; vertical: boolean; ratio: number; a: Node; b: Node };
export type Node = { kind: "pane"; pane: Pane } | ({ kind: "split" } & Split);
export type Tab = { id: number; root: Node; focus: number; zoom: number | null };
export type Gap = { axis: "x" | "y"; span: number };
export type Ghost = { rect: Rect; alpha: number; axis: "x" | "y"; pane: Pane | undefined };
export type SplitMotion = { ratio: number; gap: number };
export type OpenMotion = { t: number; primed: boolean };
export type StageDrag =
  | { kind: "split"; split: Split; origin: number; at: number }
  | {
      kind: "pane";
      id: number;
      x: number;
      y: number;
      w: number;
      h: number;
      originX: number;
      originY: number;
      over: number | null;
    };
export type Viewport = { w: number; h: number };
