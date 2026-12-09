// Design-system Field: `holt/base` TextField / TextArea + recipe faces.
// Design-system Field over holt/base TextField / TextArea.

import { Show } from "@holt/jsx/reactive";
import { TextArea, TextField } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { labelClass } from "./classes.ts";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface FieldProps {
  value: string;
  onChange: (value: string) => void;
  label?: string | undefined;
  placeholder?: string | undefined;
  /** `multi` → TextArea; `single` → TextField. */
  lines?: "single" | "multi" | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Field(props: FieldProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const lines = (): "single" | "multi" => props.lines ?? "single";
  void props.debugName;
  const column = (): string => {
    epoch();
    return recipe("field.column", props.class);
  };
  const face = (): string => {
    epoch();
    return recipe(lines() === "multi" ? "field.multi" : "field.single");
  };
  const control = () =>
    lines() === "multi" ? (
      <TextArea
        class={face()}
        style={props.style}
        value={props.value}
        placeholder={props.placeholder}
        accessibilityLabel={props.label}
        onChange={(value) => props.onChange(String(value))}
      />
    ) : (
      <TextField
        class={face()}
        style={props.style}
        value={props.value}
        placeholder={props.placeholder}
        accessibilityLabel={props.label}
        onChange={(value) => props.onChange(String(value))}
      />
    );
  return (
    <Frame>
      <View class={column()}>
        <Show when={props.label !== undefined}>
          <Text class={labelClass("muted", "xs", true)}>{props.label}</Text>
        </Show>
        {control()}
      </View>
    </Frame>
  );
}
