import { View, type ViewProps } from "@holt/jsx/primitives";
import { skeletonClass, type SkeletonKind } from "./classes.ts";
import { Frame } from "./frame.tsx";

export type { SkeletonKind };

export interface SkeletonProps {
  kind?: SkeletonKind | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

/** Placeholder. `animate-pulse` is the built-in opacity loop. */
export function Skeleton(props: SkeletonProps): JSX.Element {
  const kind = (): SkeletonKind => props.kind ?? "text";
  const face = (
    <View
      class={skeletonClass(kind())}
      style={props.style}
      debugName={props.debugName ?? "Skeleton"}
    />
  );
  return <Frame class={props.class}>{face}</Frame>;
}
