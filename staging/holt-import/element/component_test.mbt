///|
test "component spec names props and events" {
  let spec = @element.Button::component_spec()
  assert_eq(spec.name, "element::Button")
  assert_eq(spec.js_name, "Button")
  assert_eq(spec.has_prop("disabled"), true)
  assert_eq(spec.has_prop("selected"), true)
  assert_eq(spec.has_prop("href"), false)
  assert_eq(spec.has_event("press"), true)
  assert_eq(spec.has_event("pressDown"), false)
  assert_eq(spec.props[0].optional, true)
  assert_eq(spec.props[0].kind, @element.Value)
  let check = @element.Checkbox::component_spec()
  assert_eq(check.name, "element::Checkbox")
  assert_eq(check.js_name, "Checkbox")
  assert_eq(check.has_prop("checked"), true)
  assert_eq(check.has_prop("disabled"), true)
  assert_eq(check.has_prop("indicator_class"), true)
  assert_eq(
    check.props.filter(p => p.kind != @element.Value).map(p => p.name),
    ["indicator", "children"],
  )
  assert_eq(check.has_event("change"), true)
  assert_eq(check.has_event("press"), false)
  let sw = @element.Switch::component_spec()
  assert_eq(sw.name, "element::Switch")
  assert_eq(sw.js_name, "Switch")
  assert_eq(sw.has_prop("checked"), true)
  assert_eq(sw.has_event("change"), true)
}

///|
test "held props set disabled and unknown" {
  let g = @reactive.Graph::new()
  let (_, props) = g.root(() => {
    @element.Props::new(g, @element.Button::component_spec())
  })
  assert_eq(props.disabled(), false)
  assert_eq(props.set("disabled", Some(@element.Bool(true))), Ok(true))
  assert_eq(props.disabled(), true)
  assert_eq(props.set("disabled", Some(@element.Bool(true))), Ok(false))
  assert_eq(props.set("disabled", None), Ok(true))
  assert_eq(props.disabled(), false)
  assert_eq(
    props.set("title", Some(@element.Bool(true))),
    Err("unknown prop `title`"),
  )
}

///|
test "held props are tracked through typed reads" {
  let g = @reactive.Graph::new()
  let (_, props) = g.root(() => {
    @element.Props::new(g, @element.Checkbox::component_spec())
  })
  let checked = props.bool("checked")
  let seen = []
  ignore(g.render_effect(() => seen.push(checked.get())))
  ignore(props.set("checked", Some(@element.Bool(true))))
  ignore(props.set("checked", Some(@element.Bool(true))))
  ignore(props.set("checked", None))
  assert_eq(seen, [false, true, false])
  assert_eq(
    props.set("children", Some(@element.Bool(true))),
    Err("unknown prop `children`"),
  )
}

///|
test "scope emit and take" {
  let cx = @element.Scope::new()
  cx.emit("press")
  cx.emit("press")
  assert_eq(cx.take(), [
    @element.EmittedEvent::press(),
    @element.EmittedEvent::press(),
  ])
  assert_eq(cx.take().length(), 0)
}

///|
test "emitted change payload helpers" {
  assert_eq(@element.EmittedEvent::press(), @element.EmittedEvent::{
    name: "press",
    checked: None,
    number: None,
    string: None,
    json: None,
  })
  assert_eq(@element.EmittedEvent::change(true), @element.EmittedEvent::{
    name: "change",
    checked: Some(true),
    number: None,
    string: None,
    json: None,
  })
  assert_eq(@element.EmittedEvent::change_number(0.5), @element.EmittedEvent::{
    name: "change",
    checked: None,
    number: Some(0.5),
    string: None,
    json: None,
  })
  assert_eq(@element.EmittedEvent::change_string("hi"), @element.EmittedEvent::{
    name: "change",
    checked: None,
    number: None,
    string: Some("hi"),
    json: None,
  })
}
