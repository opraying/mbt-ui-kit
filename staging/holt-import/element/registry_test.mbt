///|
test "registry register and create by export" {
  let reg = @element.Registry::new()
  assert_eq(reg.len(), 0)
  match @element.Button::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(reg.len(), 1)
  match reg.get("element::Button") {
    None => fail("missing by name")
    Some(spec) => assert_eq(spec.js_name, "Button")
  }
  match reg.get_export("Button") {
    None => fail("missing by export")
    Some(spec) => assert_eq(spec.name, "element::Button")
  }
  match reg.create("Button") {
    Err(e) => fail(e)
    Ok(inst) => {
      assert_eq(inst.spec.js_name, "Button")
      assert_eq(inst.element.kind, @element.View)
      assert_eq(inst.element.disabled, false)
      assert_eq(inst.element.listens_press, true)
      assert_eq(inst.press(), [@element.EmittedEvent::press()])
      assert_eq(inst.events().length(), 1)
    }
  }
}

///|
test "registry duplicate export and unknown create" {
  let reg = @element.Registry::new()
  match @element.Button::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match @element.Button::register(reg) {
    Ok(_) => fail("expected duplicate")
    Err(e) => assert_eq(e, "component `element::Button` is registered already")
  }
  match reg.create("Slider") {
    Ok(_) => fail("expected unknown")
    Err(e) => assert_eq(e, "unknown component `Slider`")
  }
}

///|
test "registry Checkbox: press emits only, set_prop commits through Held" {
  let reg = @element.Registry::new()
  match @element.Checkbox::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match @element.Switch::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(reg.len(), 2)
  match reg.create("Checkbox") {
    Err(e) => fail(e)
    Ok(inst) => {
      assert_eq(inst.props.checked(), false)
      assert_eq(inst.press(), [@element.EmittedEvent::change(true)])
      // Controlled: the press did not write checked.
      assert_eq(inst.props.checked(), false)
      assert_eq(inst.element.value, Some(@element.Bool(false)))
      assert_eq(inst.set_prop("checked", Some(@element.Bool(true))), Ok(true))
      assert_eq(inst.props.checked(), true)
      assert_eq(inst.element.value, Some(@element.Bool(true)))
      assert_eq(inst.press(), [@element.EmittedEvent::change(false)])
      assert_eq(inst.props.checked(), true)
      // Bindings followed; view ran once.
      assert_eq(inst.view_runs, 1)
    }
  }
  match reg.create("Switch") {
    Err(e) => fail(e)
    Ok(inst) => {
      ignore(inst.set_prop("disabled", Some(@element.Bool(true))))
      assert_eq(inst.press().length(), 0)
    }
  }
}

///|
test "registry instance set_prop disabled follows by binding, not re-view" {
  let reg = @element.Registry::new()
  match @element.Button::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("element::Button") {
    Err(e) => fail(e)
    Ok(inst) => {
      let el = inst.element
      // The mount's binding runs (the root's state style ones included).
      let mounted = el.writes
      assert_eq(inst.set_prop("disabled", Some(@element.Bool(true))), Ok(true))
      assert_eq(inst.set_prop("disabled", Some(@element.Bool(true))), Ok(false))
      // Same element object: the binding wrote it once more.
      assert_true(physical_equal(inst.element, el))
      assert_eq(el.disabled, true)
      assert_true(el.writes > mounted)
      assert_eq(inst.press().length(), 0)
      ignore(inst.set_prop("disabled", None))
      assert_eq(el.disabled, false)
      assert_eq(inst.press(), [@element.EmittedEvent::press()])
      assert_eq(
        inst.set_prop("href", Some(@element.Bool(false))),
        Err("unknown prop `href`"),
      )
    }
  }
}

///|
test "destroying an instance disposes its owner and bindings" {
  let reg = @element.Registry::new()
  match @element.Slider::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let before = reg.graph.topology().slots().0
  for _ in 0..<50 {
    match reg.create("Slider") {
      Err(e) => fail(e)
      Ok(inst) => {
        ignore(inst.press())
        inst.destroy()
        assert_false(inst.is_live())
        assert_eq(inst.press().length(), 0)
      }
    }
  }
  assert_eq(reg.graph.topology().slots().0, before)
}

///|
test "Registry::with_graph shares the caller's reactive graph" {
  let g = @reactive.Graph::new()
  let reg = @element.Registry::with_graph(g)
  assert_true(physical_equal(reg.graph, g))
  match @element.Button::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  let before = g.topology().slots().0
  let inst = match reg.create("Button") {
    Ok(i) => i
    Err(e) => fail(e)
  }
  assert_true(g.topology().slots().0 > before)
  inst.destroy()
  assert_eq(g.topology().slots().0, before)
}

///|
test "generate_dts_declarations produces deterministic d.ts definitions" {
  let dts = @element.generate_dts_declarations()
  assert_true(
    dts.contains("export type NativeComponent<P> = (props: P) => JSX.Element;"),
  )
  assert_true(dts.contains("export interface ButtonProps"))
  assert_true(
    dts.contains("export declare const Button: NativeComponent<ButtonProps>;"),
  )
  assert_true(dts.contains("export interface ComponentRecipeMap"))
  assert_true(dts.contains("export interface ComponentStateMap"))
  assert_false(dts.contains("native?: boolean | undefined;"))
  assert_eq(@element.native_widget_kind_by_name("Button"), 2)
  assert_eq(@element.native_widget_kind_by_name("Glass"), 16)
  assert_eq(@element.native_widget_kind_by_name("glass"), 16)
  assert_eq(@element.native_widget_kind_by_name("segmented"), 11)
  assert_eq(@element.component_meta("Glass").native_widget, 16)
}
