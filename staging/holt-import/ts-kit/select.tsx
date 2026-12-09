// Design-system Select: MoonBit host Select (structured `items`) + recipe faces.
// Keeps the kit `options: { id, label }[]` API for existing callers.

import { Select as BaseSelect } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import type { KitOption } from "./option-model.ts";
import { useRecipeEpoch } from "./use-recipe.ts";

export type SelectOption = KitOption;

export interface SelectProps {
  value?: (string | undefined | (() => string | undefined)) | undefined;
  onChange: (id: string) => void;
  options: readonly SelectOption[];
  placeholder?: string | undefined;
  open?: (boolean | (() => boolean)) | undefined;
  onOpenChange?: ((open: boolean) => void) | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

function resolveValue(value: SelectProps["value"]): string | undefined {
  if (value === undefined) return undefined;
  return typeof value === "function" ? value() : value;
}

function resolveOpen(open: SelectProps["open"]): boolean | undefined {
  if (open === undefined) return undefined;
  return typeof open === "function" ? open() : open;
}

export function Select(props: SelectProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const selectedId = (): string | undefined => resolveValue(props.value);
  const selected = (): SelectOption | undefined =>
    props.options.find((option) => option.id === selectedId());
  const triggerClass = (): string => {
    epoch();
    return recipe("select.trigger", props.class);
  };
  const triggerText = (): string => {
    epoch();
    return recipe(
      selected() === undefined ? "select.triggerTextPlaceholder" : "select.triggerText",
    );
  };
  const panel = (): string => {
    epoch();
    return recipe("select.panel");
  };
  const optionClass = (): string => {
    epoch();
    return recipe("select.option");
  };
  const items = () =>
    props.options.map((option) => ({
      value: option.id,
      title: option.label,
      disabled: option.disabled === true,
    }));
  return (
    <BaseSelect
      value={selectedId()}
      open={resolveOpen(props.open)}
      style={props.style}
      popupClass={panel()}
      placement="bottom"
      align="start"
      offset={4}
      accessibilityLabel={selected()?.label ?? props.placeholder ?? "Select"}
      items={items()}
      itemClass={optionClass()}
      onChange={(id) => {
        if (id != null) props.onChange(id);
      }}
      onOpenChange={props.onOpenChange}
      trigger={
        <View class={triggerClass()}>
          <Text class={triggerText()}>{selected()?.label ?? props.placeholder ?? "Select"}</Text>
        </View>
      }
    />
  );
}
