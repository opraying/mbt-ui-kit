// MessageList on the native List. The host ListState windows, recycles,
// measures and anchors the rows (frame-host model): keyed splices keep a prepend
// still, `followEnd` keeps a streaming tail in view, and the platform scroll
// view owns kinetics. The guest keeps the data side: author grouping, day
// separators, row faces, slots, gestures, and the bubble column width.

import { Show, createMemo } from "@holt/jsx/reactive";
import type { NodeMirror } from "@holt/core/host-tree";
import { Text, View } from "@holt/jsx/primitives";
import { List, scrollListToEnd, scrollToListIndex } from "@holt/jsx/list";
import { threadScrollClass } from "./classes.ts";
import {
  mergeMessageGestures,
  resolveMessageGestures,
  type MessageGestures,
} from "./message-gestures.ts";
import { MessageItem, type MessageItemSlots } from "./message-item.tsx";
import {
  enrichMessageList,
  type MessageListItem,
  type MessageListPreset,
  type MessageListRow,
} from "./message-list-model.ts";
import {
  MessageDaySeparator,
  wantsDaySeparators,
  type MessageTimeStrategy,
} from "./message-time.tsx";
import type { MessageBubbleMaxW } from "./message-width.ts";
import { Skeleton } from "./skeleton.tsx";

type Align = "start" | "center" | "end" | "nearest";

export interface MessageListHandle {
  /** Scroll to a message id (row key). No-op when it is not in `messages`. */
  scrollToMessage: (id: string, align?: Align, animate?: boolean) => void;
  /** Scroll to a row index of `rows()`. */
  scrollToIndex: (index: number, align?: Align, animate?: boolean) => void;
  /** Pin the list to its end. */
  scrollToEnd: () => void;
  /** Current enriched rows (includes day separators). */
  rows: () => readonly MessageListRow[];
}

export interface MessageListProps {
  messages: readonly MessageListItem[];
  preset?: MessageListPreset | undefined;
  /** Default true. */
  groupByAuthor?: boolean | undefined;
  maxGroupGapMs?: number | undefined;
  /** Author id treated as outgoing. Default `"you"`. */
  outgoingAuthorId?: string | undefined;
  slots?: MessageItemSlots | undefined;
  time?: MessageTimeStrategy | undefined;
  /** Menu + long-press + hover surface. */
  gestures?: MessageGestures | undefined;
  contentPaddingTop?: number | undefined;
  contentPaddingBottom?: number | undefined;
  /**
   * Start at the end and keep it in view as messages arrive while the reader
   * is near it. Default true. Off while a window is open mid-thread.
   */
  stickToBottom?: boolean | undefined;
  /** Distance from the end (px) that still counts as "at the end". Default 64. */
  stickThreshold?: number | undefined;
  /** Row extent before the host measures it. Default 64. */
  estimatedRowHeight?: number | undefined;
  ariaLabel?: string | undefined;
  class?: string | undefined;
  listRef?: ((handle: MessageListHandle) => void) | undefined;
  /** Load-older trigger (near the start). */
  onNearTop?: (() => void) | undefined;
  /** Load-newer trigger (near the end). */
  onNearBottom?: (() => void) | undefined;
  /**
   * When this value changes (e.g. chat id), the list remounts: a thread
   * switch starts at its end with fresh measurements.
   */
  sessionKey?: string | undefined;
  /**
   * Bubble column max width. Number = fixed px. Object = responsive
   * `clamp(fraction · rowW, min, cap)`, resolved by native layout.
   * Omit → `{ cap: 480, fraction: 0.8, min: 120 }`.
   */
  maxW?: MessageBubbleMaxW | undefined;
  /** Shown when `messages` is empty and not loading. */
  empty?: JSX.Element | undefined;
  /** Replaces the list with a loading placeholder. */
  loading?: boolean | undefined;
  /** Replaces the list with an error notice. */
  error?: JSX.Element | string | undefined;
  /** Kit default hover Copy strip. Default true; see MessageItem. */
  defaultActionBar?: boolean | undefined;
}

function viewPosition(align: Align | undefined): number {
  if (align === "center") return 0.5;
  if (align === "end") return 1;
  return 0;
}

/** Same row face: a streaming token rebuilds only the row whose item changed. */
function sameRow(a: MessageListRow | undefined, b: MessageListRow | undefined): boolean {
  if (a === b) return true;
  if (a === undefined || b === undefined || a.id !== b.id || a.type !== b.type) return false;
  if (a.type === "day" || b.type === "day")
    return a.type === "day" && b.type === "day" && a.at === b.at;
  return (
    a.item === b.item &&
    a.group === b.group &&
    a.showLeading === b.showLeading &&
    a.showHeader === b.showHeader
  );
}

/** Native-List message list with author grouping, presets, and pluggable time. */
export function MessageList(props: MessageListProps): JSX.Element {
  const gestures = createMemo((): MessageGestures => mergeMessageGestures(props.gestures));

  const rows = createMemo((): MessageListRow[] =>
    enrichMessageList(props.messages, {
      groupByAuthor: props.groupByAuthor,
      maxGroupGapMs: props.maxGroupGapMs,
      daySeparators: wantsDaySeparators(props.time),
    }),
  );
  const keys = createMemo((): string[] => rows().map((row: MessageListRow) => row.id));

  const dayFormat = (): ((at: number) => string) | undefined =>
    props.time?.kind === "daySeparators" ? props.time.formatDay : undefined;

  let list: NodeMirror | undefined;

  const stick = (): boolean => props.stickToBottom !== false;

  const handle: MessageListHandle = {
    scrollToMessage: (id, align) => {
      const index = keys().indexOf(id);
      if (index >= 0 && list) scrollToListIndex(list, index, viewPosition(align));
    },
    scrollToIndex: (index, align) => {
      if (list) scrollToListIndex(list, index, viewPosition(align));
    },
    scrollToEnd: () => {
      if (list) scrollListToEnd(list);
    },
    rows: () => rows(),
  };

  function renderRow(row: MessageListRow): JSX.Element {
    if (row.type === "day") return <MessageDaySeparator at={row.at} formatDay={dayFormat()} />;
    return (
      <MessageItem
        item={row.item}
        group={row.group}
        showLeading={row.showLeading}
        showHeader={row.showHeader}
        preset={props.preset}
        outgoingAuthorId={props.outgoingAuthorId}
        slots={props.slots}
        time={props.time}
        gestures={resolveMessageGestures(row.item, gestures())}
        maxW={props.maxW}
        defaultActionBar={props.defaultActionBar}
      />
    );
  }

  const emptyFallback = (): JSX.Element =>
    props.empty ?? (
      <View
        class="w-full flex-1 items-center justify-center"
        style={{ paddingT: 24, paddingB: 24, paddingL: 24, paddingR: 24 }}
      >
        <Text class="text-sm text-muted">No messages</Text>
      </View>
    );

  const loadingView = (): JSX.Element => (
    <View
      class="w-full flex-col"
      style={{ paddingT: 16, paddingB: 16, paddingL: 16, paddingR: 16, gap: 12 }}
    >
      <Skeleton kind="text" />
      <Skeleton kind="text" />
      <Skeleton kind="text" />
    </View>
  );

  const errorView = (): JSX.Element => (
    <View
      class="w-full flex-1 items-center justify-center"
      style={{ paddingT: 24, paddingB: 24, paddingL: 24, paddingR: 24 }}
    >
      {typeof props.error === "string" || props.error == null ? (
        <Text class="text-sm text-danger">{props.error ?? "Something went wrong"}</Text>
      ) : (
        props.error
      )}
    </View>
  );

  return (
    <View
      class="flex-1 h-full w-full min-h-0 flex-col"
      accessibilityLabel={props.ariaLabel ?? "Messages"}
      debugName="MessageListShell"
    >
      <Show
        when={props.error}
        fallback={
          <Show
            when={props.loading}
            fallback={
              <Show when={props.messages.length > 0} fallback={emptyFallback()}>
                <Show keyed when={props.sessionKey ?? "__message-list"}>
                  {(_sessionKey: string) => (
                    <List
                      class={props.class ?? `${threadScrollClass()} h-full w-full min-h-0`}
                      itemCount={rows().length}
                      itemKeys={keys()}
                      estimatedSize={props.estimatedRowHeight ?? 64}
                      paddingStart={props.contentPaddingTop}
                      paddingEnd={props.contentPaddingBottom ?? 16}
                      followEnd={stick() ? (props.stickThreshold ?? 64) : undefined}
                      initialScrollToEnd={stick()}
                      onLoadMoreAtStart={props.onNearTop}
                      onLoadMore={props.onNearBottom}
                      ref={(node) => {
                        list = node;
                        props.listRef?.(handle);
                      }}
                    >
                      {(index) => {
                        const row = createMemo(() => rows()[index], undefined, { equals: sameRow });
                        return (
                          <Show keyed when={row()}>
                            {(face: MessageListRow) => renderRow(face)}
                          </Show>
                        );
                      }}
                    </List>
                  )}
                </Show>
              </Show>
            }
          >
            {loadingView()}
          </Show>
        }
      >
        {errorView()}
      </Show>
    </View>
  );
}
