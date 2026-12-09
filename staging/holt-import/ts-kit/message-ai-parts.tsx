// AI-oriented MessageList part chrome (reasoning / tool-call / text InProgress / data).
// Collapsible + streaming-friendly; keeps human/traditional presets untouched.

import { Show, createEffect, createSignal } from "@holt/jsx/reactive";
import { Text, View } from "@holt/jsx/primitives";
import { Badge } from "./badge.tsx";
import { Markdown, type MarkdownTone } from "./markdown.tsx";
import { Skeleton } from "./skeleton.tsx";
import type { MessageDataPart, MessageReasoningPart, MessageTextPart, MessageToolCallPart } from "./message-parts.ts";

function partStreamingText(
  part: { status?: "streaming" | "done" | undefined },
  messageStreaming: boolean,
): boolean {
  return part.status === "streaming" || (part.status === undefined && messageStreaming);
}

/** Streaming caret (assistant-ui InProgress). Opacity-pulse via Skeleton-like glyph. */
export function MessagePartInProgress(props: {
  active?: boolean | undefined;
  label?: string | undefined;
}): JSX.Element {
  return (
    <Show when={props.active !== false}>
      <View
        class="flex-row items-center"
        style={{ gap: 4, paddingT: 2 }}
        accessibilityLabel={props.label ?? "Generating"}
        liveRegion="polite"
        busy
        debugName="MessagePartInProgress"
      >
        <Text class="text-xs text-muted animate-pulse">{props.label ?? "▍"}</Text>
      </View>
    </Show>
  );
}

export interface MessageTextPartViewProps {
  part: MessageTextPart;
  tone?: MarkdownTone | undefined;
  messageStreaming?: boolean | undefined;
}

export function MessageTextPartView(props: MessageTextPartViewProps): JSX.Element {
  const streaming = (): boolean => partStreamingText(props.part, props.messageStreaming === true);
  return (
    <Show when={!(streaming() && props.part.text.length === 0)} fallback={<Skeleton kind="text" />}>
      <View class="w-full flex-col" style={{ gap: 2 }} debugName="MessageTextPart">
        <Markdown
          text={props.part.text.length > 0 ? props.part.text : " "}
          tone={props.tone ?? "plain"}
          streaming={streaming()}
        />
        <MessagePartInProgress active={streaming() && props.part.text.length > 0} />
      </View>
    </Show>
  );
}

export interface MessageReasoningPartViewProps {
  part: MessageReasoningPart;
  messageStreaming?: boolean | undefined;
  /** Default: open while streaming, collapsed when done. */
  defaultOpen?: boolean | undefined;
}

/** Collapsible chain-of-thought chrome. */
export function MessageReasoningPartView(props: MessageReasoningPartViewProps): JSX.Element {
  const streaming = (): boolean => partStreamingText(props.part, props.messageStreaming === true);
  const [open, setOpen] = createSignal(props.defaultOpen !== undefined ? props.defaultOpen : true);

  // Auto-collapse only substantial finished CoT (short phase stubs would flicker
  // the list row as they open/close around stream end).
  let wasStreaming = streaming();
  createEffect(() => {
    const now = streaming();
    if (
      wasStreaming &&
      !now &&
      props.defaultOpen === undefined &&
      props.part.text.trim().length > 80
    ) {
      setOpen(false);
    }
    wasStreaming = now;
  });

  const meta = (): string => {
    if (streaming()) return "thinking";
    const n = props.part.text.trim().length;
    if (n === 0) return "";
    return n > 80 ? `${Math.ceil(n / 40)} lines` : "";
  };

  return (
    <View class="w-full flex-col" style={{ gap: 4 }} debugName="MessageReasoningPart">
      <View
        class="w-full flex-row items-center"
        style={{ gap: 6 }}
        focusable
        onPress={() => setOpen(!open())}
        accessibilityLabel={open() ? "Hide reasoning" : "Show reasoning"}
      >
        <Text class="text-xs text-muted">{open() ? "▾" : "▸"}</Text>
        <Text class="text-xs font-bold text-muted">Reasoning</Text>
        <Show when={meta()}>
          <Text class="text-xs text-muted">{meta()}</Text>
        </Show>
        <Show when={streaming()}>
          <Badge label="…" variant="neutral" />
        </Show>
      </View>
      <Show when={open()}>
        <View class="w-full flex-col" style={{ gap: 2, paddingL: 12, paddingT: 2, paddingB: 2 }}>
          <Show
            when={props.part.text.length > 0}
            fallback={
              <Show when={streaming()}>
                <Skeleton kind="text" />
              </Show>
            }
          >
            <Text class="text-xs text-muted">{props.part.text}</Text>
            <MessagePartInProgress active={streaming()} />
          </Show>
        </View>
      </Show>
    </View>
  );
}

function toolStatusLabel(status: MessageToolCallPart["status"]): string {
  if (status === "running") return "running";
  if (status === "error") return "error";
  return "done";
}

function toolBadgeVariant(status: MessageToolCallPart["status"]): "neutral" | "accent" | "danger" {
  if (status === "running") return "accent";
  if (status === "error") return "danger";
  return "neutral";
}

function compactResult(value: unknown, max = 120): string {
  if (value === undefined || value === null) return "";
  if (typeof value === "string") {
    return value.length > max ? `${value.slice(0, max)}…` : value;
  }
  try {
    const raw = JSON.stringify(value);
    return raw.length > max ? `${raw.slice(0, max)}…` : raw;
  } catch {
    return String(value);
  }
}

export interface MessageToolCallPartViewProps {
  part: MessageToolCallPart;
  defaultOpen?: boolean | undefined;
}

/** Tool-call chip with running/complete/error + optional compact result. */
export function MessageToolCallPartView(props: MessageToolCallPartViewProps): JSX.Element {
  const status = (): MessageToolCallPart["status"] => props.part.status ?? "complete";
  const hasBody = (): boolean => props.part.result !== undefined || props.part.args !== undefined;
  const [open, setOpen] = createSignal(props.defaultOpen === true);

  return (
    <View class="w-full flex-col" style={{ gap: 4 }} debugName="MessageToolCallPart">
      <View
        class="w-full flex-row items-center"
        style={{ gap: 6 }}
        focusable={hasBody()}
        onPress={hasBody() ? () => setOpen(!open()) : undefined}
        accessibilityLabel={`Tool ${props.part.name} ${toolStatusLabel(status())}`}
      >
        <Show when={hasBody()}>
          <Text class="text-xs text-muted">{open() ? "▾" : "▸"}</Text>
        </Show>
        <Text class="text-xs font-bold text-muted">{props.part.name}</Text>
        <Badge label={toolStatusLabel(status())} variant={toolBadgeVariant(status())} />
        <Show when={status() === "complete" && props.part.result !== undefined && !open()}>
          <Text class="text-xs text-muted flex-1">{compactResult(props.part.result, 64)}</Text>
        </Show>
      </View>
      <Show when={open() && hasBody()}>
        <View class="w-full flex-col" style={{ gap: 4, paddingL: 12 }}>
          <Show when={props.part.args !== undefined}>
            <Text class="text-xs text-muted">{`args ${compactResult(props.part.args, 200)}`}</Text>
          </Show>
          <Show when={props.part.result !== undefined}>
            <Text class="text-xs text-muted">{compactResult(props.part.result, 240)}</Text>
          </Show>
        </View>
      </Show>
    </View>
  );
}

export interface MessageDataPartViewProps {
  part: MessageDataPart;
  /** App override; when provided, replaces the default name+json chip. */
  children?: JSX.Element | undefined;
}

/** Extensibility surface for `data` parts (citations, app events, generative placeholders). */
export function MessageDataPartView(props: MessageDataPartViewProps): JSX.Element {
  return (
    <Show
      when={props.children}
      fallback={
        <View class="w-full flex-row items-center" style={{ gap: 6 }} debugName="MessageDataPart">
          <Badge label={props.part.name} variant="neutral" />
          <Text class="text-xs text-muted flex-1">{compactResult(props.part.data, 96)}</Text>
        </View>
      }
    >
      {props.children}
    </Show>
  );
}

/** BranchPicker-lite slot helper — apps render prev/next/regenerate around this. */
export interface MessageBranchPickerLiteProps {
  /** 1-based index into sibling branches. */
  index?: number | undefined;
  total?: number | undefined;
  onPrev?: (() => void) | undefined;
  onNext?: (() => void) | undefined;
  onRegenerate?: (() => void) | undefined;
  class?: string | undefined;
}

export function MessageBranchPickerLite(props: MessageBranchPickerLiteProps): JSX.Element {
  const total = (): number => props.total ?? 0;
  const index = (): number => props.index ?? 1;
  const showNav = (): boolean => total() > 1;
  return (
    <View
      class={`w-full flex-row items-center ${props.class ?? ""}`}
      style={{ gap: 8, paddingT: 2 }}
      debugName="MessageBranchPickerLite"
    >
      <Show when={showNav()}>
        <View
          focusable={index() > 1}
          onPress={index() > 1 ? props.onPrev : undefined}
          accessibilityLabel="Previous branch"
        >
          <Text class="text-xs text-muted">‹</Text>
        </View>
        <Text class="text-xs text-muted">{`${index()} / ${total()}`}</Text>
        <View
          focusable={index() < total()}
          onPress={index() < total() ? props.onNext : undefined}
          accessibilityLabel="Next branch"
        >
          <Text class="text-xs text-muted">›</Text>
        </View>
      </Show>
      <Show when={props.onRegenerate}>
        <View focusable onPress={props.onRegenerate} accessibilityLabel="Regenerate">
          <Text class="text-xs text-muted">Regenerate</Text>
        </View>
      </Show>
    </View>
  );
}
