///|
/// Gated style layers: the root state styles the registry gives a control
/// (`checked_style`, …), a popup's presence looks, and an image part's fit.

///|
test "the registry gives a control's root its state styles" {
  let surface = controls()
  let spec = surface.registry.get_export("Checkbox").unwrap()
  let names = spec.props.map(p => p.name)
  assert_true(names.contains("checked_style"))
  assert_true(names.contains("indeterminate_style"))
  assert_eq(
    surface.registry.get_export("Toggle").unwrap().props
    .map(p => p.name)
    .contains("pressed_style"),
    true,
  )
  surface.create(7, "Checkbox") |> ignore
  ignore(surface.take_ops())
  ignore(surface.set_prop(7, "checked_style", Some(Number(30.0))))
  assert_eq(surface.take_ops(), [
    SetStyles(id=7, styles=[
      @element.StyleLayer::always(@element.NO_STYLE),
      { style: 30, states: @element.STATE_CHECKED, data: "", },
    ]),
  ])
  ignore(surface.set_prop(7, "indeterminate_style", Some(Number(31.0))))
  assert_eq(surface.take_ops(), [
    SetStyles(id=7, styles=[
      @element.StyleLayer::always(@element.NO_STYLE),
      { style: 30, states: @element.STATE_CHECKED, data: "", },
      { style: 31, states: @element.STATE_INDETERMINATE, data: "", },
    ]),
  ])
  ignore(surface.set_prop(7, "checked_style", None))
  ignore(surface.set_prop(7, "indeterminate_style", None))
  assert_eq(surface.take_ops(), [SetStyle(id=7, style=@element.NO_STYLE)])
}

///|
test "a popup takes the presence looks while it starts and ends" {
  let surface = controls()
  let spec = surface.registry.get_export("Popover").unwrap()
  let names = spec.props.map(p => p.name)
  for
    n in [
      "popup_starting_class", "popup_starting_style", "popup_ending_class", "popup_ending_style",
    ] {
    assert_true(names.contains(n))
  }
  // Each once, and not parts.
  assert_eq(names.filter(n => n == "popup_starting_style").length(), 1)
  assert_false(spec.parts().contains("popup_starting"))
  surface.create(7, "Popover") |> ignore
  ignore(surface.take_ops())
  ignore(surface.set_prop(7, "popup_starting_class", Some(Number(40.0))))
  ignore(surface.set_prop(7, "popup_ending_style", Some(Number(41.0))))
  let layers = surface
    .take_ops()
    .filter_map(op => {
      match op {
        SetStyles(styles~, ..) => Some(styles)
        _ => None
      }
    })
  assert_eq(layers.length(), 1)
  assert_true(layers[0].contains({ style: 40, states: 0, data: "starting", }))
  assert_true(layers[0].contains({ style: 41, states: 0, data: "ending", }))
}

///|
test "an image part sends its own fit with its layout" {
  let graph = @reactive.Graph::new()
  let cx = @element.Scope::new(graph~)
  let el = @element.Element::image(cx).fit(Contain)
  let ops : Array[@element.TreeOp] = []
  let mut next = 100
  el.mount(
    {
      alloc: () => {
        next += 1
        next
      },
      emit: op => ops.push(op),
    },
    id=50,
    {},
  )
  assert_true(
    ops.contains(
      SetBaseLayout(id=50, props=[
        (@core.PROP_OBJECT_FIT, @spec.ENUMS_OBJECT_FIT_CONTAIN.to_double()),
      ]),
    ),
  )
  assert_eq(@element.ImageFit::parse("scale-down"), Some(ScaleDown))
  assert_eq(@element.ImageFit::parse("fill"), Some(Stretch))
  assert_eq(@element.ImageFit::parse("auto"), None)
}
