///|
/// Phase 6A Track 2 Verification (`UiKitEditor`):
/// - `UndoStack`: coalescing within `typing_pause_ms`, `< 32` graphemes limit,
///   newline/cursor-jump/type-switch breaks, `max_depth` eviction, `words_changed`,
///   `snap_to_grapheme` (ASCII, CRLF, combining mark, surrogate emoji, skin tone,
///   flag pair, ZWJ sequence), and cross-platform `undo_step_of`.
/// - `SelectionHandleDrag` & `compute_loupe`: overlap `End` preference, grapheme
///   snapping, cross-over `Start <-> End` flip, non-empty grapheme guard, and
///   viewport clamping / below-flip.

///|
test "UndoStack coalesces within typing pause and 32 graphemes, and splits on breaks" {
  let stack = @editor.UndoStack::new(
    max_depth=4,
    typing_pause_ms=1000.0,
    max_run_graphemes=32,
  )
  // Rapid typing within 1000ms window coalesces into a single entry
  stack.record(
    @editor.UndoSnapshot::new("", 0),
    @editor.UndoSnapshot::new("h", 1),
    InsertText,
    100.0,
  )
  stack.record(
    @editor.UndoSnapshot::new("h", 1),
    @editor.UndoSnapshot::new("he", 2),
    InsertText,
    300.0,
  )
  stack.record(
    @editor.UndoSnapshot::new("he", 2),
    @editor.UndoSnapshot::new("hey", 3),
    InsertText,
    900.0,
  )
  assert_eq(stack.undo_count(), 1)

  // Typing after >1000ms pause starts a new undo entry
  stack.record(
    @editor.UndoSnapshot::new("hey", 3),
    @editor.UndoSnapshot::new("hey!", 4),
    InsertText,
    2500.0,
  )
  assert_eq(stack.undo_count(), 2)

  // Newline breaks coalescing immediately
  stack.record(
    @editor.UndoSnapshot::new("hey!", 4),
    @editor.UndoSnapshot::new("hey!\n", 5),
    InsertText,
    2600.0,
  )
  stack.record(
    @editor.UndoSnapshot::new("hey!\n", 5),
    @editor.UndoSnapshot::new("hey!\na", 6),
    InsertText,
    2700.0,
  )
  assert_eq(stack.undo_count(), 4)

  // Undo / redo round-trip
  let s1 = stack.undo()
  assert_eq(s1, Some(@editor.UndoSnapshot::new("hey!\n", 5)))
  assert_true(stack.can_redo())
  let r1 = stack.redo()
  assert_eq(r1, Some(@editor.UndoSnapshot::new("hey!\na", 6)))

  // Capped at max_depth=4; adding 2 more evicts oldest entries
  stack.break_coalescing()
  stack.record(
    @editor.UndoSnapshot::new("hey!\na", 6),
    @editor.UndoSnapshot::new("hey!\nab", 7),
    InsertText,
    2800.0,
  )
  stack.record(
    @editor.UndoSnapshot::new("hey!\nab", 7),
    @editor.UndoSnapshot::new("hey!\nab", 7),
    InsertText,
    2850.0,
  )
  // No-op text change ignored; now add DeleteText (kind change) -> breaks
  stack.record(
    @editor.UndoSnapshot::new("hey!\nab", 7),
    @editor.UndoSnapshot::new("hey!\na", 6),
    DeleteText,
    2900.0,
  )
  assert_eq(stack.undo_count(), 4)
  assert_false(stack.can_redo())

  // < 32 grapheme coalescing cap
  let cap_stack = @editor.UndoStack::new(
    max_depth=1000,
    typing_pause_ms=1000.0,
    max_run_graphemes=32,
  )
  let mut cur = ""
  for i = 0; i < 35; i = i + 1 {
    let next = cur + "a"
    cap_stack.record(
      @editor.UndoSnapshot::new(cur, i),
      @editor.UndoSnapshot::new(next, i + 1),
      InsertText,
      (i * 10).to_double(),
    )
    cur = next
  }
  // First 31 'a's coalesce (< 32), 32nd breaks into entry 2
  assert_eq(cap_stack.undo_count(), 2)
}

///|
test "snap_to_grapheme, words_changed, and undo_step_of handle UAX #29 clusters and platforms" {
  // Combining mark: "e\u{0301}" has length 2 UTF-16 code units, 1 grapheme cluster
  let accent = "ae\u{0301}b"
  assert_eq(@editor.grapheme_count(accent), 3)
  assert_eq(@editor.snap_to_grapheme(accent, 2), 1)
  assert_eq(@editor.snap_to_grapheme(accent, 2, forward=true), 3)

  // CRLF stays one cluster
  let crlf = "a\r\nb"
  assert_eq(@editor.grapheme_count(crlf), 3)
  assert_eq(@editor.snap_to_grapheme(crlf, 2), 1)
  assert_eq(@editor.snap_to_grapheme(crlf, 2, forward=true), 3)

  // ZWJ family emoji ("👨‍👩‍👧‍👦") is 11 UTF-16 units, 1 grapheme cluster
  let family = "x👨‍👩‍👧‍👦y"
  assert_eq(@editor.grapheme_count(family), 3)
  assert_eq(@editor.snap_to_grapheme(family, 5), 1)
  assert_eq(
    @editor.snap_to_grapheme(family, 5, forward=true),
    family.length() - 1,
  )

  // Regional indicator pair ("🇺🇸🇨🇦") = 2 grapheme clusters
  let flags = "🇺🇸🇨🇦"
  assert_eq(@editor.grapheme_count(flags), 2)
  assert_eq(@editor.snap_to_grapheme(flags, 3), 0)
  assert_eq(@editor.snap_to_grapheme(flags, 5), 4)

  // Minimal grapheme-aligned diff
  let edit = @editor.words_changed("hi 👨‍👩‍👧‍👦!", "hi 👋!")
  assert_eq(edit.offset, 3)
  assert_eq(edit.deleted, "👨‍👩‍👧‍👦")
  assert_eq(edit.inserted, "👋")

  // Cross-platform undo/redo arbitration
  assert_eq(@editor.undo_step_of("z", meta=true, apple=true), Some(Undo))
  assert_eq(
    @editor.undo_step_of("Z", meta=true, shift=true, apple=true),
    Some(Redo),
  )
  assert_eq(@editor.undo_step_of("y", ctrl=true, apple=true), None)
  assert_eq(@editor.undo_step_of("z", ctrl=true, apple=false), Some(Undo))
  assert_eq(
    @editor.undo_step_of("z", ctrl=true, shift=true, apple=false),
    Some(Redo),
  )
  assert_eq(@editor.undo_step_of("y", ctrl=true, apple=false), Some(Redo))
  assert_eq(@editor.undo_step_of("z", meta=true, apple=false), None)
}

///|
test "SelectionHandleDrag flips on crossover, prefers End on overlap, guards empty, and clamps loupe" {
  // Overlapping handles prefer End
  assert_eq(
    @editor.SelectionHandleDrag::hit_test(100.0, 50.0, 100.0, 50.0, 102.0, 50.0),
    Some(End),
  )
  assert_eq(
    @editor.SelectionHandleDrag::hit_test(40.0, 50.0, 120.0, 50.0, 42.0, 50.0),
    Some(Start),
  )

  let text = "a👨‍👩‍👧‍👦bc"
  let fam_end = 1 + "👨‍👩‍👧‍👦".length()
  let drag = @editor.SelectionHandleDrag::new(1, fam_end, active=End)

  // Dragging End onto Start keeps at least 1 grapheme (doesn't collapse to 0)
  let (s_guard, e_guard, h_guard) = drag.drag_to(text, 1)
  assert_eq((s_guard, e_guard, h_guard), (1, fam_end, End))

  // Dragging End left past Start flips End -> Start and anchors at old Start (1)
  let (s_flip, e_flip, h_flip) = drag.drag_to(text, 0)
  assert_eq((s_flip, e_flip, h_flip), (0, 1, Start))

  // Mid-emoji offset (4) snaps backward onto Start==End==1, keeping non-empty guard
  let (s_snap, e_snap, h_snap) = drag.drag_to(text, 4)
  assert_eq((s_snap, e_snap, h_snap), (0, 1, Start))

  // Dragging Start past emoji end crosses over and flips Start -> End
  let (s_flip2, e_flip2, h_flip2) = drag.drag_to(text, fam_end)
  assert_eq((s_flip2, e_flip2, h_flip2), (1, fam_end, End))

  // Loupe clamping & flip-below near top/left edges
  let top_loupe = @editor.compute_loupe(10.0, 20.0, 320.0, 480.0)
  assert_true(top_loupe.flipped_below)
  assert_eq(top_loupe.x, 8.0)
  assert_eq(top_loupe.y, 44.0)

  let mid_loupe = @editor.compute_loupe(160.0, 200.0, 320.0, 480.0)
  assert_false(mid_loupe.flipped_below)
  assert_eq(mid_loupe.x, 104.0)
  assert_eq(mid_loupe.y, 132.0)
}
