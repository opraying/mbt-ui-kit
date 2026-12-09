// Design-system TerminalView: ANSI semantic colored output, command input & echo,
// command history, and Clear action.
// No JSX so Bun unit tests can import directly.

import { createSignal, For, Show } from "@holt/jsx/reactive";
import { TextField } from "@holt/jsx/base";
import { Text, View, type ViewProps } from "@holt/jsx/primitives";

export type TerminalTone =
  | "plain"
  | "info"
  | "success"
  | "warning"
  | "danger"
  | "muted"
  | "accent"
  | "command";

export interface TerminalSpan {
  text: string;
  tone: TerminalTone;
  bold?: boolean | undefined;
  dim?: boolean | undefined;
}

export interface TerminalLine {
  id?: string | undefined;
  text: string;
  tone?: TerminalTone | undefined;
}

export interface TerminalViewProps {
  /** Controlled output lines. Omit to let TerminalView own its log. */
  lines?: readonly TerminalLine[] | undefined;
  /** Initial lines when uncontrolled. */
  initialLines?: readonly TerminalLine[] | undefined;
  /** Shell prompt prefix. Default `"$"`. */
  prompt?: string | undefined;
  /** Header bar title. Default `"Terminal"`. */
  title?: string | undefined;
  placeholder?: string | undefined;
  /** Handle a submitted command. Optionally return line(s) to append in uncontrolled mode. */
  onCommand?:
    | ((command: string) => void | string | TerminalLine | readonly TerminalLine[])
    | undefined;
  onClear?: (() => void) | undefined;
  /** Show header bar with title and Clear button. Default true. */
  showHeader?: boolean | undefined;
  /** Show command input row. Default true. */
  showInput?: boolean | undefined;
  /** Output area min-height in px. Default 160. */
  height?: number | undefined;
  class?: string | undefined;
  style?: ViewProps["style"] | undefined;
  ariaLabel?: string | undefined;
  debugName?: string | undefined;
}

const ESC_CSI = "\u001b[";

function sgrCodeToTone(code: number): TerminalTone | undefined {
  switch (code) {
    case 30:
    case 90:
      return "muted";
    case 31:
    case 91:
      return "danger";
    case 32:
    case 92:
      return "success";
    case 33:
    case 93:
      return "warning";
    case 34:
    case 94:
    case 36:
    case 96:
      return "info";
    case 35:
    case 95:
      return "accent";
    case 37:
    case 97:
      return "plain";
    default:
      return undefined;
  }
}

/** Parse ANSI SGR escape sequences into styled semantic spans. */
export function parseAnsiSpans(
  text: string,
  defaultTone: TerminalTone = "plain",
): TerminalSpan[] {
  const spans: TerminalSpan[] = [];
  let tone: TerminalTone = defaultTone;
  let bold = false;
  let dim = false;
  let lastIndex = 0;
  let cursor = 0;

  while (cursor < text.length) {
    const idx = text.indexOf(ESC_CSI, cursor);
    if (idx < 0) break;
    const end = text.indexOf("m", idx + 2);
    if (end < 0) break;
    const rawCodes = text.slice(idx + 2, end);
    if (!/^[0-9;]*$/.test(rawCodes)) {
      cursor = idx + 2;
      continue;
    }
    if (idx > lastIndex) {
      spans.push({
        text: text.slice(lastIndex, idx),
        tone,
        bold: bold || undefined,
        dim: dim || undefined,
      });
    }
    const codes = rawCodes === "" ? [0] : rawCodes.split(";").map((c) => Number(c));
    for (const code of codes) {
      if (code === 0) {
        tone = defaultTone;
        bold = false;
        dim = false;
      } else if (code === 1) {
        bold = true;
      } else if (code === 2) {
        dim = true;
      } else if (code === 22) {
        bold = false;
        dim = false;
      } else if (code === 39) {
        tone = defaultTone;
      } else {
        const mapped = sgrCodeToTone(code);
        if (mapped) tone = mapped;
      }
    }
    lastIndex = end + 1;
    cursor = lastIndex;
  }

  if (lastIndex < text.length || spans.length === 0) {
    spans.push({
      text: text.slice(lastIndex),
      tone,
      bold: bold || undefined,
      dim: dim || undefined,
    });
  }
  return spans;
}

const ROOT_CLASS =
  "w-full flex-col rounded-[8] corner-continuous border border-line bg-canvas overflow-hidden";
const HEADER_CLASS =
  "w-full h-[32] flex-row items-center justify-between gap-2 px-2.5 border-b border-line bg-surface";
const HEADER_TITLE = "text-xs font-mono font-medium text-label";
const CLEAR_BTN =
  "h-[22] px-2 flex-row items-center rounded-[5] border border-line bg-canvas hover:bg-hover";
const CLEAR_TEXT = "text-xs text-muted";
const OUTPUT_CLASS = "w-full flex-col gap-0.5 px-2.5 py-2 overflow-hidden";
const LINE_ROW = "w-full flex-row flex-wrap items-center min-h-[18]";
const INPUT_ROW =
  "w-full flex-row items-center gap-2 px-2.5 py-1.5 border-t border-line bg-surface";
const PROMPT_TEXT = "text-xs font-mono font-bold text-accent shrink-0";
const INPUT_FIELD =
  "flex-1 h-[26] px-2 rounded-[5] border border-line bg-canvas text-xs font-mono text-label";
const RUN_BTN = "h-[26] px-2.5 flex-row items-center rounded-[5] bg-accent";
const RUN_TEXT = "text-xs font-medium text-on-accent";

const SPAN_CLASS: Readonly<Record<TerminalTone, string>> = {
  plain: "text-xs font-mono text-label",
  info: "text-xs font-mono text-info",
  success: "text-xs font-mono text-success",
  warning: "text-xs font-mono text-warning",
  danger: "text-xs font-mono text-danger",
  muted: "text-xs font-mono text-muted",
  accent: "text-xs font-mono text-accent",
  command: "text-xs font-mono font-bold text-label",
};

const SPAN_BOLD_CLASS: Readonly<Record<TerminalTone, string>> = {
  plain: "text-xs font-mono font-bold text-label",
  info: "text-xs font-mono font-bold text-info",
  success: "text-xs font-mono font-bold text-success",
  warning: "text-xs font-mono font-bold text-warning",
  danger: "text-xs font-mono font-bold text-danger",
  muted: "text-xs font-mono font-bold text-muted",
  accent: "text-xs font-mono font-bold text-accent",
  command: "text-xs font-mono font-bold text-label",
};

const DEFAULT_LINES: readonly TerminalLine[] = [
  { id: "init-1", text: "\u001b[32m✓\u001b[0m verx/ui terminal ready", tone: "plain" },
  {
    id: "init-2",
    text: "Type \u001b[36mhelp\u001b[0m, \u001b[36mecho <msg>\u001b[0m, or \u001b[36mclear\u001b[0m.",
    tone: "muted",
  },
];

export function TerminalView(props: TerminalViewProps): JSX.Element {
  const prompt = (): string => props.prompt ?? "$";
  const [localLines, setLocalLines] = createSignal<readonly TerminalLine[]>(
    props.initialLines ?? DEFAULT_LINES,
  );
  const [input, setInput] = createSignal("");
  const [history, setHistory] = createSignal<readonly string[]>([]);
  const [historyCursor, setHistoryCursor] = createSignal<number>(-1);
  let seq = 1;

  const visibleLines = (): readonly TerminalLine[] => props.lines ?? localLines();

  const appendLines = (extra: readonly TerminalLine[]): void => {
    if (props.lines !== undefined) return;
    setLocalLines((prev) => [
      ...prev,
      ...extra.map((line) => ({ ...line, id: line.id ?? `term-${seq++}` })),
    ]);
  };

  const handleClear = (): void => {
    if (props.lines === undefined) setLocalLines([]);
    props.onClear?.();
  };

  const submitCommand = (): void => {
    const raw = input().trim();
    if (raw.length === 0) return;
    setInput("");
    setHistory((prev) => [...prev, raw]);
    setHistoryCursor(-1);

    if (props.onCommand) {
      appendLines([{ text: `${prompt()} ${raw}`, tone: "command" }]);
      const res = props.onCommand(raw);
      if (typeof res === "string") {
        appendLines([{ text: res, tone: "plain" }]);
      } else if (Array.isArray(res)) {
        appendLines(res);
      } else if (res && typeof res === "object") {
        appendLines([res as TerminalLine]);
      }
      return;
    }

    if (raw === "clear") {
      handleClear();
      return;
    }
    appendLines([{ text: `${prompt()} ${raw}`, tone: "command" }]);
    if (raw === "help") {
      appendLines([
        {
          text: "\u001b[36mAvailable commands:\u001b[0m help, echo <text>, status, clear",
          tone: "plain",
        },
      ]);
    } else if (raw === "status") {
      appendLines([{ text: "\u001b[32mOK\u001b[0m · 0 warnings · 0 errors", tone: "plain" }]);
    } else if (raw.startsWith("echo ")) {
      appendLines([{ text: raw.slice(5), tone: "plain" }]);
    } else {
      appendLines([{ text: `echo: ${raw}`, tone: "info" }]);
    }
  };

  return View({
    get class() {
      return props.class ? `${ROOT_CLASS} ${props.class}` : ROOT_CLASS;
    },
    get style() {
      return props.style;
    },
    get ariaLabel() {
      return props.ariaLabel ?? props.title ?? "TerminalView";
    },
    get debugName() {
      return props.debugName ?? "TerminalView";
    },
    get children() {
      return [
        Show({
          get when() {
            return props.showHeader !== false;
          },
          get children() {
            return View({
              class: HEADER_CLASS,
              children: [
                Text({
                  class: HEADER_TITLE,
                  get children() {
                    return props.title ?? "Terminal";
                  },
                }),
                View({
                  class: CLEAR_BTN,
                  focusable: true,
                  onPress: handleClear,
                  children: Text({ class: CLEAR_TEXT, children: "Clear" }),
                }),
              ],
            });
          },
        }),
        View({
          class: OUTPUT_CLASS,
          get style() {
            return { minH: props.height ?? 160 };
          },
          get children() {
            return For({
              get each() {
                return visibleLines();
              },
              children: (line: TerminalLine) =>
                View({
                  class: LINE_ROW,
                  children: For({
                    each: parseAnsiSpans(line.text, line.tone ?? "plain"),
                    children: (span: TerminalSpan) =>
                      Text({
                        class:
                          span.bold === true ? SPAN_BOLD_CLASS[span.tone] : SPAN_CLASS[span.tone],
                        children: span.text,
                      }),
                  }),
                }),
            });
          },
        }),
        Show({
          get when() {
            return props.showInput !== false;
          },
          get children() {
            return View({
              class: INPUT_ROW,
              children: [
                Text({
                  class: PROMPT_TEXT,
                  get children() {
                    return prompt();
                  },
                }),
                TextField({
                  class: INPUT_FIELD,
                  get value() {
                    return input();
                  },
                  get placeholder() {
                    return props.placeholder ?? "Type a command...";
                  },
                  accessibilityLabel: "Terminal command input",
                  onChange: (v: string) => setInput(String(v)),
                  onKeyDown: (key: string) => {
                    if (key === "Enter" || key === "Return") {
                      submitCommand();
                      return;
                    }
                    const items = history();
                    if (items.length === 0) return;
                    if (key === "ArrowUp") {
                      const next =
                        historyCursor() < 0 ? items.length - 1 : Math.max(0, historyCursor() - 1);
                      setHistoryCursor(next);
                      setInput(items[next] ?? "");
                    } else if (key === "ArrowDown") {
                      if (historyCursor() < 0) return;
                      const next = historyCursor() + 1;
                      if (next >= items.length) {
                        setHistoryCursor(-1);
                        setInput("");
                      } else {
                        setHistoryCursor(next);
                        setInput(items[next] ?? "");
                      }
                    }
                  },
                }),
                View({
                  class: RUN_BTN,
                  focusable: true,
                  onPress: submitCommand,
                  children: Text({ class: RUN_TEXT, children: "Run" }),
                }),
              ],
            });
          },
        }),
      ];
    },
  });
}
