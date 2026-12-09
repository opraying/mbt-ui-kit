// Unstyled Markdown read view for frame-host / SoftRaster guests.
//
// Input is `Block[]` from `@holt/core/markdown/parse` (or `source` to parse here).
// Output is View / Text / Scroll only — no kit recipes or highlight.
// `ui/default/src/kit/markdown.tsx` composes this; look comes from optional `partClass`.

import { For, Show, createMemo } from "@holt/jsx/reactive";
import {
  parseMarkdown,
  type Block,
  type Span,
  type SpanStyle,
} from "@holt/core/markdown/parse";
import { getMathRenderer } from "@holt/core/markdown/math";
import { Text, View } from "@holt/jsx/primitives";
import { Scroll } from "@holt/jsx/scroll-native";

export type MarkdownPart =
  | "root"
  | "block"
  | "p"
  | "h1"
  | "h2"
  | "h3"
  | "li"
  | "liMarker"
  | "quote"
  | "callout"
  | "calloutLabel"
  | "code"
  | "hr"
  | "table"
  | "tableRow"
  | "tableCell"
  | "details"
  | "detailsSummary"
  | "math"
  | "plain"
  | "bold"
  | "em"
  | "spanCode"
  | "link";

export type MarkdownPartClass = Partial<Record<MarkdownPart, string>>;

export interface MarkdownDocumentProps {
  /** Pre-parsed blocks. Ignored when `source` is set. */
  blocks?: readonly Block[] | undefined;
  /** Markdown source; parsed with `parseMarkdown`. */
  source?: string | undefined;
  class?: string | undefined;
  /** Optional Tailwind (or other) classes per part. Empty = no default look. */
  partClass?: MarkdownPartClass | undefined;
  /** Wrap the column in native Scroll. Default false — parent owns scroll. */
  scroll?: boolean | undefined;
  debugName?: string | undefined;
}

function joinClass(...parts: Array<string | undefined>): string | undefined {
  const out = parts.filter((p) => p != null && p !== "").join(" ");
  return out.length > 0 ? out : undefined;
}

function spanPart(style: SpanStyle): MarkdownPart {
  if (style === "bold") return "bold";
  if (style === "em") return "em";
  if (style === "code") return "spanCode";
  if (style === "link") return "link";
  return "plain";
}

function Spans(props: {
  spans: readonly Span[];
  partClass: MarkdownPartClass | undefined;
}): JSX.Element {
  return (
    <For each={props.spans}>
      {(span) => (
        <Text
          class={props.partClass?.[spanPart(span.style)]}
          href={span.style === "link" && span.href ? span.href : undefined}
        >
          {span.text}
        </Text>
      )}
    </For>
  );
}

function headingPart(kind: "h1" | "h2" | "h3"): MarkdownPart {
  return kind;
}

/** One block → unstyled retained tree. Exported for custom list virtualizers. */
export function MarkdownBlockView(props: {
  block: Block;
  partClass?: MarkdownPartClass | undefined;
}): JSX.Element {
  const pc = props.partClass;
  const b = props.block;

  if (b.kind === "hr") {
    return <View class={joinClass(pc?.block, pc?.hr)} debugName="md-hr" />;
  }

  if (b.kind === "code") {
    return (
      <View class={joinClass(pc?.block, pc?.code)} debugName="md-code">
        <Text class={pc?.spanCode}>{b.text}</Text>
      </View>
    );
  }

  if (b.kind === "math") {
    const painted = getMathRenderer()?.({ source: b.source, display: b.display });
    return (
      <View class={joinClass(pc?.block, pc?.math)} debugName="md-math">
        <Text>{painted ?? b.source}</Text>
      </View>
    );
  }

  if (b.kind === "table") {
    return (
      <View class={joinClass(pc?.block, pc?.table)} debugName="md-table">
        <For each={b.rows}>
          {(row) => (
            <View class={pc?.tableRow}>
              <For each={row}>
                {(cell) => (
                  <View class={pc?.tableCell}>
                    <Spans spans={cell.spans} partClass={pc} />
                  </View>
                )}
              </For>
            </View>
          )}
        </For>
      </View>
    );
  }

  if (b.kind === "details") {
    const bodyBlocks = parseMarkdown(b.body);
    return (
      <View class={joinClass(pc?.block, pc?.details)} debugName="md-details">
        <View class={pc?.detailsSummary}>
          <Spans spans={b.summary} partClass={pc} />
        </View>
        <MarkdownDocument blocks={bodyBlocks} partClass={pc} />
      </View>
    );
  }

  if (b.kind === "li") {
    return (
      <View class={joinClass(pc?.block, pc?.li)} debugName="md-li">
        <Text class={pc?.liMarker}>{b.marker} </Text>
        <Spans spans={b.spans} partClass={pc} />
      </View>
    );
  }

  if (b.kind === "callout") {
    return (
      <View class={joinClass(pc?.block, pc?.callout)} debugName="md-callout">
        <Text class={pc?.calloutLabel}>{b.callout} </Text>
        <Spans spans={b.spans} partClass={pc} />
      </View>
    );
  }

  if (b.kind === "quote") {
    return (
      <View class={joinClass(pc?.block, pc?.quote)} debugName="md-quote">
        <Spans spans={b.spans} partClass={pc} />
      </View>
    );
  }

  if (b.kind === "h1" || b.kind === "h2" || b.kind === "h3") {
    return (
      <View class={joinClass(pc?.block, pc?.[headingPart(b.kind)])} debugName={`md-${b.kind}`}>
        <Spans spans={b.spans} partClass={pc} />
      </View>
    );
  }

  // p
  return (
    <View class={joinClass(pc?.block, pc?.p)} debugName="md-p">
      <Spans spans={b.spans} partClass={pc} />
    </View>
  );
}

function MarkdownColumn(props: {
  blocks: readonly Block[];
  partClass: MarkdownPartClass | undefined;
  class?: string | undefined;
  debugName?: string | undefined;
}): JSX.Element {
  return (
    <View class={joinClass(props.class, props.partClass?.root)} debugName={props.debugName}>
      <For each={props.blocks}>
        {(block) => <MarkdownBlockView block={block} partClass={props.partClass} />}
      </For>
    </View>
  );
}

/**
 * Unstyled Markdown document. Pass `blocks` when the parent already parsed;
 * pass `source` for a one-shot render.
 */
export function MarkdownDocument(props: MarkdownDocumentProps): JSX.Element {
  const blocks = createMemo(() => {
    if (props.source !== undefined) return parseMarkdown(props.source);
    return props.blocks ?? [];
  });
  const name = () => props.debugName ?? "MarkdownDocument";

  return (
    <Show
      when={props.scroll}
      fallback={
        <MarkdownColumn
          blocks={blocks()}
          partClass={props.partClass}
          class={props.class}
          debugName={name()}
        />
      }
    >
      <Scroll class={props.class} debugName={name()}>
        <MarkdownColumn blocks={blocks()} partClass={props.partClass} />
      </Scroll>
    </Show>
  );
}
