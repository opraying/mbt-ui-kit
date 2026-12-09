// Design-system Pagination: `holt/base` Button + recipe faces.

import { For } from "@holt/jsx/reactive";
import { Button as BaseButton } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface PaginationToken {
  id: string;
  kind: "page" | "gap";
  page?: number | undefined;
}

export interface PaginationProps {
  /** 1-based current page. */
  page: number;
  /** Page count. Zero draws nothing. */
  count: number;
  onChange: (page: number) => void;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

/**
 * Pages around the current one. Counts above seven keep the ends and a
 * one-page window, with a gap token where numbers are skipped.
 */
export function paginationTokens(page: number, count: number): PaginationToken[] {
  const total = Math.max(0, Math.floor(count));
  if (total <= 0) return [];
  const current = Math.min(Math.max(1, Math.floor(page)), total);
  if (total <= 7) {
    return Array.from({ length: total }, (_, index) => ({
      id: `p${index + 1}`,
      kind: "page" as const,
      page: index + 1,
    }));
  }
  const wanted = new Set<number>([1, total, current - 1, current, current + 1]);
  const pages = [...wanted].filter((n) => n >= 1 && n <= total).sort((a, b) => a - b);
  const out: PaginationToken[] = [];
  let prev = 0;
  for (const n of pages) {
    if (n - prev > 1) out.push({ id: `g${prev}-${n}`, kind: "gap" });
    out.push({ id: `p${n}`, kind: "page", page: n });
    prev = n;
  }
  return out;
}

/** Previous, page numbers, next. */
export function Pagination(props: PaginationProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const total = (): number => Math.max(0, Math.floor(props.count));
  const current = (): number => {
    const count = total();
    if (count <= 0) return 1;
    return Math.min(Math.max(1, Math.floor(props.page)), count);
  };
  const go = (page: number): void => {
    const count = total();
    if (page < 1 || page > count || page === current()) return;
    props.onChange(page);
  };
  const row = (): string => {
    epoch();
    return recipe("pagination.row", props.class);
  };
  const gap = (): string => {
    epoch();
    return recipe("pagination.gap");
  };
  const gapLabel = (): string => {
    epoch();
    return recipe("pagination.gapLabel");
  };
  return (
    <Frame>
      <View class={row()} style={props.style}>
        <PageButton
          epoch={epoch}
          label="Prev"
          selected={false}
          disabled={current() <= 1}
          onPress={() => go(current() - 1)}
        />
        <For each={paginationTokens(current(), total())}>
          {(token) => {
            if (token.kind === "gap" || token.page === undefined) {
              return (
                <View class={gap()}>
                  <Text class={gapLabel()}>...</Text>
                </View>
              );
            }
            const page = token.page;
            return (
              <PageButton
                epoch={epoch}
                label={String(page)}
                selected={page === current()}
                disabled={false}
                onPress={() => go(page)}
              />
            );
          }}
        </For>
        <PageButton
          epoch={epoch}
          label="Next"
          selected={false}
          disabled={current() >= total()}
          onPress={() => go(current() + 1)}
        />
      </View>
    </Frame>
  );
}

function PageButton(props: {
  epoch: () => number;
  label: string;
  selected: boolean;
  disabled: boolean;
  onPress: () => void;
}): JSX.Element {
  const root = (): string => {
    props.epoch();
    return recipe("pagination.root");
  };
  const label = (): string => {
    props.epoch();
    return recipe("pagination.label");
  };
  return (
    <BaseButton
      class={root()}
      disabled={props.disabled}
      selected={props.selected}
      accessibilityLabel={props.label}
      onPress={() => {
        if (props.disabled) return;
        props.onPress();
      }}
    >
      <Text class={label()}>{props.label}</Text>
    </BaseButton>
  );
}
