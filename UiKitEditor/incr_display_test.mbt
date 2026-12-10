///|
/// Integration tests for `holt/editor` `IncrDisplayIndex` over `holt/reactive/incr`.

///|
test "IncrDisplayIndex updates total rows in O(log L), lazily renders viewport, and recycles slots on close" {
  let g = @reactive.Graph::new()
  let base_slots = g.topology().slots().0
  let total_seen = Ref(0)
  let effect_runs = Ref(0)
  let (tab_owner, doc) = g.root(() => {
    let lines = Array::makei(512, i => "line-\{i}-hello")
    let doc = @editor.IncrDisplayIndex::new(
      g,
      lines,
      wrap_cols=20,
      chunk_size=32,
    )
    ignore(
      g.render_effect(() => {
        total_seen.val = doc.total_display_rows()
        effect_runs.val += 1
      }),
    )
    doc
  })
  assert_eq(total_seen.val, 512)
  assert_eq(effect_runs.val, 1)

  // Demand only first 16 lines (chunk 0): offscreen chunks 1..15 stay lazy!
  let vp = doc.visible_prefix(16)
  assert_eq(vp.length(), 16)
  assert_eq(vp[0].source_line, 0)
  assert_eq(vp[0].wrapped_rows, 1)

  // Edit line 400 to wrap into 3 display rows (50 chars / 20 cols = 3):
  // Only O(log(512/32)) tree path nodes recompute, and UI effect updates automatically!
  let evals_before = g.stats().evaluations
  doc.edit_line(400, "01234567890123456789012345678901234567890123456789")
  assert_eq(total_seen.val, 514)
  assert_eq(effect_runs.val, 2)
  assert_true(g.stats().evaluations - evals_before < 20L)

  // Edit line 400 to a different 50-char string (still 3 rows):
  // Early cutoff on `total_display_rows` -> UI effect does NOT rerun!
  doc.edit_line(400, "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
  assert_eq(total_seen.val, 514)
  assert_eq(effect_runs.val, 2)

  // Narrow wrap_cols to 10 -> total display rows recomputes reactively!
  doc.set_wrap_cols(10)
  assert_true(total_seen.val > 514)

  // Closing editor tab disposes owner and recycles 100% of reactive graph slots!
  tab_owner.dispose()
  assert_eq(g.topology().slots().0, base_slots)
}
