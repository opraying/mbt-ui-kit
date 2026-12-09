import { For, Show, createSignal } from "@holt/jsx/reactive";
import { createGesture } from "@holt/core/gesture/gesture";
import type { NodeMirror } from "@holt/core/host-tree";
import { copyText } from "@holt/core/clipboard";
import { Text, View, type ContextMenuItem } from "@holt/jsx/primitives";
import {
  messageListBubbleClass,
  messageListRowClass,
  messageListTraditionalBodyClass,
  messageSystemClass,
} from "./classes.ts";
import {
  DefaultMessageActionBar,
  MessageAttachments,
  MessageFilePartView,
  MessageImagePartView,
  MessageLinkPreviewCard,
  MessageReactions,
  MessageReplyQuote,
  MessageTags,
} from "./message-chrome.tsx";
import { defaultMessageLongPress, type ResolvedMessageGestures } from "./message-gestures.ts";
import type { MessageGroupPos, MessageListItem, MessageListPreset } from "./message-list-model.ts";
import {
  DEFAULT_COT_GROUP_BY,
  effectiveParts,
  groupAdjacentParts,
  primaryTextFromParts,
  type MessagePart,
  type PartTreeNode,
} from "./message-parts.ts";
import { MessageTimeInsert, type MessageTimeStrategy } from "./message-time.tsx";
import { bubbleColumnLayout, type MessageBubbleMaxW } from "./message-width.ts";
import { messageRowPad } from "./message-spacing.ts";
import { Skeleton } from "./skeleton.tsx";
import {
  MessageReasoningPartView,
  MessageTextPartView,
  MessageToolCallPartView,
  MessageDataPartView,
} from "./message-ai-parts.tsx";

export interface MessageItemSlots {
  body?: ((ctx: MessageItemCtx) => JSX.Element) | undefined;
  leading?: ((ctx: MessageItemCtx) => JSX.Element | null) | undefined;
  trailing?: ((ctx: MessageItemCtx) => JSX.Element | null) | undefined;
  header?: ((ctx: MessageItemCtx) => JSX.Element | null) | undefined;
  footer?: ((ctx: MessageItemCtx) => JSX.Element | null) | undefined;
  reactions?: ((ctx: MessageItemCtx) => JSX.Element | null) | undefined;
  attachments?: ((ctx: MessageItemCtx) => JSX.Element | null) | undefined;
  linkPreview?: ((ctx: MessageItemCtx) => JSX.Element | null) | undefined;
  tags?: ((ctx: MessageItemCtx) => JSX.Element | null) | undefined;
  /** Branch / regenerate affordance (assistant-ui BranchPicker-lite). */
  branchPicker?: ((ctx: MessageItemCtx) => JSX.Element | null) | undefined;
  dataPart?:
    | ((
        part: import("./message-parts.ts").MessageDataPart,
        ctx: MessageItemCtx,
      ) => JSX.Element | null)
    | undefined;
}

export interface MessageItemCtx {
  item: MessageListItem;
  group: MessageGroupPos;
  preset: MessageListPreset;
  side: "outgoing" | "incoming";
  showLeading: boolean;
  showHeader: boolean;
  outgoing: boolean;
  slots?: MessageItemSlots | undefined;
}

export interface MessageItemProps {
  item: MessageListItem;
  group: MessageGroupPos;
  showLeading: boolean;
  showHeader: boolean;
  preset?: MessageListPreset | undefined;
  /** Author id treated as the local/outgoing user. Default `"you"`. */
  outgoingAuthorId?: string | undefined;
  slots?: MessageItemSlots | undefined;
  time?: MessageTimeStrategy | undefined;
  /** Gesture surface (menu / long-press / hover). */
  gestures?: ResolvedMessageGestures | undefined;
  /** Bubble column width policy (see `bubbleColumnLayout`). Default 80% / 120..480 px. */
  maxW?: MessageBubbleMaxW | undefined;
  /**
   * When true (default), hover shows `DefaultMessageActionBar` if
   * `gestures.actionBar` is unset. Pass false or `actionBar: () => null` to hide.
   */
  defaultActionBar?: boolean | undefined;
}

function isSystem(item: MessageListItem): boolean {
  return item.authorId === "system" || item.kind === "system" || item.kind === "notice";
}

function renderLeafPart(
  part: MessagePart,
  ctx: MessageItemCtx,
  messageStreaming: boolean,
): JSX.Element | null {
  const tone = ctx.outgoing ? "inverse" : "plain";
  if (part.type === "text") {
    return <MessageTextPartView part={part} tone={tone} messageStreaming={messageStreaming} />;
  }
  if (part.type === "reasoning") {
    return <MessageReasoningPartView part={part} messageStreaming={messageStreaming} />;
  }
  if (part.type === "tool-call") {
    return <MessageToolCallPartView part={part} />;
  }
  if (part.type === "data") {
    const slotted = ctx.slots?.dataPart?.(part, ctx);
    if (slotted !== undefined && slotted !== null) {
      return <MessageDataPartView part={part}>{slotted}</MessageDataPartView>;
    }
    return <MessageDataPartView part={part} />;
  }
  if (part.type === "image") {
    return <MessageImagePartView part={part} />;
  }
  if (part.type === "file") {
    return <MessageFilePartView part={part} />;
  }
  // data: app-slotted
  return null;
}

function renderPartTree(
  node: PartTreeNode,
  ctx: MessageItemCtx,
  messageStreaming: boolean,
): JSX.Element | null {
  if (node.type === "part") {
    return renderLeafPart(node.part, ctx, messageStreaming);
  }
  // group-cot is a silent wrapper; reasoning/tool groups label inside part views.
  if (node.key === "group-cot") {
    return (
      <View class="w-full flex-col" style={{ gap: 6 }}>
        <For each={node.children}>{(child) => renderPartTree(child, ctx, messageStreaming)}</For>
      </View>
    );
  }
  const label =
    node.key === "group-reasoning" ? "Reasoning" : node.key === "group-tool" ? "Tools" : null;
  return (
    <View class="w-full flex-col" style={{ gap: 4 }}>
      <Show when={label && node.key === "group-tool"}>
        <Text class="text-xs font-bold text-muted">{label}</Text>
      </Show>
      <For each={node.children}>{(child) => renderPartTree(child, ctx, messageStreaming)}</For>
    </View>
  );
}

/** Default AI-aware body: effectiveParts → CoT groups → part chrome. */
export function MessagePartsBody(ctx: MessageItemCtx): JSX.Element {
  const messageStreaming = ctx.item.state === "streaming";
  const parts = effectiveParts(ctx.item);
  const waiting =
    messageStreaming &&
    ctx.item.text.length === 0 &&
    parts.every(
      (part) => (part.type === "text" || part.type === "reasoning") && part.text.length === 0,
    );
  if (waiting) return <Skeleton kind="text" />;

  const tree = groupAdjacentParts(parts, DEFAULT_COT_GROUP_BY);
  if (tree.length === 1 && tree[0]!.type === "part" && tree[0]!.part.type === "text") {
    return renderLeafPart(tree[0]!.part, ctx, messageStreaming) ?? <Skeleton kind="text" />;
  }

  return (
    <View class="w-full flex-col" style={{ gap: 4 }}>
      <For each={tree}>{(node) => renderPartTree(node, ctx, messageStreaming)}</For>
    </View>
  );
}

/** Slack-like avatar chip for traditional preset when no leading slot. */
function defaultTraditionalLeading(ctx: MessageItemCtx): JSX.Element {
  if (!ctx.showLeading) {
    return <View style={{ width: 28, height: 28 }} />;
  }
  const initial = (ctx.item.authorId.trim().charAt(0) || "?").toUpperCase();
  return (
    <View
      class="shrink-0 items-center justify-center rounded-[8] corner-continuous bg-surface border border-line"
      style={{ width: 28, height: 28 }}
      accessibilityLabel={ctx.item.authorId}
    >
      <Text class="text-xs font-bold text-label">{initial}</Text>
    </View>
  );
}

function resolvedGestures(props: MessageItemProps): ResolvedMessageGestures {
  return props.gestures ?? { target: "row" };
}

export function MessageItem(props: MessageItemProps): JSX.Element {
  const preset = (): MessageListPreset => props.preset ?? "bubble";
  const outgoingId = (): string => props.outgoingAuthorId ?? "you";

  const system = (): boolean => isSystem(props.item);
  const outgoing = (): boolean => props.item.authorId === outgoingId();
  const side = (): "outgoing" | "incoming" => (outgoing() ? "outgoing" : "incoming");

  const ctx = (): MessageItemCtx => ({
    item: props.item,
    group: props.group,
    preset: preset(),
    side: side(),
    showLeading: props.showLeading,
    showHeader: props.showHeader,
    outgoing: outgoing(),
    slots: props.slots,
  });

  const failed = (): boolean => props.item.state === "failed";
  const streaming = (): boolean => props.item.state === "streaming";
  const gestures = (): ResolvedMessageGestures => resolvedGestures(props);
  const menuItems = (): readonly ContextMenuItem[] | undefined => gestures().menu;
  const onMenu = (): ((id: string) => void) | undefined => gestures().onMenu;
  const dragOut = () => gestures().dragOut;
  const onDragOutStart = (): (() => void) | undefined => gestures().onDragOutStart;
  const column = () => bubbleColumnLayout(props.maxW);
  const columnAlign = (): string =>
    preset() !== "traditional" && outgoing() ? "items-end" : "items-start";

  let rowNode: NodeMirror | undefined;
  let bubbleNode: NodeMirror | undefined;
  // Row layout is owned by the native List host.
  const [hovered, setHovered] = createSignal(false);

  createGesture({
    region: {
      node: () => (gestures().target === "bubble" ? bubbleNode : rowNode),
    },
    longPressSeconds: gestures().longPressSeconds,
    onLongPress: (c) => {
      const g = gestures();
      const node = g.target === "bubble" ? bubbleNode : rowNode;
      defaultMessageLongPress(props.item, { x: c.x, y: c.y }, g, node?.id);
    },
  });

  const hoverIn = (): void => {
    setHovered(true);
    gestures().onHoverChange?.(props.item);
  };
  const hoverOut = (): void => {
    setHovered(false);
    gestures().onHoverChange?.(undefined);
  };

  const copyPrimary = (): void => {
    const parts = effectiveParts(props.item);
    const fromParts = primaryTextFromParts(parts);
    const text = fromParts.length > 0 ? fromParts : props.item.text;
    copyText(text);
  };

  const actionBar = (): JSX.Element | null => {
    if (!hovered()) return null;
    const bar = gestures().actionBar;
    if (bar) return bar(props.item);
    if (props.defaultActionBar === false) return null;
    if (system()) return null;
    return <DefaultMessageActionBar item={props.item} onCopy={() => copyPrimary()} />;
  };

  const leading = (): JSX.Element | null => {
    if (props.slots?.leading) return props.slots.leading(ctx());
    if (preset() === "traditional") return defaultTraditionalLeading(ctx());
    return null;
  };

  const attachmentsEl = (): JSX.Element | null => {
    if (props.slots?.attachments) return props.slots.attachments(ctx());
    const list = props.item.attachments;
    if (!list || list.length === 0) return null;
    return <MessageAttachments attachments={list} />;
  };

  const linkPreviewEl = (): JSX.Element | null => {
    if (props.slots?.linkPreview) return props.slots.linkPreview(ctx());
    const preview = props.item.linkPreview;
    if (!preview) return null;
    return <MessageLinkPreviewCard preview={preview} />;
  };

  const reactionsEl = (): JSX.Element | null => {
    if (props.slots?.reactions) return props.slots.reactions(ctx());
    const list = props.item.reactions;
    if (!list || list.length === 0) return null;
    return <MessageReactions reactions={list} />;
  };

  const tagsEl = (): JSX.Element | null => {
    if (props.slots?.tags) return props.slots.tags(ctx());
    const list = props.item.tags;
    if (!list || list.length === 0) return null;
    return <MessageTags tags={list} />;
  };

  const headerFallback = (): JSX.Element => {
    if (preset() === "traditional" && props.showHeader) {
      return (
        <View class="w-full flex-row items-baseline" style={{ gap: 6 }}>
          <Text class="text-xs font-bold text-label">{props.item.authorId}</Text>
          <MessageTimeInsert
            item={props.item}
            strategy={props.time}
            where="header"
            onAccent={false}
            hovered={hovered()}
          />
        </View>
      );
    }
    return (
      <MessageTimeInsert
        item={props.item}
        strategy={props.time}
        where="header"
        onAccent={false}
        hovered={hovered()}
      />
    );
  };

  return (
    <Show
      when={!system()}
      fallback={
        <View
          class={messageListRowClass(preset(), "system")}
          style={{
            paddingT: messageRowPad("system").paddingT,
            paddingB: messageRowPad("system").paddingB,
          }}
          ariaRole="listitem"
          menu={menuItems()}
          onMenu={onMenu()}
          dragOut={dragOut()}
          onDragOutStart={onDragOutStart()}
          nodeRef={(node) => {
            rowNode = node;
          }}
          onHoverIn={hoverIn}
          onHoverOut={hoverOut}
          accessibilityLabel={props.item.kind === "notice" ? "Notice" : "System"}
        >
          <Text class={messageSystemClass()}>{props.item.text}</Text>
        </View>
      }
    >
      <View
        class={messageListRowClass(preset(), side())}
        style={{
          gap: 8,
          paddingT: messageRowPad(props.group).paddingT,
          paddingB: messageRowPad(props.group).paddingB,
          paddingL: 16,
          paddingR: 16,
        }}
        ariaRole="listitem"
        menu={gestures().target === "row" ? menuItems() : undefined}
        onMenu={gestures().target === "row" ? onMenu() : undefined}
        dragOut={gestures().target === "row" ? dragOut() : undefined}
        onDragOutStart={gestures().target === "row" ? onDragOutStart() : undefined}
        busy={streaming()}
        liveRegion={streaming() ? "polite" : undefined}
        debugName="MessageItem"
        nodeRef={(node) => {
          rowNode = node;
        }}
        onHoverIn={hoverIn}
        onHoverOut={hoverOut}
      >
        <Show when={leading()}>{leading()}</Show>
        {/* Outer: % of the row with a px floor. Inner: px cap. Native layout clamps. */}
        <View class={`flex-1 flex-col ${columnAlign()} ${column().outerClass}`}>
          <View
            class={`w-full min-w-0 flex-col ${columnAlign()}`}
            style={{ gap: 2, maxW: column().innerMaxW }}
          >
            <Show when={props.showHeader}>
              <Show when={props.slots?.header} fallback={headerFallback()}>
                {props.slots!.header!(ctx())}
              </Show>
            </Show>
            {/* Relative host: actionBar Absolute overlays the bubble — no row reflow. */}
            <View class="w-full min-w-0" style={{ posType: 0 }} debugName="MessageItemBubbleHost">
              <View
                class={
                  preset() === "traditional"
                    ? messageListTraditionalBodyClass()
                    : messageListBubbleClass(side(), props.group, failed())
                }
                style={{ gap: 4 }}
                debugName="MessageItemBubble"
                menu={gestures().target === "bubble" ? menuItems() : undefined}
                onMenu={gestures().target === "bubble" ? onMenu() : undefined}
                dragOut={gestures().target === "bubble" ? dragOut() : undefined}
                onDragOutStart={gestures().target === "bubble" ? onDragOutStart() : undefined}
                nodeRef={(node) => {
                  bubbleNode = node;
                }}
              >
                <Show when={props.item.reply}>
                  <MessageReplyQuote
                    reply={props.item.reply!}
                    onAccent={preset() === "bubble" && outgoing()}
                  />
                </Show>
                {(props.slots?.body ?? MessagePartsBody)(ctx())}
                <Show when={attachmentsEl()}>{attachmentsEl()}</Show>
                <Show when={linkPreviewEl()}>{linkPreviewEl()}</Show>
                <Show when={tagsEl()}>{tagsEl()}</Show>
                <MessageTimeInsert
                  item={props.item}
                  strategy={props.time}
                  where="footer"
                  onAccent={preset() === "bubble" && outgoing()}
                  hovered={hovered()}
                />
              </View>
              <Show when={actionBar()}>{actionBar()}</Show>
            </View>
            <Show when={reactionsEl()}>{reactionsEl()}</Show>
            <Show when={props.slots?.branchPicker}>{props.slots!.branchPicker!(ctx())}</Show>
            <Show
              when={props.slots?.footer}
              fallback={
                <MessageTimeInsert
                  item={props.item}
                  strategy={props.time}
                  where="meta"
                  onAccent={false}
                  hovered={hovered()}
                />
              }
            >
              {props.slots!.footer!(ctx())}
            </Show>
          </View>
        </View>
        <Show when={props.slots?.trailing}>{props.slots!.trailing!(ctx())}</Show>
      </View>
    </Show>
  );
}
