// MessageList bubble column width, resolved by native layout.
// bubbleMax = clamp(fraction · rowW, min, cap) — assistant-ui ~80% style.
// The guest only turns the policy into constraints; it never measures the list.

export const DEFAULT_BUBBLE_MAX_CAP = 480;
export const DEFAULT_BUBBLE_MAX_FRACTION = 0.8;
export const DEFAULT_BUBBLE_MAX_MIN = 120;

/** Fixed px, or a responsive policy against the row's content width. */
export type MessageBubbleMaxW =
  | number
  | {
      /** Hard ceiling (px). Default 480. */
      cap?: number | undefined;
      /** Fraction of the row content width. Default 0.8. */
      fraction?: number | undefined;
      /** Floor so tiny panes stay readable. Default 120. */
      min?: number | undefined;
    };

export const DEFAULT_BUBBLE_MAX_W: MessageBubbleMaxW = {
  cap: DEFAULT_BUBBLE_MAX_CAP,
  fraction: DEFAULT_BUBBLE_MAX_FRACTION,
  min: DEFAULT_BUBBLE_MAX_MIN,
};

/**
 * Layout constraints for the bubble column. The outer column takes
 * `outerClass` (`max-w-[F%] min-w-[Npx]`, min wins as in CSS); the inner
 * column takes `innerMaxW` as its px cap. Together they give
 * `clamp(fraction · rowW, min, cap)` without a per-frame width poll.
 * A fixed `number` caps at that width and never exceeds the row.
 */
export function bubbleColumnLayout(policy: MessageBubbleMaxW | undefined = DEFAULT_BUBBLE_MAX_W): {
  outerClass: string;
  innerMaxW: number;
} {
  const resolved = policy ?? DEFAULT_BUBBLE_MAX_W;
  if (typeof resolved === "number") {
    return { outerClass: "max-w-full min-w-0", innerMaxW: Math.max(1, Math.floor(resolved)) };
  }
  const cap = resolved.cap ?? DEFAULT_BUBBLE_MAX_CAP;
  const fraction = resolved.fraction ?? DEFAULT_BUBBLE_MAX_FRACTION;
  const min = resolved.min ?? DEFAULT_BUBBLE_MAX_MIN;
  const pct = Math.round(Math.min(1, Math.max(0, fraction)) * 1000) / 10;
  return {
    outerClass: `max-w-[${pct}%] min-w-[${Math.floor(min)}px]`,
    innerMaxW: Math.max(Math.floor(min), Math.floor(cap)),
  };
}
