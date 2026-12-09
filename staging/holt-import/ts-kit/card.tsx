// Card kit — structure fixed; faces from recipe packs (`default` / `new-york` / `cartoon`).
// Extension: swap pack (theme layer) or fork this file for HUD-level structure changes.

import { Show, createSignal, onCleanup } from "@holt/jsx/reactive";
import { recipe, subscribeRecipes } from "@holt/core/theme/recipes";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";
import { Frame } from "./frame.tsx";
import "./recipes-boot.ts";

function useRecipeEpoch(): () => number {
  const [epoch, setEpoch] = createSignal(0);
  onCleanup(subscribeRecipes(() => setEpoch((n) => n + 1)));
  return epoch;
}

export interface CardProps {
  title?: string | undefined;
  detail?: string | undefined;
  children?: JSX.Element | undefined;
  footer?: JSX.Element | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  debugName?: string | undefined;
}

/** Convenience Card: optional title/detail/footer + body. Compound parts also exported. */
export function Card(props: CardProps): JSX.Element {
  const epoch = useRecipeEpoch();
  const face = (
    <CardRoot style={props.style} debugName={props.debugName} epoch={epoch}>
      <Show when={props.title !== undefined || props.detail !== undefined}>
        <CardHeader epoch={epoch}>
          <Show when={props.title !== undefined}>
            <CardTitle epoch={epoch}>{props.title}</CardTitle>
          </Show>
          <Show when={props.detail !== undefined}>
            <CardDescription epoch={epoch}>{props.detail}</CardDescription>
          </Show>
        </CardHeader>
      </Show>
      <Show when={props.children !== undefined}>
        <CardContent epoch={epoch}>{props.children}</CardContent>
      </Show>
      <Show when={props.footer !== undefined}>
        <CardFooter epoch={epoch}>{props.footer}</CardFooter>
      </Show>
    </CardRoot>
  );
  return <Frame class={props.class}>{face}</Frame>;
}

type EpochProps = { epoch?: (() => number) | undefined };

export function CardRoot(
  props: {
    children?: JSX.Element | undefined;
    style?: ViewProps["style"] | undefined;
    debugName?: string | undefined;
    class?: string | undefined;
  } & EpochProps,
): JSX.Element {
  const epoch = props.epoch ?? useRecipeEpoch();
  const faceClass = (): string => {
    epoch();
    return recipe("card.root", props.class);
  };
  return (
    <View class={faceClass()} style={props.style} debugName={props.debugName ?? "Card"}>
      {props.children}
    </View>
  );
}

export function CardHeader(
  props: { children?: JSX.Element | undefined; class?: string | undefined } & EpochProps,
): JSX.Element {
  const epoch = props.epoch ?? useRecipeEpoch();
  const faceClass = (): string => {
    epoch();
    return recipe("card.header", props.class);
  };
  return (
    <View class={faceClass()} debugName="CardHeader">
      {props.children}
    </View>
  );
}

export function CardTitle(
  props: { children?: JSX.Element | undefined; class?: string | undefined } & EpochProps,
): JSX.Element {
  const epoch = props.epoch ?? useRecipeEpoch();
  const faceClass = (): string => {
    epoch();
    return recipe("card.title", props.class);
  };
  return (
    <Text class={faceClass()} debugName="CardTitle">
      {props.children}
    </Text>
  );
}

export function CardDescription(
  props: { children?: JSX.Element | undefined; class?: string | undefined } & EpochProps,
): JSX.Element {
  const epoch = props.epoch ?? useRecipeEpoch();
  const faceClass = (): string => {
    epoch();
    return recipe("card.description", props.class);
  };
  return (
    <Text class={faceClass()} debugName="CardDescription">
      {props.children}
    </Text>
  );
}

export function CardContent(
  props: { children?: JSX.Element | undefined; class?: string | undefined } & EpochProps,
): JSX.Element {
  const epoch = props.epoch ?? useRecipeEpoch();
  const faceClass = (): string => {
    epoch();
    return recipe("card.content", props.class);
  };
  return (
    <View class={faceClass()} debugName="CardContent">
      {props.children}
    </View>
  );
}

export function CardFooter(
  props: { children?: JSX.Element | undefined; class?: string | undefined } & EpochProps,
): JSX.Element {
  const epoch = props.epoch ?? useRecipeEpoch();
  const faceClass = (): string => {
    epoch();
    return recipe("card.footer", props.class);
  };
  return (
    <View class={faceClass()} debugName="CardFooter">
      {props.children}
    </View>
  );
}
