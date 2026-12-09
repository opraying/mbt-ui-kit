///|
test "list registered and creates with ListState defaults" {
  let surface = match @element.ComponentSurface::with_controls() {
    Err(e) => fail(e)
    Ok(s) => s
  }
  assert_eq(surface.is_registered("List"), true)
  assert_eq(surface.is_registered("element::List"), true)
  match surface.create(10, "List") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.spec_of(10) {
    None => fail("missing List spec")
    Some(spec) => {
      assert_eq(spec.js_name, "List")
      assert_eq(spec.name, "element::List")
      assert_eq(spec.has_event("scroll"), true)
    }
  }
  assert_eq(surface.list_content_len(10), 0.0)
  assert_eq(surface.list_window(10), None)
  assert_eq(surface.destroy(10), true)
  assert_eq(surface.list_report(10, 0.0, 400.0), false)
}

///|
test "list window covers viewport plus overscan" {
  let surface = match @element.ComponentSurface::with_controls() {
    Err(e) => fail(e)
    Ok(s) => s
  }
  match surface.create(1, "List") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.set_prop(1, "item_count", Some(@element.Number(1000.0))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.set_prop(1, "estimated_size", Some(@element.Number(50.0))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.list_content_len(1), 1000.0 * 50.0)
  assert_eq(surface.list_report(1, 0.0, 400.0), true)
  match surface.list_window(1) {
    None => fail("expected window at offset 0")
    Some((first, last)) => {
      assert_eq(first, 0U)
      // overscan = viewport (LIST_OVERSCAN 1.0) → [-400, 800] → items 0..16
      assert_eq(last, 16U)
    }
  }
  assert_eq(surface.list_report(1, 2000.0, 400.0), true)
  match surface.list_window(1) {
    None => fail("expected window at offset 2000")
    Some((first, last)) => {
      // [1600, 2800] → items 32..56 (same band as layout wbtest)
      assert_eq(first, 32U)
      assert_eq(last, 56U)
    }
  }
}

///|
test "list set_prop updates count and content_len" {
  let surface = match @element.ComponentSurface::with_controls() {
    Err(e) => fail(e)
    Ok(s) => s
  }
  match surface.create(2, "List") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.set_prop(2, "estimated_size", Some(@element.Number(40.0))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.set_prop(2, "item_count", Some(@element.Number(10.0))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.list_content_len(2), 400.0)
  match surface.set_prop(2, "item_count", Some(@element.Number(3.0))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.list_content_len(2), 120.0)
  assert_eq(surface.list_report(2, 0.0, 100.0), true)
  match surface.list_window(2) {
    None => fail("expected small list window")
    Some((first, last)) => {
      assert_eq(first, 0U)
      assert_eq(last, 2U)
    }
  }
}
