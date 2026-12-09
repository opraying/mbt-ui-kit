// Design-system Button: `holt/base` + `recipe("button.*")`.
// Look comes from recipe packs; press / disabled are host state (`disabled:`).

import { Show } from "@holt/jsx/reactive";
import { Button as BaseButton } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, type ViewProps } from "@holt/jsx/primitives";
import type { ButtonSize, ButtonVariant } from "./classes.ts";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export type { ButtonSize, ButtonVariant };

export interface ButtonProps {
  label?: string | undefined;
  children?: JSX.Element | undefined;
  variant?: ButtonVariant | undefined;
  size?: ButtonSize | undefined;
  disabled?: boolean | undefined;
  /** Deprecated; ignored — host Button owns press feedback. */
  pressScale?: boolean | undefined;
  onPress?: (() => void) | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Button(props: ButtonProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const variant = (): ButtonVariant => props.variant ?? "primary";
  const size = (): ButtonSize => props.size ?? "md";
  const disabled = (): boolean => props.disabled === true;
  void props.pressScale;
  void props.debugName;
  const rootClass = (): string => {
    epoch();
    return recipe(`button.root.${variant()}.${size()}`, props.class);
  };
  const labelClass = (): string => {
    epoch();
    const s = size();
    return recipe(s === "lg" ? `button.label.${variant()}.lg` : `button.label.${variant()}`);
  };
  return (
    <Frame>
      <BaseButton
        class={rootClass()}
        style={props.style}
        disabled={disabled()}
        accessibilityLabel={props.label}
        onPress={() => {
          if (disabled()) return;
          props.onPress?.();
        }}
      >
        <Show when={props.label !== undefined} fallback={props.children}>
          <Text class={labelClass()}>{props.label}</Text>
        </Show>
      </BaseButton>
    </Frame>
  );
}
