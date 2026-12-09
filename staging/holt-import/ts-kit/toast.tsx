// Design-system Toast / ToastRegion on host ToastStack (OverlayKind::Toast).
// Manager / springs / swipe remain Phase 2 — see private/migration/toast-host-plan.md.

import { For, createComputed, createSignal, onCleanup } from "@holt/jsx/reactive";
import { AnimatePresence, motion } from "@holt/jsx/motion";
import { Toast as BaseToast, ToastStack } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { useRecipeEpoch } from "./use-recipe.ts";

export type ToastPlacement =
  | "top"
  | "bottom"
  | "top-end"
  | "bottom-end"
  | "top-start"
  | "bottom-start";

export interface ToastItem {
  readonly id: string;
  readonly title: string;
  readonly description?: string | undefined;
}

export interface ToastProps {
  title: string;
  description?: string | undefined;
  onDismiss?: (() => void) | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export interface ToastRegionProps {
  toasts: readonly ToastItem[];
  placement?: ToastPlacement | undefined;
  onDismiss?: ((id: string) => void) | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

/** Kit edge → host ToastStack placement + align. */
export function toastHostPlace(placement: ToastPlacement): {
  placement: "top" | "bottom";
  align: "start" | "center" | "end";
} {
  const top = placement.startsWith("top");
  const end = placement.endsWith("-end");
  const start = placement.endsWith("-start");
  return {
    placement: top ? "top" : "bottom",
    align: end ? "end" : start ? "start" : "center",
  };
}

/** Which safe-area edges a placement must clear (host margin until insets land). */
export function toastSafeEdges(placement: ToastPlacement): {
  top: boolean;
  right: boolean;
  bottom: boolean;
  left: boolean;
} {
  const top = placement.startsWith("top");
  const bottom = placement.startsWith("bottom");
  const end = placement.endsWith("-end");
  const start = placement.endsWith("-start");
  return {
    top,
    bottom,
    right: end || (!start && !end),
    left: start || (!start && !end),
  };
}

/** One toast face. Press dismisses when `onDismiss` is set. */
export function Toast(props: ToastProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const face = (): string => {
    epoch();
    return recipe("toast.root", props.class);
  };
  const title = (): string => {
    epoch();
    return recipe("toast.title");
  };
  const body = (): string => {
    epoch();
    return recipe("toast.body");
  };
  const label = props.description ? `${props.title}. ${props.description}` : props.title;
  return (
    <BaseToast
      class={face()}
      style={props.style}
      accessibilityLabel={label}
      onDismissRequest={() => props.onDismiss?.()}
    >
      <View class="w-full flex-col gap-1">
        <Text class={title()}>{props.title}</Text>
        {props.description !== undefined ? (
          <Text class={body()}>{props.description}</Text>
        ) : undefined}
      </View>
    </BaseToast>
  );
}

const TOAST_ENTER = { opacity: 0, y: 8 };
const TOAST_SHOWN = { opacity: 1, y: 0 };

function ToastSlot(props: {
  item: ToastItem;
  live: () => boolean;
  onGone: () => void;
  onDismiss?: ((id: string) => void) | undefined;
}): JSX.Element {
  onCleanup(() => {
    props.onGone();
  });
  return (
    <AnimatePresence when={props.live()} childKey={props.item.id} mode="popLayout">
      <motion.View initial={TOAST_ENTER} animate={TOAST_SHOWN} exit={TOAST_ENTER}>
        <Toast
          title={props.item.title}
          description={props.item.description}
          onDismiss={
            props.onDismiss === undefined
              ? undefined
              : () => {
                  props.onDismiss?.(props.item.id);
                }
          }
        />
      </motion.View>
    </AnimatePresence>
  );
}

/**
 * Host ToastStack at a screen edge (`OverlayKind::Toast`). Guest still owns
 * the toast id list / timeouts (Phase 1); Escape dismisses the newest.
 */
export function ToastRegion(props: ToastRegionProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const placement = (): ToastPlacement => props.placement ?? "bottom";
  const [leaving, setLeaving] = createSignal<ToastItem[]>([]);
  let lastLive: readonly ToastItem[] = [];
  void props.debugName;
  void props.class;
  void props.style;

  createComputed(() => {
    const live = props.toasts;
    const liveIds = new Set(live.map((t) => t.id));
    const removed = lastLive.filter((t) => !liveIds.has(t.id));
    lastLive = live;
    setLeaving((prev) => {
      const kept = prev.filter((t) => !liveIds.has(t.id));
      const extra = removed.filter((t) => !kept.some((k) => k.id === t.id));
      return extra.length === 0 && kept.length === prev.length ? prev : [...kept, ...extra];
    });
  });

  const drop = (id: string): void => {
    setLeaving((prev) => prev.filter((t) => t.id !== id));
  };

  const each = (): ToastItem[] => [...props.toasts, ...leaving()];
  const host = (): { placement: "top" | "bottom"; align: "start" | "center" | "end" } =>
    toastHostPlace(placement());

  const panel = (): string => {
    epoch();
    return recipe(`toast.region.${placement()}`);
  };

  const dismissNewest = (): void => {
    const live = props.toasts;
    const newest = live[live.length - 1];
    if (newest) props.onDismiss?.(newest.id);
  };

  return (
    <ToastStack
      placement={host().placement}
      align={host().align}
      popupClass={panel()}
      closeOnEscape
      onDismiss={(reason) => {
        if (reason === "cancel") dismissNewest();
      }}
    >
      <For each={each()}>
        {(item) => (
          <ToastSlot
            item={item}
            live={() => props.toasts.some((t) => t.id === item.id)}
            onGone={() => drop(item.id)}
            onDismiss={props.onDismiss}
          />
        )}
      </For>
    </ToastStack>
  );
}
