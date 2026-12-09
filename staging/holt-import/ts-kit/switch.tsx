// Design-system Switch: `holt/base` + recipe parts (`checked:` / `disabled:` on track).

import { Show } from "@holt/jsx/reactive";
import { Switch as BaseSwitch } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { labelClass } from "./classes.ts";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface SwitchProps {
  value: boolean;
  onChange: (value: boolean) => void;
  disabled?: boolean | undefined;
  label?: string | undefined;
  hideLabel?: boolean | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Switch(props: SwitchProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const disabled = (): boolean => props.disabled === true;
  void props.debugName;
  const row = (): string => {
    epoch();
    return recipe("switch.root", props.class);
  };
  const control = (): string => {
    epoch();
    return recipe("switch.control");
  };
  const track = (): string => {
    epoch();
    return recipe("switch.track");
  };
  const thumb = (): string => {
    epoch();
    return recipe("switch.thumb");
  };
  return (
    <Frame>
      <View class={row()}>
        <BaseSwitch
          checked={props.value}
          disabled={disabled()}
          style={props.style}
          class={control()}
          trackClass={track()}
          thumbClass={thumb()}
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
