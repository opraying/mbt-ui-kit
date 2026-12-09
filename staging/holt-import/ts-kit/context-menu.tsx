// Design-system ContextMenu: host `ContextMenu` (pointer-anchored Popup) + recipe.
// Desktop secondary-click opens at the pointer. No Submenu / touch sheet yet.

import { ContextMenu as BaseContextMenu } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import type { ViewProps } from "@holt/jsx/primitives";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface ContextMenuProps {
  open?: boolean | undefined;
  onOpenChange?: ((open: boolean) => void) | undefined;
  disabled?: boolean | undefined;
  children?: JSX.Element | undefined;
  trigger?: JSX.Element | undefined;
  popupClass?: string | undefined;
  backdropClass?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function ContextMenu(props: ContextMenuProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  void props.class;
  void props.style;
  const popup = (): string => {
    epoch();
    return props.popupClass ?? recipe("menu.panel");
  };
  const backdrop = (): string => {
    epoch();
    return props.backdropClass ?? recipe("menu.backdrop");
  };
  return (
    <BaseContextMenu
      open={props.open}
      disabled={props.disabled}
      popupClass={popup()}
      backdropClass={backdrop()}
      onOpenChange={props.onOpenChange}
      trigger={props.trigger}
    >
      {props.children}
    </BaseContextMenu>
  );
}
