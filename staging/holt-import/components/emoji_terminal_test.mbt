///|
/// Unit tests for `emoji_picker` and `terminal_view` (`holt/components`)
/// verifying pure helpers, reactive state transitions, and zero-leak disposal
/// across `native` and `js` targets.

///|
test "emoji_picker pure helpers: filter_emojis & push_recent_emoji" {
  let cat = @components.default_emoji_catalog()
  assert_true(cat.length() >= 32)

  let smileys = @components.filter_emojis(
    cat,
    @components.EmojiCategory::Smileys,
    "",
  )
  assert_true(smileys.length() >= 8)
  for item in smileys {
    assert_eq(item.category, @components.EmojiCategory::Smileys)
  }

  let gestures = @components.filter_emojis(
    cat,
    @components.EmojiCategory::Gestures,
    "",
  )
  assert_true(gestures.length() >= 8)

  // Cross-category keyword search (case-insensitive)
  let hits = @components.filter_emojis(
    cat,
    @components.EmojiCategory::Smileys,
    "SECURE",
  )
  assert_true(hits.length() >= 1)
  assert_eq(hits[0].name, "lock")

  let none_hits = @components.filter_emojis(
    cat,
    @components.EmojiCategory::Objects,
    "zzzz-no-match",
  )
  assert_eq(none_hits.length(), 0)

  // Recent deduplication + ordering + cap
  let r1 = @components.push_recent_emoji(
    ["👍", "🚀", "✨"],
    "🚀",
    limit=3,
  )
  assert_eq(r1, ["🚀", "👍", "✨"])
  let r2 = @components.push_recent_emoji(r1, "🔥", limit=3)
  assert_eq(r2, ["🔥", "🚀", "👍"])
}

///|
test "terminal_view pure helpers: parse_ansi_terminal_line & append_terminal_line" {
  let ok_line = @components.parse_ansi_terminal_line(
    "\u001b[32mbuild passed\u001b[0m",
  )
  assert_eq(ok_line.tone, @components.TerminalTone::Success)
  assert_eq(ok_line.text, "build passed")

  let err_line = @components.parse_ansi_terminal_line(
    "\u001b[31mfatal: failed\u001b[0m",
  )
  assert_eq(err_line.tone, @components.TerminalTone::Error)
  assert_eq(err_line.text, "fatal: failed")

  let warn_line = @components.parse_ansi_terminal_line(
    "\u001b[33mdeprecated\u001b[0m",
  )
  assert_eq(warn_line.tone, @components.TerminalTone::Warn)
  assert_eq(warn_line.text, "deprecated")

  let dim_line = @components.parse_ansi_terminal_line(
    "\u001b[90mtrace\u001b[0m",
  )
  assert_eq(dim_line.tone, @components.TerminalTone::Dim)
  assert_eq(dim_line.text, "trace")

  let mut buf : Array[@components.TerminalLine] = []
  for i in 0..<5 {
    buf = @components.append_terminal_line(
      buf,
      @components.TerminalLine::new(
        "line-\{i}",
        tone=@components.TerminalTone::Info,
      ),
      max_lines=3,
    )
  }
  assert_eq(buf.length(), 3)
  assert_eq(buf[0].text, "line-2")
  assert_eq(buf[2].text, "line-4")
}

///|
test "emoji_picker & terminal_view mount, react, and dispose with zero unowned signal leaks" {
  @view.reset_app_runtime()
  let trace = KitTraceSink::new()
  let picked : Ref[String] = { val: "", }
  let ran_cmd : Ref[String] = { val: "", }
  let cleared : Ref[Bool] = { val: false, }
  let selected_emoji = @view.create_signal("")
  let term_lines = @view.create_signal([
    @components.TerminalLine::new(
      "boot: ready",
      tone=@components.TerminalTone::Info,
    ),
    @components.TerminalLine::new(
      "tests: 12/12 passed",
      tone=@components.TerminalTone::Success,
    ),
    @components.TerminalLine::new(
      "cache: cold",
      tone=@components.TerminalTone::Warn,
    ),
    @components.TerminalLine::new(
      "stderr: sample",
      tone=@components.TerminalTone::Error,
    ),
    @components.TerminalLine::new(
      "pid: 4096",
      tone=@components.TerminalTone::Dim,
    ),
  ])

  let mounted = @view.mount_view_tree(trace.sink(), fn() {
    @view.column(children=[
      @components.emoji_picker(
        selected=Some(selected_emoji),
        on_select=Some(fn(g) { picked.val = g }),
        id="t-emoji",
      ),
      @components.terminal_view(
        term_lines,
        title="Holt Shell",
        on_command=Some(fn(c) { ran_cmd.val = c }),
        on_clear=Some(fn() { cleared.val = true }),
        id="t-term",
      ),
    ])
  })

  let contains_text = fn(s : String) -> Bool {
    let mut hit = false
    trace.texts.each(fn(_k, v) { if v == s { hit = true } })
    hit
  }

  assert_true(contains_text("Smileys"))
  assert_true(contains_text("Gestures"))
  assert_true(contains_text("Objects"))
  assert_true(contains_text("Symbols"))
  assert_true(contains_text("Recent"))
  assert_true(contains_text("Holt Shell"))
  assert_true(contains_text("5 lines"))
  assert_true(contains_text("boot: ready"))
  assert_true(contains_text("tests: 12/12 passed"))
  assert_true(contains_text("Clear"))
  assert_true(contains_text("Run"))

  // Reactive terminal buffer update
  term_lines.update(fn(prev) {
    @components.append_terminal_line(
      prev,
      @components.TerminalLine::new(
        "$ status",
        tone=@components.TerminalTone::Info,
      ),
    )
  })
  assert_true(contains_text("6 lines"))
  assert_true(contains_text("$ status"))

  // Clear buffer reactively
  term_lines.set([])
  assert_true(contains_text("0 lines"))
  assert_true(contains_text("Buffer cleared. Enter a command below."))

  mounted.unmount()
  let mut unowned_after_unmount = 0
  for info in @view.reactive_snapshot() {
    if !info.disposed && info.kind == Signal && info.owner < 0 {
      // Only the 2 test-owned signals (`selected_emoji`, `term_lines`) exist outside mount.
      unowned_after_unmount += 1
    }
  }
  assert_eq(unowned_after_unmount, 2)
  @view.reset_app_runtime()
}
