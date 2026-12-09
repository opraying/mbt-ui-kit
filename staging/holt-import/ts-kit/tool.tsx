// Tool chrome: toolbar strip, tool buttons, rules, status dots, segmented
// filters, search fields, and empty states. Token colors only.

import { For, Show } from "@holt/jsx/reactive";
import {
  Button as BaseButton,
  SearchField as BaseSearchField,
  Toggle as BaseToggle,
} from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import "./recipes-boot.ts";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { useRecipeEpoch } from "./use-recipe.ts";
import {
  emptyActionsClass,
  emptyColumnClass,
  emptyDetailClass,
  emptyTitleClass,
  searchCountClass,
  searchFieldClass,
  searchRowClass,
  statusDotClass,
  type StatusTone,
} from "./tool-classes.ts";

export interface ToolbarProps {
  /** Bold leading title. */
  title?: string | undefined;
  /** Muted text after the title (counts, state). */
  meta?: string | undefined;
  children?: JSX.Element | undefined;
  /** Draw the hairline under the strip. Default true. */
  rule?: boolean | undefined;
  debugName?: string | undefined;
}

/**
 * Dense 36px tool strip (title, meta, children). Look only: no roving focus,
 * toolbar role, or axis. Items are `ToolButton` (`holt/base` Button/Toggle).
 * `ToolbarDivider` is a hairline between runs. There is no group export
 * (compose with `View`).
 */
export function Toolbar(props: ToolbarProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const strip = (): string => {
    epoch();
    return recipe("toolbar.strip");
  };
  const root = (): string => {
    epoch();
    return recipe("toolbar.root");
  };
  const title = (): string => {
    epoch();
    return recipe("toolbar.title");
  };
  const meta = (): string => {
    epoch();
    return recipe("toolbar.meta");
  };
  return (
    <View class={strip()} debugName={props.debugName ?? "Toolbar"}>
      <View class={root()}>
        <Show when={props.title}>
          <Text class={title()}>{props.title}</Text>
        </Show>
        <Show when={props.meta}>
          <Text class={meta()}>{props.meta}</Text>
        </Show>
        {props.children}
      </View>
      <Show when={props.rule !== false}>
        <Rule />
      </Show>
    </View>
  );
}

export function ToolbarSpacer(): JSX.Element {
  const epoch = useRecipeEpoch();
  const spacer = (): string => {
    epoch();
    return recipe("toolbar.spacer");
  };
  return <View class={spacer()} />;
}

/** Hairline between item runs. */
export function ToolbarDivider(): JSX.Element {
  const epoch = useRecipeEpoch();
  const divider = (): string => {
    epoch();
    return recipe("toolbar.divider");
  };
  return <View class={divider()} />;
}

/** Full-width 1px `bg-line` under the strip. */
export function Rule(): JSX.Element {
  const epoch = useRecipeEpoch();
  const rule = (): string => {
    epoch();
    return recipe("toolbar.rule");
  };
  return <View class={rule()} />;
}

export interface ToolButtonProps {
  label: string;
  onPress: () => void;
  /** Toggle buttons: pressed state uses the selection face. */
  on?: boolean | undefined;
  disabled?: boolean | undefined;
  /** Tooltip / VoiceOver hint. */
  hint?: string | undefined;
  /** VoiceOver name when the label is a symbol (−, ▶). Default: the label. */
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

export function ToolButton(props: ToolButtonProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const on = (): boolean => props.on === true;
  const disabled = (): boolean => props.disabled === true;
  void props.debugName;
  void props.hint;
  const root = (): string => {
    epoch();
    return recipe("tool.button");
  };
  const label = (): string => {
    epoch();
    return recipe("tool.buttonLabel");
  };
  // Toggle when `on` is used as pressed state; otherwise a plain Button.
  if (props.on !== undefined) {
    return (
      <BaseToggle
        class={root()}
        pressed={on()}
        disabled={disabled()}
        accessibilityLabel={props.ariaLabel ?? props.label}
        onChange={() => {
          if (!disabled()) props.onPress();
        }}
      >
        <Text class={label()}>{props.label}</Text>
      </BaseToggle>
    );
  }
  return (
    <BaseButton
      class={root()}
      disabled={disabled()}
      accessibilityLabel={props.ariaLabel ?? props.label}
      onPress={() => {
        if (!disabled()) props.onPress();
      }}
    >
      <Text class={label()}>{props.label}</Text>
    </BaseButton>
  );
}

export function StatusDot(props: { tone: StatusTone; hint?: string | undefined }): JSX.Element {
  return <View class={statusDotClass(props.tone)} hint={props.hint} />;
}

export interface SegmentItem {
  id: string;
  label: string;
  /** Muted badge after the label (e.g. message counts). */
  count?: number | string | undefined;
}

export interface SegmentedControlProps {
  items: readonly SegmentItem[];
  value: string;
  onChange: (id: string) => void;
  class?: string | undefined;
  debugName?: string | undefined;
}

/** Segmented filter (counts per segment) on host Toggle + recipe faces. */
export function SegmentedControl(props: SegmentedControlProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const track = (): string => {
    epoch();
    return recipe("segment.track");
  };
  const root = (): string => {
    epoch();
    return recipe("segment.root");
  };
  const label = (): string => {
    epoch();
    return recipe("segment.label");
  };
  const count = (): string => {
    epoch();
    return recipe("segment.count");
  };
  return (
    <View class={props.class ? `${track()} ${props.class}` : track()}>
      <For each={props.items}>
        {(item) => {
          const on = (): boolean => props.value === item.id;
          return (
            <BaseToggle
              class={root()}
              pressed={on()}
              accessibilityLabel={item.label}
              onChange={() => props.onChange(item.id)}
            >
              <Text class={on() ? `${label()} font-bold text-label` : label()}>{item.label}</Text>
              <Show when={item.count !== undefined}>
                <Text class={count()}>{String(item.count)}</Text>
              </Show>
            </BaseToggle>
          );
        }}
      </For>
    </View>
  );
}

export interface SearchFieldProps {
  value: string;
  onChange: (value: string) => void;
  placeholder?: string | undefined;
  /** Return in the field (next match, run query). */
  onSubmit?: (() => void) | undefined;
  /** Trailing muted text, e.g. "12 of 340". */
  count?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

/** Native search field with an optional match count. */
export function SearchField(props: SearchFieldProps): JSX.Element {
  void props.debugName;
  return (
    <View class={searchRowClass()}>
      <BaseSearchField
        class={searchFieldClass()}
        style={props.style}
        value={props.value}
        placeholder={props.placeholder ?? "Filter"}
        onChange={(value) => props.onChange(String(value))}
        onKeyDown={(key) => {
          if (key === "Enter") props.onSubmit?.();
        }}
      />
      <Show when={props.count}>
        <Text class={searchCountClass()}>{props.count}</Text>
      </Show>
    </View>
  );
}

export interface EmptyStateProps {
  title: string;
  detail?: string | undefined;
  /** Buttons under the text. */
  children?: JSX.Element | undefined;
  debugName?: string | undefined;
}

/** Centered title + detail (+ actions). Fills its parent. */
export function EmptyState(props: EmptyStateProps): JSX.Element {
  return (
    <View class={emptyColumnClass()} debugName={props.debugName ?? "EmptyState"}>
      <Text class={emptyTitleClass()}>{props.title}</Text>
      <Show when={props.detail}>
        <Text class={emptyDetailClass()}>{props.detail}</Text>
      </Show>
      <Show when={props.children}>
        <View class={emptyActionsClass()}>{props.children}</View>
      </Show>
    </View>
  );
}
