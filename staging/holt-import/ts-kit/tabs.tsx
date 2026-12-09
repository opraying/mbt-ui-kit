// Design-system Tabs: `holt/base` Tabs / Tab + recipe faces.
// Host owns selection / roving focus; kit keeps the list-driven public API.

import { For } from "@holt/jsx/reactive";
import { Tab as BaseTab, Tabs as BaseTabs } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, type ViewProps } from "@holt/jsx/primitives";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface TabItem {
  id: string;
  label: string;
  disabled?: boolean | undefined;
}

export interface TabsProps {
  value: string;
  onChange: (value: string) => void;
  tabs: readonly TabItem[];
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function Tabs(props: TabsProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const track = (): string => {
    epoch();
    return recipe("tabs.track", props.class);
  };
  const tabRoot = (): string => {
    epoch();
    return recipe("tab.root");
  };
  const tabLabel = (): string => {
    epoch();
    return recipe("tab.label");
  };
  return (
    <Frame>
      <BaseTabs
        class={track()}
        style={props.style}
        value={props.value}
        onChange={(next) => props.onChange(String(next))}
      >
        <For each={props.tabs}>
          {(tab) => (
            <BaseTab
              class={tabRoot()}
              value={tab.id}
              disabled={tab.disabled === true}
              accessibilityLabel={tab.label}
              onPress={() => {
                if (tab.disabled === true) return;
                if (tab.id !== props.value) props.onChange(tab.id);
              }}
            >
              <Text class={tabLabel()}>{tab.label}</Text>
            </BaseTab>
          )}
        </For>
      </BaseTabs>
    </Frame>
  );
}
