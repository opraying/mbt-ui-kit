///|
/// Unit tests for `number_roller` formatting, slot splitting, and digit-reel offsets.

///|
test "number_roller_format handles grouping, negatives, prefix, and suffix" {
  assert_eq(@components.number_roller_format(0), "0")
  assert_eq(@components.number_roller_format(42), "42")
  assert_eq(@components.number_roller_format(1234567), "1,234,567")
  assert_eq(
    @components.number_roller_format(-9876, prefix="$", suffix=" USD"),
    "$-9,876 USD",
  )
  assert_eq(@components.number_roller_format(12345, grouping=false), "12345")
}

///|
test "number_roller_slots and number_roller_digit_offset_y compute exact reel offsets" {
  let slots = @components.number_roller_slots("$1,042")
  assert_eq(slots, ["$", "1", ",", "0", "4", "2"])
  assert_eq(@components.number_roller_digit_offset_y('0', 28.0), 0.0)
  assert_eq(@components.number_roller_digit_offset_y('5', 28.0), -140.0)
  assert_eq(@components.number_roller_digit_offset_y('9', 28.0), -252.0)
  assert_eq(@components.number_roller_digit_offset_y(',', 28.0), 0.0)
}

///|
test "number_roller mounts keyed digit reels and updates translate-y on value change" {
  let sig = @view.create_signal(128)
  let trace = CompTraceSink::new()
  let mounted = @view.mount_view_tree(trace.sink(), supports_classes=true, fn() {
    @components.number_roller(sig, prefix="$", id="demo-roller")
  })
  let mut saw_translate_224 = false
  trace.classes.each(fn(_, cls) {
    if cls.contains("-translate-y-[224px]") {
      saw_translate_224 = true
    }
  })
  assert_true(saw_translate_224)
  sig.set(129)
  let mut saw_translate_252 = false
  trace.classes.each(fn(_, cls) {
    if cls.contains("-translate-y-[252px]") {
      saw_translate_252 = true
    }
  })
  assert_true(saw_translate_252)
  ignore(mounted)
}
