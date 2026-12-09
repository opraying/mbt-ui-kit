// Design-system Callout: presentational View + `recipe("callout.*")`.

import { Show } from "@holt/jsx/reactive";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export type CalloutTone = "info" | "success" | "warning" | "danger";

export interface CalloutProps {
  tone?: CalloutTone | undefined;
  title: string;
  detail?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Callout(props: CalloutProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const tone = (): CalloutTone => props.tone ?? "info";
  void props.debugName;
  const root = (): string => {
    epoch();
    return recipe(`callout.${tone()}`, props.class);
  };
  const title = (): string => {
    epoch();
    return recipe(`callout.title.${tone()}`);
  };
  const detail = (): string => {
    epoch();
    return recipe("callout.detail");
  };
  return (
    <Frame>
      <View class={root()} style={props.style}>
        <Text class={title()}>{props.title}</Text>
        <Show when={props.detail !== undefined}>
          <Text class={detail()}>{props.detail}</Text>
        </Show>
      </View>
    </Frame>
  );
}
