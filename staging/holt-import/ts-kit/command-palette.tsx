// Command palette and keyboard-shortcut sheet: centered overlays over the
// window (an absolute child of the caller's root view, so put it last in a
// full-size `relative` container). The palette's native field takes the
// keys: type to filter, ↑ ↓ move, Return runs, Escape or a click outside
// closes. Ranking is `command-model.ts`.

import { createEffect, createMemo, createSignal, For, on, Show } from "@holt/jsx/reactive";
import { TextField } from "@holt/jsx/base";
import { focusNode } from "@holt/core/focus/focus";
import { Text, View } from "@holt/jsx/primitives";
import { formatKeys, rankCommands, stepIndex, type Command } from "./command-model.ts";

const BACKDROP = "absolute left-0 top-0 right-0 bottom-0 z-40 flex-col items-center bg-[#0000002e]";
const PANEL =
  "mt-[96] w-[580] flex-col rounded-[12] corner-continuous bg-surface border border-line shadow-md overflow-hidden";
const INPUT_ROW = "h-[44] w-full shrink-0 flex-row items-center gap-2 px-3";
const INPUT = "flex-1 h-[28] min-w-0";
const RULE = "w-full h-[1] shrink-0 bg-line";
const ROW = {
  on: "h-[30] w-full shrink-0 flex-row items-center gap-2 px-3 mx-0 rounded-[6] corner-continuous bg-accent",
  off: "h-[30] w-full shrink-0 flex-row items-center gap-2 px-3 mx-0 rounded-[6] corner-continuous hover:bg-hover",
} as const;
const ROW_TITLE = { on: "text-sm text-on-accent", off: "text-sm text-label" } as const;
const ROW_META = { on: "text-xs text-on-accent", off: "text-xs text-muted" } as const;
const KEYS = {
  on: "text-xs font-mono text-on-accent",
  off: "text-xs font-mono text-muted",
} as const;
const LIST = "w-full flex-col p-1";
const FOOT = "h-[26] w-full shrink-0 flex-row items-center gap-3 px-3 bg-canvas";
const FOOT_TEXT = "text-xs text-muted";
const GROUP_HEAD = "h-[24] w-full shrink-0 flex-row items-end px-3 pb-[2]";
const GROUP_TEXT = "text-xs font-bold text-muted";
const HELP_PANEL =
  "mt-[96] w-[660] max-h-[620] flex-col rounded-[12] corner-continuous bg-surface border border-line shadow-md overflow-hidden";
const HELP_ROW = "h-[24] w-full shrink-0 flex-row items-center px-3";
const HELP_KEY =
  "h-[18] px-1 flex-row items-center justify-center rounded-[4] border border-line bg-canvas";

export interface CommandPaletteProps {
  open: boolean;
  commands: readonly Command[];
  /** Run one command (the palette closes first). */
  onRun: (id: string) => void;
  onClose: () => void;
  placeholder?: string | undefined;
  /** Ids run lately, most recent first: listed first for an empty query. */
  recent?: readonly string[] | undefined;
  /** Rows visible at once. Default 12. */
  rows?: number | undefined;
}

export function CommandPalette(props: CommandPaletteProps): JSX.Element {
  const [query, setQuery] = createSignal("");
  const [index, setIndex] = createSignal(0);
  let field: unknown;
  const ranked = createMemo(() => rankCommands(props.commands, query(), props.recent ?? []));
  const visible = () => props.rows ?? 12;
  // A window of rows around the highlight (no scroll view to drive).
  const windowStart = createMemo(() => {
    const count = ranked().length;
    const size = visible();
    if (count <= size) return 0;
    return Math.min(Math.max(0, index() - size + 3), count - size);
  });
  const shown = createMemo(() => ranked().slice(windowStart(), windowStart() + visible()));
  createEffect(
    on(
      () => props.open,
      (open) => {
        if (!open) return;
        setQuery("");
        setIndex(0);
        // After the host has created the native field (next frame), or the
        // first-responder request finds no view.
        setTimeout(() => {
          if (field && props.open) focusNode(field as never);
        }, 32);
      },
    ),
  );
  createEffect(on(query, () => setIndex(0), { defer: true }));
  const run = (position = index()) => {
    const pick = ranked()[position];
    if (!pick) return;
    props.onClose();
    props.onRun(pick.command.id);
  };
  return (
    <Show when={props.open}>
      <View class={BACKDROP} debugName="CommandPalette" onPress={() => props.onClose()}>
        {/* The panel swallows presses so only the backdrop closes. */}
        <View class={PANEL} onPress={() => {}} ariaLabel="Command palette">
          <View class={INPUT_ROW}>
            <Text class="text-sm text-muted">›</Text>
            <TextField
              class={INPUT}
              value={query()}
              placeholder={props.placeholder ?? "Type a command"}
              accessibilityLabel="Command"
              ref={(node: unknown) => {
                field = node;
              }}
              onChange={(value) => setQuery(String(value))}
              onKeyDown={(key) => {
                if (key === "Escape") props.onClose();
                else if (key === "ArrowUp") setIndex(stepIndex(index(), -1, ranked().length));
                else if (key === "ArrowDown") setIndex(stepIndex(index(), 1, ranked().length));
                else if (
                  key === "Enter" ||
                  key === "ModEnter" ||
                  key === "Mod+Enter" ||
                  key === "Meta+Enter"
                ) {
                  run();
                }
              }}
            />
          </View>
          <View class={RULE} />
          <View class={LIST}>
            <Show
              when={shown().length > 0}
              fallback={
                <View class="h-[64] w-full items-center justify-center">
                  <Text class="text-sm text-muted">No matching commands</Text>
                </View>
              }
            >
              <For each={shown()}>
                {(item, at) => {
                  const position = () => windowStart() + at();
                  const on = () => (position() === index() ? "on" : "off");
                  return (
                    <View
                      class={ROW[on()]}
                      onPress={() => run(position())}
                      ariaLabel={item.command.title}
                    >
                      <Text class={ROW_TITLE[on()]}>{item.command.title}</Text>
                      <View class="flex-1" />
                      <Show when={item.command.group}>
                        <Text class={ROW_META[on()]}>{item.command.group}</Text>
                      </Show>
                      <Show when={item.command.keys}>
                        <Text class={KEYS[on()]}>{formatKeys(item.command.keys ?? "")}</Text>
                      </Show>
                    </View>
                  );
                }}
              </For>
            </Show>
          </View>
          <View class={RULE} />
          <View class={FOOT}>
            <Text class={FOOT_TEXT}>↑↓ move</Text>
            <Text class={FOOT_TEXT}>↩ run</Text>
            <Text class={FOOT_TEXT}>esc close</Text>
            <View class="flex-1" />
            <Text
              class={FOOT_TEXT}
            >{`${ranked().length} command${ranked().length === 1 ? "" : "s"}`}</Text>
          </View>
        </View>
      </View>
    </Show>
  );
}

export interface ShortcutSheetProps {
  open: boolean;
  /** Commands with `keys`, grouped by `group`. */
  commands: readonly Command[];
  onClose: () => void;
  title?: string | undefined;
}

/** Every keyboard shortcut, grouped: the "?" / ⌘/ help overlay. */
export function ShortcutSheet(props: ShortcutSheetProps): JSX.Element {
  const groups = createMemo(() => {
    const out = new Map<string, Command[]>();
    for (const command of props.commands) {
      if (!command.keys) continue;
      const group = command.group ?? "General";
      out.set(group, [...(out.get(group) ?? []), command]);
    }
    // Two columns, each group to the shorter one (rows + heading), in order.
    const columns: [string, Command[]][][] = [[], []];
    const height = [0, 0];
    for (const entry of out.entries()) {
      const side = height[0]! <= height[1]! ? 0 : 1;
      columns[side]!.push(entry);
      height[side]! += entry[1].length + 1;
    }
    return columns;
  });
  return (
    <Show when={props.open}>
      <View class={BACKDROP} debugName="ShortcutSheet" onPress={() => props.onClose()}>
        <View class={HELP_PANEL} onPress={() => props.onClose()} ariaLabel="Keyboard shortcuts">
          <View class={INPUT_ROW}>
            <Text class="text-sm font-bold text-label">{props.title ?? "Keyboard Shortcuts"}</Text>
            <View class="flex-1" />
            <Text class={FOOT_TEXT}>Click or press Esc to close</Text>
          </View>
          <View class={RULE} />
          <View class="w-full flex-row py-1">
            <For each={groups()}>
              {(column) => (
                <View class="w-[330] flex-col">
                  <For each={column}>
                    {([group, commands]) => (
                      <View class="w-full flex-col pb-2">
                        <View class={GROUP_HEAD}>
                          <Text class={GROUP_TEXT}>{group}</Text>
                        </View>
                        <For each={commands}>
                          {(command) => (
                            <View class={HELP_ROW}>
                              <Text class="text-xs text-label">{command.title}</Text>
                              <View class="flex-1" />
                              <View class={HELP_KEY}>
                                <Text class="text-xs font-mono text-label">
                                  {formatKeys(command.keys ?? "")}
                                </Text>
                              </View>
                            </View>
                          )}
                        </For>
                      </View>
                    )}
                  </For>
                </View>
              )}
            </For>
          </View>
        </View>
      </View>
    </Show>
  );
}
