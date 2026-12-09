///|
enum Probe {
  Probe
}

///|
fn Probe::new() -> Probe {
  Probe
}

///|
pub impl @element.Component for Probe with fn spec() -> @element.ComponentSpec {
  {
    name: "test::Probe",
    js_name: "Probe",
    props: [
      @element.PropSpec::value(
        "disabled",
        optional=true,
        ty=@element.ValueType::Bool,
      ),
    ],
    events: [],
  }
}

///|
pub impl @element.Component for Probe with fn view(
  props : @element.Props,
  cx : @element.Scope,
) -> @element.Element {
  @element.Element::new(cx).disabled(() => props.bool("disabled").get())
}

///|
fn probe_instance() -> @element.Instance raise {
  let reg = @element.Registry::new()
  match reg.register(Probe::new()) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("Probe") {
    Err(e) => fail(e)
    Ok(inst) => inst
  }
}

///|
test "pointer_move delivers x,y" {
  let inst = probe_instance()
  let root = inst.element.id
  let seen_x = Ref(0.0)
  let seen_y = Ref(0.0)
  ignore(
    inst.element.on_pointer_move((x, y) => {
      seen_x.val = x
      seen_y.val = y
    }),
  )
  ignore(inst.pointer_move_at(root, 12.5, -3.0))
  assert_eq(seen_x.val, 12.5)
  assert_eq(seen_y.val, -3.0)
}

///|
test "pan phases down/move/up with dx/dy" {
  let inst = probe_instance()
  let root = inst.element.id
  let phases : Ref[Array[String]] = Ref([])
  let last_dx = Ref(0.0)
  let last_dy = Ref(0.0)
  ignore(
    inst.element.on_pan((phase, dx, dy) => {
      phases.val.push(phase)
      last_dx.val = dx
      last_dy.val = dy
    }),
  )
  ignore(inst.pan_at(root, "down", 0.0, 0.0))
  ignore(inst.pan_at(root, "move", 4.0, -2.5))
  ignore(inst.pan_at(root, "up", 1.0, 0.5))
  assert_eq(phases.val, ["down", "move", "up"])
  assert_eq(last_dx.val, 1.0)
  assert_eq(last_dy.val, 0.5)
}

///|
test "pan sample carries size, translation and velocity" {
  let inst = probe_instance()
  let root = inst.element.id
  let seen_w = Ref(0.0)
  let seen_v = Ref(0.0)
  let seen_t = Ref(0.0)
  ignore(
    inst.element.on_pan_sample(sample => {
      seen_w.val = sample.width
      seen_v.val = sample.velocity_y
      seen_t.val = sample.translation_y
    }),
  )
  ignore(
    inst.pan_sample_at(
      root,
      @element.PanSample::make(
        "up", 0.0, 4.0, 0.0, 90.0, 0.0, 800.0, 40.0, 200.0,
      ),
    ),
  )
  assert_eq(seen_w.val, 40.0)
  assert_eq(seen_v.val, 800.0)
  assert_eq(seen_t.val, 90.0)
  // The delta-only path leaves the extra fields at 0.
  ignore(inst.pan_at(root, "move", 1.0, 2.0))
  assert_eq(seen_w.val, 0.0)
  assert_eq(seen_v.val, 0.0)
}

///|
test "disabled swallows pointer_move and pan" {
  let inst = probe_instance()
  let root = inst.element.id
  let moves = Ref(0)
  let pans = Ref(0)
  ignore(inst.element.on_pointer_move((_x, _y) => moves.val = moves.val + 1))
  ignore(inst.element.on_pan((_phase, _dx, _dy) => pans.val = pans.val + 1))
  assert_eq(inst.set_prop("disabled", Some(@element.Bool(true))), Ok(true))
  assert_eq(inst.element.disabled, true)
  assert_eq(inst.pointer_move_at(root, 1.0, 2.0).length(), 0)
  assert_eq(inst.pan_at(root, "down", 0.0, 0.0).length(), 0)
  assert_eq(moves.val, 0)
  assert_eq(pans.val, 0)
}
