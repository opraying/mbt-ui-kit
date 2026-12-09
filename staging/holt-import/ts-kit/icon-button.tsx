// Design-system IconButton: square `holt/base` Button + `recipe("icon.*")`.

import { Button as BaseButton } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, type ViewProps } from "@holt/jsx/primitives";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export type IconButtonVariant = "primary" | "secondary" | "ghost" | "danger" | "outline";
export type IconButtonSize = "sm" | "md";

export interface IconButtonProps {
  /** Short glyph drawn in the square. */
  label: string;
  accessibilityLabel?: string | undefined;
  variant?: IconButtonVariant | undefined;
  size?: IconButtonSize | undefined;
  disabled?: boolean | undefined;
  onPress?: (() => void) | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function IconButton(props: IconButtonProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const variant = (): IconButtonVariant => props.variant ?? "secondary";
  const size = (): IconButtonSize => props.size ?? "md";
  const disabled = (): boolean => props.disabled === true;
  void props.debugName;
  const root = (): string => {
    epoch();
    return recipe(`icon.root.${variant()}.${size()}`, props.class);
  };
  const label = (): string => {
    epoch();
    return recipe(`icon.label.${variant()}`);
  };
  return (
    <Frame>
      <BaseButton
        class={root()}
        style={props.style}
        disabled={disabled()}
        accessibilityLabel={props.accessibilityLabel ?? props.label}
        onPress={() => {
          if (disabled()) return;
          props.onPress?.();
        }}
      >
        <Text class={label()}>{props.label}</Text>
      </BaseButton>
    </Frame>
  );
}
