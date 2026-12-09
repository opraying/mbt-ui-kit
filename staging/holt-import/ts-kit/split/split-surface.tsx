import { For } from "@holt/jsx/reactive";
import { View, type ViewProps } from "@holt/jsx/primitives";
import { layoutBox as layoutBoxOf, panesOf, place } from "./layout.ts";
import type { Pane, Rect, Tab, Viewport } from "./types.ts";

export type SplitSurfaceProps = {
  tab: Tab;
  viewport: Viewport;
  /** Header / chrome band reserved above the stage. */
  band?: number;
  /**
   * Optional live bounds (e.g. animated `shown` map). When omitted, uses
   * `place()` geometry from the graph.
   */
  boundsFor?: ((pane: Pane) => Rect) | undefined;
  /** Render arbitrary content into each leaf pane — terminal, editor, etc. */
  renderPane: (pane: Pane, focused: boolean) => JSX.Element;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
};

/**
 * Nestable split stage. Layout only — pane bodies come from `renderPane`.
 * Import from `holt/ui/kit`.
 */
export function SplitSurface(props: SplitSurfaceProps): JSX.Element {
  const band = () => props.band ?? 0;
  const box = (): Rect => layoutBoxOf(props.viewport, band());
  const leaves = (): Pane[] => {
    const geom = new Map();
    place(props.tab.root, box(), geom);
    return panesOf(props.tab.root);
  };
  const rectOf = (pane: Pane): Rect => props.boundsFor?.(pane) ?? pane.bounds;

  return (
    <View class={props.class} style={props.style} debugName="SplitSurface">
      <For each={leaves()}>
        {(pane) => {
          const focused = () => pane.id === props.tab.focus;
          const b = () => rectOf(pane);
          return (
            <View
              style={{
                posType: 1,
                insetL: b().x,
                insetT: b().y,
                width: Math.max(b().w, 0),
                height: Math.max(b().h, 0),
              }}
              debugName={`SplitPane-${pane.id}`}
            >
              {props.renderPane(pane, focused())}
            </View>
          );
        }}
      </For>
    </View>
  );
}
