// Design-system Badge: `holt/base` + `recipe("badge.*")`.

import { Show } from "@holt/jsx/reactive";
import { Badge as BaseBadge } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { type ViewProps } from "@holt/jsx/primitives";
import type { BadgeVariant } from "./classes.ts";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export type { BadgeVariant };

export interface BadgeProps {
  label?: string | undefined;
  children?: JSX.Element | undefined;
  variant?: BadgeVariant | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Badge(props: BadgeProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const variant = (): BadgeVariant => props.variant ?? "neutral";
  void props.debugName;
  const root = (): string => {
    epoch();
    return recipe(`badge.root.${variant()}`, props.class);
  };
  const label = (): string => {
    epoch();
    return recipe(`badge.label.${variant()}`);
  };
  return (
    <Frame>
      <BaseBadge
        class={root()}
        style={props.style}
        label={props.label}
        labelClass={label()}
        accessibilityLabel={props.label}
      >
        <Show when={props.label === undefined}>{props.children}</Show>
      </BaseBadge>
    </Frame>
  );
}
