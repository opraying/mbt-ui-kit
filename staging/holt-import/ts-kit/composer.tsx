import { Show } from "@holt/jsx/reactive";
import { View, type ViewProps } from "@holt/jsx/primitives";
import { Button } from "./button.tsx";
import { composerBarClass, composerFieldClass } from "./classes.ts";
import { CodeInput } from "./code-input.tsx";

export interface ComposerProps {
  value: string;
  onValue: (value: string) => void;
  onSubmit: (text: string) => void;
  onStop?: (() => void) | undefined;
  busy?: boolean | undefined;
  placeholder?: string | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
}

/** Large AI composer: native multi-line CodeInput with an integrated native
 *  Send (system button feedback). Stop replaces Send while `busy`. */
export function Composer(props: ComposerProps): JSX.Element {
  const busy = (): boolean => props.busy === true;
  const empty = (): boolean => props.value.trim().length === 0;
  const submit = (): void => {
    if (busy() || empty()) return;
    props.onSubmit(props.value);
  };
  return (
    <View
      class={[composerBarClass(), props.class].filter(Boolean).join(" ")}
      style={props.style}
      debugName="Composer"
    >
      <CodeInput
        class={composerFieldClass()}
        value={props.value}
        onChange={props.onValue}
        placeholder={props.placeholder ?? "Message"}
        ariaLabel={props.placeholder ?? "Message"}
        maxLines={8}
        onSubmit={submit}
      />
      <Show
        when={busy() && props.onStop !== undefined}
        fallback={<Button label="Send" size="sm" class="shrink-0" onPress={submit} />}
      >
        <Button label="Stop" size="sm" class="shrink-0" onPress={() => props.onStop?.()} />
      </Show>
    </View>
  );
}
