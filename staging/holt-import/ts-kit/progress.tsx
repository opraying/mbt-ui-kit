// Design-system Progress: `holt/base` ([0,1]) + recipe track/indicator.

import { Show } from "@holt/jsx/reactive";
import { Progress as BaseProgress } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface ProgressProps {
  /** Position between `min` and `max`. Ignored while `indeterminate`. */
  value?: number | undefined;
  min?: number | undefined;
  max?: number | undefined;
  indeterminate?: boolean | undefined;
  label?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

/** Clamp `(value - min) / (max - min)` to 0…1. Non-finite input is 0. */
export function progressFraction(value: number, min = 0, max = 1): number {
  if (!Number.isFinite(value) || !Number.isFinite(min) || !Number.isFinite(max)) return 0;
  const span = max - min;
  if (!(span > 0)) return 0;
  const t = (value - min) / span;
  if (t <= 0) return 0;
  if (t >= 1) return 1;
  return t;
}

export function Progress(props: ProgressProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const indeterminate = (): boolean => props.indeterminate === true;
  const amount = (): number =>
    indeterminate() ? 0 : progressFraction(props.value ?? 0, props.min ?? 0, props.max ?? 1);
  void props.debugName;
  const root = (): string => {
    epoch();
    return recipe("progress.root", props.class);
  };
  const track = (): string => {
    epoch();
    return recipe("progress.track");
  };
  const indicator = (): string => {
    epoch();
    return recipe(indeterminate() ? "progress.indicatorIndeterminate" : "progress.indicator");
  };
  const labelFace = (): string => {
    epoch();
    return recipe("progress.label");
  };
  return (
    <Frame>
      <View class={root()} style={props.style}>
        <Show when={props.label !== undefined}>
          <Text class={labelFace()}>{props.label}</Text>
        </Show>
        <BaseProgress
          value={amount()}
          indeterminate={indeterminate()}
          class="w-full"
          trackClass={track()}
          indicatorClass={indicator()}
          accessibilityLabel={props.label}
        />
      </View>
    </Frame>
  );
}
