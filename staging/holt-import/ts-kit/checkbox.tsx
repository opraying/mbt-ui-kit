// Design-system Checkbox: `holt/base` + recipe (`checked:` / `disabled:` on indicator).

import { Show } from "@holt/jsx/reactive";
import { Checkbox as BaseCheckbox } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { labelClass } from "./classes.ts";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface CheckboxProps {
  value: boolean;
  onChange: (value: boolean) => void;
  disabled?: boolean | undefined;
  label?: string | undefined;
  hideLabel?: boolean | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Checkbox(props: CheckboxProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const disabled = (): boolean => props.disabled === true;
  void props.debugName;
  const row = (): string => {
    epoch();
    return recipe("checkbox.root", props.class);
  };
  const control = (): string => {
    epoch();
    return recipe("checkbox.control");
  };
  const indicator = (): string => {
    epoch();
    return recipe("checkbox.indicator");
  };
  const mark = (): string => {
    epoch();
    return recipe("checkbox.mark");
  };
  return (
    <Frame>
      <View class={row()}>
        <BaseCheckbox
          checked={props.value}
          disabled={disabled()}
          style={props.style}
          class={control()}
          indicatorClass={indicator()}
          indicator={
            <Show when={props.value}>
              <Text class={mark()}>✓</Text>
            </Show>
          }
          accessibilityLabel={props.label}
          onChange={(next) => {
            if (disabled()) return;
            props.onChange(next);
          }}
        />
        <Show when={props.label !== undefined && props.hideLabel !== true}>
          <Text class={labelClass("label", "sm", false)}>{props.label}</Text>
        </Show>
      </View>
    </Frame>
  );
}
