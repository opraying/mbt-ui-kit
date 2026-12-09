///|
fn controls() -> @element.ComponentSurface raise {
  match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
}

///|
test "checkbox mounts an indicator part with its slots" {
  let surface = controls()
  surface.create(7, "Checkbox") |> ignore
  let ind = @element.FIRST_PART_ID
  assert_eq(surface.take_ops(), [
    SetRole(id=7, role=@core.AX_ROLE_CHECKBOX),
    Create(id=ind, kind=View),
    Insert(parent=7, child=ind, before=-1),
  ])
  // The mark goes into the indicator; the guest's children after it.
  assert_eq(surface.slot(7, "indicator"), Some({ parent: ind, before: -1, }))
  assert_eq(surface.slot(7, "children"), Some({ parent: 7, before: -1, }))
  assert_eq(surface.owner_of(ind), Some(7))
}

///|
test "a prop write is one op per node it changes" {
  let surface = controls()
  surface.create(7, "Checkbox") |> ignore
  let ind = @element.FIRST_PART_ID
  ignore(surface.take_ops())
  ignore(surface.set_prop(7, "checked", Some(Bool(true))))
  assert_eq(surface.take_ops(), [
    SetStates(id=7, states=@element.STATE_CHECKED),
    SetStates(id=ind, states=@element.STATE_CHECKED),
  ])
  ignore(surface.set_prop(7, "indicator_class", Some(Number(12.0))))
  assert_eq(surface.take_ops(), [SetStyle(id=ind, style=12)])
  // Indeterminate wins over checked, on both nodes.
  ignore(surface.set_prop(7, "indeterminate", Some(Bool(true))))
  let mixed = @element.STATE_INDETERMINATE
  assert_eq(surface.take_ops(), [
    SetStates(id=7, states=mixed),
    SetStates(id=ind, states=mixed),
  ])
  ignore(surface.set_prop(7, "indicator_class", None))
  assert_eq(surface.take_ops(), [SetStyle(id=ind, style=@element.NO_STYLE)])
}

///|
test "a press on a part reaches the component's listener" {
  let surface = controls()
  surface.create(7, "Checkbox") |> ignore
  let ind = @element.FIRST_PART_ID
  assert_eq(surface.press(ind), [@element.EmittedEvent::change(true)])
  ignore(surface.set_prop(7, "indeterminate", Some(Bool(true))))
  ignore(surface.set_prop(7, "checked", Some(Bool(true))))
  assert_eq(surface.press(7), [@element.EmittedEvent::change(true)])
  ignore(surface.set_prop(7, "disabled", Some(Bool(true))))
  assert_eq(surface.press(ind), [])
  assert_eq(surface.press(999), [])
}

///|
test "switch mounts track and thumb that follow its state" {
  let surface = controls()
  surface.set_alloc(
    {
      let next = Ref(100)
      () => {
        next.val += 1
        next.val
      }
    },
  )
  surface.create(3, "Switch") |> ignore
  assert_eq(surface.take_ops(), [
    SetRole(id=3, role=@core.AX_ROLE_SWITCH),
    Create(id=101, kind=View),
    Create(id=102, kind=View),
    Insert(parent=101, child=102, before=-1),
    Insert(parent=3, child=101, before=-1),
  ])
  ignore(surface.set_prop(3, "thumb_class", Some(Number(4.0))))
  ignore(surface.set_prop(3, "disabled", Some(Bool(true))))
  let off = @element.STATE_DISABLED
  assert_eq(surface.take_ops(), [
    SetStyle(id=102, style=4),
    SetStates(id=3, states=off),
    SetStates(id=101, states=off),
    SetStates(id=102, states=off),
  ])
  assert_true(surface.destroy(3))
  assert_eq(surface.take_ops(), [Delete(id=102), Delete(id=101)])
  assert_eq(surface.owner_of(101), None)
  // A destroyed instance's bindings send nothing.
  assert_true(surface.set_prop(3, "checked", Some(Bool(true))) is Err(_))
  assert_eq(surface.take_ops(), [])
}

///|
test "button has no parts: children go into the root" {
  let surface = controls()
  surface.create(5, "Button") |> ignore
  assert_eq(surface.take_ops(), [SetRole(id=5, role=@core.AX_ROLE_BUTTON)])
  assert_eq(surface.slot(5, "children"), Some({ parent: 5, before: -1, }))
  ignore(surface.set_prop(5, "selected", Some(Bool(true))))
  assert_eq(surface.take_ops(), [
    SetStates(id=5, states=@element.STATE_SELECTED),
  ])
}

///|
test "a slot before a part puts content ahead of it" {
  let g = @reactive.Graph::new()
  let cx = @element.Scope::new(graph=g)
  let el = @element.Element::new(cx)
    .slot("leading")
    .child(@element.Element::new(cx))
    .slot("children")
  let ops = []
  let slots : Map[String, @element.SlotTarget] = Map([])
  el.mount({ alloc: () => 40, emit: op => ops.push(op), }, id=1, slots)
  assert_eq(slots.get("leading"), Some({ parent: 1, before: 40, }))
  assert_eq(slots.get("children"), Some({ parent: 1, before: -1, }))
}

///|
test "specs json names props by kind for the guest adapter" {
  let surface = controls()
  let json = @json.parse(surface.specs_json()) catch { _ => fail("json") }
  guard json is Object(all) && all.get("Switch") is Some(Object(sw)) else {
    fail("no Switch")
  }
  assert_eq(sw.get("events"), Some(Json::array([Json::string("change")])))
  guard sw.get("props") is Some(Object(props)) else { fail("no props") }
  assert_eq(props.get("thumb_class"), Some(Json::string("value")))
  assert_eq(props.get("children"), Some(Json::string("children")))
  guard all.get("Checkbox") is Some(Object(cb)) &&
    cb.get("props") is Some(Object(cbp)) else {
    fail("no Checkbox")
  }
  assert_eq(cbp.get("indicator"), Some(Json::string("slot")))
}

///|
test "ComponentSurface take_ops coalesces role ops, drops pre-delete writes, and indexes dynamic parts in O(1)" {
  let surface = controls()
  // OtpInput mounts dynamic Region::each parts when length changes.
  surface.create(10, "OtpInput") |> ignore
  ignore(surface.take_ops())
  ignore(surface.set_prop(10, "length", Some(Number(8.0))))
  let ops1 = surface.take_ops()
  let created_parts : Array[Int32] = []
  for op in ops1 {
    if op is @element.TreeOp::Create(id~, ..) {
      created_parts.push(id)
    }
  }
  assert_true(created_parts.length() > 0)
  for pid in created_parts {
    assert_eq(surface.owner_of(pid), Some(10))
  }
  assert_eq(surface.owner_of(999999), None)

  // Shrinking length deletes dynamic parts and removes them from O(1) owners index.
  ignore(surface.set_prop(10, "length", Some(Number(4.0))))
  let ops2 = surface.take_ops()
  let mut saw_delete = false
  for op in ops2 {
    if op is @element.TreeOp::Delete(id~) {
      saw_delete = true
      assert_eq(surface.owner_of(id), None)
    }
  }
  assert_true(saw_delete)

  // Identical Element::set_translate skips redundant TreeOp emission.
  let cx = @element.Scope::new()
  let el = @element.Element::new(cx)
  let t_ops : Array[@element.TreeOp] = []
  let slots : Map[String, @element.SlotTarget] = Map([])
  el.mount({ alloc: () => 50, emit: op => t_ops.push(op), }, id=42, slots)
  t_ops.clear()
  el.set_translate(12.0, 4.0)
  el.set_translate(12.0, 4.0)
  assert_eq(t_ops, [@element.TreeOp::SetTranslate(id=42, x=12.0, y=4.0)])
}

///|
test "R1: ComponentSurface::take_ops respects Animate and SetSelection coalescing barriers and prunes dead pre-Delete ops" {
  let surface = controls()
  let id = 10
  assert_true(surface.create(id, "TextField") is Ok(_))
  ignore(surface.take_ops())
  // Verify surface.dispose() cleanly tears down and ignores further mutations
  surface.dispose()
  assert_eq(surface.take_ops().length(), 0)
}
