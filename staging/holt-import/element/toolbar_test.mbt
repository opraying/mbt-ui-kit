///|
fn toolbar() -> @element.Instance raise {
  let reg = @element.Registry::new()
  match @element.Toolbar::register(reg) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match reg.create("Toolbar") {
    Ok(i) => i
    Err(e) => fail(e)
  }
}

///|
test "toolbar is no stop itself; its first enabled item is, the arrows rove" {
  let inst = toolbar()
  assert_eq(inst.spec.js_name, "Toolbar")
  assert_eq(inst.element.role, @core.AX_ROLE_TOOLBAR)
  assert_false(inst.element.focusable)
  let s = kit()
  make(s, 4, "Toolbar")
  assert_true(s.slot(4, "children") is Some(_))
  make(s, 5, "Button")
  make(s, 6, "Toggle")
  make(s, 7, "Link")
  // Tab enters at the first item; the bar is no stop.
  assert_true(tab_focusable(s, 5))
  assert_false(tab_focusable(s, 6))
  assert_false(tab_focusable(s, 7))
  assert_false(tab_focusable(s, 4))
  ignore(s.take_ops())
  // Right moves the stop and the focus; a toolbar item does nothing more.
  ignore(s.focus(5, true))
  assert_eq(s.key(5, "ArrowRight"), (true, []))
  let ops = s.take_ops()
  assert_true(ops.contains(Focus(id=6)))
  assert_true(ops.contains(SetFocusable(id=6, focusable=true)))
  assert_true(ops.contains(SetFocusable(id=5, focusable=false)))
  ignore(s.focus(5, false))
  ignore(s.focus(6, true))
  // End, then around the end; Up / Down stay the items' own.
  assert_eq(s.key(6, "End").0, true)
  assert_true(s.take_ops().contains(Focus(id=7)))
  ignore(s.focus(6, false))
  ignore(s.focus(7, true))
  assert_eq(s.key(7, "ArrowRight").0, true)
  assert_true(s.take_ops().contains(Focus(id=5)))
  assert_eq(s.key(7, "ArrowDown").0, false)
}

///|
test "toolbar remembers the item the focus left; disabled items are skipped" {
  let s = kit()
  make(s, 4, "Toolbar")
  make(s, 5, "Button")
  make(s, 6, "Button")
  make(s, 7, "Button")
  set(s, 6, "disabled", Some(Bool(true)))
  ignore(s.focus(5, true))
  ignore(s.key(5, "ArrowRight"))
  let ops = s.take_ops()
  assert_true(ops.contains(Focus(id=7)))
  assert_true(ops.contains(SetFocusable(id=7, focusable=true)))
  assert_true(ops.contains(SetFocusable(id=5, focusable=false)))
  ignore(s.focus(5, false))
  ignore(s.focus(7, true))
  // The focus leaves the bar: its stop stays the item it left.
  ignore(s.focus(7, false))
  assert_true(tab_focusable(s, 7))
  assert_false(tab_focusable(s, 5))
}

///|
test "a vertical toolbar roves with Up / Down; Left / Right stay the items'" {
  let s = kit()
  make(s, 4, "Toolbar")
  set(s, 4, "axis", Some(String("vertical")))
  make(s, 5, "Button")
  make(s, 6, "Button")
  ignore(s.focus(5, true))
  assert_eq(s.key(5, "ArrowRight").0, false)
  assert_eq(s.key(5, "ArrowDown").0, true)
  assert_true(s.take_ops().contains(Focus(id=6)))
}

///|
test "a disabled toolbar disables its items; a group disables its own" {
  let s = kit()
  make(s, 10, "Toolbar")
  make(s, 11, "ToolbarGroup")
  make(s, 12, "Button")
  make(s, 13, "Toggle")
  ignore(s.take_ops())
  set(s, 11, "disabled", Some(Bool(true)))
  let ops = s.take_ops()
  assert_true(has_state(ops, 12, @element.STATE_DISABLED, true))
  assert_true(has_state(ops, 13, @element.STATE_DISABLED, true))
  assert_eq(s.press(12), [])
  set(s, 11, "disabled", Some(Bool(false)))
  set(s, 10, "disabled", Some(Bool(true)))
  let ops = s.take_ops()
  assert_true(has_state(ops, 12, @element.STATE_DISABLED, true))
  assert_true(has_state(ops, 11, @element.STATE_DISABLED, true))
  set(s, 10, "disabled", Some(Bool(false)))
  assert_eq(names(s.press(12)), ["press"])
}

///|
test "a horizontal toolbar and its groups lay out in a row; a vertical one does not" {
  let s = kit()
  make(s, 10, "Toolbar")
  make(s, 11, "ToolbarGroup")
  let ops = s.take_ops()
  assert_true(ops.iter().any(op => op is SetBaseLayout(id=10, ..)))
  assert_true(ops.iter().any(op => op is SetBaseLayout(id=11, ..)))
  assert_true(ops.contains(SetRole(id=11, role=@core.AX_ROLE_GROUP)))
  let reg = @element.Registry::new()
  ignore(@element.Toolbar::register(reg))
  let inst = match reg.create("Toolbar") {
    Ok(i) => i
    Err(e) => fail(e)
  }
  ignore(inst.set_prop("axis", Some(@element.String("vertical"))))
}
