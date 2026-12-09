// Default MessageList chrome for tags, reactions, attachments, link preview,
// and image/file parts. Apps override via slots; kit looks complete when data
// is present (no network OG scrape — placeholder card only).

import { For, Show } from "@holt/jsx/reactive";
import { Text, View } from "@holt/jsx/primitives";
import { MessageUrlImage } from "./message-image.tsx";
import type { MessageAttachment, MessageLinkPreview, MessageListItem, MessageReaction } from "./message-list-model.ts";
import type { MessageFilePart, MessageImagePart } from "./message-parts.ts";

const CHIP =
  "shrink-0 flex-row items-center rounded-[6] corner-continuous bg-surface border border-line px-2 py-1";
const CHIP_TEXT = "text-xs text-muted";
const CARD =
  "w-full min-w-0 flex-col rounded-[8] corner-continuous bg-surface border border-line overflow-hidden";

export function MessageTags(props: { tags: readonly string[] }): JSX.Element {
  return (
    <View class="w-full flex-row flex-wrap items-center" style={{ gap: 4 }}>
      <For each={[...props.tags]}>
        {(tag) => (
          <View class={CHIP}>
            <Text class={CHIP_TEXT}>{tag}</Text>
          </View>
        )}
      </For>
    </View>
  );
}

export function MessageReactions(props: { reactions: readonly MessageReaction[] }): JSX.Element {
  return (
    <View class="w-full flex-row flex-wrap items-center" style={{ gap: 4 }}>
      <For each={[...props.reactions]}>
        {(reaction) => (
          <View
            class={
              reaction.mine
                ? "shrink-0 flex-row items-center rounded-[6] corner-continuous bg-canvas border border-accent px-2 py-1"
                : CHIP
            }
            style={{ gap: 4 }}
          >
            <Text class="text-xs text-label">{reaction.emoji}</Text>
            <Show when={reaction.count > 1}>
              <Text class={CHIP_TEXT}>{String(reaction.count)}</Text>
            </Show>
          </View>
        )}
      </For>
    </View>
  );
}

function attachmentLooksLikeImage(file: MessageAttachment): boolean {
  const mime = (file.mime ?? "").toLowerCase();
  if (mime.startsWith("image/")) return true;
  const kind = (file.kind ?? "").toLowerCase();
  if (kind === "image" || kind === "photo") return true;
  const name = (file.name ?? file.url ?? "").toLowerCase();
  return /\.(png|jpe?g|gif|webp|heic|bmp)(\?|$)/.test(name);
}

export function MessageAttachments(props: {
  attachments: readonly MessageAttachment[];
}): JSX.Element {
  return (
    <View class="w-full flex-col" style={{ gap: 4 }}>
      <For each={[...props.attachments]}>
        {(file) => (
          <View class={CARD} style={{ gap: 0 }}>
            <Show when={file.url && attachmentLooksLikeImage(file)}>
              <MessageUrlImage
                url={file.url!}
                alt={file.name ?? "Attachment"}
                height={120}
                class="w-full"
                debugName="MessageAttachmentImage"
              />
            </Show>
            <View
              class="w-full flex-col"
              style={{ paddingT: 8, paddingB: 8, paddingL: 8, paddingR: 8, gap: 2 }}
            >
              <Text class="text-xs font-bold text-label">
                {file.name ?? file.kind ?? "Attachment"}
              </Text>
              <Show when={file.mime}>
                <Text class={CHIP_TEXT}>{file.mime}</Text>
              </Show>
              <Show when={file.url && !attachmentLooksLikeImage(file)}>
                <Text class={CHIP_TEXT}>{file.url}</Text>
              </Show>
            </View>
          </View>
        )}
      </For>
    </View>
  );
}

export function MessageLinkPreviewCard(props: { preview: MessageLinkPreview }): JSX.Element {
  return (
    <View class={CARD} style={{ gap: 0 }}>
      <Show when={props.preview.imageUrl}>
        <MessageUrlImage
          url={props.preview.imageUrl!}
          alt={props.preview.title ?? "Preview"}
          height={120}
          class="w-full"
          debugName="MessageLinkPreviewImage"
        />
      </Show>
      <View
        class="w-full flex-col"
        style={{ paddingT: 8, paddingB: 8, paddingL: 8, paddingR: 8, gap: 2 }}
      >
        <Show when={props.preview.title}>
          <Text class="text-sm font-bold text-label">{props.preview.title}</Text>
        </Show>
        <Show when={props.preview.description}>
          <Text class="text-xs text-muted">{props.preview.description}</Text>
        </Show>
        <Text class={CHIP_TEXT}>{props.preview.url}</Text>
      </View>
    </View>
  );
}

export function MessageImagePartView(props: { part: MessageImagePart }): JSX.Element {
  return (
    <MessageUrlImage
      url={props.part.url}
      alt={props.part.alt}
      height={160}
      debugName="MessageImagePart"
    />
  );
}

export function MessageFilePartView(props: { part: MessageFilePart }): JSX.Element {
  return (
    <View class={CARD} style={{ paddingT: 8, paddingB: 8, paddingL: 8, paddingR: 8, gap: 2 }}>
      <Text class="text-xs font-bold text-label">{props.part.name ?? "File"}</Text>
      <Text class={CHIP_TEXT}>{props.part.mimeType}</Text>
      <Show when={props.part.url}>
        <Text class={CHIP_TEXT}>{props.part.url}</Text>
      </Show>
    </View>
  );
}

export function MessageReplyQuote(props: {
  reply: string;
  onAccent?: boolean | undefined;
}): JSX.Element {
  return (
    <View class="w-full overflow-hidden" style={{ paddingL: 8, borderL: 2 }}>
      <Text class={props.onAccent ? "text-xs text-on-accent" : "text-xs text-muted"}>
        {props.reply}
      </Text>
    </View>
  );
}

/**
 * Minimal desktop hover action strip — apps replace via gestures.actionBar.
 * Absolutely positioned over the bubble (see MessageItem wrapper) so show/hide
 * never reflows row height or width.
 */
export function DefaultMessageActionBar(props: {
  item: MessageListItem;
  onCopy?: ((text: string) => void) | undefined;
}): JSX.Element {
  return (
    <View
      class="flex-row items-center"
      style={{
        posType: 1, // Absolute — overlay on bubble wrapper, no layout shift
        insetT: 0,
        insetR: 0,
        zIndex: 20,
        gap: 4,
      }}
      debugName="MessageActionBar"
    >
      <View class={CHIP} onPress={() => props.onCopy?.(props.item.text)} accessibilityLabel="Copy">
        <Text class={CHIP_TEXT}>Copy</Text>
      </View>
    </View>
  );
}
