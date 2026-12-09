// Design-system Separator: `holt/base` + recipe parts.

import { Separator as BaseSeparator } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { type ViewProps } from "@holt/jsx/primitives";
import type { SeparatorOrientation } from "./classes.ts";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export type { SeparatorOrientation };

export interface SeparatorProps {
  orientation?: SeparatorOrientation | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Separator(props: SeparatorProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const orientation = (): SeparatorOrientation => props.orientation ?? "horizontal";
  void props.debugName;
  const face = (): string => {
    epoch();
    return recipe(orientation() === "vertical" ? "separator.vertical" : "separator.root", props.class);
  };
  return (
    <Frame>
      <BaseSeparator class={face()} style={props.style} vertical={orientation() === "vertical"} />
    </Frame>
  );
}
