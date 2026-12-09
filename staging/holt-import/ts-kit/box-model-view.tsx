// BoxModel: the nested margin / border / padding / content diagram of an
// element inspector (Chrome and Safari layout pane). Values come from
// box-model.ts; the content size is the measured box less border and padding.
import { Text, View } from "@holt/jsx/primitives";
import { contentSize, formatEdge, type BoxSpacing, type Edges } from "./box-model.ts";

export interface BoxModelProps {
  spacing: BoxSpacing;
  /** The measured (border box) size. */
  width: number;
  height: number;
  /** Shown under the diagram, e.g. where the numbers came from. */
  note?: string | undefined;
}

const LAYER = {
  margin: "flex-col items-stretch rounded-[4] border border-line bg-[#f6b26b40]",
  border: "flex-col items-stretch rounded-[3] border border-line bg-[#ffd96640]",
  padding: "flex-col items-stretch rounded-[2] border border-line bg-[#93c47d40]",
} as const;
const CONTENT =
  "min-w-[96] h-[30] px-2 flex-row items-center justify-center rounded-[2] border border-line bg-[#6fa8dc55]";
const EDGE_ROW = "h-[16] w-full flex-row items-center px-1";
const SIDE = "w-[30] flex-row items-center justify-center";
const VALUE = "text-xs font-mono text-label";
const LABEL = "text-xs text-muted";

function Layer(props: {
  kind: keyof typeof LAYER;
  edges: Edges;
  children: JSX.Element;
}): JSX.Element {
  return (
    <View class={LAYER[props.kind]} ariaLabel={props.kind}>
      <View class={EDGE_ROW}>
        <Text class={LABEL}>{props.kind}</Text>
        <View class="flex-1 flex-row justify-center">
          <Text class={VALUE}>{formatEdge(props.edges.top)}</Text>
        </View>
        <View class="w-[44]" />
      </View>
      <View class="w-full flex-row items-center">
        <View class={SIDE}>
          <Text class={VALUE}>{formatEdge(props.edges.left)}</Text>
        </View>
        <View class="flex-1 flex-col">{props.children}</View>
        <View class={SIDE}>
          <Text class={VALUE}>{formatEdge(props.edges.right)}</Text>
        </View>
      </View>
      <View class={EDGE_ROW}>
        <View class="flex-1 flex-row justify-center">
          <Text class={VALUE}>{formatEdge(props.edges.bottom)}</Text>
        </View>
      </View>
    </View>
  );
}

export function BoxModel(props: BoxModelProps): JSX.Element {
  const content = () => contentSize(props.spacing, props.width, props.height);
  return (
    <View class="w-full flex-col gap-1 px-3 py-2" debugName="BoxModel">
      <Layer kind="margin" edges={props.spacing.margin}>
        <Layer kind="border" edges={props.spacing.border}>
          <Layer kind="padding" edges={props.spacing.padding}>
            <View class={CONTENT}>
              <Text
                class={VALUE}
              >{`${Math.round(content().width)} × ${Math.round(content().height)}`}</Text>
            </View>
          </Layer>
        </Layer>
      </Layer>
      {props.note ? <Text class={LABEL}>{props.note}</Text> : null}
    </View>
  );
}

export type BoxModelViewProps = BoxModelProps;
export const BoxModelView = BoxModel;
