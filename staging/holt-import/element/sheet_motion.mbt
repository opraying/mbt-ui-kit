///|
/// How a sheet comes and goes: its
/// panel slides in from its edge as it opens and back out as it closes
/// at once under reduced motion. The motion is the sheet's behavior, not
/// a look: a spring on the panel's layer translate (`Element::spring_translate`
/// stepped by the host) and the backdrop's opacity animated in 280 ms
/// out in 200 ms (`Element::animate`), so color the backdrop with its
/// background. The overlay's presence keeps it mounted while it goes
/// (`motion_ms`).
/// Until the panel was laid out once its size is unknown: it waits a window
/// away and comes in from its own size once the layout reports it
/// (`on_layout`); later openings start at once from the size last laid out.

///|
/// How long a sheet's exit keeps it mounted (ms): the spring has covered
/// all but a point or two of the distance by then.
pub const SHEET_MOTION_MS : Double = 350.0

///|
/// How long the backdrop takes to fade in and out (ms).
pub const SHEET_IN_MS : Double = 280.0

///|
pub const SHEET_OUT_MS : Double = 200.0

///|
/// The panel motion of one sheet (`Sheet`, a `Select` on a touch screen).
pub struct SheetMotion {
  priv cx : Scope
  priv panel : Element
  priv backdrop : Element?
  priv side : () -> String
  /// The panel's size as last laid out.
  priv mut size : (Double, Double)?
  /// Opened before the panel's size was known: comes in once laid out.
  priv mut entering : Bool
  /// Going out (until it opens again).
  priv mut closing : Bool
  /// Speed to leave with (points per second along the side's axis, away
  /// from the window): a swipe's release.
  priv mut fling : Double
}

///|
/// The translate that puts a `w`×`h` panel out of sight past `side`.
pub fn sheet_away(side : String, w : Double, h : Double) -> (Double, Double) {
  match side {
    "top" => (0.0, -h)
    "left" => (-w, 0.0)
    "right" => (w, 0.0)
    _ => (0.0, h)
  }
}

///|
/// A motion of `panel` on `side` that follows `open` (tracked).
pub fn SheetMotion::new(
  cx : Scope,
  panel : Element,
  backdrop? : Element,
  side~ : () -> String,
  open~ : () -> Bool,
) -> SheetMotion {
  let m : SheetMotion = {
    cx,
    panel,
    backdrop,
    side,
    size: None,
    entering: false,
    closing: false,
    fling: 0.0,
  }
  let g = cx.graph
  let was = Ref(false)
  ignore(
    g.render_effect(() => {
      let now = open()
      if now == was.val {
        return
      }
      was.val = now
      g.untrack(() => if now { m.come_in() } else { m.go() })
    }),
  )
  ignore(panel.on_layout(f => m.laid_out(f.width, f.height)))
  m
}

///|
/// Opens: from where it is when it was going, else from out of sight.
fn SheetMotion::come_in(self : SheetMotion) -> Unit {
  let was_closing = self.closing
  self.closing = false
  self.fling = 0.0
  if self.cx.host.reduce_motion() {
    self.entering = false
    self.panel.set_translate(0.0, 0.0)
    self.fade(1.0, 0.0)
    return
  }
  if !was_closing {
    self.fade(0.0, 0.0)
  }
  self.fade(1.0, SHEET_IN_MS)
  if was_closing {
    self.panel.spring_translate(0.0, 0.0, 0.0, 0.0)
    return
  }
  match self.size {
    Some((w, h)) => {
      let (x, y) = sheet_away((self.side)(), w, h)
      self.panel.set_translate(x, y)
      self.panel.spring_translate(0.0, 0.0, 0.0, 0.0)
    }
    None => {
      // Out of sight until laid out: as far as the window.
      let (ww, wh) = self.cx.host.ambient.window.value
      let far = if ww > 0.0 && wh > 0.0 { (ww, wh) } else { (4096.0, 4096.0) }
      let (x, y) = sheet_away((self.side)(), far.0, far.1)
      self.panel.set_translate(x, y)
      self.entering = true
    }
  }
}

///|
/// Closes: slides out past its edge (with the swipe's speed, if any).
fn SheetMotion::go(self : SheetMotion) -> Unit {
  self.entering = false
  if self.cx.host.reduce_motion() {
    return
  }
  self.fade(0.0, -SHEET_OUT_MS)
  match self.size {
    Some((w, h)) => {
      let (x, y) = sheet_away((self.side)(), w, h)
      let (vx, vy) = match (self.side)() {
        "top" => (0.0, -self.fling)
        "left" => (-self.fling, 0.0)
        "right" => (self.fling, 0.0)
        _ => (0.0, self.fling)
      }
      self.closing = true
      self.panel.spring_translate(x, y, vx, vy)
    }
    None => ()
  }
  self.fling = 0.0
}

///|
/// The backdrop's opacity to `to`: at once (`ms` 0), eased out over `ms`,
/// or eased in over `-ms`.
fn SheetMotion::fade(self : SheetMotion, to : Double, ms : Double) -> Unit {
  match self.backdrop {
    None => ()
    Some(b) =>
      if ms == 0.0 {
        b.set_anim(Opacity, to)
      } else if ms > 0.0 {
        b.animate(Opacity, to, curve=AnimCurve::timing(ms))
      } else {
        b.animate(
          Opacity,
          to,
          curve=AnimCurve::timing(-ms, easing=@spec.ENUMS_EASING_EASE_IN),
        )
      }
  }
}

///|
/// The panel was laid out at `w`×`h`: an opening waiting for it comes in.
fn SheetMotion::laid_out(self : SheetMotion, w : Double, h : Double) -> Unit {
  if w <= 0.0 || h <= 0.0 {
    return
  }
  self.size = Some((w, h))
  if !self.entering {
    return
  }
  self.entering = false
  let (x, y) = sheet_away((self.side)(), w, h)
  self.panel.set_translate(x, y)
  self.panel.spring_translate(0.0, 0.0, 0.0, 0.0)
}

///|
/// The next close leaves at `speed` points per second (a swipe's release).
pub fn SheetMotion::fling(self : SheetMotion, speed : Double) -> Unit {
  self.fling = if speed > 0.0 { speed } else { 0.0 }
}

///|
/// It is moving on its own (coming in or going): a drag waits.
pub fn SheetMotion::moving(self : SheetMotion) -> Bool {
  self.panel.motion_springing()
}

///|
/// The panel's laid-out size, once known.
pub fn SheetMotion::size(self : SheetMotion) -> (Double, Double)? {
  self.size
}

///|
/// How long the presence waits for the motion (`Scope::overlay`'s
/// `motion_ms`): none under reduced motion or before it was laid out.
pub fn SheetMotion::exit_ms(self : SheetMotion) -> Double {
  if self.cx.host.reduce_motion() || self.size is None {
    0.0
  } else {
    SHEET_MOTION_MS
  }
}
