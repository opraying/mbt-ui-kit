// Key / value detail rows and collapsible sections for inspector panes.
// Values copy from the context menu (Copy Value / Copy Line).

import { For, Show } from "@holt/jsx/reactive";
import { copyText } from "@holt/core/clipboard";
import { Text, View } from "@holt/jsx/primitives";
import {
  codeTextClass,
  propertyKeyClass,
  propertyRowClass,
  propertyValueClass,
  sectionHeadClass,
  sectionTitleClass,
  toneTextClass,
  toolColumnClass,
  treeDisclosureTextClass,
  type CodeTone,
  type ToolTone,
} from "./tool-classes.ts";

export interface PropertyItem {
  key: string;
  value: string;
  /** Monospace syntax tone. Omit for proportional `tone`. */
  code?: CodeTone | undefined;
  tone?: ToolTone | undefined;
  /** Makes the value pressable (e.g. reveal in another panel). */
  onPress?: (() => void) | undefined;
}

const MENU = [
  { id: "copy-value", title: "Copy Value" },
  { id: "copy-line", title: "Copy Line" },
] as const;

export interface PropertyListProps {
  items: readonly PropertyItem[];
  debugName?: string | undefined;
}

export function PropertyList(props: PropertyListProps): JSX.Element {
  return (
    <View class={toolColumnClass()} debugName={props.debugName ?? "PropertyList"}>
      <For each={props.items}>
        {(item) => (
          <View
            class={propertyRowClass()}
            focusable={item.onPress !== undefined}
            onPress={item.onPress}
            menu={MENU}
            onMenu={(id: string) =>
              copyText(id === "copy-value" ? item.value : `${item.key}: ${item.value}`)
            }
          >
            <Text class={propertyKeyClass()}>{item.key}</Text>
            <View class={propertyValueClass()}>
              <Text
                class={item.code ? codeTextClass(item.code) : toneTextClass(item.tone ?? "label")}
              >
                {item.value}
              </Text>
            </View>
          </View>
        )}
      </For>
    </View>
  );
}

export interface SectionProps {
  title: string;
  open: boolean;
  onToggle: () => void;
  /** Muted trailing text (counts). */
  meta?: string | undefined;
  children?: JSX.Element | undefined;
}

/** Collapsible header for inspector groups. */
export function Section(props: SectionProps): JSX.Element {
  return (
    <View class={toolColumnClass()}>
      <View class={sectionHeadClass()} focusable onPress={props.onToggle}>
        <Text class={treeDisclosureTextClass()}>{props.open ? "▾" : "▸"}</Text>
        <Text class={sectionTitleClass()}>{props.title}</Text>
        <Show when={props.meta}>
          <Text class={toneTextClass("muted")}>{props.meta}</Text>
        </Show>
      </View>
      <Show when={props.open}>{props.children}</Show>
    </View>
  );
}
