import { For } from "@holt/jsx/reactive";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";

const DIGITS = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"] as const;

export interface NumberRollerProps {
  /** Integer value displayed as rolling vertical 0..9 digit reels. */
  value: number;
  /** Optional prefix (e.g. `"$"`). */
  prefix?: string | undefined;
  /** Optional suffix (e.g. `"%"` or `"ms"`). */
  suffix?: string | undefined;
  /** Insert thousands separators (default `true`). */
  grouping?: boolean | undefined;
  /** Height of each digit slot in logical px (default `28`). */
  slotHeight?: number | undefined;
  /** Width of each digit slot in logical px (default `16`). */
  slotWidth?: number | undefined;
  /** Font size in logical px (default `20`). */
  fontSize?: number | undefined;
  /** Tailwind easing utility class (default `"ease-spring-snappy"`). */
  easeClass?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

export function formatNumberRollerValue(
  value: number,
  options?: { prefix?: string | undefined; suffix?: string | undefined; grouping?: boolean | undefined },
): string {
  const truncated = Math.trunc(Number.isFinite(value) ? value : 0);
  const negative = truncated < 0;
  const absStr = String(Math.abs(truncated));
  const grouping = options?.grouping ?? true;
  let body = absStr;
  if (grouping && absStr.length > 3) {
    let acc = "";
    for (let i = 0; i < absStr.length; i++) {
      if (i > 0 && (absStr.length - i) % 3 === 0) {
        acc += ",";
      }
      acc += absStr[i] ?? "";
    }
    body = acc;
  }
  const sign = negative ? "-" : "";
  return `${options?.prefix ?? ""}${sign}${body}${options?.suffix ?? ""}`;
}

export function numberRollerSlots(formatted: string): readonly string[] {
  return Array.from(formatted);
}

function parseAsciiDigit(ch: string): number | undefined {
  if (ch.length !== 1) return undefined;
  const code = ch.charCodeAt(0);
  if (code >= 48 && code <= 57) return code - 48;
  return undefined;
}

export function NumberRoller(props: NumberRollerProps): JSX.Element {
  const sh = () => Math.max(12, Math.round(props.slotHeight ?? 28));
  const sw = () => Math.max(8, Math.round(props.slotWidth ?? 16));
  const fs = () => Math.max(10, Math.round(props.fontSize ?? 20));
  const ease = () => props.easeClass ?? "ease-spring-snappy";

  const slots = () =>
    numberRollerSlots(
      formatNumberRollerValue(props.value, {
        prefix: props.prefix,
        suffix: props.suffix,
        grouping: props.grouping,
      }),
    );

  return (
    <View
      class={props.class ?? "flex-row items-center"}
      style={props.style}
      debugName={props.debugName ?? "NumberRoller"}
    >
      <For each={slots()}>
        {(slot) => {
          const digit = parseAsciiDigit(slot);
          if (digit !== undefined) {
            const offset = digit * sh();
            const translateCls = offset === 0 ? "translate-y-0" : `-translate-y-[${offset}px]`;
            return (
              <View class={`w-[${sw()}] h-[${sh()}] overflow-hidden shrink-0`}>
                <View
                  class={`flex-col w-[${sw()}] h-[${sh() * 10}] shrink-0 transition-transform ${ease()} ${translateCls}`}
                >
                  <For each={DIGITS}>
                    {(d) => (
                      <View class={`w-[${sw()}] h-[${sh()}] items-center justify-center shrink-0`}>
                        <Text class={`text-[${fs()}] font-mono font-bold text-label`}>{d}</Text>
                      </View>
                    )}
                  </For>
                </View>
              </View>
            );
          }
          return (
            <View class={`h-[${sh()}] items-center justify-center shrink-0`}>
              <Text class={`text-[${fs()}] font-mono font-bold text-label`}>{slot}</Text>
            </View>
          );
        }}
      </For>
    </View>
  );
}
