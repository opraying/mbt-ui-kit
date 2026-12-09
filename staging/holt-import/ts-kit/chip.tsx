// Design-system Chip: `holt/base` Toggle (pressed → host `checked:`) + recipe.

import { Toggle as BaseToggle } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, type ViewProps } from "@holt/jsx/primitives";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface ChipProps {
  label: string;
  selected?: boolean | undefined;
  disabled?: boolean | undefined;
  onPress?: (() => void) | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Chip(props: ChipProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const selected = (): boolean => props.selected === true;
  const disabled = (): boolean => props.disabled === true;
  void props.debugName;
  const root = (): string => {
    epoch();
    return recipe("chip.root", props.class);
  };
  const label = (): string => {
    epoch();
    return recipe(selected() ? "chip.labelOn" : "chip.label");
  };
  return (
    <Frame>
      <BaseToggle
        class={root()}
        style={props.style}
        pressed={selected()}
        disabled={disabled()}
        accessibilityLabel={props.label}
        onChange={() => {
          if (disabled()) return;
          props.onPress?.();
        }}
      >
        <Text class={label()}>{props.label}</Text>
      </BaseToggle>
    </Frame>
  );
}
