///|
enum AmbientProbe {
  AmbientProbe
}

///|
pub impl @element.Component for AmbientProbe with fn spec() -> @element.ComponentSpec {
  {
    name: "test::AmbientProbe",
    js_name: "AmbientProbe",
    props: [],
    events: [],
  }
}

///|
pub impl @element.Component for AmbientProbe with fn view(
  _props : @element.Props,
  cx : @element.Scope,
) -> @element.Element {
  let n = cx.graph.signal(0)
  let thumb = @element.Element::new(cx)
    .accessibility_hidden(() => cx.reduce_motion())
    .accessibility_value_text(() => "\{n.get()} items")
    .accessibility_level(() => n.get() + 1)
    .accessibility_action("increment", () => {
      ignore(n.set(n.peek() + 1))
      cx.emit("inc")
    })
  let label = @element.Element::text_node(cx).text(() => {
    let (w, h) = cx.window_size()
    "\{w.to_int()}x\{h.to_int()} \{cx.is_desktop()} \{cx.safe_area().top.to_int()}"
  })
  @element.Element::new(cx).child(thumb).child(label)
}

///|
fn ambient_probe() -> @element.ComponentSurface raise {
  let surface = @element.ComponentSurface::empty()
  match surface.registry.register(AmbientProbe) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match surface.create(7, "AmbientProbe") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  surface
}

///|
test "host facts reach views tracked through the scope" {
  let s = ambient_probe()
  let inst = s.nodes.get(7).unwrap()
  let label = inst.element.parts()[1]
  assert_eq(label.text, "0x0 true 0")
  assert_false(inst.scope.reduce_motion())
  assert_true(s.set_window_size(800.0, 600.0))
  assert_false(s.set_window_size(800.0, 600.0))
  ignore(s.set_desktop(false))
  ignore(s.set_safe_area({ top: 28.0, right: 0.0, bottom: 0.0, left: 0.0, }))
  assert_eq(label.text, "800x600 false 28")
  // Reduced motion: the bound attribute follows.
  let thumb = inst.element.parts()[0]
  assert_false(thumb.ax_hidden())
  ignore(s.set_reduce_motion(true))
  assert_true(inst.scope.reduce_motion())
  assert_true(thumb.ax_hidden())
}

///|
test "announcements queue for the host" {
  let s = ambient_probe()
  let scope = s.nodes.get(7).unwrap().scope
  scope.announce("Alpha")
  scope.announce("")
  scope.announce("Gone", assertive=true)
  assert_eq(s.take_announcements(), [("Alpha", 1), ("Gone", 2)])
  assert_eq(s.take_announcements(), [])
}

///|
test "accessibility extras publish with the node and actions run" {
  let s = ambient_probe()
  let inst = s.nodes.get(7).unwrap()
  let thumb = inst.element.parts()[0]
  // Mounted with extras: noted for the host.
  assert_true(s.take_ax_changes().iter().any(e => physical_equal(e, thumb)))
  assert_eq(thumb.ax_value_text(), Some("0 items"))
  assert_eq(thumb.ax_level(), 1)
  assert_eq(thumb.ax_actions().map(a => (a.name, a.label)), [
    ("increment", "increment"),
  ])
  let (taken, events) = s.accessibility_action(thumb.id, "increment")
  assert_true(taken)
  assert_eq(events.map(e => e.name), ["inc"])
  assert_eq(thumb.ax_value_text(), Some("1 items"))
  assert_eq(thumb.ax_level(), 2)
  assert_true(s.take_ax_changes().iter().any(e => physical_equal(e, thumb)))
  // No such action: not taken.
  assert_false(s.accessibility_action(thumb.id, "decrement").0)
}

///|
test "accessibility focus is a tree op" {
  let s = ambient_probe()
  let thumb = s.nodes.get(7).unwrap().element.parts()[0]
  ignore(s.take_ops())
  thumb.accessibility_focus()
  assert_true(
    s.take_ops().contains(@element.TreeOp::AccessibilityFocus(id=thumb.id)),
  )
}
