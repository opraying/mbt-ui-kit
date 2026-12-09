// Design-system Breadcrumb: pressable crumbs on `holt/base` Button + recipe faces.

import { For, Show } from "@holt/jsx/reactive";
import { Button as BaseButton } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface BreadcrumbItem {
  id: string;
  label: string;
}

export interface BreadcrumbProps {
  items: readonly BreadcrumbItem[];
  onSelect?: ((id: string) => void) | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

/** Trail. The last item is the current page and is not pressable. */
export function Breadcrumb(props: BreadcrumbProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const row = (): string => {
    epoch();
    return recipe("breadcrumb.row", props.class);
  };
  const sep = (): string => {
    epoch();
    return recipe("breadcrumb.sep");
  };
  const item = (current: boolean): string => {
    epoch();
    return recipe(current ? "breadcrumb.item.current" : "breadcrumb.item.idle");
  };
  const label = (current: boolean): string => {
    epoch();
    return recipe(current ? "breadcrumb.label.current" : "breadcrumb.label.idle");
  };
  return (
    <Frame>
      <View class={row()} style={props.style}>
        <For each={props.items}>
          {(crumb, index) => {
            const current = (): boolean => index() === props.items.length - 1;
            return (
              <View class="flex-row items-center gap-1">
                <Show when={index() > 0}>
                  <Text class={sep()}>/</Text>
                </Show>
                <Show
                  when={!current()}
                  fallback={
                    <View class={item(true)}>
                      <Text class={label(true)}>{crumb.label}</Text>
                    </View>
                  }
                >
                  <BaseButton
                    class={item(false)}
                    accessibilityLabel={crumb.label}
                    onPress={() => props.onSelect?.(crumb.id)}
                  >
                    <Text class={label(false)}>{crumb.label}</Text>
                  </BaseButton>
                </Show>
              </View>
            );
          }}
        </For>
      </View>
    </Frame>
  );
}
