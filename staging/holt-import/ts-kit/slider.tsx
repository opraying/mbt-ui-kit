// Design-system Slider: `holt/base` (`min` / `max` / `step`) + `recipe("slider.root")`.
// Host Slider owns pointer / drag.

import { Show } from "@holt/jsx/reactive";
import { Slider as BaseSlider } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { labelClass, sliderRowClass } from "./classes.ts";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface SliderProps {
  value: number;
  onChange: (value: number) => void;
  min?: number | undefined;
  max?: number | undefined;
  step?: number | undefined;
  disabled?: boolean | undefined;
  label?: string | undefined;
  hideLabel?: boolean | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

function clamp(n: number, lo: number, hi: number): number {
  return Math.min(hi, Math.max(lo, n));
}

function snap(raw: number, min: number, max: number, step: number | undefined): number {
  if (step == null || !(step > 0)) return clamp(raw, min, max);
  const snapped = min + Math.round((raw - min) / step) * step;
  return clamp(snapped, min, max);
}

export function Slider(props: SliderProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const disabled = (): boolean => props.disabled === true;
  const lo = (): number => (Number.isFinite(props.min) ? (props.min as number) : 0);
  const hi = (): number => (Number.isFinite(props.max) ? (props.max as number) : 1);

  const face = (): string => {
    epoch();
    return recipe("slider.root", props.class);
  };
  const track = (): string => {
    epoch();
    return recipe("slider.track");
  };
  const indicator = (): string => {
    epoch();
    return recipe("slider.indicator");
  };
  const range = (): string => {
    epoch();
    return recipe("slider.range");
  };
  const thumb = (): string => {
    epoch();
    return recipe("slider.thumb");
  };
  return (
    <Frame>
      <View class={sliderRowClass()}>
        <BaseSlider
          class={face()}
          trackClass={track()}
          indicatorClass={indicator()}
          rangeClass={range()}
          thumbClass={thumb()}
          style={props.style}
          value={props.value}
          min={lo()}
          max={hi()}
          step={props.step ?? 0}
          disabled={disabled()}
          accessibilityLabel={props.label}
          onChange={(next) => {
            if (disabled() || typeof next !== "number") return;
            props.onChange(snap(next, lo(), hi(), props.step));
          }}
        />
        <Show when={props.label !== undefined && props.hideLabel !== true}>
          <Text class={labelClass("label", "sm", false)}>{props.label}</Text>
        </Show>
      </View>
    </Frame>
  );
}
