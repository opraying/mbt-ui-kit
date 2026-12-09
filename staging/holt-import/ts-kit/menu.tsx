// Design-system Menu: MoonBit host Menu / MenuItem + recipe faces.

import { For } from "@holt/jsx/reactive";
import { Menu as BaseMenu, MenuItem as BaseMenuItem } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface MenuItem {
  id: string;
  label: string;
  disabled?: boolean | undefined;
}

export interface MenuProps {
  label: string;
  items: readonly MenuItem[];
  onSelect: (id: string) => void;
  open?: (boolean | (() => boolean)) | undefined;
  onOpenChange?: ((open: boolean) => void) | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

function resolveOpen(open: MenuProps["open"]): boolean | undefined {
  if (open === undefined) return undefined;
  return typeof open === "function" ? open() : open;
}

export function Menu(props: MenuProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const trigger = (): string => {
    epoch();
    return recipe("button.root.secondary.sm", props.class);
  };
  const triggerLabel = (): string => {
    epoch();
    return recipe("button.label.secondary");
  };
  const panel = (): string => {
    epoch();
    return recipe("menu.panel");
  };
  const itemClass = (): string => {
    epoch();
    return recipe("menu.item");
  };
  const itemLabel = (): string => {
    epoch();
    return recipe("menu.itemLabel");
  };
  return (
    <BaseMenu
      open={resolveOpen(props.open)}
      style={props.style}
      popupClass={panel()}
      placement="bottom"
      align="start"
      offset={4}
      accessibilityLabel={props.label}
      onOpenChange={props.onOpenChange}
      trigger={
        <View class={trigger()}>
          <Text class={triggerLabel()}>{props.label}</Text>
        </View>
      }
    >
      <For each={props.items}>
        {(item) => (
          <BaseMenuItem
            class={itemClass()}
            label={item.label}
            disabled={item.disabled === true}
            closeOnSelect
            onSelect={() => {
              if (item.disabled === true) return;
              props.onSelect(item.id);
            }}
          >
            <Text class={itemLabel()}>{item.label}</Text>
          </BaseMenuItem>
        )}
      </For>
    </BaseMenu>
  );
}
