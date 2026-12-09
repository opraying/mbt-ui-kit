// Shallow MessageList row enter + content-height reporter.
// Opacity-only enter (no translateY) so list row boxes stay visually even.
// alignSelf:start avoids stretch so layoutSize is content height.
// Stagger delay comes from holt/motion staggerTransition (LIST_ENTER preset).

import { onCleanup } from "@holt/jsx/reactive";
import {
  LIST_ENTER_TRANSITION,
  staggerTransition,
  useMotionValue,
  useSpring,
  type MotionTransition,
} from "@holt/jsx/motion";
import type { NodeMirror } from "@holt/core/host-tree";
import { after } from "@holt/core/runtime/clock";
import { getOps } from "@holt/core/runtime/host";
import { onFrame } from "@holt/core/runtime/internal/frame";
import { systemTraits } from "@holt/core/runtime/internal/traits";
import { layoutSize } from "@holt/core/runtime/layout";
import { View } from "@holt/jsx/primitives";

/** alignSelf: 0 auto, 1 start, 2 center, 3 end, 4 stretch (host contract). */
const ALIGN_SELF_START = 1;

export interface MessageEnterProps {
  id: string;
  streaming?: boolean | undefined;
  /** App / list kill-switch (also auto while any message streams). */
  disabled?: boolean | undefined;
  seen: Set<string>;
  /**
   * Stagger index among newly entering rows (newest-first from MessageList).
   * Delay = staggerTransition(index, transition).
   */
  index?: number | undefined;
  /** Override LIST_ENTER_TRANSITION (staggerChildren / delayChildren). */
  transition?: MotionTransition | undefined;
  /** Content height hint for list row measure (native List). */
  onContentHeight?: ((height: number) => void) | undefined;
  /**
   * When true, only measure + report height (no opacity enter).
   * Use when an enter presence animation owns the fade (+ stagger).
   */
  measureOnly?: boolean | undefined;
  children: JSX.Element;
}

export function MessageEnter(props: MessageEnterProps): JSX.Element {
  // Start hidden so attach does not flash opacity 1 then snap to 0.
  const source = useMotionValue(0);
  // Snappy overdamped settle (ζ ≈ 1.15) — committed as it appears, no long
  // post-visibility creep. k=420 → critical≈41; d=48.
  const opacity = useSpring(source, { stiffness: 420, damping: 48 });
  let node: NodeMirror | undefined;
  let played = false;
  let lastH = 0;
  let detach: (() => void) | undefined;
  let cancelDelay: (() => void) | undefined;

  onFrame(() => {
    if (node) {
      const box = layoutSize(getOps(), node.id);
      if (box && box.h > 0 && Math.abs(box.h - lastH) >= 1) {
        lastH = box.h;
        props.onContentHeight?.(Math.ceil(box.h));
      }
    }

    if (played || !node) return;
    played = true;

    const id = props.id;
    // measureOnly: VL enterPresence owns opacity (+ stagger). Still mark seen
    // so MessageList stagger maps stay coherent across remounts.
    if (props.measureOnly === true) {
      props.seen.add(id);
      return;
    }

    const skip =
      props.disabled === true ||
      props.streaming === true ||
      props.seen.has(id) ||
      systemTraits().reduceMotion === true;

    props.seen.add(id);
    // Attach at 0 (jump). Skip → jump to 1 committed. Else stagger then spring.
    detach = opacity.attach(node, "opacity");
    if (skip) {
      source.jump(1);
      return;
    }

    // Opacity only — translateY shifted content inside a fixed list row and
    // read as uneven inter-item gaps during / after enter. Host spring ticks
    // in core; stagger delay is guest `after` (springs have no delay channel).
    const transition = staggerTransition(
      props.index ?? 0,
      props.transition ?? LIST_ENTER_TRANSITION,
    );
    const delayMs = transition.delayMs ?? (transition.delay != null ? transition.delay * 1000 : 0);

    if (delayMs > 0) {
      cancelDelay = after(delayMs / 1000, () => {
        source.set(1);
      });
    } else {
      source.set(1);
    }
  });

  onCleanup(() => {
    cancelDelay?.();
    detach?.();
    lastH = 0;
  });

  return (
    <View
      class="w-full"
      style={{
        // Content height (not list stretch) so we can setRowHeight accurately.
        alignSelf: ALIGN_SELF_START,
      }}
      nodeRef={(n) => {
        node = n;
      }}
      debugName="MessageEnter"
    >
      {props.children}
    </View>
  );
}
