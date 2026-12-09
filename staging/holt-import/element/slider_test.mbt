///|
fn slider_linear(
  min : Double,
  max : Double,
  step : Double,
) -> @element.NumericRange {
  @element.NumericRange::new(min, max, step, Linear)
}

///|
fn slider_near(a : Double, b : Double) -> Bool {
  (a - b).abs() < 1.0e-9
}

///|
fn slider_end_n(v : Double) -> @element.EmittedEvent {
  {
    name: "change_end",
    checked: None,
    number: Some(v),
    string: None,
    json: None,
  }
}

///|
fn slider_pair(a : Double, b : Double) -> Json {
  Json::array([Json::number(a), Json::number(b)])
}

///|
fn slider_change_pair(a : Double, b : Double) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json("change", slider_pair(a, b))
}

///|
fn slider_end_pair(a : Double, b : Double) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json("change_end", slider_pair(a, b))
}

///|
/// A surface with a Slider at node `root`, its props set from `props`.
fn slider_surface(
  root : Int32,
  props : Array[(String, @element.PropValue)],
) -> @element.ComponentSurface raise {
  let surface = match @element.ComponentSurface::with_controls() {
    Ok(s) => s
    Err(e) => fail(e)
  }
  match surface.create(root, "Slider") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  for p in props {
    match surface.set_prop(root, p.0, Some(p.1)) {
      Err(e) => fail(e)
      Ok(_) => ()
    }
  }
  surface
}

///|
/// The parts of the Slider at `root`: `(track, indicator, range, start
/// anchor, start thumb, end anchor, end thumb)`.
fn slider_parts(
  surface : @element.ComponentSurface,
  root : Int32,
) -> (
  @element.Element,
  @element.Element,
  @element.Element,
  @element.Element,
  @element.Element,
  @element.Element,
  @element.Element,
) raise {
  let el = match surface.nodes.get(root) {
    Some(inst) => inst.element
    None => fail("no slider at \{root}")
  }
  let track = el.parts()[0]
  let indicator = track.parts()[0]
  let inner = indicator.parts()
  let start_anchor = inner[1]
  let end_anchor = inner[2]
  (
    track,
    indicator,
    inner[0],
    start_anchor,
    start_anchor.parts()[0],
    end_anchor,
    end_anchor.parts()[0],
  )
}

///|
fn slider_pan(
  surface : @element.ComponentSurface,
  id : Int32,
  phase : String,
  dx : Double,
  dy : Double,
  x~ : Double = 0.0,
  y~ : Double = 0.0,
) -> Array[@element.EmittedEvent] {
  surface.pan_sample(
    id,
    @element.PanSample::make(
      phase,
      dx,
      dy,
      0.0,
      0.0,
      0.0,
      0.0,
      0.0,
      0.0,
      local_x=x,
      local_y=y,
    ),
  )
}

///|
/// The host laid the Slider at `root` out: its track at the root's origin,
/// the indicator (the rail) inset by `inset` on each side of `w`x`h`.
fn slider_layout(
  surface : @element.ComponentSurface,
  root : Int32,
  w : Double,
  h : Double,
  inset~ : Double = 0.0,
) -> Unit raise {
  let (track, indicator, _, _, _, _, _) = slider_parts(surface, root)
  ignore(
    surface.deliver_layouts([
      (track.id, @element.LayoutFrame::new(x=0.0, y=0.0, width=w, height=h)),
      (
        indicator.id,
        @element.LayoutFrame::new(
          x=inset,
          y=inset,
          width=w - 2.0 * inset,
          height=h - 2.0 * inset,
        ),
      ),
    ]),
  )
}

///|
test "slider value thumbs never cross and decode from json" {
  let r = slider_linear(0.0, 100.0, 1.0)
  assert_eq(@element.SliderValue::Range(90.0, 10.0).held(r), Range(10.0, 90.0))
  assert_eq(@element.SliderValue::Single(150.0).held(r), Single(100.0))
  let v = @element.SliderValue::Range(20.0, 60.0)
  assert_eq(v.set(Start, 80.0), Range(60.0, 60.0))
  assert_eq(v.set(End, 5.0), Range(20.0, 20.0))
  assert_eq(v.set(End, 70.0), Range(20.0, 70.0))
  assert_eq(@element.SliderValue::Single(3.0).set(Start, 4.0), Single(4.0))
  assert_eq(@element.SliderValue::from_json(Json::number(2.0)), Ok(Single(2.0)))
  assert_eq(
    @element.SliderValue::from_json(slider_pair(1.0, 2.0)),
    Ok(Range(1.0, 2.0)),
  )
  assert_true(@element.SliderValue::from_json(Json::string("x")) is Err(_))
}

///|
test "slider defaults: 0 in 0..100, parts, single thumb" {
  let surface = slider_surface(3, [])
  assert_eq(surface.number_value(3), 0.0)
  assert_eq(surface.own_is_controlled(3), false)
  let (track, indicator, range, start_anchor, start_thumb, end_anchor, end_thumb
  ) = slider_parts(surface, 3)
  assert_true(track.id > 0 && indicator.id > 0 && range.id > 0)
  assert_eq(start_anchor.hidden, true)
  assert_eq(end_anchor.hidden, false)
  assert_eq(start_thumb.role, 0)
  assert_eq(start_thumb.focusable, false)
  assert_eq(end_thumb.focusable, false)
  // Presses are not the slider's: no press stand-in.
  assert_eq(surface.press(3), [])
}

///|
test "slider keys step, page, home and end, and report the end" {
  let surface = slider_surface(4, [])
  assert_eq(surface.key_down(4, "ArrowRight"), [
    @element.EmittedEvent::change_number(1.0),
    slider_end_n(1.0),
  ])
  assert_eq(surface.number_value(4), 1.0)
  assert_eq(surface.key_down(4, "PageUp"), [
    @element.EmittedEvent::change_number(11.0),
    slider_end_n(11.0),
  ])
  assert_eq(surface.key_down(4, "ArrowDown"), [
    @element.EmittedEvent::change_number(10.0),
    slider_end_n(10.0),
  ])
  assert_eq(surface.key_down(4, "End"), [
    @element.EmittedEvent::change_number(100.0),
    slider_end_n(100.0),
  ])
  // At max: handled, nothing changes.
  assert_eq(surface.key(4, "ArrowUp"), (true, []))
  assert_eq(surface.key_down(4, "Home"), [
    @element.EmittedEvent::change_number(0.0),
    slider_end_n(0.0),
  ])
  assert_eq(surface.key(4, "Enter"), (false, []))
}

///|
test "slider controlled key emits without writing shown" {
  let surface = slider_surface(5, [
    ("value", Number(40.0)),
    ("min", Number(0.0)),
    ("max", Number(10.0)),
    ("step", Number(2.0)),
  ])
  assert_eq(surface.own_is_controlled(5), true)
  // Shown held to max.
  assert_eq(surface.number_value(5), 10.0)
  assert_eq(surface.key_down(5, "ArrowLeft"), [
    @element.EmittedEvent::change_number(8.0),
    slider_end_n(8.0),
  ])
  assert_eq(surface.number_value(5), 10.0)
  match surface.set_prop(5, "value", None) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.number_value(5), 0.0)
}

///|
test "slider disabled takes no keys and no drags" {
  let surface = slider_surface(6, [("disabled", Bool(true))])
  assert_eq(surface.key_down(6, "ArrowRight"), [])
  let (track, _, _, _, _, _, end_thumb) = slider_parts(surface, 6)
  assert_eq(track.disabled, true)
  assert_eq(end_thumb.disabled, true)
  slider_layout(surface, 6, 200.0, 20.0)
  assert_eq(slider_pan(surface, track.id, "down", 0.0, 0.0, x=100.0), [])
  assert_eq(slider_pan(surface, track.id, "move", 50.0, 0.0), [])
  assert_eq(surface.number_value(6), 0.0)
}

///|
test "slider drag on the track maps the rail's length, shows at once" {
  let surface = slider_surface(7, [("value", Number(0.0))])
  let (track, _, _, _, _, _, end_thumb) = slider_parts(surface, 7)
  slider_layout(surface, 7, 200.0, 20.0)
  // A press at the thumb's place: no jump.
  assert_eq(slider_pan(surface, track.id, "down", 0.0, 0.0, x=0.0), [])
  assert_eq(slider_pan(surface, track.id, "move", 50.0, 0.0), [
    @element.EmittedEvent::change_number(25.0),
  ])
  // Controlled, but the drag's value shows before the app answers.
  assert_eq(surface.number_value(7), 25.0)
  assert_eq(slider_pan(surface, track.id, "move", 0.4, 0.0), [])
  assert_eq(slider_pan(surface, track.id, "up", 0.0, 0.0), [slider_end_n(25.0)])
  // Released: the app's value shows again.
  assert_eq(surface.number_value(7), 0.0)
  // A thumb drag maps onto the rail's laid-out length.
  assert_eq(slider_pan(surface, end_thumb.id, "down", 0.0, 0.0), [])
  assert_eq(slider_pan(surface, end_thumb.id, "move", 20.0, 0.0), [
    @element.EmittedEvent::change_number(10.0),
  ])
  assert_eq(slider_pan(surface, end_thumb.id, "up", 0.0, 0.0), [
    slider_end_n(10.0),
  ])
  // A press without a move reports nothing.
  assert_eq(slider_pan(surface, end_thumb.id, "down", 0.0, 0.0), [])
  assert_eq(slider_pan(surface, end_thumb.id, "up", 0.0, 0.0), [])
}

///|
test "slider thumb drag before layout uses the fallback length, then the rail" {
  let surface = slider_surface(8, [])
  let (_, _, _, _, _, _, end_thumb) = slider_parts(surface, 8)
  ignore(slider_pan(surface, end_thumb.id, "down", 0.0, 0.0))
  assert_eq(slider_pan(surface, end_thumb.id, "move", 10.0, 0.0), [
    @element.EmittedEvent::change_number(10.0),
  ])
  assert_eq(slider_pan(surface, end_thumb.id, "up", 0.0, 0.0), [
    slider_end_n(10.0),
  ])
  assert_eq(surface.number_value(8), 10.0)
  // Laid out 50 wide: 10 points are a fifth of the range.
  slider_layout(surface, 8, 50.0, 10.0)
  ignore(slider_pan(surface, end_thumb.id, "down", 0.0, 0.0))
  assert_eq(slider_pan(surface, end_thumb.id, "move", 10.0, 0.0), [
    @element.EmittedEvent::change_number(30.0),
  ])
  ignore(slider_pan(surface, end_thumb.id, "up", 0.0, 0.0))
}

///|
test "slider press on the track jumps the thumb to the pointer" {
  let surface = slider_surface(13, [])
  let (track, _, range_part, _, _, _, _) = slider_parts(surface, 13)
  // Track 220 wide, the rail inset 10 on each side: 200 points of rail.
  slider_layout(surface, 13, 220.0, 20.0, inset=10.0)
  // Track-local x 110 is rail 100: half the range.
  assert_eq(slider_pan(surface, track.id, "down", 0.0, 0.0, x=110.0), [
    @element.EmittedEvent::change_number(50.0),
  ])
  assert_eq(surface.number_value(13), 50.0)
  // The drag goes on from there.
  assert_eq(slider_pan(surface, track.id, "move", 20.0, 0.0), [
    @element.EmittedEvent::change_number(60.0),
  ])
  assert_eq(slider_pan(surface, track.id, "up", 0.0, 0.0), [slider_end_n(60.0)])
  // A press on the range part (inside the rail) is the track's, in its
  // coordinates: the host measures the listener, not the node hit.
  assert_eq(slider_pan(surface, range_part.id, "down", 0.0, 0.0, x=60.0), [
    @element.EmittedEvent::change_number(25.0),
  ])
  assert_eq(slider_pan(surface, range_part.id, "up", 0.0, 0.0), [
    slider_end_n(25.0),
  ])
  // Past the rail's end: held to max.
  assert_eq(slider_pan(surface, track.id, "down", 0.0, 0.0, x=219.0), [
    @element.EmittedEvent::change_number(100.0),
  ])
  ignore(slider_pan(surface, track.id, "up", 0.0, 0.0))
}

///|
test "slider range value: two thumbs, focus picks the keyed one" {
  let surface = slider_surface(9, [("value", Json(slider_pair(20.0, 80.0)))])
  assert_eq(surface.number_value(9), 80.0)
  let (_, _, _, start_anchor, start_thumb, _, _) = slider_parts(surface, 9)
  assert_eq(start_anchor.hidden, false)
  assert_eq(start_thumb.role, @core.AX_ROLE_ADJUSTABLE)
  assert_eq(start_thumb.focusable, true)
  assert_eq(start_thumb.value, Some(Number(20.0)))
  // The root's keys move the end.
  assert_eq(surface.key_down(9, "ArrowLeft"), [
    slider_change_pair(20.0, 79.0),
    slider_end_pair(20.0, 79.0),
  ])
  // With the start thumb focused, its keys move the start.
  ignore(surface.focus(start_thumb.id, true))
  assert_eq(surface.key_down(start_thumb.id, "ArrowRight"), [
    slider_change_pair(21.0, 80.0),
    slider_end_pair(21.0, 80.0),
  ])
  // The start stops at the end.
  assert_eq(surface.key_down(start_thumb.id, "End"), [
    slider_change_pair(80.0, 80.0),
    slider_end_pair(80.0, 80.0),
  ])
  ignore(surface.focus(start_thumb.id, false))
  assert_eq(surface.key_down(9, "Home"), [
    slider_change_pair(20.0, 20.0),
    slider_end_pair(20.0, 20.0),
  ])
}

///|
test "slider range drag on the track moves the thumb it goes toward" {
  let surface = slider_surface(10, [
    ("default_value", Json(slider_pair(40.0, 60.0))),
  ])
  let (track, _, _, _, _, _, _) = slider_parts(surface, 10)
  slider_layout(surface, 10, 100.0, 10.0)
  // Nearer the start: the start jumps under the pointer.
  assert_eq(slider_pan(surface, track.id, "down", 0.0, 0.0, x=30.0), [
    slider_change_pair(30.0, 60.0),
  ])
  assert_eq(slider_pan(surface, track.id, "move", -10.0, 0.0), [
    slider_change_pair(20.0, 60.0),
  ])
  // Kept: going back up past the end stops at it.
  assert_eq(slider_pan(surface, track.id, "move", 70.0, 0.0), [
    slider_change_pair(60.0, 60.0),
  ])
  assert_eq(slider_pan(surface, track.id, "up", 0.0, 0.0), [
    slider_end_pair(60.0, 60.0),
  ])
  // Two thumbs at one value: the first move picks the one that can go.
  let (_, _, _, _, _, _, end_thumb) = slider_parts(surface, 10)
  ignore(slider_pan(surface, end_thumb.id, "down", 0.0, 0.0))
  assert_eq(slider_pan(surface, end_thumb.id, "move", -10.0, 0.0), [
    slider_change_pair(50.0, 60.0),
  ])
  ignore(slider_pan(surface, end_thumb.id, "up", 0.0, 0.0))
}

///|
test "slider places the range part and the thumbs by percentages" {
  let surface = slider_surface(11, [("default_value", Number(25.0))])
  let (_, _, range, _, _, end_anchor, _) = slider_parts(surface, 11)
  ignore(surface.take_ops())
  assert_eq(surface.key_down(11, "PageUp"), [
    @element.EmittedEvent::change_number(35.0),
    slider_end_n(35.0),
  ])
  let pct = (f : Double) => {
    @spec.PERCENT_BASE.to_double() + f * @spec.PERCENT_SCALE.to_double()
  }
  let layouts : Map[Int32, Array[(Int32, Double)]] = Map([])
  for op in surface.take_ops() {
    if op is SetBaseLayout(id~, props~) {
      layouts[id] = props
    }
  }
  match layouts.get(range.id) {
    Some(props) => {
      assert_true(props.contains((@core.PROP_INSET_INLINE_START, pct(0.0))))
      assert_true(props.contains((@core.PROP_INSET_INLINE_END, pct(0.65))))
    }
    None => fail("range part not placed")
  }
  match layouts.get(end_anchor.id) {
    Some(props) =>
      assert_true(props.contains((@core.PROP_INSET_INLINE_START, pct(0.35))))
    None => fail("thumb not placed")
  }
}

///|
test "slider vertical axis: up raises, scale prop is read" {
  let surface = slider_surface(12, [
    ("axis", String("\"vertical\"")),
    ("scale", String("\"logarithmic\"")),
    ("min", Number(1.0)),
    ("max", Number(1000.0)),
    ("step", Number(0.0)),
    ("default_value", Number(1.0)),
  ])
  let (track, _, _, _, _, _, _) = slider_parts(surface, 12)
  slider_layout(surface, 12, 20.0, 300.0)
  // At the bottom: min, no jump.
  ignore(slider_pan(surface, track.id, "down", 0.0, 0.0, y=300.0))
  let events = slider_pan(surface, track.id, "move", 0.0, -200.0)
  assert_eq(events.length(), 1)
  match events[0].number {
    Some(n) => assert_true(slider_near(n, 100.0))
    None => fail("no number")
  }
  ignore(slider_pan(surface, track.id, "up", 0.0, 0.0))
}

///|
test "slider follows default_value until the user changes it" {
  let g = @reactive.Graph::new()
  let seed = g.signal(@element.SliderValue::Single(25.0))
  let cx = @element.Scope::new(graph=g)
  let el = @element.Slider::view(
    {
      ..@element.SliderProps::default(),
      default_value: @element.Prop::bound(g, () => seed.get()),
    },
    cx,
  )
  assert_eq(el.value, Some(@element.Number(25.0)))
  // The guest sets props after it makes the node: a later default shows.
  ignore(seed.set(Single(75.0)))
  assert_eq(el.value, Some(@element.Number(75.0)))
}

///|
test "slider own keeps the user's value over default_value" {
  let surface = slider_surface(13, [("default_value", Number(30.0))])
  assert_eq(surface.number_value(13), 30.0)
  assert_eq(surface.key_down(13, "ArrowUp"), [
    @element.EmittedEvent::change_number(31.0),
    slider_end_n(31.0),
  ])
  match surface.set_prop(13, "default_value", Some(Number(5.0))) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  assert_eq(surface.number_value(13), 31.0)
}
