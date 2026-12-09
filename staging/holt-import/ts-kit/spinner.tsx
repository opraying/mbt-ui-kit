import { Show } from "@holt/jsx/reactive";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { labelClass } from "./classes.ts";
import { spinnerClass, spinnerRowClass, type SpinnerSize } from "./control-classes.ts";
import { Frame } from "./frame.tsx";

export type { SpinnerSize };

export interface SpinnerProps {
  size?: SpinnerSize | undefined;
  label?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

/** Accent tile on the built-in spin timeline. */
export function Spinner(props: SpinnerProps): JSX.Element {
  const size = (): SpinnerSize => props.size ?? "md";
  const face = (
    <View class={spinnerRowClass()} style={props.style} debugName={props.debugName ?? "Spinner"}>
      <View class={spinnerClass(size())} />
      <Show when={props.label !== undefined}>
        <Text class={labelClass("muted", "sm", false)}>{props.label}</Text>
      </Show>
    </View>
  );
  return <Frame class={props.class}>{face}</Frame>;
}
