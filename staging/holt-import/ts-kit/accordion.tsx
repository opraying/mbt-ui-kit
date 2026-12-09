// Design-system Accordion: `holt/base` Accordion / AccordionItem + recipe faces.
// Public API stays list-driven (`items` / `open[]`) for existing callers.

import { For } from "@holt/jsx/reactive";
import {
  Accordion as BaseAccordion,
  AccordionHeader as BaseAccordionHeader,
  AccordionItem as BaseAccordionItem,
  AccordionPanel as BaseAccordionPanel,
  AccordionTrigger as BaseAccordionTrigger,
} from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, type ViewProps } from "@holt/jsx/primitives";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface AccordionItem {
  id: string;
  title: string;
  detail: string;
}

export interface AccordionProps {
  items: readonly AccordionItem[];
  open: readonly string[];
  onChange: (open: readonly string[]) => void;
  /** Opening one section closes the others. */
  exclusive?: boolean | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

function joinOpen(ids: readonly string[]): string {
  return ids.join(",");
}

function splitOpen(value: string): string[] {
  if (value.length === 0) return [];
  return value.split(",").filter((entry) => entry.length > 0);
}

export function Accordion(props: AccordionProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const multiple = (): boolean => props.exclusive !== true;
  const value = (): string => joinOpen(props.open);
  const root = (): string => {
    epoch();
    return recipe("accordion.root", props.class);
  };
  const trigger = (): string => {
    epoch();
    return recipe("accordion.trigger");
  };
  const content = (): string => {
    epoch();
    return recipe("accordion.content");
  };
  const title = (): string => {
    epoch();
    return recipe("accordion.title");
  };
  const mark = (): string => {
    epoch();
    return recipe("accordion.mark");
  };
  const body = (): string => {
    epoch();
    return recipe("accordion.body");
  };
  const itemClass = (): string => {
    epoch();
    return recipe("accordion.item");
  };
  return (
    <Frame>
      <BaseAccordion
        class={root()}
        style={props.style}
        value={value()}
        multiple={multiple()}
        onChange={(next) => props.onChange(splitOpen(String(next)))}
      >
        <For each={props.items}>
          {(item) => {
            const open = (): boolean => props.open.includes(item.id);
            return (
              <BaseAccordionItem class={itemClass()} value={item.id}>
                <BaseAccordionHeader>
                  <BaseAccordionTrigger class={trigger()} accessibilityLabel={item.title}>
                    <Text class={title()}>{item.title}</Text>
                    <Text class={mark()}>{open() ? "Hide" : "Show"}</Text>
                  </BaseAccordionTrigger>
                </BaseAccordionHeader>
                <BaseAccordionPanel class={content()} accessibilityLabel={item.title}>
                  <Text class={body()}>{item.detail}</Text>
                </BaseAccordionPanel>
              </BaseAccordionItem>
            );
          }}
        </For>
      </BaseAccordion>
    </Frame>
  );
}
