import { View } from "@holt/jsx/primitives";

/** Outer layout view. Omitted when `class` is empty, so the face stays the flex child. */
export function Frame(props: { class?: string | undefined; children: JSX.Element }): JSX.Element {
  return props.class ? <View class={props.class}>{props.children}</View> : props.children;
}
