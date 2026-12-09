import { Show } from "@holt/jsx/reactive";
import { formatter } from "@holt/core/i18n/formatter";
import { Text, View } from "@holt/jsx/primitives";
import { messageListDayClass, messageListDayTextClass, messageListMetaClass } from "./classes.ts";
import { messageRowPad } from "./message-spacing.ts";
import type { MessageListItem } from "./message-list-model.ts";

export type MessageTimeWhere = "header" | "footer" | "meta";

/**
 * Time as an insertable mechanism — not hardcoded under the body.
 * - `none`: no time chrome
 * - `inline`: stamp beside header/footer/meta
 * - `daySeparators`: enrich inserts day rows (rendered via `MessageDaySeparator`)
 * - `hover`: stamp when the row is hovered / focused (desktop); where defaults to `meta`
 * - `custom`: app-owned render
 */
export type MessageTimeStrategy =
  | { kind: "none" }
  | {
      kind: "inline";
      where?: MessageTimeWhere | undefined;
      format?: ((at: number) => string) | undefined;
    }
  | {
      kind: "daySeparators";
      formatDay?: ((at: number) => string) | undefined;
    }
  | {
      kind: "hover";
      where?: MessageTimeWhere | undefined;
      format?: ((at: number) => string) | undefined;
    }
  | {
      kind: "custom";
      render: (ctx: { item: MessageListItem; onAccent?: boolean }) => JSX.Element | null;
    };

export function defaultInlineTimeFormat(at: number): string {
  const d = new Date(at);
  const h = String(d.getHours()).padStart(2, "0");
  const m = String(d.getMinutes()).padStart(2, "0");
  return `${h}:${m}`;
}

export function defaultDayFormat(at: number): string {
  return formatter().shortDate(at);
}

export function wantsDaySeparators(time: MessageTimeStrategy | undefined): boolean {
  return time?.kind === "daySeparators";
}

export function MessageDaySeparator(props: {
  at: number;
  formatDay?: ((at: number) => string) | undefined;
}): JSX.Element {
  const label = () => (props.formatDay ?? defaultDayFormat)(props.at);
  const pad = messageRowPad("day");
  return (
    <View
      class={messageListDayClass()}
      style={{ paddingT: pad.paddingT, paddingB: pad.paddingB }}
      debugName="MessageDaySeparator"
    >
      <Text class={messageListDayTextClass()}>{label()}</Text>
    </View>
  );
}

function inlineWhere(strategy: MessageTimeStrategy | undefined): MessageTimeWhere | null {
  if (strategy?.kind !== "inline") return null;
  return strategy.where ?? "meta";
}

function hoverWhere(strategy: MessageTimeStrategy | undefined): MessageTimeWhere | null {
  if (strategy?.kind !== "hover") return null;
  return strategy.where ?? "meta";
}

function formatFor(strategy: MessageTimeStrategy | undefined): (at: number) => string {
  if (strategy?.kind === "inline" || strategy?.kind === "hover") {
    return strategy.format ?? defaultInlineTimeFormat;
  }
  return defaultInlineTimeFormat;
}

/** Inline / meta / hover / custom time chip. */
export function MessageTimeInsert(props: {
  item: MessageListItem;
  strategy: MessageTimeStrategy | undefined;
  where: MessageTimeWhere;
  onAccent?: boolean | undefined;
  /** Required for `kind: "hover"` — row hover / focus. */
  hovered?: boolean | undefined;
}): JSX.Element {
  // No chip (hover time while the row is idle, or a `where` this strategy
  // does not use) mounts nothing. An empty flex row still took a slot and
  // laid out at 0×0.
  const shown = (): boolean =>
    props.strategy?.kind === "custom" ||
    inlineWhere(props.strategy) === props.where ||
    (hoverWhere(props.strategy) === props.where && props.hovered === true);
  return (
    <Show when={shown()}>
      <Show
        when={props.strategy?.kind === "custom"}
        fallback={
          <View class="flex-row items-center" style={{ gap: 4 }}>
            <Show when={inlineWhere(props.strategy) === props.where}>
              <Text class={messageListMetaClass(props.onAccent === true)}>
                {formatFor(props.strategy)(props.item.at)}
              </Text>
            </Show>
            <Show when={hoverWhere(props.strategy) === props.where && props.hovered === true}>
              <Text class={messageListMetaClass(props.onAccent === true)}>
                {formatFor(props.strategy)(props.item.at)}
              </Text>
            </Show>
          </View>
        }
      >
        {props.strategy?.kind === "custom"
          ? props.strategy.render({
              item: props.item,
              ...(props.onAccent !== undefined ? { onAccent: props.onAccent } : {}),
            })
          : null}
      </Show>
    </Show>
  );
}
