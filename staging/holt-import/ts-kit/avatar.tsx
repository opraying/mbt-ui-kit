// Design-system Avatar: `holt/base` + `recipe("avatar.root.<size>.<tone>")`.

import { Avatar as BaseAvatar } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { type ViewProps } from "@holt/jsx/primitives";
import type { AvatarSize, AvatarTone } from "./classes.ts";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export type { AvatarSize, AvatarTone };

export interface AvatarProps {
  /** Source of the letter. The first character is shown, uppercased. */
  name: string;
  /** Replaces the letter taken from `name`. */
  text?: string | undefined;
  tone?: AvatarTone | undefined;
  /** Hex disc color. Wins over `tone`. `#rgb`, `#rrggbb`, or `#rrggbbaa`. */
  color?: string | undefined;
  size?: AvatarSize | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Avatar(props: AvatarProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const size = (): AvatarSize => props.size ?? "md";
  const tone = (): AvatarTone | "plain" => (props.color ? "plain" : (props.tone ?? "indigo"));
  const letter = (): string => {
    const source = props.text ?? props.name;
    const first = source.slice(0, 1);
    return first === "" ? "?" : first.toUpperCase();
  };
  void props.debugName;
  const root = (): string => {
    epoch();
    return recipe(`avatar.root.${size()}.${tone()}`, props.class);
  };
  const initials = (): string => {
    epoch();
    return recipe("avatar.initials");
  };
  return (
    <Frame>
      <BaseAvatar
        class={root()}
        style={props.color ? { ...props.style, bgColor: props.color } : props.style}
        name={letter()}
        showInitials
        fallbackClass={root()}
        initialsClass={initials()}
        accessibilityLabel={props.name}
      />
    </Frame>
  );
}
