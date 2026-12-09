// Design-system Popover: MoonBit host overlay (`holt/base` Popover) + recipe face.
// Host overlay plus the recipe face. Placement is the host Popover contract.

import { createSignal } from "@holt/jsx/reactive";
import { Popover as BasePopover } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import type { ViewProps } from "@holt/jsx/primitives";
import { useRecipeEpoch } from "./use-recipe.ts";

export type OverlayPlacement = "top" | "bottom" | "left" | "right";
export type OverlayAlign = "start" | "center" | "end";

function resolveOpen(
  open: boolean | (() => boolean) | undefined,
  fallback: () => boolean,
): boolean {
  if (open === undefined) return fallback();
  return typeof open === "function" ? open() : open;
}

export interface PopoverProps {
  open?: (boolean | (() => boolean)) | undefined;
  onOpenChange?: ((open: boolean) => void) | undefined;
  placement?: OverlayPlacement | undefined;
  align?: OverlayAlign | undefined;
  /** Gap in px between trigger and panel. Default 8 → host `offset`. */
  gap?: number | undefined;
  trigger: JSX.Element;
  children?: JSX.Element | undefined;
  closeOnOutsidePress?: boolean | undefined;
  closeOnEscape?: boolean | undefined;
  /** Kept for API compat; host owns focus while open. */
  autoFocus?: boolean | undefined;
  /** Kept for API compat; host restores focus on dismiss. */
  restoreFocus?: boolean | undefined;
  panelClass?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

/** Host-anchored overlay panel (`popupClass` + placement). */
export function Popover(props: PopoverProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const [uncontrolled, setUncontrolled] = createSignal(false);
  void props.autoFocus;
  void props.restoreFocus;
  void props.debugName;
  const open = (): boolean => resolveOpen(props.open, uncontrolled);
  const setOpen = (next: boolean): void => {
    props.onOpenChange?.(next);
    if (props.open === undefined) setUncontrolled(next);
  };
  const panel = (): string => {
    epoch();
    return props.panelClass ?? recipe("popover.panel");
  };
  return (
    <BasePopover
      class={props.class}
      style={props.style}
      open={open()}
      placement={props.placement ?? "bottom"}
      align={props.align ?? "start"}
      offset={props.gap ?? 8}
      closeOnEscape={props.closeOnEscape !== false}
      closeOnPressOutside={props.closeOnOutsidePress !== false}
      popupClass={panel()}
      trigger={props.trigger}
      onOpenChange={setOpen}
    >
      {props.children}
    </BasePopover>
  );
}
