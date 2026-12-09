// Resolve MessageList image URLs to something Image can paint.
// - https → AssetSource `{ kind: "remote", url }` (pool fetch + decode)
// - data:image → `{ kind: "data", dataUrl }`
// - http → guest fetch → uploadImageBytes → texture handle (remote Source is https-only)
// - else → string pak key / local id
// Fallback card only after load failure.

import { Show, createEffect, createSignal, onCleanup } from "@holt/jsx/reactive";
import { fetch } from "@holt/core/net/net";
import type { AssetSource } from "@holt/core/resource/asset-pool";
import { uploadImageBytes } from "@holt/core/resource/image-bytes";
import { getOps } from "@holt/core/runtime/host";
import { Image, Text, View } from "@holt/jsx/primitives";

const NET_MAX_RESPONSE_BYTES = 16 * 1024 * 1024;

function isRemoteAssetUrl(value: string): boolean {
  return value.length <= 2048 && /^https:\/\/\S+$/i.test(value);
}

function isDataImageUrl(value: string): boolean {
  if (value.length < 12 || value.length > 8_000_000 || !value.startsWith("data:image/")) {
    return false;
  }
  const comma = value.indexOf(",");
  return comma > "data:image/".length && comma < 256;
}

const CARD =
  "w-full min-w-0 flex-col rounded-[8] corner-continuous bg-surface border border-line overflow-hidden";
const CHIP_TEXT = "text-xs text-muted";

export type MessageImageSrc = string | number | AssetSource;

/** Map a URL / pak key to an Image `src` value. `http:` returns null → use fetch path. */
export function resolveMessageImageSrc(url: string): MessageImageSrc | null {
  const trimmed = url.trim();
  if (trimmed.length === 0) return null;
  if (isDataImageUrl(trimmed)) return { kind: "data", dataUrl: trimmed };
  if (isRemoteAssetUrl(trimmed)) return { kind: "remote", url: trimmed };
  // Absolute http (not https) — AssetSource.remote rejects non-https.
  if (/^http:\/\//i.test(trimmed)) return null;
  return trimmed;
}

function FallbackCard(props: { label: string; height: number }): JSX.Element {
  return (
    <View
      class={`${CARD} items-center justify-center`}
      style={{ paddingT: 8, paddingB: 8, paddingL: 8, paddingR: 8, height: props.height }}
    >
      <Text class={CHIP_TEXT}>{props.label}</Text>
    </View>
  );
}

/** http(s) fetch → texture handle for schemes AssetSource cannot express (http). */
function HttpFetchedImage(props: {
  url: string;
  alt?: string | undefined;
  height: number;
  class?: string | undefined;
  debugName?: string | undefined;
}): JSX.Element {
  const [phase, setPhase] = createSignal<"pending" | "ready" | "error">("pending");
  const [handle, setHandle] = createSignal<number>(-1);

  let cancelled = false;
  let owned = -1;

  void (async () => {
    try {
      const response = await fetch(props.url, { maxBytes: NET_MAX_RESPONSE_BYTES });
      if (cancelled) return;
      if (!response.ok) {
        setPhase("error");
        return;
      }
      const decoded = uploadImageBytes(await response.bytes());
      if (cancelled) {
        if (decoded.ok) getOps().freeTexture?.(decoded.handle);
        return;
      }
      if (!decoded.ok) {
        setPhase("error");
        return;
      }
      owned = decoded.handle;
      setHandle(decoded.handle);
      setPhase("ready");
    } catch {
      if (!cancelled) setPhase("error");
    }
  })();

  onCleanup(() => {
    cancelled = true;
    if (owned >= 0) {
      getOps().freeTexture?.(owned);
      owned = -1;
    }
  });

  return (
    <Show
      when={phase() === "ready"}
      fallback={
        <Show
          when={phase() === "error"}
          fallback={
            <View
              class={`${CARD} items-center justify-center`}
              style={{ height: props.height, paddingT: 8, paddingB: 8, paddingL: 8, paddingR: 8 }}
            >
              <Text class={CHIP_TEXT}>{props.alt ?? "Loading…"}</Text>
            </View>
          }
        >
          <FallbackCard label={props.alt ?? "Image"} height={props.height} />
        </Show>
      }
    >
      <Image
        src={handle()}
        class={props.class ?? "w-full rounded-[8] corner-continuous"}
        style={{ height: props.height }}
        fadeDuration={120}
        debugName={props.debugName ?? "MessageHttpImage"}
      />
    </Show>
  );
}

export interface MessageUrlImageProps {
  url: string;
  alt?: string | undefined;
  /** Reserved layout height while loading / for the painted face. Default 160. */
  height?: number | undefined;
  class?: string | undefined;
  debugName?: string | undefined;
}

/**
 * Kit image for message parts / link-preview / attachment thumbnails.
 * Prefers AssetSource remote/data; falls back to http fetch; card only on error.
 */
export function MessageUrlImage(props: MessageUrlImageProps): JSX.Element {
  const height = (): number => props.height ?? 160;
  const resolved = (): MessageImageSrc | null | "http" => {
    const url = props.url.trim();
    if (url.length === 0) return null;
    const src = resolveMessageImageSrc(url);
    if (src !== null) return src;
    if (/^http:\/\//i.test(url)) return "http";
    return null;
  };

  const [failed, setFailed] = createSignal(false);

  createEffect(() => {
    void props.url;
    setFailed(false);
  });

  return (
    <Show
      when={!failed()}
      fallback={<FallbackCard label={props.alt ?? "Image"} height={height()} />}
    >
      <Show
        when={resolved() !== "http"}
        fallback={
          <HttpFetchedImage
            url={props.url.trim()}
            alt={props.alt}
            height={height()}
            class={props.class}
            debugName={props.debugName}
          />
        }
      >
        <Show
          when={resolved() !== null}
          fallback={<FallbackCard label={props.alt ?? "Image"} height={height()} />}
        >
          <Image
            src={resolved() as MessageImageSrc}
            class={props.class ?? "w-full rounded-[8] corner-continuous"}
            style={{ height: height() }}
            fadeDuration={120}
            onError={() => setFailed(true)}
            debugName={props.debugName ?? "MessageUrlImage"}
          />
        </Show>
      </Show>
    </Show>
  );
}
