// Design-system RadioGroup: MoonBit `RadioGroup` / `Radio` + recipe faces.

import { For, Show } from "@holt/jsx/reactive";
import { Radio as BaseRadio, RadioGroup as BaseRadioGroup } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { labelClass } from "./classes.ts";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface RadioOption {
  id: string;
  label: string;
  disabled?: boolean | undefined;
}

export interface RadioGroupProps {
  value: string;
  onChange: (id: string) => void;
  options: readonly RadioOption[];
  label?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function RadioGroup(props: RadioGroupProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const column = (): string => {
    epoch();
    return recipe("radio.root", props.class);
  };
  const optionRow = (): string => {
    epoch();
    return recipe("radio.option");
  };
  const control = (): string => {
    epoch();
    return recipe("radio.control");
  };
  return (
    <Frame>
      <View class={column()} style={props.style}>
        <Show when={props.label !== undefined}>
          <Text class={labelClass("muted", "xs", true)}>{props.label}</Text>
        </Show>
        <BaseRadioGroup
          value={props.value}
          accessibilityLabel={props.label}
          onChange={(next) => props.onChange(String(next))}
        >
          <For each={props.options}>
            {(option) => {
              const disabled = (): boolean => option.disabled === true;
              return (
                <View class={optionRow()}>
                  <BaseRadio
                    value={option.id}
                    disabled={disabled()}
                    class={control()}
                    accessibilityLabel={option.label}
                  />
                  <Text class={labelClass(disabled() ? "muted" : "label", "sm", false)}>
                    {option.label}
                  </Text>
                </View>
              );
            }}
          </For>
        </BaseRadioGroup>
      </View>
    </Frame>
  );
}
