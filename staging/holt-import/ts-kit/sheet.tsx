// Design-system Sheet: host `Sheet` (`OverlayKind::Sheet`) + recipe faces.
// Four sides (top/bottom stretch width; left/right stretch height).
// Backdrop dismiss + Escape. No swipe yet.

import { Sheet as BaseSheet } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import type { ViewProps } from "@holt/jsx/primitives";
import { useRecipeEpoch } from "./use-recipe.ts";

export type SheetSide = "top" | "bottom" | "left" | "right";

export interface SheetProps {
  open?: boolean | undefined;
  onOpenChange?: ((open: boolean) => void) | undefined;
  side?: SheetSide | undefined;
  closeOnEscape?: boolean | undefined;
  closeOnBackdropPress?: boolean | undefined;
  children?: JSX.Element | undefined;
  panelClass?: string | undefined;
  backdropClass?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Sheet(props: SheetProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  void props.class;
  void props.style;
  const panel = (): string => {
    epoch();
    return props.panelClass ?? recipe("sheet.panel");
  };
  const backdrop = (): string => {
    epoch();
    return props.backdropClass ?? recipe("sheet.backdrop");
  };
  return (
    <BaseSheet
      open={props.open}
      side={props.side ?? "bottom"}
      closeOnEscape={props.closeOnEscape !== false}
      closeOnBackdropPress={props.closeOnBackdropPress !== false}
      panelClass={panel()}
      backdropClass={backdrop()}
      onOpenChange={props.onOpenChange}
    >
      {props.children}
    </BaseSheet>
  );
}
