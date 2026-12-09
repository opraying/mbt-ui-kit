import { Text, type TextProps } from "@holt/jsx/primitives";
import { labelClass, type LabelSize, type LabelTone } from "./classes.ts";
import { Frame } from "./frame.tsx";

export type { LabelSize, LabelTone };

export interface LabelProps {
  text: string;
  tone?: LabelTone | undefined;
  size?: LabelSize | undefined;
  bold?: boolean | undefined;
  class?: string | undefined;
  style?: TextProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Label(props: LabelProps): JSX.Element {
  const tone = (): LabelTone => props.tone ?? "label";
  const size = (): LabelSize => props.size ?? "sm";
  const text = (
    <Text
      class={labelClass(tone(), size(), props.bold === true)}
      style={props.style}
      debugName={props.debugName ?? "Label"}
    >
      {props.text}
    </Text>
  );
  return <Frame class={props.class}>{text}</Frame>;
}
