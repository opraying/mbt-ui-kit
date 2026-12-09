// Design-system Menubar: horizontal top menu bar with dropdown panels.
// No JSX so Bun unit tests can import directly.

import { createSignal, For, Show } from "@holt/jsx/reactive";
import { Menu as BaseMenu, MenuItem as BaseMenuItem } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface MenubarItem {
  id: string;
  label: string;
  shortcut?: string | undefined;
  disabled?: boolean | undefined;
  /** Render a separator line above this item. */
  separator?: boolean | undefined;
}

export interface MenubarMenu {
  id: string;
  label: string;
  items: readonly MenubarItem[];
  disabled?: boolean | undefined;
}

export interface MenubarProps {
  menus: readonly MenubarMenu[];
  onSelect: (menuId: string, itemId: string) => void;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

const BAR_CLASS =
  "w-full flex-row items-center gap-1 px-1.5 py-1 rounded-[8] border border-line bg-surface";
const TRIGGER_IDLE =
  "h-[28] px-2.5 flex-row items-center rounded-[6] bg-transparent hover:bg-hover";
const TRIGGER_OPEN = "h-[28] px-2.5 flex-row items-center rounded-[6] bg-selection";
const TRIGGER_DISABLED = "h-[28] px-2.5 flex-row items-center rounded-[6] opacity-50";
const TRIGGER_LABEL = "text-xs font-medium text-label";
const ITEM_ROW = "w-full flex-row items-center justify-between gap-4";
const SHORTCUT_TEXT = "text-xs font-mono text-muted";
const SEP_CLASS = "w-full h-[1] my-1 bg-line";

export function Menubar(props: MenubarProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const [openMenuId, setOpenMenuId] = createSignal<string | null>(null);

  const panelClass = (): string => {
    epoch();
    return recipe("menu.panel");
  };
  const itemClass = (): string => {
    epoch();
    return recipe("menu.item");
  };
  const itemLabelClass = (): string => {
    epoch();
    return recipe("menu.itemLabel");
  };

  return View({
    get class() {
      return props.class ? `${BAR_CLASS} ${props.class}` : BAR_CLASS;
    },
    get style() {
      return props.style;
    },
    get ariaLabel() {
      return props.ariaLabel ?? "Menubar";
    },
    get debugName() {
      return props.debugName ?? "Menubar";
    },
    get children() {
      return For({
        get each() {
          return props.menus;
        },
        children: (menu: MenubarMenu) => {
          const isOpen = (): boolean => openMenuId() === menu.id;
          return BaseMenu({
            get open() {
              return isOpen();
            },
            get popupClass() {
              return panelClass();
            },
            placement: "bottom",
            align: "start",
            offset: 4,
            accessibilityLabel: menu.label,
            onOpenChange: (next: boolean) => {
              if (menu.disabled === true) return;
              if (next) {
                setOpenMenuId(menu.id);
              } else if (openMenuId() === menu.id) {
                setOpenMenuId(null);
              }
            },
            trigger: View({
              get class() {
                if (menu.disabled === true) return TRIGGER_DISABLED;
                return isOpen() ? TRIGGER_OPEN : TRIGGER_IDLE;
              },
              children: Text({ class: TRIGGER_LABEL, children: menu.label }),
            }),
            get children() {
              return For({
                get each() {
                  return menu.items;
                },
                children: (item: MenubarItem) => [
                  Show({
                    when: item.separator === true,
                    children: View({ class: SEP_CLASS }),
                  }),
                  BaseMenuItem({
                    get class() {
                      return itemClass();
                    },
                    label: item.label,
                    disabled: item.disabled === true,
                    closeOnSelect: true,
                    onSelect: () => {
                      if (item.disabled === true) return;
                      setOpenMenuId(null);
                      props.onSelect(menu.id, item.id);
                    },
                    children: View({
                      class: ITEM_ROW,
                      children: [
                        Text({
                          get class() {
                            return itemLabelClass();
                          },
                          children: item.label,
                        }),
                        Show({
                          when: item.shortcut !== undefined,
                          children: Text({ class: SHORTCUT_TEXT, children: item.shortcut }),
                        }),
                      ],
                    }),
                  }),
                ],
              });
            },
          });
        },
      });
    },
  });
}
