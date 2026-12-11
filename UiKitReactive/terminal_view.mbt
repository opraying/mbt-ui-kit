///|
/// Styled `terminal_view` (`holt/ui/components`) with ANSI semantic color output
/// buffer (`Info` / `Success` / `Warn` / `Error` / `Dim`), interactive prompt
/// command input & echo, and clear button backed by `@Reactive.Signal`.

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
    Info => "text-[12px] font-mono text-info"
    Success => "text-[12px] font-mono text-success"
    Warn => "text-[12px] font-mono text-warning"
    Error => "text-[12px] font-mono text-destructive"
    Dim => "text-[12px] font-mono text-muted-foreground"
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
pub fn[Msg, R] terminal_view(
  lines : @Reactive.Signal[Array[TerminalLine]],
  title~ : String = "Terminal",
  prompt~ : String = "$",
  placeholder~ : String = "Enter command...",
  max_lines~ : Int32 = 200,
  on_command~ : ((String) -> Unit)? = None,
  on_clear~ : (() -> Unit)? = None,
  id~ : String = "kit-terminal-view",
) -> @Ui.ViewNode[Msg, R] {
  reactive_scoped(key="terminal_view:" + id, fn() {
    let draft : @Reactive.Signal[String] = owned_signal("")

    let clear_buffer = fn() {
      ignore(lines.set([]))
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
      ignore(draft.set(""))
      if cmd == "clear" {
        clear_buffer()
        return
      }
      ignore(
        lines.set(
          append_terminal_line(
            lines.peek(),
            TerminalLine::new("\{prompt} \{cmd}", tone=Info),
            max_lines~,
          ),
        ),
      )
      match on_command {
        Some(cb) => cb(cmd)
        None =>
          ignore(
            lines.set(
              append_terminal_line(
                lines.peek(),
                TerminalLine::new("echo: \{cmd}", tone=Dim),
                max_lines~,
              ),
            ),
          )
      }
    }

    let header = comp_row(
      class="w-full items-center justify-between gap-2 pb-1.5 border-b border-border",
      children=[
        comp_row(class="items-center gap-2", children=[
          comp_text(
            title,
            class="text-[12px] font-mono font-bold text-foreground",
          ),
          comp_dyn_text(
            fn() { "\{lines.get().length()} lines" },
            id=id + "-count",
            class="text-[11px] font-mono text-muted-foreground",
          ),
        ]),
        styled_button(
          "Clear",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() { clear_buffer() }),
          id=id + "-clear",
        ),
      ],
    )

    let output_area = reactive_dyn(key=id + "-buffer-slot", fn() {
      let buf = lines.get()
      if buf.is_empty() {
        return comp_row(
          id=id + "-empty",
          class="w-full py-3 px-2 rounded-(--radius-control) bg-background border border-border",
          children=[
            comp_text(
              "Buffer cleared. Enter a command below.",
              class="text-[12px] font-mono text-muted-foreground",
            ),
          ],
        )
      }
      let rows : Array[@Ui.ViewNode[Msg, R]] = []
      for i in 0..<buf.length() {
        let line = buf[i]
        rows.push(
          comp_row(id="\{id}-line-\{i}", class="w-full items-start gap-2", children=[
            comp_text(
              terminal_tone_prefix(line.tone),
              class="text-[10px] font-mono font-bold text-muted-foreground shrink-0",
            ),
            comp_text(
              line.text,
              class=terminal_tone_class(line.tone) + " flex-1 min-w-0",
            ),
          ]),
        )
      }
      comp_col(
        id=id + "-buffer",
        class="w-full p-2.5 gap-1 rounded-(--radius-control) bg-background border border-border",
        children=rows,
      )
    })

    let prompt_row = comp_row(class="w-full items-center gap-2 pt-1", children=[
      comp_text(
        prompt,
        class="text-[12px] font-mono font-bold text-info shrink-0",
      ),
      comp_input(
        value="",
        placeholder~,
        class=part_class(
          "input.root",
          extra="flex-1 min-w-0 font-mono text-[12px]",
        ),
        on_input=Some(fn(v) { ignore(draft.set(v)) }),
        on_submit=Some(fn(v) { run_command(v) }),
        value_fn=Some(fn() { draft.get() }),
        id=id + "-input",
      ),
      styled_button(
        "Run",
        size=Sm,
        variant=Primary,
        on_click=Some(fn() { run_command(draft.peek()) }),
        id=id + "-run",
      ),
    ])

    comp_col(id~, class=part_class("card.root", extra="w-full p-3 gap-2"), children=[
      header, output_area, prompt_row,
    ])
  })
}
