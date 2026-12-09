// Two panes with a draggable divider. The sized pane accepts px or percent
// (`"40%"` → Taffy percent via OX-208). Fixed panes clamp on parent resize;
// double-click resets to the mount-time size; `collapsible` snaps closed past
// a threshold (and reopens if the drag returns). Hover uses onHoverIn/Out.

import { createSignal, onCleanup, onMount, Show } from "@holt/jsx/reactive";
import { createGesture } from "@holt/core/gesture/gesture";
import type { NodeMirror, StyleObject } from "@holt/core/host-tree";
import { getOps, onViewportChange } from "@holt/core/runtime/host";
import { View } from "@holt/jsx/primitives";
import { layoutSize } from "@holt/core/runtime/layout";
import {
  clampSplitPx,
  collapseThresholdPx,
  isPercentSize,
  pxToSplitSize,
  shouldSnapCollapse,
  splitSizeToPx,
  type SplitSize,
} from "./split-model.ts";
import { splitClass, splitHandleClass, splitLineClass, splitPaneClass } from "./tool-classes.ts";

export type { SplitSize } from "./split-model.ts";

export interface SplitViewProps {
  /** "row": side by side, divider is vertical. "column": stacked. */
  direction: "row" | "column";
  /**
   * Size of the sized pane: CSS pixels, or a percent of the split parent
   * (`"35%"`). Percent sizes reflow with the parent through layout; only
   * pixel sizes are re-clamped in JS on window resize.
   */
  size: SplitSize;
  min?: number | undefined;
  max?: number | undefined;
  /** Which pane carries `size`. Default "end" (inspector / detail pane). */
  sized?: "start" | "end" | undefined;
  /** Hide the sized pane and its divider (controlled). */
  collapsed?: boolean | undefined;
  /**
   * When true, dragging the sized pane below `collapseThreshold` snaps it
   * closed; dragging back out before release reopens it. A snap-collapsed
   * pane keeps the divider as a reopen grip. Pair with `onCollapsedChange`
   * when the parent also drives `collapsed`.
   */
  collapsible?: boolean | undefined;
  /**
   * Pixel size of the sized pane below which a collapsible drag snaps
   * closed. Default: `max(24, floor(min / 2))`.
   */
  collapseThreshold?: number | undefined;
  /** Same unit as `size` (px number or percent string). Method form stays bivariant for existing `(n: number) => void` callers. */
  onSize?(size: SplitSize): void;
  onCollapsedChange?(collapsed: boolean): void;
  start: JSX.Element;
  end: JSX.Element;
  debugName?: string | undefined;
}

export function SplitView(props: SplitViewProps): JSX.Element {
  const min = (): number => props.min ?? 120;
  const max = (): number => props.max ?? 2000;
  const sizedEnd = (): boolean => props.sized !== "start";
  const asPercent = isPercentSize(props.size);
  const defaultSize: SplitSize = props.size;
  const [size, setSize] = createSignal<SplitSize>(
    asPercent ? props.size : clampSplitPx(props.size as number, min(), max(), 0),
  );
  const [dragging, setDragging] = createSignal(false);
  const [hot, setHot] = createSignal(false);
  /** Snap-collapsed by a collapsible drag; keeps the divider for reopen. */
  const [snapped, setSnapped] = createSignal(false);
  let handle: NodeMirror | undefined;
  let root: NodeMirror | undefined;
  let originPx = 0;
  let parentAtDrag = 0;

  const fullyHidden = (): boolean => props.collapsed === true;
  const sizedHidden = (): boolean => fullyHidden() || snapped();

  const threshold = (): number => collapseThresholdPx(min(), props.collapseThreshold);

  function parentExtent(): number {
    if (!root) return 0;
    const box = layoutSize(getOps(), root.id);
    if (!box) return 0;
    return props.direction === "row" ? box.w : box.h;
  }

  function commitSize(next: SplitSize, extent: number): void {
    const normalized: SplitSize = isPercentSize(next)
      ? next
      : clampSplitPx(next, min(), max(), extent);
    if (normalized === size()) return;
    setSize(normalized);
    props.onSize?.(normalized);
  }

  function setSnap(next: boolean): void {
    if (next === snapped()) return;
    setSnapped(next);
    props.onCollapsedChange?.(next);
  }

  function resetToDefault(): void {
    setSnap(false);
    commitSize(defaultSize, parentExtent());
  }

  function clampFixedToParent(): void {
    const current = size();
    if (isPercentSize(current)) return;
    const extent = parentExtent();
    if (!(extent > 0)) return;
    const next = clampSplitPx(current, min(), max(), extent);
    if (next !== current) {
      setSize(next);
      props.onSize?.(next);
    }
  }

  createGesture({
    region: { node: () => handle },
    axis: props.direction === "row" ? "x" : "y",
    panSlop: 1,
    onPanStart() {
      parentAtDrag = parentExtent();
      originPx = snapped() ? 0 : splitSizeToPx(size(), parentAtDrag);
      setDragging(true);
    },
    onPanMove(contact) {
      const extent = parentAtDrag > 0 ? parentAtDrag : parentExtent();
      const delta = props.direction === "row" ? contact.dx : contact.dy;
      const raw = originPx + (sizedEnd() ? -delta : delta);
      // Collapsible drags may pass below `min` so the snap threshold is reachable.
      const floor = props.collapsible === true ? 0 : min();
      const px = clampSplitPx(raw, floor, max(), extent);
      if (shouldSnapCollapse(px, props.collapsible === true, threshold())) {
        setSnap(true);
        return;
      }
      if (snapped()) setSnap(false);
      const next = pxToSplitSize(px, asPercent, extent);
      if (next !== size()) {
        setSize(next);
        props.onSize?.(next);
      }
    },
    onPanEnd() {
      setDragging(false);
      if (snapped()) return;
      const extent = parentExtent();
      const current = size();
      if (isPercentSize(current)) return;
      const next = clampSplitPx(current, min(), max(), extent);
      if (next !== current) {
        setSize(next);
        props.onSize?.(next);
      }
    },
  });

  onMount(() => {
    clampFixedToParent();
    onCleanup(onViewportChange(() => clampFixedToParent()));
  });

  const sizedStyle = (): StyleObject => {
    const current = size();
    if (props.direction === "row") {
      if (isPercentSize(current)) {
        return { width: current, minW: min(), maxW: max() };
      }
      return { width: current, minW: current, maxW: current };
    }
    if (isPercentSize(current)) {
      return { height: current, minH: min(), maxH: max() };
    }
    return { height: current, minH: current, maxH: current };
  };

  // A function: a collapsed / re-shown pane mounts a fresh divider.
  const divider = () => (
    <View
      class={splitHandleClass(props.direction)}
      cursor={props.direction === "row" ? "col-resize" : "row-resize"}
      onHoverIn={() => setHot(true)}
      onHoverOut={() => setHot(false)}
      onPressCount={(count) => {
        if (count === 2) resetToDefault();
      }}
      ref={(node: NodeMirror) => {
        handle = node;
      }}
    >
      <View class={splitLineClass(props.direction, dragging() || hot())} />
    </View>
  );

  return (
    <View
      class={splitClass(props.direction)}
      debugName={props.debugName ?? "SplitView"}
      ref={(node: NodeMirror) => {
        root = node;
      }}
    >
      <Show
        when={sizedEnd()}
        fallback={
          <>
            <Show when={!fullyHidden()}>
              <Show when={!sizedHidden()}>
                <View class={splitPaneClass(true)} style={sizedStyle()}>
                  {props.start}
                </View>
              </Show>
              {divider()}
            </Show>
            <View class={splitPaneClass(false)}>{props.end}</View>
          </>
        }
      >
        <View class={splitPaneClass(false)}>{props.start}</View>
        <Show when={!fullyHidden()}>
          {divider()}
          <Show when={!sizedHidden()}>
            <View class={splitPaneClass(true)} style={sizedStyle()}>
              {props.end}
            </View>
          </Show>
        </Show>
      </Show>
    </View>
  );
}
