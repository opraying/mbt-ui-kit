// Design-system HoverCard: host Popover + open/close delays (guest timers).
// The open delay stays in the kit until the host Popover tracks hover-within.

import { createSignal, onCleanup } from "@holt/jsx/reactive";
import { after, virtualNow } from "@holt/core/runtime/clock";
import { View, type ViewProps } from "@holt/jsx/primitives";
import { Popover, type OverlayAlign, type OverlayPlacement } from "./popover.tsx";
import { recipe } from "@holt/core/theme/recipes";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface HoverCardProps {
  trigger: JSX.Element;
  children?: JSX.Element | undefined;
  open?: boolean | undefined;
  onOpenChange?: ((open: boolean) => void) | undefined;
  /** ms before open. Default 600. */
  openDelayMs?: number | undefined;
  /** ms before close after leave. Default 300. */
  closeDelayMs?: number | undefined;
  placement?: OverlayPlacement | undefined;
  align?: OverlayAlign | undefined;
  gap?: number | undefined;
  panelClass?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function HoverCard(props: HoverCardProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const [uncontrolled, setUncontrolled] = createSignal(false);
  let cancelOpen: (() => void) | undefined;
  let cancelClose: (() => void) | undefined;
  void props.debugName;

  const controlled = (): boolean => props.open !== undefined;
  const open = (): boolean => (controlled() ? props.open === true : uncontrolled());
  const setOpen = (next: boolean): void => {
    props.onOpenChange?.(next);
    if (!controlled()) setUncontrolled(next);
  };

  const clearTimers = (): void => {
    cancelOpen?.();
    cancelClose?.();
    cancelOpen = undefined;
    cancelClose = undefined;
  };

  onCleanup(clearTimers);

  const scheduleOpen = (): void => {
    clearTimers();
    const delay = Math.max(0, (props.openDelayMs ?? 600) / 1000);
    if (delay === 0) {
      setOpen(true);
      return;
    }
    cancelOpen = after(delay, () => {
      cancelOpen = undefined;
      setOpen(true);
    });
  };

  const scheduleClose = (): void => {
    clearTimers();
    const delay = Math.max(0, (props.closeDelayMs ?? 300) / 1000);
    if (delay === 0) {
      setOpen(false);
      return;
    }
    cancelClose = after(delay, () => {
      cancelClose = undefined;
      setOpen(false);
    });
  };

  const panel = (): string => {
    epoch();
    return props.panelClass ?? recipe("popover.panel");
  };

  // Keep virtualNow referenced so clock stays consistent in tests.
  void virtualNow;

  return (
    <View
      class={props.class}
      style={props.style}
      onHoverIn={scheduleOpen}
      onHoverOut={scheduleClose}
    >
      <Popover
        open={open()}
        onOpenChange={setOpen}
        placement={props.placement ?? "bottom"}
        align={props.align ?? "center"}
        gap={props.gap ?? 8}
        panelClass={panel()}
        closeOnOutsidePress
        closeOnEscape
        trigger={
          <View onHoverIn={scheduleOpen} onHoverOut={scheduleClose}>
            {props.trigger}
          </View>
        }
      >
        <View onHoverIn={clearTimers} onHoverOut={scheduleClose}>
          {props.children}
        </View>
      </Popover>
    </View>
  );
}
