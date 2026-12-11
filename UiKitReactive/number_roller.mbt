///|
/// Animated rolling numeric counter (`number_roller`) built on Holt's unified
/// compositor-driven `transition-transform` spring motion (`native+js`, zero FFI).
///
/// Each decimal digit renders as a fixed-height clipped `0..9` vertical reel whose
/// `translate-y-[-Npx]` animates smoothly via `ease-spring-snappy` (or caller curve),
/// while prefix, suffix, sign, and thousands separators stay rock-solid.
pub using @UiKitBehaviors {
  number_roller_format,
  number_roller_slots,
  number_roller_digit_offset_y,
}

///|
fn is_ascii_digit_str(s : String) -> Int32? {
  if s.length() != 1 {
    return None
  }
  let ch = s.to_array()[0]
  if ch >= '0' && ch <= '9' {
    Some(ch.to_int() - '0'.to_int())
  } else {
    None
  }
}

///|
/// Render a single clipped `0..9` digit reel positioned at `digit` (`0..=9`).
fn[Msg, R] number_roller_digit_reel(
  digit : Int32,
  slot_height : Double,
  slot_width : Double,
  font_size : Double,
  ease_cls : String,
  slot_id : String,
  key~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let sh_i = slot_height.round().to_int().max(12)
  let sw_i = slot_width.round().to_int().max(8)
  let fs_i = font_size.round().to_int().max(10)
  let d = digit.max(0).min(9)
  let off = d * sh_i
  let translate_cls = if off == 0 {
    "translate-y-0"
  } else {
    "-translate-y-[\{off}px]"
  }
  let digits : Array[@Ui.ViewNode[Msg, R]] = []
  for idx in 0..<10 {
    digits.push(
      comp_box(
        class="w-[\{sw_i}] h-[\{sh_i}] items-center justify-center shrink-0",
        children=[
          comp_text(
            idx.to_string(),
            class="text-[\{fs_i}] font-mono font-bold text-foreground",
          ),
        ],
      ),
    )
  }
  comp_box(
    id=slot_id,
    key~,
    class="w-[\{sw_i}] h-[\{sh_i}] overflow-hidden shrink-0",
    children=[
      comp_col(
        class="w-[\{sw_i}] h-[\{sh_i * 10}] shrink-0 transition-transform " +
          ease_cls +
          " " +
          translate_cls,
        children=digits,
      ),
    ],
  )
}

///|
/// Animated rolling numeric counter component (`holt/ui/components`).
///
/// Digits roll vertically through a clipped `0..9` compositor spring reel when
/// `value` changes; unchanged digits stay anchored in place.
pub fn[Msg, R] number_roller(
  value : @Reactive.Signal[Int32],
  prefix~ : String = "",
  suffix~ : String = "",
  grouping~ : Bool = true,
  slot_height~ : Double = 28.0,
  font_size~ : Double = 22.0,
  ease_cls~ : String = "ease-spring-snappy",
  id~ : String = "kit-number-roller",
) -> @Ui.ViewNode[Msg, R] {
  let sh_i = slot_height.round().to_int().max(12)
  let fs_i = font_size.round().to_int().max(10)
  let sw = (font_size * 0.66).max(10.0)
  let body = reactive_dyn(key="roller-" + id, fn() {
    let formatted = number_roller_format(
      value.get(),
      prefix~,
      suffix~,
      grouping~,
    )
    let slots = number_roller_slots(formatted)
    let n = slots.length()
    let nodes : Array[@Ui.ViewNode[Msg, R]] = []
    for i in 0..<n {
      let s = slots[i]
      let place_from_right = n - 1 - i
      match is_ascii_digit_str(s) {
        Some(d) =>
          nodes.push(
            number_roller_digit_reel(
              d,
              slot_height,
              sw,
              font_size,
              ease_cls,
              "\{id}-d\{place_from_right}",
              key="d-\{place_from_right}",
            ),
          )
        None =>
          nodes.push(
            comp_box(
              key="s-\{i}-\{s}",
              class="h-[\{sh_i}] items-center justify-center shrink-0",
              children=[
                comp_text(
                  s,
                  class="text-[\{fs_i}] font-mono font-bold text-foreground",
                ),
              ],
            ),
          )
      }
    }
    comp_row(class="items-center shrink-0", children=nodes)
  })
  comp_row(id~, class="items-center shrink-0", children=[body])
}
