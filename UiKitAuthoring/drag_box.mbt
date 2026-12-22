///|
/// A box the pointer is dragged in, for controls that take a value from where
/// it is (a colour plane, a hue bar). It measures itself through `layout`, and
/// its thumb keeps inside: fractions run from the thumb's middle at one edge
/// to its middle at the other.
priv struct DragBox {
  mut w : Double
  mut h : Double
  mut held : Bool
  thumb : Double
}

///|
fn DragBox::new(thumb : Double) -> DragBox {
  { w: 0.0, h: 0.0, held: false, thumb, }
}

///|
/// The numbers of a comma-separated event payload.
fn payload_numbers(raw : String) -> Array[Double] {
  let out : Array[Double] = []
  for part in raw.split(",") {
    out.push(@string.parse_double(part.trim()) catch { _ => return [] })
  }
  out
}

///|
fn DragBox::fraction(self : DragBox, at : Double, length : Double) -> Double {
  let run = length - self.thumb
  if run <= 0.0 {
    0.0
  } else {
    ((at - self.thumb / 2.0) / run).max(0.0).min(1.0)
  }
}

///|
/// Report where the pointer is, as fractions from the top left, on a press and
/// while it is held.
fn[Msg, R] DragBox::wire(
  self : DragBox,
  b : @Ui.ViewBuilder[Msg, R],
  on_at : (Double, Double) -> Unit,
) -> @Ui.ViewBuilder[Msg, R] {
  let at = fn(raw : String) {
    if payload_numbers(raw) is [x, y, ..] {
      on_at(self.fraction(x, self.w), self.fraction(y, self.h))
    }
  }
  b
  .on_ex("layout", fn(ev) {
    if payload_numbers(ev.value()) is [_, _, w, h, ..] {
      self.w = w
      self.h = h
    }
    None
  })
  .on_ex("pointerdown", fn(ev) {
    self.held = true
    at(ev.value())
    None
  })
  .on_ex("pointermove", fn(ev) {
    if self.held {
      at(ev.value())
    }
    None
  })
  .on_ex("pointerup", fn(ev) {
    if self.held {
      self.held = false
      at(ev.value())
    }
    None
  })
  .on_ex("pointercancel", fn(_) {
    self.held = false
    None
  })
}

///|
/// The thumb over a `DragBox`, at `x` / `y` of the way.
fn[Msg, R] DragBox::thumb_at(
  self : DragBox,
  x : () -> Double,
  y : () -> Double,
  thumb : @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  ignore(self)
  let space = fn(part : () -> Double) -> @Ui.ViewNode[Msg, R] {
    @Ui.ViewBuilder::make("ui:vstack")
    .dyn_attr("ui_prop:flex_grow", fn() { part().to_string() })
    .to_node()
  }
  @Ui.ViewBuilder::make("ui:vstack")
  .prop_str("class", "absolute inset-0 flex-col")
  .children([
    space(y),
    @Ui.ViewBuilder::make("ui:hstack")
    .prop_str("class", "w-full flex-row shrink-0")
    .children([space(x), thumb, space(fn() { 1.0 - x() })]),
    space(fn() { 1.0 - y() }),
  ])
}
