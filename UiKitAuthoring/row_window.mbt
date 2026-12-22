///|
/// Lines mounted beyond what is in view, and the step the window moves in.
const WINDOW_STEP : Int32 = 4

///|
/// Which lines of a long list, tree or table to mount: those in view and a few
/// around them. Tell it the lines in the render (`equal` or `lines`), read `range`
/// where the rows are made, and put empty boxes of `above` and `below` in place
/// of the rest. The scroll view's `scroll` event goes to `scrolled`, its `layout`
/// to `resized`.
pub struct RowWindow {
  /// Counts the moves that need other rows than those made last.
  priv rev : @Reactive.Signal[Int32]
  priv mut made : (Int32, Int32)
  priv mut tops : RowTops
  priv mut offset : Double
  priv mut viewport : Double
}

///|
priv enum RowTops {
  /// How many lines, and the height of each.
  Equal(Int32, Double)
  /// Where each line begins and, at the end, where the last one ends.
  Tops(Array[Double])
}

///|
/// `viewport` is the height of the scroll view until `resized` says better.
pub fn RowWindow::new(viewport~ : Double = 480.0) -> RowWindow {
  {
    rev: @Reactive.Graph::default_graph().signal(0),
    made: (0, 0),
    tops: Equal(0, 1.0),
    offset: 0.0,
    viewport,
  }
}

///|
/// `count` lines of one height.
pub fn RowWindow::equal(
  self : RowWindow,
  count : Int32,
  height : Double,
) -> Unit {
  self.tops = Equal(count, height.max(1.0))
}

///|
/// Lines of different heights.
pub fn RowWindow::lines(self : RowWindow, heights : ArrayView[Double]) -> Unit {
  let tops = [0.0]
  let mut y = 0.0
  for h in heights {
    y += h
    tops.push(y)
  }
  self.tops = Tops(tops)
}

///|
fn RowWindow::count(self : RowWindow) -> Int32 {
  match self.tops {
    Equal(n, _) => n
    Tops(tops) => tops.length() - 1
  }
}

///|
fn RowWindow::top(self : RowWindow, i : Int32) -> Double {
  match self.tops {
    Equal(_, h) => i.to_double() * h
    Tops(tops) => tops[i]
  }
}

///|
/// The last line that begins at or above `y`.
fn RowWindow::line_at(self : RowWindow, y : Double) -> Int32 {
  match self.tops {
    Equal(n, h) => (y / h).floor().to_int().max(0).min(n - 1)
    Tops(tops) => {
      let mut lo = 0
      let mut hi = tops.length() - 2
      while lo < hi {
        let mid = (lo + hi + 1) / 2
        if tops[mid] <= y {
          lo = mid
        } else {
          hi = mid - 1
        }
      }
      lo
    }
  }
}

///|
/// In steps, so that most scroll events change nothing.
fn RowWindow::wanted(self : RowWindow) -> (Int32, Int32) {
  let count = self.count()
  if count <= 0 {
    return (0, 0)
  }
  let y = self.offset.min((self.top(count) - self.viewport).max(0.0)).max(0.0)
  let first = self.line_at(y) / WINDOW_STEP * WINDOW_STEP
  let last = self.line_at(y + self.viewport) / WINDOW_STEP * WINDOW_STEP
  ((first - WINDOW_STEP).max(0), (last + 2 * WINDOW_STEP + 1).min(count))
}

///|
fn RowWindow::update(self : RowWindow) -> Unit {
  if self.wanted() != self.made {
    ignore(self.rev.set(self.rev.peek() + 1))
  }
}

///|
/// First and last (exclusive) line to mount; a view that reads it follows it.
pub fn RowWindow::range(self : RowWindow) -> (Int32, Int32) {
  ignore(self.rev.get())
  self.made = self.wanted()
  self.made
}

///|
/// The height of the lines before the mounted ones.
pub fn RowWindow::above(self : RowWindow) -> Double {
  self.top(self.made.0)
}

///|
/// The height of the lines after the mounted ones.
pub fn RowWindow::below(self : RowWindow) -> Double {
  self.top(self.count()) - self.top(self.made.1)
}

///|
/// The scroll view stands at `y`.
pub fn RowWindow::scrolled(self : RowWindow, y : Double) -> Unit {
  self.offset = y
  self.update()
}

///|
/// The scroll view is `height` high.
pub fn RowWindow::resized(self : RowWindow, height : Double) -> Unit {
  if height > 0.0 && height != self.viewport {
    self.viewport = height
    self.update()
  }
}

///|
/// Mount line `i`, to be brought into view with the row's `reveal` prop.
pub fn RowWindow::bring(self : RowWindow, i : Int32) -> Unit {
  let (first, last) = self.made
  if i >= 0 && i < self.count() && (i < first || i >= last) {
    self.scrolled((self.top(i) - self.viewport / 2.0).max(0.0))
  }
}

///|
/// How many lines of `height` Page Up and Page Down pass.
pub fn RowWindow::page(self : RowWindow, height : Double) -> Int32 {
  ((self.viewport / height.max(1.0)).to_int() - 1).max(1)
}
