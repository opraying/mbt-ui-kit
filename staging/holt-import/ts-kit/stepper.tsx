// Design-system Stepper: `holt/base` + bordered grouped `[ - | value | + ]` recipe.

import { Stepper as BaseStepper } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { labelClass } from "./classes.ts";
import { Frame } from "./frame.tsx";
import { useRecipeEpoch } from "./use-recipe.ts";

export interface StepperProps {
  value: number;
  onChange: (value: number) => void;
  min?: number | undefined;
  max?: number | undefined;
  step?: number | undefined;
  disabled?: boolean | undefined;
  label?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function stepperNext(
  value: number,
  delta: number,
  min: number,
  max: number,
  step: number,
): number {
  const stride = step > 0 && Number.isFinite(step) ? step : 1;
  const lo = Number.isFinite(min) ? min : 0;
  const hi = Number.isFinite(max) ? max : lo;
  const top = hi < lo ? lo : hi;
  const base = Number.isFinite(value) ? value : lo;
  const steps = Math.round((base + delta * stride - lo) / stride);
  const snapped = lo + steps * stride;
  if (snapped < lo) return lo;
  if (snapped > top) return top;
  return snapped;
}

const STEPPER_ROW = "flex-row items-center gap-2";
const STEPPER_CONTROL_FALLBACK =
  "flex-row items-center rounded-[6] corner-continuous border border-line bg-surface overflow-hidden";
const STEPPER_PART_FALLBACK =
  "w-[28] h-[28] shrink-0 flex-row items-center justify-center bg-elevated hover:bg-hover focus-visible:ring-2 focus-visible:ring-accent active:bg-selection disabled:opacity-40";
const STEPPER_VALUE_BOX_FALLBACK =
  "min-w-[36] h-[28] px-2 border-x border-line bg-surface flex-row items-center justify-center";
const STEPPER_VALUE_TEXT_FALLBACK = "text-xs font-mono font-bold text-label";
const STEPPER_GLYPH = "text-xs font-bold text-label";

export function Stepper(props: StepperProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const disabled = (): boolean => props.disabled === true;
  const min = (): number => (Number.isFinite(props.min) ? (props.min as number) : 0);
  const max = (): number => (Number.isFinite(props.max) ? (props.max as number) : 100);
  const step = (): number => (props.step != null && props.step > 0 ? props.step : 1);
  void props.debugName;
  const row = (): string => {
    epoch();
    return recipe("stepper.root", props.class) || STEPPER_ROW;
  };
  const controlCls = (): string => {
    epoch();
    return recipe("stepper.control") || STEPPER_CONTROL_FALLBACK;
  };
  const btnCls = (): string => {
    epoch();
    return recipe("stepper.button") || STEPPER_PART_FALLBACK;
  };
  const valueBoxCls = (): string => {
    epoch();
    return recipe("stepper.valueBox") || STEPPER_VALUE_BOX_FALLBACK;
  };
  const valueTextCls = (): string => {
    epoch();
    return recipe("stepper.valueText") || STEPPER_VALUE_TEXT_FALLBACK;
  };
  return (
    <Frame>
      <View class={`${row()} self-start`} style={props.style}>
        <View class={controlCls()}>
          <BaseStepper
            class="flex-row items-center"
            decrementClass={btnCls()}
            incrementClass={btnCls()}
            decrement={<Text class={STEPPER_GLYPH}>−</Text>}
            increment={<Text class={STEPPER_GLYPH}>+</Text>}
            value={props.value}
            min={min()}
            max={max()}
            step={step()}
            disabled={disabled()}
            accessibilityLabel={props.label}
            onChange={(next) => {
              if (disabled()) return;
              props.onChange(next);
            }}
          />
          <View class={valueBoxCls()}>
            <Text class={valueTextCls()}>{String(props.value)}</Text>
          </View>
        </View>
        {props.label !== undefined ? (
          <Text class={labelClass("muted", "sm", false)}>{props.label}</Text>
        ) : null}
      </View>
    </Frame>
  );
}
