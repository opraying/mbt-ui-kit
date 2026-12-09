///|
/// `*_style` inline styles over `*_class`: the registry adds the props, a part's class read
/// brings the inline style along, and the part sends both as one op.

///|
test "every part class gets a matching inline style prop" {
  let surface = controls()
  let spec = surface.registry.get_export("Checkbox").unwrap()
  let names = spec.props.map(p => p.name)
  let at = names.search("indicator_class").unwrap()
  assert_eq(names[at + 1], "indicator_style")
  assert_eq(spec.props[at + 1].ty, @element.InlineStyle)
  assert_true(spec.props[at + 1].optional)
  // Parts are still named by their classes.
  assert_eq(spec.parts(), ["root", "indicator"])
  assert_eq(@element.InlineStyle.wire(), "style")
  // A spec that declares the style itself keeps its own.
  let own : @element.ComponentSpec = {
    name: "X",
    js_name: "X",
    props: [
      @element.PropSpec::value("a_class", optional=true, ty=StyleClass),
      @element.PropSpec::value("a_style", optional=true, ty=Number),
    ],
    events: [],
  }
  assert_eq(own.with_part_styles().props.length(), 2)
  // The generated declarations type it as a style object.
  assert_true(
    surface
    .ts_declarations()
    .contains("indicatorStyle?: StyleObject | undefined;"),
  )
}

///|
test "a part sends its class then its inline style" {
  let surface = controls()
  surface.create(7, "Checkbox") |> ignore
  let ind = @element.FIRST_PART_ID
  ignore(surface.take_ops())
  ignore(surface.set_prop(7, "indicator_class", Some(Number(12.0))))
  assert_eq(surface.take_ops(), [SetStyle(id=ind, style=12)])
  ignore(surface.set_prop(7, "indicator_style", Some(Number(30.0))))
  assert_eq(surface.take_ops(), [
    SetStyles(id=ind, styles=[
      @element.StyleLayer::always(12),
      @element.StyleLayer::always(30),
    ]),
  ])
  // A class change keeps the inline style over it.
  ignore(surface.set_prop(7, "indicator_class", Some(Number(13.0))))
  assert_eq(surface.take_ops(), [
    SetStyles(id=ind, styles=[
      @element.StyleLayer::always(13),
      @element.StyleLayer::always(30),
    ]),
  ])
  // An inline style without a class.
  ignore(surface.set_prop(7, "indicator_class", None))
  assert_eq(surface.take_ops(), [
    SetStyles(id=ind, styles=[
      @element.StyleLayer::always(@element.NO_STYLE),
      @element.StyleLayer::always(30),
    ]),
  ])
  ignore(surface.set_prop(7, "indicator_style", None))
  assert_eq(surface.take_ops(), [SetStyle(id=ind, style=@element.NO_STYLE)])
}

///|
test "inline_style sets the inline layer explicitly, sent at mount" {
  let graph = @reactive.Graph::new()
  let cx = @element.Scope::new(graph~)
  let inline = graph.signal(4)
  let el = @element.Element::new(cx)
    .style(() => 2)
    .inline_style(() => inline.get())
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
  assert_eq(ops, [
    SetStyles(id=50, styles=[
      @element.StyleLayer::always(2),
      @element.StyleLayer::always(4),
    ]),
  ])
  ops.clear()
  inline.set(9) |> ignore
  assert_eq(ops, [
    SetStyles(id=50, styles=[
      @element.StyleLayer::always(2),
      @element.StyleLayer::always(9),
    ]),
  ])
  ops.clear()
  inline.set(@element.NO_STYLE) |> ignore
  assert_eq(ops, [SetStyle(id=50, style=2)])
}
