// Line tokenizer for the code view and markdown code blocks.
//
// Per-line highlighting with light cross-line state (block comments / strings
// resume via the caller). Supports common fence languages beyond the original
// 38 JS keywords. Long lines no longer hard-truncate when `maxColumns` is
// Infinity / omitted by a horizontal scroller; the legacy default of 400
// remains for virtualized DevTools rows.

import type { CodeTone } from "./tool-classes.ts";

export interface CodeToken {
  text: string;
  tone: CodeTone;
}

const JS_KEYWORDS = new Set([
  "async",
  "await",
  "break",
  "case",
  "catch",
  "class",
  "const",
  "continue",
  "debugger",
  "default",
  "delete",
  "do",
  "else",
  "export",
  "extends",
  "finally",
  "for",
  "from",
  "function",
  "if",
  "import",
  "in",
  "instanceof",
  "interface",
  "let",
  "new",
  "of",
  "return",
  "static",
  "super",
  "switch",
  "this",
  "throw",
  "try",
  "type",
  "typeof",
  "var",
  "void",
  "while",
  "with",
  "yield",
  "as",
  "enum",
  "implements",
  "readonly",
]);

const RUST_KEYWORDS = new Set([
  "as",
  "async",
  "await",
  "break",
  "const",
  "continue",
  "crate",
  "dyn",
  "else",
  "enum",
  "extern",
  "false",
  "fn",
  "for",
  "if",
  "impl",
  "in",
  "let",
  "loop",
  "match",
  "mod",
  "move",
  "mut",
  "pub",
  "ref",
  "return",
  "self",
  "Self",
  "static",
  "struct",
  "super",
  "trait",
  "true",
  "type",
  "unsafe",
  "use",
  "where",
  "while",
]);

const PYTHON_KEYWORDS = new Set([
  "and",
  "as",
  "assert",
  "async",
  "await",
  "break",
  "class",
  "continue",
  "def",
  "del",
  "elif",
  "else",
  "except",
  "False",
  "finally",
  "for",
  "from",
  "global",
  "if",
  "import",
  "in",
  "is",
  "lambda",
  "None",
  "nonlocal",
  "not",
  "or",
  "pass",
  "raise",
  "return",
  "True",
  "try",
  "while",
  "with",
  "yield",
]);

const GO_KEYWORDS = new Set([
  "break",
  "case",
  "chan",
  "const",
  "continue",
  "default",
  "defer",
  "else",
  "fallthrough",
  "for",
  "func",
  "go",
  "goto",
  "if",
  "import",
  "interface",
  "map",
  "package",
  "range",
  "return",
  "select",
  "struct",
  "switch",
  "type",
  "var",
]);

const SHELL_KEYWORDS = new Set([
  "if",
  "then",
  "else",
  "elif",
  "fi",
  "for",
  "while",
  "do",
  "done",
  "case",
  "esac",
  "function",
  "select",
  "until",
  "in",
  "time",
  "coproc",
]);

const LITERALS = new Set([
  "true",
  "false",
  "null",
  "undefined",
  "NaN",
  "Infinity",
  "None",
  "True",
  "False",
]);

type LangFamily = "js" | "rust" | "python" | "go" | "shell" | "json" | "plain";

function familyOf(language: string | undefined): LangFamily {
  const l = (language ?? "js").trim().toLowerCase();
  if (
    l === "" ||
    l === "js" ||
    l === "jsx" ||
    l === "ts" ||
    l === "tsx" ||
    l === "javascript" ||
    l === "typescript" ||
    l === "mjs" ||
    l === "cjs"
  ) {
    return "js";
  }
  if (l === "rs" || l === "rust") return "rust";
  if (l === "py" || l === "python") return "python";
  if (l === "go" || l === "golang") return "go";
  if (l === "sh" || l === "bash" || l === "zsh" || l === "shell" || l === "shellscript") {
    return "shell";
  }
  if (l === "json" || l === "jsonc" || l === "json5") return "json";
  if (l === "plain" || l === "text" || l === "txt" || l === "plaintext") return "plain";
  return "js";
}

function keywordsFor(family: LangFamily): Set<string> {
  switch (family) {
    case "rust":
      return RUST_KEYWORDS;
    case "python":
      return PYTHON_KEYWORDS;
    case "go":
      return GO_KEYWORDS;
    case "shell":
      return SHELL_KEYWORDS;
    case "json":
    case "plain":
      return new Set();
    default:
      return JS_KEYWORDS;
  }
}

function lineCommentFor(family: LangFamily): string | undefined {
  switch (family) {
    case "python":
    case "shell":
      return "#";
    case "json":
    case "plain":
      return undefined;
    default:
      return "//";
  }
}

/** Split source text into lines (\n, \r\n, \r). */
export function splitLines(text: string): string[] {
  if (text.length === 0) return [];
  return text.split(/\r\n|\r|\n/);
}

/**
 * Tokens for one line. Long lines stop at `maxColumns` with a `…` token when
 * finite; pass `Infinity` (markdown horizontal scroll) to keep the full line.
 * Whitespace rides on the following token so no text node is blank.
 */
export function tokenizeLine(
  line: string,
  maxColumns: number = 400,
  language: string = "js",
): CodeToken[] {
  const family = familyOf(language);
  if (family === "plain") {
    const clipped = Number.isFinite(maxColumns) && line.length > maxColumns;
    const src = clipped ? line.slice(0, maxColumns) : line;
    const tokens: CodeToken[] = src.length > 0 ? [{ text: src, tone: "plain" }] : [];
    if (clipped) tokens.push({ text: "…", tone: "muted" });
    return tokens;
  }

  const clipped = Number.isFinite(maxColumns) && line.length > maxColumns;
  const src = clipped ? line.slice(0, maxColumns as number) : line;
  const tokens: CodeToken[] = [];
  let pending = "";
  const push = (text: string, tone: CodeToken["tone"]): void => {
    const full = pending + text;
    pending = "";
    const last = tokens[tokens.length - 1];
    if (last && last.tone === tone) last.text += full;
    else tokens.push({ text: full, tone });
  };
  const trimmed = src.trimStart();
  if (
    family !== "python" &&
    family !== "shell" &&
    (trimmed.startsWith("*") || trimmed.startsWith("/*"))
  ) {
    if (src.length > 0) push(src, "muted");
    if (clipped) push("…", "muted");
    return tokens;
  }
  const keywords = keywordsFor(family);
  const lineComment = lineCommentFor(family);
  let i = 0;
  while (i < src.length) {
    const ch = src[i]!;
    if (ch === " " || ch === "\t") {
      let j = i;
      while (j < src.length && (src[j] === " " || src[j] === "\t")) j++;
      pending += src.slice(i, j).replace(/\t/g, "  ");
      i = j;
      continue;
    }
    if (lineComment && src.startsWith(lineComment, i)) {
      push(src.slice(i), "muted");
      i = src.length;
      break;
    }
    if (family !== "python" && family !== "shell" && ch === "/" && src[i + 1] === "*") {
      const close = src.indexOf("*/", i + 2);
      const end = close < 0 ? src.length : close + 2;
      push(src.slice(i, end), "muted");
      i = end;
      continue;
    }
    if (ch === '"' || ch === "'" || (family !== "json" && ch === "`")) {
      let j = i + 1;
      while (j < src.length && src[j] !== ch) j += src[j] === "\\" ? 2 : 1;
      const end = Math.min(src.length, j + 1);
      push(src.slice(i, end), "string");
      i = end;
      continue;
    }
    if (/[0-9]/.test(ch) || (ch === "." && /[0-9]/.test(src[i + 1] ?? ""))) {
      const match =
        /^(?:0[xXbBoO][0-9a-fA-F_]+|[0-9][0-9_]*(?:\.[0-9_]*)?(?:[eE][+-]?[0-9]+)?n?|\.[0-9]+)/.exec(
          src.slice(i),
        );
      const text = match ? match[0] : ch;
      push(text, "number");
      i += text.length;
      continue;
    }
    if (family === "shell" && ch === "$") {
      const match = /^\$[A-Za-z_][A-Za-z0-9_]*/.exec(src.slice(i));
      if (match) {
        push(match[0], "attr");
        i += match[0].length;
        continue;
      }
    }
    if (/[A-Za-z_$#]/.test(ch)) {
      const match = /^[A-Za-z_$][A-Za-z0-9_$]*/.exec(src.slice(i));
      if (!match) {
        push(ch, "plain");
        i += 1;
        continue;
      }
      const word = match[0];
      const next = src.slice(i + word.length).trimStart()[0];
      const tone: CodeToken["tone"] = keywords.has(word)
        ? "literal"
        : LITERALS.has(word)
          ? "literal"
          : next === "("
            ? "key"
            : next === ":" && tokens.length > 0 && /[{,]\s*$/.test(tokens[tokens.length - 1]!.text)
              ? "attr"
              : /^[A-Z]/.test(word)
                ? "tag"
                : "plain";
      push(word, tone);
      i += word.length;
      continue;
    }
    push(ch, "plain");
    i += 1;
  }
  pending = "";
  if (clipped) push("…", "muted");
  return tokens;
}

/** Digits needed for the largest line number (gutter width). */
export function gutterDigits(lineCount: number): number {
  return Math.max(2, String(Math.max(1, lineCount)).length);
}
