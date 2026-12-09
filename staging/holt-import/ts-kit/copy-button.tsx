import { createSignal } from "@holt/jsx/reactive";
import { copyText } from "@holt/core/clipboard";
import { Button, type ButtonSize } from "./button.tsx";

export interface CopyButtonProps {
  /** Text written to the pasteboard. Not logged. */
  value: string;
  label?: string | undefined;
  copiedLabel?: string | undefined;
  size?: ButtonSize | undefined;
  disabled?: boolean | undefined;
  onCopied?: (() => void) | undefined;
  class?: string | undefined;
  debugName?: string | undefined;
}

/** Secondary button. Reads Copied after `copyText` succeeds. */
export function CopyButton(props: CopyButtonProps): JSX.Element {
  const [copied, setCopied] = createSignal(false);
  return (
    <Button
      class={props.class}
      label={copied() ? (props.copiedLabel ?? "Copied") : (props.label ?? "Copy")}
      variant="secondary"
      size={props.size ?? "sm"}
      disabled={props.disabled === true}
      debugName={props.debugName ?? "CopyButton"}
      onPress={() => {
        if (props.disabled === true) return;
        if (!copyText(props.value)) return;
        setCopied(true);
        props.onCopied?.();
      }}
    />
  );
}
