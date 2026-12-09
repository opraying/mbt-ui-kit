import { Show } from "@holt/jsx/reactive";
import { Text, View, type ContextMenuItem } from "@holt/jsx/primitives";
import {
  messageBubbleClass,
  messageRowClass,
  messageSystemClass,
  type MessageRole,
} from "./classes.ts";
import { Markdown } from "./markdown.tsx";
import { Skeleton } from "./skeleton.tsx";

export type { MessageRole };

export interface MessageProps {
  role: MessageRole;
  text: string;
  state?: "idle" | "streaming" | "failed" | undefined;
  /** Platform context menu (msgmenu: separator / destructive / icon / checked). */
  menu?: readonly ContextMenuItem[] | undefined;
  onMenu?: ((id: string) => void) | undefined;
}

export function Message(props: MessageProps): JSX.Element {
  const role = (): MessageRole => props.role;
  const failed = (): boolean => props.state === "failed";
  const waiting = (): boolean => props.state === "streaming" && props.text.length === 0;
  const streaming = (): boolean => props.state === "streaming";

  return (
    <View
      class={messageRowClass(role())}
      menu={props.menu}
      onMenu={props.onMenu}
      busy={streaming()}
      liveRegion={streaming() ? "polite" : undefined}
    >
      <Show when={role() === "system"}>
        <Text class={messageSystemClass()}>{props.text}</Text>
      </Show>
      <Show when={role() !== "system"}>
        <View
          class={messageBubbleClass(role() === "user" ? "user" : "assistant", failed())}
          debugName="MessageBubble"
        >
          <Show
            when={waiting()}
            fallback={
              <View class="w-full flex-col shrink-0">
                <Markdown
                  text={props.text}
                  tone={role() === "user" ? "inverse" : "plain"}
                  streaming={streaming()}
                />
              </View>
            }
          >
            <Skeleton kind="text" />
          </Show>
        </View>
      </Show>
    </View>
  );
}
