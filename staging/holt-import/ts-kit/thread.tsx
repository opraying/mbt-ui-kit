import { Show } from "@holt/jsx/reactive";
import { View, type ContextMenuItem } from "@holt/jsx/primitives";
import { Composer } from "./composer.tsx";
import { threadShellClass, type MessageRole } from "./classes.ts";
import { MessageList, type MessageListProps } from "./message-list.tsx";
import type { MessageListItem } from "./message-list-model.ts";
import type { MessageTimeStrategy } from "./message-time.tsx";

export interface ThreadMessage {
  id: string;
  role: MessageRole;
  text: string;
  state?: "idle" | "streaming" | "failed" | undefined;
}

export interface ThreadProps {
  messages: readonly ThreadMessage[];
  draft: string;
  onDraft: (value: string) => void;
  onSubmit: (text: string) => void;
  onStop?: (() => void) | undefined;
  busy?: boolean | undefined;
  placeholder?: string | undefined;
  header?: JSX.Element | undefined;
  /** Optional per-message platform menu (msgmenu chrome). */
  messageMenu?: ((message: ThreadMessage) => readonly ContextMenuItem[]) | undefined;
  onMessageMenu?: ((message: ThreadMessage, id: string) => void) | undefined;
  /** Extra content pad under the titleband. */
  contentPaddingTop?: number | undefined;
  contentPaddingBottom?: number | undefined;
  ariaLabel?: string | undefined;
  /** MessageList preset. Default `"bubble"`. */
  preset?: MessageListProps["preset"];
  time?: MessageTimeStrategy | undefined;
  empty?: JSX.Element | undefined;
  loading?: boolean | undefined;
  error?: JSX.Element | string | undefined;
}

function roleToAuthor(role: MessageRole): string {
  if (role === "user") return "you";
  if (role === "system") return "system";
  return "assistant";
}

/** Map legacy ThreadMessage → MessageListItem (authorId / kind). */
export function threadMessageToListItem(message: ThreadMessage): MessageListItem {
  return {
    id: message.id,
    authorId: roleToAuthor(message.role),
    text: message.text,
    at: 0,
    state: message.state,
    kind: message.role === "system" ? "system" : "text",
  };
}

/** Message list and composer. Message surface is MessageList (grouping,
 *  presets, stick-to-bottom on the native List). Legacy `Message` remains exported. */
export function Thread(props: ThreadProps): JSX.Element {
  const listItems = (): MessageListItem[] => props.messages.map(threadMessageToListItem);

  return (
    <View class={threadShellClass()} debugName="Thread">
      <Show when={props.header}>{props.header}</Show>
      <MessageList
        messages={listItems()}
        preset={props.preset ?? "bubble"}
        outgoingAuthorId="you"
        contentPaddingTop={props.contentPaddingTop}
        contentPaddingBottom={props.contentPaddingBottom}
        ariaLabel={props.ariaLabel ?? "Messages"}
        time={props.time}
        empty={props.empty}
        loading={props.loading}
        error={props.error}
        gestures={{
          menu: props.messageMenu
            ? (item) => {
                const src = props.messages.find((m) => m.id === item.id);
                return src ? props.messageMenu!(src) : [];
              }
            : undefined,
          onMenu: props.onMessageMenu
            ? (item, id) => {
                const src = props.messages.find((m) => m.id === item.id);
                if (src) props.onMessageMenu!(src, id);
              }
            : undefined,
        }}
      />
      <Composer
        value={props.draft}
        onValue={props.onDraft}
        onSubmit={props.onSubmit}
        onStop={props.onStop}
        busy={props.busy}
        placeholder={props.placeholder}
      />
    </View>
  );
}
