///|
/// Animated rolling numeric counter (`number_roller`) built on Holt's unified
/// compositor-driven `transition-transform` spring motion (`native+js`, zero FFI).
///
/// Each decimal digit renders as a fixed-height clipped `0..9` vertical reel whose
/// `translate-y-[-Npx]` animates smoothly via `ease-spring-snappy` (or caller curve),
/// while prefix, suffix, sign, and thousands separators stay rock-solid.

///|
/// Format an integer value with optional thousands grouping, prefix, and suffix.
pub fn number_roller_format(
  value : Int32,
  prefix~ : String = "",
  suffix~ : String = "",
  grouping~ : Bool = true,
) -> String {
  let neg = value < 0
  let abs_str = if neg {
    (-value.to_int64()).to_string()
  } else {
    value.to_string()
  }
  let body = if !grouping || abs_str.length() <= 3 {
    abs_str
  } else {
    let buf = StringBuilder()
    let len = abs_str.length()
    let chars = abs_str.to_array()
    for i in 0..<len {
      if i > 0 && (len - i) % 3 == 0 {
        buf.write_char(',')
      }
      buf.write_char(chars[i])
    }
    buf.to_string()
  }
  let sign = if neg { "-" } else { "" }
  "\{prefix}\{sign}\{body}\{suffix}"
}

///|
/// Split a formatted numeric string into individual 1-character slots.
pub fn number_roller_slots(formatted : String) -> Array[String] {
  let out : Array[String] = []
  for ch in formatted {
    out.push(ch.to_string())
  }
  out
}

///|
/// Compute the vertical pixel offset (`-digit * slot_height`) for a decimal digit
/// character `'0'..'9'` inside a vertical 10-digit roller reel.
pub fn number_roller_digit_offset_y(
  digit_ch : Char,
  slot_height : Double,
) -> Double {
  if digit_ch >= '0' && digit_ch <= '9' {
    let d = (digit_ch.to_int() - '0'.to_int()).to_double()
    -(d * slot_height.max(1.0))
  } else {
    0.0
  }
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
fn number_roller_digit_reel(
  digit : Int32,
  slot_height : Double,
  slot_width : Double,
  font_size : Double,
  ease_cls : String,
  slot_id : String,
) -> @view.ViewNode {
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
  let digits : Array[@view.ViewNode] = []
  for idx in 0..<10 {
    digits.push(
      @view.view(
        class="w-[\{sw_i}] h-[\{sh_i}] items-center justify-center shrink-0",
        children=[
          @view.text(
            idx.to_string(),
            class="text-[\{fs_i}] font-mono font-bold text-label",
          ),
        ],
      ),
    )
  }
  @view.view(
    id=slot_id,
    class="w-[\{sw_i}] h-[\{sh_i}] overflow-hidden shrink-0",
    children=[
      @view.column(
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
/// Animated rolling numeric counter component (`holt/components`).
///
/// Digits roll vertically through a clipped `0..9` compositor spring reel when
/// `value` changes; unchanged digits stay anchored in place.
pub fn number_roller(
  value : @view.Signal[Int32],
  prefix~ : String = "",
  suffix~ : String = "",
  grouping~ : Bool = true,
  slot_height~ : Double = 28.0,
  font_size~ : Double = 22.0,
  ease_cls~ : String = "ease-spring-snappy",
  id~ : String = "kit-number-roller",
) -> @view.ViewNode {
  let sh_i = slot_height.round().to_int().max(12)
  let fs_i = font_size.round().to_int().max(10)
  let sw = (font_size * 0.66).max(10.0)
  @view.row(id~, class="items-center shrink-0", children=[
    @view.dyn_view(fn() {
      let formatted = number_roller_format(
        value.get(),
        prefix~,
        suffix~,
        grouping~,
      )
      let slots = number_roller_slots(formatted)
      let n = slots.length()
      let nodes : Array[@view.ViewNode] = []
      for i in 0..<n {
        let s = slots[i]
        // Key digit slots from the right (units, tens, hundreds...) so growing
        // from 99 -> 100 preserves the existing lower-place reels smoothly.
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
              ).key("d-\{place_from_right}"),
            )
          None =>
            nodes.push(
              @view.view(
                class="h-[\{sh_i}] items-center justify-center shrink-0",
                children=[
                  @view.text(
                    s,
                    class="text-[\{fs_i}] font-mono font-bold text-label",
                  ),
                ],
              ).key("s-\{i}-\{s}"),
            )
        }
      }
      @view.row(class="items-center shrink-0", children=nodes)
    }),
  ])
}
