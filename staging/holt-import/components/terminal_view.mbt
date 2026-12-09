///|
/// Styled `terminal_view` (`holt/components`) with ANSI semantic color output
/// buffer (`Info` / `Success` / `Warn` / `Error` / `Dim`), interactive prompt
/// command input & echo, and clear button. Adapts to `Default` / `Shadcn` /
/// `8-bit` design systems via `part_class` and semantic tokens, with all
/// internal signals owned inside `@view.scoped`.

///|
#derive(Eq, Debug)
pub(all) enum TerminalTone {
  Info
  Success
  Warn
  Error
  Dim
}

///|
#derive(Eq, Debug)
pub(all) struct TerminalLine {
  text : String
  tone : TerminalTone
}

///|
pub fn TerminalLine::new(
  text : String,
  tone~ : TerminalTone = Info,
) -> TerminalLine {
  { text, tone, }
}

///|
/// Strip basic ANSI SGR escape sequences (`\u001b[...m`) and infer a semantic
/// `TerminalTone` from common color codes (`32`/`92` -> `Success`,
/// `33`/`93` -> `Warn`, `31`/`91` -> `Error`, `2`/`90` -> `Dim`,
/// `34`/`36`/`94`/`96` -> `Info`).
pub fn parse_ansi_terminal_line(
  raw : String,
  default_tone~ : TerminalTone = Info,
) -> TerminalLine {
  let chars = raw.to_array()
  let n = chars.length()
  let sb = StringBuilder()
  let mut tone = default_tone
  let mut i = 0
  while i < n {
    let ch = chars[i]
    if ch.to_int() == 27 && i + 1 < n && chars[i + 1] == '[' {
      let mut j = i + 2
      let code_sb = StringBuilder()
      while j < n && chars[j] != 'm' {
        code_sb.write_char(chars[j])
        j += 1
      }
      if j < n && chars[j] == 'm' {
        let code = code_sb.to_string()
        if code == "31" || code == "91" || code == "1;31" {
          tone = Error
        } else if code == "32" || code == "92" || code == "1;32" {
          tone = Success
        } else if code == "33" || code == "93" || code == "1;33" {
          tone = Warn
        } else if code == "2" || code == "90" {
          tone = Dim
        } else if code == "34" || code == "36" || code == "94" || code == "96" {
          tone = Info
        }
        i = j + 1
        continue
      }
    }
    sb.write_char(ch)
    i += 1
  }
  { text: sb.to_string(), tone, }
}

///|
/// Append a line to a terminal output buffer while enforcing a `max_lines` cap.
pub fn append_terminal_line(
  lines : Array[TerminalLine],
  line : TerminalLine,
  max_lines~ : Int32 = 200,
) -> Array[TerminalLine] {
  let cap = if max_lines < 1 { 1 } else { max_lines }
  let next = lines.copy()
  next.push(line)
  while next.length() > cap {
    ignore(next.remove(0))
  }
  next
}

///|
fn terminal_tone_class(tone : TerminalTone) -> String {
  match tone {
    Info => "text-[12] font-mono text-info"
    Success => "text-[12] font-mono text-success"
    Warn => "text-[12] font-mono text-warning"
    Error => "text-[12] font-mono text-danger"
    Dim => "text-[12] font-mono text-muted"
  }
}

///|
fn terminal_tone_prefix(tone : TerminalTone) -> String {
  match tone {
    Info => "INFO"
    Success => "OK  "
    Warn => "WARN"
    Error => "ERR "
    Dim => "DIM "
  }
}

///|
/// Styled TerminalView with ANSI semantic color buffer (`info`/`success`/`warn`
/// /`error`/`dim`), interactive prompt command input & echo, and clear button.
pub fn terminal_view(
  lines : @view.Signal[Array[TerminalLine]],
  title~ : String = "Terminal",
  prompt~ : String = "$",
  placeholder~ : String = "Enter command...",
  max_lines~ : Int32 = 200,
  on_command~ : ((String) -> Unit)? = None,
  on_clear~ : (() -> Unit)? = None,
  id~ : String = "kit-terminal-view",
) -> @view.ViewNode {
  @view.scoped(tag="terminal_view:" + id, fn() {
    let draft : @view.Signal[String] = @view.create_signal("")

    let clear_buffer = fn() {
      lines.set([])
      match on_clear {
        Some(cb) => cb()
        None => ()
      }
    }

    let run_command = fn(raw_cmd : String) {
      let cmd = raw_cmd.trim().to_owned()
      if cmd == "" {
        return
      }
      draft.set("")
      if cmd == "clear" {
        clear_buffer()
        return
      }
      lines.update(fn(prev) {
        append_terminal_line(
          prev,
          TerminalLine::new("\{prompt} \{cmd}", tone=Info),
          max_lines~,
        )
      })
      match on_command {
        Some(cb) => cb(cmd)
        None =>
          lines.update(fn(prev) {
            append_terminal_line(
              prev,
              TerminalLine::new("echo: \{cmd}", tone=Dim),
              max_lines~,
            )
          })
      }
    }

    let header = @view.row(
      class="w-full items-center justify-between gap-2 pb-1.5 border-b border-line",
      children=[
        @view.row(class="items-center gap-2", children=[
          @view.text(title, class="text-[12] font-mono font-bold text-label"),
          @view.text_dyn(
            fn() { "\{lines.get().length()} lines" },
            id=id + "-count",
            class="text-[11px] font-mono text-muted",
          ),
        ]),
        kit_button(
          "Clear",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() { clear_buffer() }),
          id=id + "-clear",
        ),
      ],
    )

    let output_area = @view.dyn_view(
      fn() {
        let buf = lines.get()
        if buf.length() == 0 {
          return @view.row(
            id=id + "-empty",
            class="w-full py-3 px-2 rounded-(--radius-control) bg-canvas border border-line",
            children=[
              @view.text(
                "Buffer cleared. Enter a command below.",
                class="text-[12] font-mono text-muted",
              ),
            ],
          )
        }
        let rows : Array[@view.ViewNode] = []
        for i in 0..<buf.length() {
          let line = buf[i]
          rows.push(
            @view.row(id="\{id}-line-\{i}", class="w-full items-start gap-2", children=[
              @view.text(
                terminal_tone_prefix(line.tone),
                class="text-[10px] font-mono font-bold text-muted shrink-0",
              ),
              @view.text(
                line.text,
                class=terminal_tone_class(line.tone) + " flex-1 min-w-0",
              ),
            ]),
          )
        }
        @view.column(
          id=id + "-buffer",
          class="w-full p-2.5 gap-1 rounded-(--radius-control) bg-canvas border border-line",
          children=rows,
        )
      },
      tag=id + "-buffer-slot",
    )

    let prompt_row = @view.row(class="w-full items-center gap-2 pt-1", children=[
      @view.text(
        prompt,
        class="text-[12] font-mono font-bold text-info shrink-0",
      ),
      @view.input(
        value="",
        placeholder~,
        class=part_class(
          "input.root",
          extra="flex-1 min-w-0 font-mono text-[12]",
        ),
        on_input=Some(fn(v) { draft.set(v) }),
        on_submit=Some(fn(v) { run_command(v) }),
        id=id + "-input",
      ).dyn_str_prop("value", fn() { draft.get() }),
      kit_button(
        "Run",
        size=Sm,
        variant=Primary,
        on_click=Some(fn() { run_command(draft.peek()) }),
        id=id + "-run",
      ),
    ])

    @view.column(id~, class=part_class("card.root", extra="w-full p-3 gap-2"), children=[
      header, output_area, prompt_row,
    ])
  })
}
