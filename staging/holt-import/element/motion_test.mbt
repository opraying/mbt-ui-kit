///|
enum MotionProbe {
  MotionProbe
}

///|
fn MotionProbe::new() -> MotionProbe {
  MotionProbe
}

///|
pub impl @element.Component for MotionProbe with fn spec() -> @element.ComponentSpec {
  { name: "test::MotionProbe", js_name: "MotionProbe", props: [], events: [], }
}

///|
pub impl @element.Component for MotionProbe with fn view(
  _props : @element.Props,
  cx : @element.Scope,
) -> @element.Element {
  @element.Element::new(cx)
}

///|
test "translate spring moves toward the target and then rests" {
  let reg = @element.Registry::new()
  match reg.register(MotionProbe::new()) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let inst = match reg.create("MotionProbe") {
    Ok(i) => i
    Err(e) => fail(e)
  }
  inst.element.set_translate(0.0, 40.0)
  let (x0, y0) = inst.element.translation()
  assert_eq(x0, 0.0)
  assert_eq(y0, 40.0)
  inst.element.spring_translate(0.0, 0.0, 0.0, 0.0)
  assert_true(inst.element.motion_springing())
  let mut y = 40.0
  for i in 0..<8 {
    ignore(i)
    ignore(inst.element.step_motion(1.0 / 60.0))
    let (_, next) = inst.element.translation()
    y = next
  }
  assert_true(y < 40.0)
  assert_true(y > 0.0)
  for i in 0..<180 {
    ignore(i)
    ignore(inst.element.step_motion(1.0 / 60.0))
  }
  let (_, rest) = inst.element.translation()
  assert_true(rest.abs() < 0.05)
  assert_false(inst.element.motion_springing())
}

///|
/// A surface with a `MotionProbe` at 5: `(surface, its root, its scope)`.
fn motion_probe() -> (
  @element.ComponentSurface,
  @element.Element,
  @element.Scope,
) raise {
  let s = @element.ComponentSurface::empty()
  match s.registry.register(MotionProbe::new()) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.create(5, "MotionProbe") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  ignore(s.take_ops())
  let inst = s.nodes.get(5).unwrap()
  (s, inst.element, inst.scope)
}

///|
test "a part animates a prop on the host and hears its end" {
  let (s, el, cx) = motion_probe()
  let ends : Array[Bool] = []
  cx.animate(el, Opacity, 0.5, curve=@element.AnimCurve::timing(200.0), on_end=fin => {
    ends.push(fin)
  })
  let token = match s.take_ops() {
    [Animate(id=5, prop~, to=0.5, curve=Timing(duration_ms=200.0, ..), token~)] => {
      assert_eq(prop, @core.PROP_OPACITY)
      token
    }
    other => fail("ops \{other.length()}")
  }
  assert_true(token > 0)
  assert_eq(s.registry.host.anims.waiting(), 1)
  // The host reports the end once; a token heard of no more is nothing.
  assert_true(s.anim_end(token, true))
  assert_eq(ends, [true])
  assert_false(s.anim_end(token, true))
  assert_eq(s.registry.host.anims.waiting(), 0)
  // No `on_end`: no token; a spring by default.
  cx.animate(el, TranslateY, 12.0)
  assert_true(
    s.take_ops()
    is [
      Animate(
        id=5,
        curve=Spring(stiffness=0.0, damping=0.0, velocity=None),
        token=0,
        ..
      ),
    ],
  )
}

///|
test "under reduced motion a part's prop jumps, and its end follows the flush" {
  let (s, el, cx) = motion_probe()
  ignore(s.set_reduce_motion(true))
  let ends : Array[Bool] = []
  cx.animate(el, Scale, 2.0, on_end=fin => ends.push(fin))
  assert_eq(s.take_ops(), [SetAnimProp(id=5, prop=@core.PROP_SCALE, value=2.0)])
  assert_eq(ends, [])
  ignore(s.run_after_flush())
  assert_eq(ends, [true])
}
