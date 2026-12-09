// Design-system Tooltip: MoonBit host Hint overlay (`holt/base` Tooltip).
// Warm-window helpers stay exported for tests; open delay is host `delay`.

import { Tooltip as BaseTooltip } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { virtualNow } from "@holt/core/runtime/clock";
import { Text, type ViewProps } from "@holt/jsx/primitives";
import { useRecipeEpoch } from "./use-recipe.ts";

export type OverlayPlacement = "top" | "bottom" | "left" | "right";

/** Default hover delay before a cold tooltip opens (ms). */
export const TOOLTIP_DELAY_MS = 500;
/** Warm window after a tooltip closes (ms): documented for tests; host owns delay. */
export const TOOLTIP_WARM_MS = 300;

let warmUntilSec = 0;

/** Virtual-seconds deadline of the shared warm window (0 = cold). */
export function tooltipWarmUntil(): number {
  return warmUntilSec;
}

/** Extend the warm window from `virtualNow()` by `warmSeconds` (test / compat). */
export function markTooltipWarm(warmSeconds: number): void {
  const until = virtualNow() + Math.max(0, warmSeconds);
  if (until > warmUntilSec) warmUntilSec = until;
}

/**
 * Seconds to wait before opening. Returns 0 while `now` is still inside the
 * warm window so moving between triggers does not re-wait the full delay.
 */
export function tooltipDelaySeconds(now: number, warmUntil: number, delaySeconds: number): number {
  if (now < warmUntil) return 0;
  return Math.max(0, delaySeconds);
}

/** Test helper — clear the module warm window. */
export function resetTooltipWarm(): void {
  warmUntilSec = 0;
}

export interface TooltipProps {
  label: string;
  children: JSX.Element;
  open?: boolean | undefined;
  onOpenChange?: ((open: boolean) => void) | undefined;
  delayMs?: number | undefined;
  /** Kept for API compat; host Tooltip uses a single delay. */
  warmMs?: number | undefined;
  placement?: OverlayPlacement | undefined;
  gap?: number | undefined;
  panelClass?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

/** Host Hint tooltip (`content` slot + `contentClass`). */
export function Tooltip(props: TooltipProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.warmMs;
  void props.debugName;
  const panel = (): string => {
    epoch();
    return props.panelClass ?? recipe("tooltip.panel");
  };
  const label = (): string => {
    epoch();
    return recipe("tooltip.label");
  };
  return (
    <BaseTooltip
      class={props.class}
      style={props.style}
      open={props.open}
      delay={props.delayMs ?? TOOLTIP_DELAY_MS}
      placement={props.placement ?? "top"}
      offset={props.gap ?? 6}
      contentClass={panel()}
      onOpenChange={props.onOpenChange}
      content={<Text class={label()}>{props.label}</Text>}
    >
      {props.children}
    </BaseTooltip>
  );
}
