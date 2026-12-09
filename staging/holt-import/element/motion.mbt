///|
/// Animated part values. A part asks the host's
/// animator to move one of its props to a value (`Element::animate`
/// `TreeOp::Animate`): the host runs it on the same animation bridge a
/// guest's `animate` uses (`ui_bridge_animate`), from the value the prop
/// shows now, stepped every display frame with no component code running
/// reports the end back when asked (`Scope::animate`'s `on_end`
/// `ComponentSurface::anim_end`). `Element::set_anim` sets a prop at once.
/// `Element::animate_layout` makes the frames the next layout pass moves
/// around a part move to their places over a duration
/// (`TreeOp::AnimateLayout`), the rest of that pass changing at once: a
/// region whose height opens and shuts.
/// `Scope::animate` jumps under reduced motion, as `Scope::spring_translate`
/// does. The element's own `spring_translate` (one layer translate stepped
/// MoonBit) and these props are separate: a part uses one or the other
/// for its translate.

///|
/// A prop of a part the host animates.
#derive(Eq, Debug)
pub(all) enum AnimProp {
  /// 0 (transparent) to 1.
  Opacity
  /// Layer translate in points.
  TranslateX
  TranslateY
  /// Layer scale, 1 the laid-out size.
  Scale
  ScaleX
  ScaleY
  /// Layer rotation in degrees.
  Rotate
  /// The laid-out width / height in points (a layout prop: each step lays
  /// out again).
  Width
  Height
}

///|
/// The host prop id (`@core.PROP_*`) of `prop`.
pub fn AnimProp::prop_id(self : AnimProp) -> Int32 {
  match self {
    Opacity => @core.PROP_OPACITY
    TranslateX => @core.PROP_TRANSLATE_X
    TranslateY => @core.PROP_TRANSLATE_Y
    Scale => @core.PROP_SCALE
    ScaleX => @core.PROP_SCALE_X
    ScaleY => @core.PROP_SCALE_Y
    Rotate => @core.PROP_ROTATE
    Width => @core.PROP_WIDTH
    Height => @core.PROP_HEIGHT
  }
}

///|
/// How an animated prop moves to its value.
#derive(Eq, Debug)
pub(all) enum AnimCurve {
  /// A spring: `stiffness` / `damping` (0 keeps the host's preset, 170 / 26)
  /// from `velocity` in units per second (`None` keeps the prop's live
  /// rate, so a spring retargeted midway carries on smoothly).
  Spring(stiffness~ : Double, damping~ : Double, velocity~ : Double?)
  /// A tween over `duration_ms` after `delay_ms`; `easing` is the spec's
  /// `ENUMS_EASING_*` (linear, ease in, ease out, ease in-out, out-back).
  Timing(duration_ms~ : Double, easing~ : Int32, delay_ms~ : Double)
}

///|
/// A spring (the host's preset when `stiffness` / `damping` are 0).
pub fn AnimCurve::spring(
  stiffness~ : Double = 0.0,
  damping~ : Double = 0.0,
  velocity? : Double,
) -> AnimCurve {
  Spring(stiffness~, damping~, velocity~)
}

///|
/// A tween of `duration_ms`, eased out unless `easing` says otherwise.
pub fn AnimCurve::timing(
  duration_ms : Double,
  easing~ : Int32 = @spec.ENUMS_EASING_EASE_OUT,
  delay_ms~ : Double = 0.0,
) -> AnimCurve {
  Timing(duration_ms~, easing~, delay_ms~)
}

///|
/// What a part keeps for its animated props: values set before it was
/// mounted (sent at mount) and whether it is invisible.
priv struct AnimExt {
  pending : Map[Int32, Double]
  mut invisible : Bool
  mut clip : Bool
}

///|
fn Element::anim_ext(self : Element) -> AnimExt {
  match self.anim {
    Some(x) => x
    None => {
      let x : AnimExt = { pending: Map([]), invisible: false, clip: false, }
      self.anim = Some(x)
      x
    }
  }
}

///|
/// Animates `prop` of this part to `to` along `curve` on the host
/// (`TreeOp::Animate`); before mount it starts there. `token` names the
/// animation for its end (`Scope::animate` hands one out; `0`: none).
pub fn Element::animate(
  self : Element,
  prop : AnimProp,
  to : Double,
  curve~ : AnimCurve = AnimCurve::spring(),
  token~ : Int32 = 0,
) -> Unit {
  if self.id <= 0 || self.sink is None {
    self.anim_ext().pending.set(prop.prop_id(), to)
    return
  }
  self.send(Animate(id=self.id, prop=prop.prop_id(), to~, curve~, token~))
}

///|
/// Sets `prop` of this part to `value` at once (`TreeOp::SetAnimProp`),
/// ending a running animation of it unfinished.
pub fn Element::set_anim(
  self : Element,
  prop : AnimProp,
  value : Double,
) -> Unit {
  if self.id <= 0 || self.sink is None {
    self.anim_ext().pending.set(prop.prop_id(), value)
    return
  }
  self.send(SetAnimProp(id=self.id, prop=prop.prop_id(), value~))
}

///|
/// The frames the next layout pass moves around this part (its own and its
/// subtree's, its siblings', its ancestors' and their siblings') move to
/// their new places over `duration_ms`, critically damped unless `spring`
/// is off; the pass's other frames, and views made or removed in it
/// change at once. Ask in the
/// batch that changes the layout. Nothing before mount.
pub fn Element::animate_layout(
  self : Element,
  duration_ms~ : Double = REVEAL_MS,
  spring~ : Bool = true,
) -> Unit {
  if self.id > 0 {
    self.send(AnimateLayout(id=self.id, duration_ms~, spring~))
  }
}

///|
/// Out of sight, of the keyboard focus and of screen readers while `f`
/// holds, but still in the layout, unlike `hidden`.
pub fn Element::invisible(self : Element, f : () -> Bool) -> Element {
  let x = self.anim_ext()
  self.bind(() => {
    let on = f()
    if on != x.invisible {
      x.invisible = on
      self.send(SetInvisible(id=self.id, invisible=on))
    }
    self.writes += 1
  })
  self
}

///|
/// Clips the children to the part's bounds while `f` holds: a revealed region shows only what its springing
/// height fits.
pub fn Element::clips(self : Element, f : () -> Bool) -> Element {
  let x = self.anim_ext()
  self.bind(() => {
    let on = f()
    if on != x.clip {
      x.clip = on
      self.send(SetClip(id=self.id, clip=on))
    }
    self.writes += 1
  })
  self
}

///|
/// Whether the part is invisible (`invisible`).
pub fn Element::is_invisible(self : Element) -> Bool {
  match self.anim {
    Some(x) => x.invisible
    None => false
  }
}

///|
fn Element::mount_anim(self : Element) -> Unit {
  match self.anim {
    None => ()
    Some(x) => {
      for prop, value in x.pending {
        self.send(SetAnimProp(id=self.id, prop~, value~))
      }
      x.pending.clear()
      if x.invisible {
        self.send(SetInvisible(id=self.id, invisible=true))
      }
      if x.clip {
        self.send(SetClip(id=self.id, clip=true))
      }
    }
  }
}

///|
/// The part animations of one registry that wait for their end, by token.
pub struct AnimBook {
  priv ends : Map[Int32, (Bool) -> Unit]
  priv mut next : Int32
}

///|
pub fn AnimBook::new() -> AnimBook {
  { ends: Map([]), next: 0, }
}

///|
/// How many animations wait for their end.
pub fn AnimBook::waiting(self : AnimBook) -> Int32 {
  self.ends.length()
}

///|
/// Animates `prop` of `el` to `to` along `curve` (`Element::animate`), or,
/// under reduced motion or before `el` is mounted, sets it at once. `on_end`
/// runs once it ends (batched, untracked, under the owner current now, or
/// the instance root's in a listener): `true` when it reached `to`, `false`
/// when another animation or a set of the same prop replaced it or the part
/// went away; after the next flush when it jumped. What it emits is
/// delivered as routed events of the instance root.
pub fn Scope::animate(
  self : Scope,
  el : Element,
  prop : AnimProp,
  to : Double,
  curve~ : AnimCurve = AnimCurve::spring(),
  on_end? : (Bool) -> Unit,
) -> Unit {
  if self.host.reduce_motion() || el.id <= 0 {
    el.set_anim(prop, to)
    match on_end {
      Some(f) => ignore(self.after_flush(() => f(true)))
      None => ()
    }
    return
  }
  let token = match on_end {
    None => 0
    Some(f) => {
      let book = self.host.anims
      book.next += 1
      let token = book.next
      let g = self.graph
      let owner = self.timer_owner()
      book.ends.set(token, fin => {
        let body = () => g.batch(() => g.untrack(() => f(fin)))
        match owner {
          Some(o) => if o.is_live() { g.run_with_owner(o, body) }
          None => body()
        }
      })
      let forget = () => book.ends.remove(token)
      match owner {
        Some(o) if o.is_live() =>
          g.run_with_owner(o, () => g.on_cleanup(forget))
        _ => ()
      }
      token
    }
  }
  el.animate(prop, to, curve~, token~)
}

///|
/// The host ended part animation `token` (`TreeOp::Animate`): `finished`
/// when it reached its value. Runs its `on_end`; what that emits is queued
/// as routed events (`take_routed_events`). Whether one ran.
pub fn ComponentSurface::anim_end(
  self : ComponentSurface,
  token : Int32,
  finished : Bool,
) -> Bool {
  let book = self.registry.host.anims
  self.routed(() => {
    match book.ends.get(token) {
      None => 0
      Some(f) => {
        book.ends.remove(token)
        f(finished)
        1
      }
    }
  })
}

///|
/// How long a reveal takes: a critically damped
/// spring with a 180 ms response settles within a thousandth in it.
pub const REVEAL_MS : Double = 265.0

///|
/// Follows `open` for a region whose content comes and goes, revealed while
/// `reveal` holds and motion is not reduced:
/// each change of `open` animates the frames `region` moves in the batch
/// that makes it (`Element::animate_layout`), and the signal returned says
/// whether the content is still shown. It turns on with `open`, and off
/// with it, or `REVEAL_MS` after it when a reveal closes (the region's
/// height springs shut first). The region's clip (zero high while closed)
/// is the caller's.
pub fn Scope::follow_open(
  self : Scope,
  open : () -> Bool,
  reveal : () -> Bool,
  region : Element,
) -> () -> Bool {
  let g = self.graph
  let initial = g.untrack(() => open())
  let mounted = g.signal(initial)
  let shown : Ref[Bool] = { val: initial, }
  let generation : Ref[Int32] = { val: 0, }
  ignore(
    g.render_effect(() => {
      let now = open()
      g.untrack(() => {
        if shown.val == now {
          return
        }
        shown.val = now
        generation.val += 1
        let current = generation.val
        let animated = reveal() && !self.host.reduce_motion()
        if animated {
          region.animate_layout()
        }
        if now || !animated {
          ignore(mounted.set(now))
          return
        }
        // Out once the region has closed: the host runs the reveal and
        // reports no end, so its time is the end.
        ignore(
          self.set_timeout(REVEAL_MS, () => {
            if generation.val == current {
              ignore(mounted.set(false))
            }
          }),
        )
      })
    }),
  )
  () => mounted.get()
}
