// Design-system Markdown: streaming parse + recipe classes over
// `holt/base` `MarkdownBlockView`. Code / table / details / math / callout
// keep kit chrome (highlight, copy, column floors). SoftRaster shelf until
// callers move to `MarkdownDocument` + partClass directly.

import { For, Show, createEffect, createMemo, createSignal, onCleanup } from "@holt/jsx/reactive";
import { MarkdownBlockView, type MarkdownPartClass } from "./markdown-document.tsx";
import { Text, View } from "@holt/jsx/primitives";
import { SelectionArea } from "@holt/jsx/selection-area";
import { ScrollView } from "@holt/jsx/scroll-view";
import { copyText } from "@holt/core/clipboard";
import {
  markdownCalloutBadgeClass,
  markdownCalloutClass,
  markdownCodeBodyClass,
  markdownCodeClass,
  markdownCodeCopyClass,
  markdownCodeCopyTextClass,
  markdownCodeHeaderClass,
  markdownCodeLangClass,
  markdownCodeScrollClass,
  markdownCodeTextClass,
  markdownColumnClass,
  markdownDetailsClass,
  markdownDetailsSummaryClass,
  markdownHeadingClass,
  markdownItemClass,
  markdownMarkerClass,
  markdownMathClass,
  markdownMathTextClass,
  markdownQuoteClass,
  markdownSpanClass,
  markdownTableCellClass,
  markdownTableClass,
  markdownTableRowClass,
  markdownTableScrollClass,
  separatorClass,
  type MarkdownTone,
} from "./classes.ts";
import {
  codeBlockTokens,
  installHostHighlightProvider,
  highlightComplete,
  type HighlightSpan,
  toneFromClass,
} from "./code-highlight.ts";
import {
  columnFloor,
  parseMarkdown,
  parseStreamingMarkdown,
  type Block,
  type CalloutKind,
  type Span,
  type StreamBlock,
  type TableCell,
} from "./markdown-parse.ts";
import { renderMath } from "./markdown-math.ts";
import type { CodeToken } from "./code-model.ts";
import { codeTokenClass } from "./viz-classes.ts";

export type { MarkdownTone };
export {
  blockSignature,
  parseStreamingMarkdown,
  repairStreaming,
  splitCompletedBlocks,
} from "./markdown-parse.ts";

export interface MarkdownProps {
  text: string;
  /** `inverse` is for text on `bg-accent`. `em` paints as plain: there is no italic face. */
  tone?: MarkdownTone | undefined;
  /** Cross-block text selection (OX-204). Default true. */
  selectable?: boolean | undefined;
  /**
   * When true (default), seal completed blocks across stream ticks so Solid
   * `<For>` reuses them by stable key (0 reparse of sealed content). Pass
   * false for one-shot documents where the whole string is already final.
   */
  streaming?: boolean | undefined;
}

// Prefer syntect when @holt/highlight linked and mounted hostSlot("highlight").
installHostHighlightProvider();

/** Map kit tone → `MarkdownDocument` / `MarkdownBlockView` partClass. */
export function markdownPartClass(tone: MarkdownTone = "plain"): MarkdownPartClass {
  return {
    root: markdownColumnClass(),
    h1: markdownHeadingClass(tone, "h1"),
    h2: markdownHeadingClass(tone, "h2"),
    h3: markdownHeadingClass(tone, "h3"),
    p: markdownSpanClass(tone, "plain"),
    li: markdownItemClass(0),
    liMarker: markdownMarkerClass(tone),
    quote: markdownQuoteClass(),
    hr: separatorClass("horizontal"),
    plain: markdownSpanClass(tone, "plain"),
    bold: markdownSpanClass(tone, "bold"),
    em: markdownSpanClass(tone, "em"),
    spanCode: markdownSpanClass(tone, "code"),
    link: markdownSpanClass(tone, "link"),
  };
}

function Spans(props: { spans: readonly Span[]; tone: MarkdownTone }): JSX.Element {
  // Single plain span → flat Text so MessageList body stays on the native
  // TEXT_RUN lane without a style-identical nested child. Mixed styles still
  // use nested spans for per-span layout (bold / link / code).
  if (
    props.spans.length === 1 &&
    props.spans[0]!.style === "plain" &&
    props.spans[0]!.href === undefined
  ) {
    return <Text class={markdownSpanClass(props.tone, "plain")}>{props.spans[0]!.text}</Text>;
  }
  return (
    <Text class={markdownSpanClass(props.tone, "plain")}>
      <For each={props.spans}>
        {(span) => (
          <Text class={markdownSpanClass(props.tone, span.style)} href={span.href}>
            {span.text}
          </Text>
        )}
      </For>
    </Text>
  );
}

function CodeBlockView(props: { text: string; language: string; tone: MarkdownTone }): JSX.Element {
  const [copied, setCopied] = createSignal(false);
  const [headerVisible, setHeaderVisible] = createSignal(false);
  const [tokens, setTokens] = createSignal<CodeToken[]>([]);

  const language = (): string => props.language.trim();
  const label = (): string => language() || "code";

  createEffect(() => {
    const lang = language();
    const code = props.text;
    const { tokens: next, pending } = codeBlockTokens(lang, code);
    setTokens(next);
    if (!pending) return;
    let cancelled = false;
    const handle = setTimeout(() => {
      if (cancelled) return;
      const done = highlightComplete(lang, code);
      if (cancelled) return;
      const rebuilt: CodeToken[] = [];
      let at = 0;
      for (const span of done.spans as HighlightSpan[]) {
        if (span.start > at) rebuilt.push({ text: code.slice(at, span.start), tone: "plain" });
        if (span.end > span.start) {
          rebuilt.push({
            text: code.slice(span.start, span.end),
            tone: toneFromClass(span.tone),
          });
        }
        at = span.end;
      }
      if (at < code.length) rebuilt.push({ text: code.slice(at), tone: "plain" });
      setTokens(rebuilt.length > 0 ? rebuilt : [{ text: code, tone: "plain" }]);
    }, 0);
    onCleanup(() => {
      cancelled = true;
      clearTimeout(handle);
    });
  });

  let copyReset: ReturnType<typeof setTimeout> | undefined;
  const onCopy = (): void => {
    if (!copyText(props.text)) return;
    setCopied(true);
    if (copyReset) clearTimeout(copyReset);
    copyReset = setTimeout(() => setCopied(false), 1600);
  };
  onCleanup(() => {
    if (copyReset) clearTimeout(copyReset);
  });

  return (
    <View
      class={markdownCodeClass(props.tone)}
      onHoverIn={() => setHeaderVisible(true)}
      onHoverOut={() => setHeaderVisible(false)}
    >
      <Show when={headerVisible() || language() !== ""}>
        <View class={markdownCodeHeaderClass()}>
          <Text class={markdownCodeLangClass(props.tone)}>{label()}</Text>
          <View
            class={markdownCodeCopyClass(copied())}
            focusable
            onPress={onCopy}
            accessibilityLabel={copied() ? "Copied" : "Copy code"}
          >
            <Text class={markdownCodeCopyTextClass(copied())}>{copied() ? "✓" : "Copy"}</Text>
          </View>
        </View>
      </Show>
      <ScrollView axis="x" class={markdownCodeScrollClass()} scrollbar="hidden">
        <View class={markdownCodeBodyClass()}>
          <Text class={markdownCodeTextClass(props.tone)}>
            <For each={tokens()}>
              {(token) => <Text class={codeTokenClass(token.tone)}>{token.text}</Text>}
            </For>
          </Text>
        </View>
      </ScrollView>
    </View>
  );
}

function TableView(props: { rows: TableCell[][]; tone: MarkdownTone }): JSX.Element {
  const colCount = (): number => props.rows.reduce((max, row) => Math.max(max, row.length), 0);
  const floors = (): number[] => {
    const cols = colCount();
    const out: number[] = Array.from({ length: cols }, () => 10);
    for (const row of props.rows) {
      row.forEach((cell, i) => {
        const text = cell.spans.map((s) => s.text).join("");
        out[i] = Math.max(out[i]!, columnFloor(text));
      });
    }
    return out;
  };
  // Flex floors for every column; horizontal ScrollView scrolls wide tables.
  // OX-209 owns native CSS Grid minmax / dynamic track expansion.
  const widths = (): number[] => floors().map((f) => Math.round(f * 8));

  return (
    <ScrollView axis="x" class={markdownTableScrollClass()} scrollbar="hidden">
      <View class={markdownTableClass()}>
        <For each={props.rows}>
          {(row, rowIndex) => {
            const face = (): "header" | "body" | "zebra" => {
              if (row.some((c) => c.header)) return "header";
              return rowIndex() % 2 === 1 ? "zebra" : "body";
            };
            return (
              <View class={markdownTableRowClass(face())}>
                <For each={row}>
                  {(cell, colIndex) => (
                    <View
                      class={markdownTableCellClass(cell.header)}
                      style={{
                        minW: widths()[colIndex()] ?? 80,
                        width: widths()[colIndex()] ?? 80,
                      }}
                    >
                      <Spans tone={props.tone} spans={cell.spans} />
                    </View>
                  )}
                </For>
              </View>
            );
          }}
        </For>
      </View>
    </ScrollView>
  );
}

function DetailsView(props: {
  summary: readonly Span[];
  body: string;
  tone: MarkdownTone;
}): JSX.Element {
  const [open, setOpen] = createSignal(false);
  return (
    <View class={markdownDetailsClass()}>
      <View class={markdownDetailsSummaryClass()} focusable onPress={() => setOpen(!open())}>
        <Text class={markdownMarkerClass(props.tone)}>{open() ? "▼" : "▶"}</Text>
        <Spans tone={props.tone} spans={props.summary} />
      </View>
      <Show when={open()}>
        <Markdown text={props.body} tone={props.tone} />
      </Show>
    </View>
  );
}

function MathView(props: {
  source: string;
  display: "inline" | "block";
  tone: MarkdownTone;
}): JSX.Element {
  const painted = (): string =>
    renderMath({ source: props.source, display: props.display }) ?? props.source;
  return (
    <View class={markdownMathClass()}>
      <Text class={markdownMathTextClass(props.tone)}>{painted()}</Text>
    </View>
  );
}

function needsKitChrome(block: Block): boolean {
  switch (block.kind) {
    case "code":
    case "table":
    case "details":
    case "math":
    case "callout":
    case "li":
      return true;
    default:
      return false;
  }
}

function KitChromeBlock(props: { block: Block; tone: MarkdownTone }): JSX.Element {
  const b = props.block;
  if (b.kind === "code") {
    return <CodeBlockView text={b.text} language={b.language} tone={props.tone} />;
  }
  if (b.kind === "table") {
    return <TableView rows={b.rows} tone={props.tone} />;
  }
  if (b.kind === "details") {
    return <DetailsView summary={b.summary} body={b.body} tone={props.tone} />;
  }
  if (b.kind === "math") {
    return <MathView source={b.source} display={b.display} tone={props.tone} />;
  }
  if (b.kind === "callout") {
    const kind = b.callout as CalloutKind;
    return (
      <View class={markdownCalloutClass(kind)}>
        <Text class={markdownCalloutBadgeClass(kind)}>{kind}</Text>
        <Spans tone={props.tone} spans={b.spans} />
      </View>
    );
  }
  if (b.kind === "li") {
    // Depth indent is kit-only; MarkdownBlockView has a single `li` partClass.
    return (
      <View class={markdownItemClass(b.depth > 0 ? 1 : 0)}>
        <Text class={markdownMarkerClass(props.tone)}>{b.marker}</Text>
        <Spans tone={props.tone} spans={b.spans} />
      </View>
    );
  }
  return <View />;
}

function BlockView(props: {
  block: Block;
  tone: MarkdownTone;
  partClass: MarkdownPartClass;
}): JSX.Element {
  return (
    <Show
      when={needsKitChrome(props.block)}
      fallback={<MarkdownBlockView block={props.block} partClass={props.partClass} />}
    >
      <KitChromeBlock block={props.block} tone={props.tone} />
    </Show>
  );
}

export function Markdown(props: MarkdownProps): JSX.Element {
  const tone = (): MarkdownTone => props.tone ?? "plain";
  const partClass = createMemo(() => markdownPartClass(tone()));
  // Sealed-block object identity survives stream ticks so <For> freezes them.
  let streamCache: { prefix: string; sealed: StreamBlock[] } = { prefix: "", sealed: [] };
  const items = createMemo((): StreamBlock[] => {
    if (props.streaming === false) {
      return parseMarkdown(props.text).map((block, i) => ({
        key: `static:${i}:${block.kind}:${block.line}`,
        block,
        live: false,
      }));
    }
    const result = parseStreamingMarkdown(props.text, streamCache);
    streamCache = result.cache;
    return result.blocks;
  });
  const body = (
    <View class={markdownColumnClass()}>
      <For each={items()}>
        {(item) => <BlockView block={item.block} tone={tone()} partClass={partClass()} />}
      </For>
    </View>
  );
  // Cross-block selection on by default (OX-204).
  if (props.selectable === false) return body;
  return <SelectionArea>{body}</SelectionArea>;
}
