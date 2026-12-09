// Message content parts + adjacent grouping (Slice D).
// Inspired by assistant-ui Parts / GroupedParts — kit-native, Solid-friendly.
// Flat `MessageListItem.text` remains the legacy/copy/estimate surface; when
// `parts` is set it wins for rendering via `effectiveParts`.

export type MessagePartStatus = "streaming" | "done" | "running" | "complete" | "error";

export type MessageTextPart = {
  type: "text";
  id?: string | undefined;
  text: string;
  status?: "streaming" | "done" | undefined;
};

export type MessageReasoningPart = {
  type: "reasoning";
  id?: string | undefined;
  text: string;
  status?: "streaming" | "done" | undefined;
};

export type MessageToolCallPart = {
  type: "tool-call";
  toolCallId: string;
  name: string;
  args?: unknown | undefined;
  result?: unknown | undefined;
  status?: "running" | "complete" | "error" | undefined;
};

export type MessageDataPart = {
  type: "data";
  name: string;
  data: unknown;
};

export type MessageFilePart = {
  type: "file";
  id?: string | undefined;
  mimeType: string;
  name?: string | undefined;
  url?: string | undefined;
};

export type MessageImagePart = {
  type: "image";
  id?: string | undefined;
  url: string;
  alt?: string | undefined;
};

export type MessagePart =
  | MessageTextPart
  | MessageReasoningPart
  | MessageToolCallPart
  | MessageDataPart
  | MessageFilePart
  | MessageImagePart;

/** Leaf or group node from `groupAdjacentParts`. */
export type PartTreeNode =
  | { type: "group"; key: string; children: PartTreeNode[] }
  | { type: "part"; part: MessagePart; index: number };

export type MessagePartsSource = {
  text: string;
  parts?: readonly MessagePart[] | undefined;
  state?: "idle" | "streaming" | "failed" | undefined;
};

/**
 * Parts win when present (even empty array → no shim). Otherwise shim a single
 * text part from `item.text`, marking streaming from message state.
 */
export function effectiveParts(item: MessagePartsSource): MessagePart[] {
  if (item.parts !== undefined) {
    return item.parts.slice();
  }
  return [
    {
      type: "text",
      text: item.text,
      status: item.state === "streaming" ? "streaming" : "done",
    },
  ];
}

/** Concatenate text parts (primary body mirror for `item.text`). */
export function primaryTextFromParts(parts: readonly MessagePart[]): string {
  const chunks: string[] = [];
  for (const part of parts) {
    if (part.type === "text" && part.text.length > 0) chunks.push(part.text);
  }
  return chunks.join("\n\n");
}

/**
 * Map each part to a group-key path. Adjacent parts that share a prefix
 * coalesce. Keys must start with `"group-"` (invalid keys are dropped).
 * Return `null` / `[]` to leave a part ungrouped.
 */
export function groupAdjacentParts(
  parts: readonly MessagePart[],
  groupBy: (part: MessagePart, index: number) => readonly string[] | null | undefined,
): PartTreeNode[] {
  const roots: PartTreeNode[] = [];
  let prevPath: string[] = [];
  const stack: Extract<PartTreeNode, { type: "group" }>[] = [];

  const append = (node: PartTreeNode): void => {
    if (stack.length === 0) roots.push(node);
    else stack[stack.length - 1]!.children.push(node);
  };

  for (let i = 0; i < parts.length; i++) {
    const part = parts[i]!;
    const raw = groupBy(part, i) ?? [];
    const path: string[] = [];
    for (const key of raw) {
      if (typeof key === "string" && key.startsWith("group-")) path.push(key);
    }

    let common = 0;
    while (common < path.length && common < prevPath.length && path[common] === prevPath[common]) {
      common++;
    }
    stack.length = common;

    for (let p = common; p < path.length; p++) {
      const group: Extract<PartTreeNode, { type: "group" }> = {
        type: "group",
        key: path[p]!,
        children: [],
      };
      append(group);
      stack.push(group);
    }

    append({ type: "part", part, index: i });
    prevPath = path;
  }

  return roots;
}

/** Stable `part.type → path` helper (assistant-ui `groupPartByType` analog). */
export function groupPartByType(
  map: Partial<Record<MessagePart["type"], readonly string[]>>,
): (part: MessagePart, index: number) => readonly string[] | null {
  return (part) => map[part.type] ?? null;
}

/** Default chain-of-thought grouping: reasoning + tool-call under `group-cot`. */
export const DEFAULT_COT_GROUP_BY = groupPartByType({
  reasoning: ["group-cot", "group-reasoning"],
  "tool-call": ["group-cot", "group-tool"],
});
