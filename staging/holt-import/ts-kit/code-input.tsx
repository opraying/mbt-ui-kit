// Design-system CodeInput: `holt/base` TextArea + recipe face.
// Grows with line count; Submit / history keys via onKeyDown.

import { TextArea } from "@holt/jsx/base";
import { recipe } from "@holt/core/theme/recipes";
import { useRecipeEpoch } from "./use-recipe.ts";

export type CodeInputKey = "ArrowUp" | "ArrowDown" | "ModEnter" | "Escape";

export interface CodeInputProps {
  value: string;
  onChange: (value: string) => void;
  /** Return (and ⌘Return). Shift-Return inserts a line break. */
  onSubmit?: (() => void) | undefined;
  /** ↑ on the first line, ↓ on the last (history), Escape, ⌘Return. */
  onKey?: ((key: CodeInputKey) => void) | undefined;
  placeholder?: string | undefined;
  /** Grows from `minLines` to `maxLines` (then scrolls). Default 1 and 8. */
  minLines?: number | undefined;
  maxLines?: number | undefined;
  /** Corner radius. Default 14: the large rounded composer of Messages / Xcode. */
  radius?: number | undefined;
  ariaLabel?: string | undefined;
  /** Outer layout (width, flex). Height is the component's. */
  class?: string | undefined;
  ref?: ((node: unknown) => void) | undefined;
  debugName?: string | undefined;
}

/** Line height and vertical inset of the native composer (12 pt mono). */
export const CODE_INPUT_LINE = 16;
export const CODE_INPUT_INSET = 6;

/** Rows a value takes, clamped. Soft wraps are not counted: past the clamp
 *  the native view scrolls. */
export function codeInputLines(value: string, min = 1, max = 8): number {
  let lines = 1;
  for (let i = 0; i < value.length; i++) if (value.charCodeAt(i) === 10) lines += 1;
  return Math.max(min, Math.min(max, lines));
}

function isModEnter(key: string): boolean {
  return (
    key === "ModEnter" ||
    key === "Mod+Enter" ||
    key === "Meta+Enter" ||
    key === "Ctrl+Enter" ||
    key === "Command+Enter"
  );
}

/** Native multi-line code input: grows with its lines, rounded, mono. */
export function CodeInput(props: CodeInputProps): JSX.Element {
  const epoch = useRecipeEpoch();
  void props.debugName;
  const height = (): number =>
    codeInputLines(props.value, props.minLines ?? 1, props.maxLines ?? 8) * CODE_INPUT_LINE +
    CODE_INPUT_INSET * 2;
  const face = (): string => {
    epoch();
    return recipe("code.root", props.class);
  };
  return (
    <TextArea
      class={face()}
      style={{ height: height(), minH: height(), radius: props.radius ?? 14 }}
      value={props.value}
      placeholder={props.placeholder}
      accessibilityLabel={props.ariaLabel}
      onChange={(value) => props.onChange(String(value))}
      onKeyDown={(key) => {
        if (isModEnter(key)) {
          props.onKey?.("ModEnter");
          props.onSubmit?.();
          return;
        }
        if (key === "Enter") {
          props.onSubmit?.();
          return;
        }
        if (key === "Escape") {
          props.onKey?.("Escape");
          return;
        }
        if (key === "ArrowUp") {
          props.onKey?.("ArrowUp");
          return;
        }
        if (key === "ArrowDown") {
          props.onKey?.("ArrowDown");
        }
      }}
      ref={props.ref as never}
    />
  );
}
