import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { kbdClass, kbdTextClass } from "./classes.ts";
import { Frame } from "./frame.tsx";

export interface KbdProps {
  text: string;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Kbd(props: KbdProps): JSX.Element {
  const face = (
    <View class={kbdClass()} style={props.style} debugName={props.debugName ?? "Kbd"}>
      <Text class={kbdTextClass()}>{props.text}</Text>
    </View>
  );
  return <Frame class={props.class}>{face}</Frame>;
}
