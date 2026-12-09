// ToggleGroup — MoonBit `ToggleGroup` / `Toggle` + chip recipe faces.
// Public API stays list-driven (`items` / `value[]`) for existing callers.

import { For } from "@holt/jsx/reactive";
import { Toggle as BaseToggle, ToggleGroup as BaseToggleGroup } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, type ViewProps } from "@holt/jsx/primitives";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface ToggleItem {
  id: string;
  label: string;
  disabled?: boolean | undefined;
}

export interface ToggleGroupProps {
  items: readonly ToggleItem[];
  value: readonly string[];
  onChange: (value: readonly string[]) => void;
  /** One id at a time. Pressing the current id does not clear it. */
  exclusive?: boolean | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

function joinValue(ids: readonly string[]): string {
  return ids.join(",");
}

function splitValue(value: string): string[] {
  if (value.length === 0) return [];
  return value.split(",").filter((entry) => entry.length > 0);
}

export function ToggleGroup(props: ToggleGroupProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const multiple = (): boolean => props.exclusive !== true;
  const value = (): string => joinValue(props.value);
  const row = (): string => {
    epoch();
    return recipe("toggle.row", props.class);
  };
  const chip = (): string => {
    epoch();
    return recipe("chip.root");
  };
  return (
    <Frame>
      <BaseToggleGroup
        class={row()}
        style={props.style}
        value={value()}
        multiple={multiple()}
        onChange={(next) => props.onChange(splitValue(String(next)))}
      >
        <For each={props.items}>
          {(item) => {
            const selected = (): boolean => props.value.includes(item.id);
            const disabled = (): boolean => item.disabled === true;
            const label = (): string => {
              epoch();
              return recipe(selected() ? "chip.labelOn" : "chip.label");
            };
            return (
              <BaseToggle
                value={item.id}
                class={chip()}
                disabled={disabled()}
                accessibilityLabel={item.label}
              >
                <Text class={label()}>{item.label}</Text>
              </BaseToggle>
            );
          }}
        </For>
      </BaseToggleGroup>
    </Frame>
  );
}
