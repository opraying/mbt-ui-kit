///|
test "stepper mounts decrement and increment parts with slots" {
  let surface = match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
  assert_eq(surface.is_registered("Stepper"), true)
  match surface.create(11, "Stepper") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let dec = @element.FIRST_PART_ID
  let inc = dec + 1
  assert_eq(surface.take_ops(), [
    SetRole(id=11, role=@core.AX_ROLE_ADJUSTABLE),
    Create(id=dec, kind=View),
    SetFocusable(id=dec, focusable=true),
    Insert(parent=11, child=dec, before=-1),
    Create(id=inc, kind=View),
    SetFocusable(id=inc, focusable=true),
    Insert(parent=11, child=inc, before=-1),
  ])
  assert_eq(surface.slot(11, "decrement"), Some({ parent: dec, before: -1, }))
  assert_eq(surface.slot(11, "increment"), Some({ parent: inc, before: -1, }))
  assert_eq(surface.owner_of(dec), Some(11))
  assert_eq(surface.owner_of(inc), Some(11))
}

///|
test "stepper own uncontrolled increment bumps by step and emits number" {
  let surface = match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
  match surface.create(11, "Stepper") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let dec = @element.FIRST_PART_ID
  let inc = dec + 1
  assert_eq(surface.own_is_controlled(11), false)
  assert_eq(surface.number_value(11), 0.0)
  // Root has no press listener; parts own presses.
  assert_eq(surface.press(11), [])
  assert_eq(surface.press(inc), [@element.EmittedEvent::change_number(1.0)])
  assert_eq(surface.number_value(11), 1.0)
  assert_eq(surface.press(dec), [@element.EmittedEvent::change_number(0.0)])
  assert_eq(surface.number_value(11), 0.0)
  assert_eq(surface.own_is_controlled(11), false)
}

///|
test "stepper controlled part press emits without writing value; clamps at max" {
  let surface = match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
  match surface.create(12, "Stepper") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let inc = @element.FIRST_PART_ID + 1
  match surface.set_prop(12, "value", Some(@element.Number(99.0))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.set_prop(12, "max", Some(@element.Number(100.0))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.set_prop(12, "step", Some(@element.Number(5.0))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.own_is_controlled(12), true)
  assert_eq(surface.number_value(12), 99.0)
  assert_eq(surface.press(inc), [@element.EmittedEvent::change_number(100.0)])
  // Controlled: guest value stays until set_prop.
  assert_eq(surface.number_value(12), 99.0)
  match surface.set_prop(12, "value", Some(@element.Number(100.0))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.number_value(12), 100.0)
  // At max: press still emits clamped max.
  assert_eq(surface.press(inc), [@element.EmittedEvent::change_number(100.0)])
  assert_eq(surface.number_value(12), 100.0)
}

///|
test "stepper own is seeded once from default_value; disabled swallows part press" {
  let g = @reactive.Graph::new()
  let seed = g.signal(2.0)
  let cx = @element.Scope::new(graph=g)
  let el = @element.Stepper::view(
    {
      value: @element.Prop::value(None),
      default_value: @element.Prop::bound(g, () => seed.get()),
      min: @element.Prop::value(0.0),
      max: @element.Prop::value(10.0),
      step: @element.Prop::value(2.0),
      disabled: @element.Prop::value(false),
      decrement_class: @element.Prop::value(@element.NO_STYLE),
      increment_class: @element.Prop::value(@element.NO_STYLE),
      accessibility_label: @element.Prop::value(None),
    },
    cx,
  )
  assert_eq(el.role, @core.AX_ROLE_ADJUSTABLE)
  assert_eq(el.value, Some(@element.Number(2.0)))
  ignore(seed.set(9.0))
  assert_eq(el.value, Some(@element.Number(2.0)))
  let parts = el.parts()
  assert_eq(parts.length(), 2)
  // Root has no press; increment part bumps.
  assert_false(el.deliver_press(g))
  assert_true(parts[1].deliver_press(g))
  assert_eq(cx.take(), [@element.EmittedEvent::change_number(4.0)])
  assert_eq(el.value, Some(@element.Number(4.0)))
  assert_true(parts[0].deliver_press(g))
  assert_eq(cx.take(), [@element.EmittedEvent::change_number(2.0)])
  assert_eq(@element.Stepper::clamp(150.0, 0.0, 100.0), 100.0)
  assert_eq(@element.Stepper::press_next(0.0, 0.0, 100.0, 0.0), 1.0)
  assert_eq(@element.Stepper::press_prev(0.0, 0.0, 100.0, 0.0), 0.0)
  assert_eq(@element.Stepper::press_prev(5.0, 0.0, 100.0, 2.0), 3.0)
  let disabled : @element.StepperProps = {
    ..@element.StepperProps::default(),
    disabled: @element.Prop::value(true),
  }
  let d_cx = @element.Scope::new()
  let d_el = @element.Stepper::view(disabled, d_cx)
  assert_eq(d_el.disabled, true)
  let d_parts = d_el.parts()
  assert_false(d_el.deliver_press(d_cx.graph))
  assert_false(d_parts[0].deliver_press(d_cx.graph))
  assert_false(d_parts[1].deliver_press(d_cx.graph))
  assert_eq(d_cx.take(), [])
}

///|
test "stepper keys page and go to the bounds; screen readers step it" {
  let surface = match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
  match surface.create(13, "Stepper") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.key(13, "PageUp").1, [
    @element.EmittedEvent::change_number(10.0),
  ])
  assert_eq(surface.key(13, "End").1, [
    @element.EmittedEvent::change_number(100.0),
  ])
  assert_eq(surface.key(13, "PageUp").1, [
    @element.EmittedEvent::change_number(100.0),
  ])
  assert_eq(surface.key(13, "Home").1, [
    @element.EmittedEvent::change_number(0.0),
  ])
  assert_eq(
    surface.accessibility_action(13, "increment"),
    (true, [@element.EmittedEvent::change_number(1.0)]),
  )
  assert_eq(
    surface.accessibility_action(13, "decrement"),
    (true, [@element.EmittedEvent::change_number(0.0)]),
  )
  // A decimal step adds without float noise and without snapping.
  ignore(surface.set_prop(13, "step", Some(@element.Number(0.1))))
  ignore(surface.set_prop(13, "value", Some(@element.Number(0.2))))
  assert_eq(surface.key(13, "ArrowUp").1, [
    @element.EmittedEvent::change_number(0.3),
  ])
  assert_eq(@element.Stepper::press_next(0.15, 0.0, 1.0, 0.1), 0.25)
}
