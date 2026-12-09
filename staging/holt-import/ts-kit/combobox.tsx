// Design-system Combobox: host Popover + TextField filter + List options.
// Design-system face on Popover, TextField, and List. The fuller listbox
// combobox is not this wrapper.

import { createMemo, createSignal, For, Show } from "@holt/jsx/reactive";
import { TextField } from "@holt/jsx/base";
import { List } from "@holt/jsx/list";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import {
  canCommitOnEnter,
  firstEnabledIndex,
  rankOptions,
  stepEnabledIndex,
  type KitOption,
} from "./option-model.ts";
import { Popover } from "./popover.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export type ComboboxOption = KitOption;

/** Row height used by the virtualized option list. */
export const COMBOBOX_ROW_HEIGHT = 28;
/** Viewport height of the virtualized list (≈8 rows). */
export const COMBOBOX_LIST_HEIGHT = 224;
/** Lists at or above this size mount through native List. */
export const COMBOBOX_VIRTUALIZE_AFTER = 32;

export interface ComboboxProps {
  value?: (string | undefined | (() => string | undefined)) | undefined;
  onChange: (id: string) => void;
  options: readonly ComboboxOption[];
  query?: (string | (() => string)) | undefined;
  onQueryChange?: ((query: string) => void) | undefined;
  composing?: (boolean | (() => boolean)) | undefined;
  virtualizeAfter?: number | undefined;
  placeholder?: string | undefined;
  open?: (boolean | (() => boolean)) | undefined;
  onOpenChange?: ((open: boolean) => void) | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

function resolveOpen(
  open: boolean | (() => boolean) | undefined,
  fallback: () => boolean,
): boolean {
  if (open === undefined) return fallback();
  return typeof open === "function" ? open() : open;
}

function resolveValue(value: ComboboxProps["value"]): string | undefined {
  if (value === undefined) return undefined;
  return typeof value === "function" ? value() : value;
}

function resolveQuery(query: ComboboxProps["query"], fallback: () => string): string {
  if (query === undefined) return fallback();
  return typeof query === "function" ? query() : query;
}

function resolveFlag(flag: boolean | (() => boolean) | undefined, fallback: boolean): boolean {
  if (flag === undefined) return fallback;
  return typeof flag === "function" ? flag() : flag;
}

export function Combobox(props: ComboboxProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const [uncontrolledOpen, setUncontrolledOpen] = createSignal(false);
  const [uncontrolledQuery, setUncontrolledQuery] = createSignal("");
  const [highlight, setHighlight] = createSignal(0);
  void props.debugName;

  const open = (): boolean => resolveOpen(props.open, uncontrolledOpen);
  const setOpen = (next: boolean): void => {
    props.onOpenChange?.(next);
    if (props.open === undefined) setUncontrolledOpen(next);
    if (next) {
      setUncontrolledQuery("");
      props.onQueryChange?.("");
      setHighlight(Math.max(0, firstEnabledIndex(props.options)));
    }
  };

  const query = (): string => resolveQuery(props.query, uncontrolledQuery);
  const setQuery = (next: string): void => {
    props.onQueryChange?.(next);
    if (props.query === undefined) setUncontrolledQuery(next);
    setHighlight(0);
  };

  const composing = (): boolean => resolveFlag(props.composing, false);
  const selectedId = (): string | undefined => resolveValue(props.value);
  const selected = (): ComboboxOption | undefined =>
    props.options.find((option) => option.id === selectedId());

  const ranked = createMemo(() => rankOptions(props.options, query()));
  const virtualizeAfter = (): number => props.virtualizeAfter ?? COMBOBOX_VIRTUALIZE_AFTER;
  const useVirtual = (): boolean => ranked().length >= virtualizeAfter();

  const triggerClass = (): string => {
    epoch();
    return recipe("select.trigger", props.class);
  };
  const triggerText = (): string => {
    epoch();
    return recipe(
      selected() === undefined ? "select.triggerTextPlaceholder" : "select.triggerText",
    );
  };
  const panel = (): string => {
    epoch();
    return recipe("combobox.panel");
  };
  const field = (): string => {
    epoch();
    return recipe("combobox.field");
  };
  const listClass = (): string => {
    epoch();
    return recipe("combobox.list");
  };
  const optionClass = (): string => {
    epoch();
    return recipe("select.option");
  };

  const commit = (id: string | undefined): void => {
    if (id === undefined) return;
    const option =
      ranked().find((entry) => entry.id === id) ?? props.options.find((o) => o.id === id);
    if (!option || option.disabled === true) return;
    props.onChange(option.id);
    setOpen(false);
  };

  const commitHighlight = (): void => {
    if (!canCommitOnEnter(composing())) return;
    const list = ranked();
    const at = highlight();
    const pick = list[at] ?? list[firstEnabledIndex(list)];
    if (!pick || pick.disabled === true) return;
    props.onChange(pick.id);
    setOpen(false);
  };

  const renderOption = (item: ComboboxOption, index: number): JSX.Element => {
    const isSelected = (): boolean => item.id === selectedId();
    const isDisabled = (): boolean => item.disabled === true;
    const isActive = (): boolean => index === highlight();
    return (
      <View
        class={optionClass()}
        selected={isSelected() || isActive()}
        disabled={isDisabled()}
        focusable={!isDisabled()}
        onPress={() => commit(item.id)}
      >
        <Text
          class={recipe(
            isSelected() || isActive() ? "select.optionTextSelected" : "select.optionText",
          )}
        >
          {item.label}
        </Text>
      </View>
    );
  };

  return (
    <Popover
      open={open}
      onOpenChange={setOpen}
      class={props.class}
      style={props.style}
      panelClass={panel()}
      placement="bottom"
      align="start"
      gap={4}
      autoFocus={false}
      trigger={
        <View
          class={triggerClass()}
          focusable
          accessibilityLabel={selected()?.label ?? props.placeholder ?? "Combobox"}
          onPress={() => setOpen(!open())}
        >
          <Text class={triggerText()}>{selected()?.label ?? props.placeholder ?? "Search…"}</Text>
        </View>
      }
    >
      <View class="w-full flex-col gap-1">
        <TextField
          class={field()}
          value={query()}
          placeholder="Filter…"
          accessibilityLabel="Filter options"
          onChange={(value) => setQuery(String(value))}
          onKeyDown={(key) => {
            if (key === "Escape") {
              setOpen(false);
              return;
            }
            if (key === "Enter" || key === "ModEnter" || key === "Mod+Enter" || key === "Meta+Enter") {
              commitHighlight();
              return;
            }
            if (key === "ArrowUp") {
              setHighlight(stepEnabledIndex(highlight(), -1, ranked()));
              return;
            }
            if (key === "ArrowDown") {
              setHighlight(stepEnabledIndex(highlight(), 1, ranked()));
            }
          }}
        />
        <Show
          when={ranked().length > 0}
          fallback={
            <View class="h-[48] w-full items-center justify-center">
              <Text class="text-xs text-muted">No matches</Text>
            </View>
          }
        >
          <Show
            when={useVirtual()}
            fallback={
              <View class={listClass()}>
                <For each={ranked()}>{(item, index) => renderOption(item, index())}</For>
              </View>
            }
          >
            <View class={listClass()} style={{ height: COMBOBOX_LIST_HEIGHT }} accessibilityLabel="Options">
              <List
                class="w-full h-full"
                itemCount={ranked().length}
                itemKeys={ranked().map((option) => option.id)}
                estimatedSize={COMBOBOX_ROW_HEIGHT}
              >
                {(index) => {
                  const item = ranked()[index];
                  if (!item) return null;
                  return renderOption(item, index);
                }}
              </List>
            </View>
          </Show>
        </Show>
      </View>
    </Popover>
  );
}
