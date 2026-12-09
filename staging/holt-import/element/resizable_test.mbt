///|
fn resizable_inst(reg : @element.Registry) -> @element.Instance raise {
  match @element.Resizable::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("Resizable") {
    Err(e) => fail(e)
    Ok(inst) => inst
  }
}

///|
fn resizable_sizes_of(text : String) -> (Double, Double) raise {
  let parts = @element.Resizable::parse_sizes(text)
  assert_true(parts.length() >= 2)
  (parts[0], parts[1])
}

///|
fn resizable_value_text(inst : @element.Instance) -> String raise {
  match inst.element.value {
    Some(@element.String(s)) => s
    _ => fail("expected String value")
  }
}

///|
test "resizable default 1,1 pan move grows first and keeps sum 2" {
  let reg = @element.Registry::new()
  let inst = resizable_inst(reg)
  assert_eq(inst.spec.js_name, "Resizable")
  assert_eq(inst.spec.name, "element::Resizable")
  assert_eq(inst.element.role, @core.AX_ROLE_GROUP)
  assert_eq(resizable_value_text(inst), "1,1")
  let parts = inst.element.parts()
  assert_eq(parts.length(), 3)
  assert_eq(parts[0].role, @core.AX_ROLE_GROUP)
  assert_eq(parts[1].role, @core.AX_ROLE_SEPARATOR)
  assert_eq(parts[2].role, @core.AX_ROLE_GROUP)
  let root = inst.element.id
  let events = inst.pan_sample_at(
    root,
    @element.PanSample::make("move", 150.0, 0.0, 0.0, 0.0, 0.0, 0.0, 300.0, 0.0),
  )
  assert_eq(events.length(), 1)
  match events[0].string {
    None => fail("expected change_string payload")
    Some(s) => {
      let (a, b) = resizable_sizes_of(s)
      assert_true(a > 1.0)
      assert_eq(a + b, 2.0)
      assert_eq(resizable_value_text(inst), s)
    }
  }
  assert_eq(
    inst.pan_sample_at(root, @element.PanSample::delta("down", 1.0, 0.0)),
    [],
  )
  assert_eq(
    inst.pan_sample_at(root, @element.PanSample::delta("up", 1.0, 0.0)),
    [],
  )
}

///|
test "resizable min stops a panel at the floor" {
  let reg = @element.Registry::new()
  let inst = resizable_inst(reg)
  assert_eq(inst.set_prop("min", Some(@element.Number(0.5))), Ok(true))
  let root = inst.element.id
  // dx=-300 / width 300 * sum 2 → try panel0=-1, panel1=3 → clamp to 0.5,1.5
  let events = inst.pan_sample_at(
    root,
    @element.PanSample::make(
      "move", -300.0, 0.0, 0.0, 0.0, 0.0, 0.0, 300.0, 0.0,
    ),
  )
  assert_eq(events, [@element.EmittedEvent::change_string("0.5,1.5")])
  assert_eq(resizable_value_text(inst), "0.5,1.5")
}

///|
test "resizable controlled sizes stay on the prop while emitting change_string" {
  let reg = @element.Registry::new()
  let inst = resizable_inst(reg)
  assert_eq(inst.set_prop("sizes", Some(@element.String("1,1"))), Ok(true))
  assert_eq(resizable_value_text(inst), "1,1")
  let root = inst.element.id
  assert_eq(
    inst.pan_sample_at(
      root,
      @element.PanSample::make(
        "move", 150.0, 0.0, 0.0, 0.0, 0.0, 0.0, 300.0, 0.0,
      ),
    ),
    [@element.EmittedEvent::change_string("2,0")],
  )
  assert_eq(resizable_value_text(inst), "1,1")
  assert_eq(inst.set_prop("sizes", Some(@element.String("2,0"))), Ok(true))
  assert_eq(resizable_value_text(inst), "2,0")
}

///|
test "resizable vertical uses dy not dx" {
  let g = @reactive.Graph::new()
  let cx = @element.Scope::new(graph=g)
  let el = @element.Resizable::view(
    {
      ..@element.ResizableProps::default(),
      axis: @element.Prop::value("vertical"),
    },
    cx,
  )
  let next_id = Ref(400)
  let slots : Map[String, @element.SlotTarget] = Map([])
  el.mount(
    {
      alloc: () => {
        next_id.val = next_id.val + 1
        next_id.val
      },
      emit: _ => (),
    },
    id=2,
    slots,
  )
  // dx alone must not move a vertical group
  assert_true(
    el.deliver_pan_sample(
      g,
      2,
      @element.PanSample::make(
        "move", 150.0, 0.0, 0.0, 0.0, 0.0, 0.0, 300.0, 0.0,
      ),
    ),
  )
  assert_eq(cx.take(), [])
  assert_eq(el.value, Some(@element.String("1,1")))
  assert_true(
    el.deliver_pan_sample(
      g,
      2,
      @element.PanSample::make(
        "move", 0.0, 150.0, 0.0, 0.0, 0.0, 0.0, 0.0, 300.0,
      ),
    ),
  )
  assert_eq(cx.take(), [@element.EmittedEvent::change_string("2,0")])
  assert_eq(el.value, Some(@element.String("2,0")))
}

///|
test "resizable disabled pan emits nothing" {
  let reg = @element.Registry::new()
  let inst = resizable_inst(reg)
  assert_eq(inst.set_prop("disabled", Some(@element.Bool(true))), Ok(true))
  let root = inst.element.id
  assert_eq(
    inst.pan_sample_at(
      root,
      @element.PanSample::make(
        "move", 150.0, 0.0, 0.0, 0.0, 0.0, 0.0, 300.0, 0.0,
      ),
    ),
    [],
  )
  assert_eq(resizable_value_text(inst), "1,1")
}

///|
test "resizable three sizes drag changes only the first two" {
  let g = @reactive.Graph::new()
  let cx = @element.Scope::new(graph=g)
  let el = @element.Resizable::view(
    {
      ..@element.ResizableProps::default(),
      default_sizes: @element.Prop::value("1,1,1"),
    },
    cx,
  )
  let next_id = Ref(500)
  let slots : Map[String, @element.SlotTarget] = Map([])
  el.mount(
    {
      alloc: () => {
        next_id.val = next_id.val + 1
        next_id.val
      },
      emit: _ => (),
    },
    id=2,
    slots,
  )
  assert_eq(el.value, Some(@element.String("1,1,1")))
  let parts = el.parts()
  assert_eq(parts.length(), 5)
  assert_true(
    el.deliver_pan_sample(
      g,
      2,
      @element.PanSample::make(
        "move", 150.0, 0.0, 0.0, 0.0, 0.0, 0.0, 300.0, 0.0,
      ),
    ),
  )
  // sum=3, dx/track=0.5 → change 1.5 on the 0/1 pair (sum 2) → 2.5,-0.5
  // clamp to min 0 keeping pair sum → 2,0; third stays 1
  assert_eq(cx.take(), [@element.EmittedEvent::change_string("2,0,1")])
  assert_eq(el.value, Some(@element.String("2,0,1")))
}
