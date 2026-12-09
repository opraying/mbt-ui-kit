///|
/// A carousel on node 90 with `init` props and `n` guest slides (nodes
/// 1000…), each wrapped in a slide part.
fn car(
  n : Int32,
  init : Array[(String, @element.PropValue)],
) -> @element.ComponentSurface raise {
  let s = kit()
  make(s, 90, "Carousel")
  for p in init {
    set(s, 90, p.0, Some(p.1))
  }
  for i in 0..<n {
    let (target, _) = s.insert_child(90, 1000 + i, 0)
    assert_eq(target, None)
  }
  s
}

///|
fn car_root(s : @element.ComponentSurface) -> @element.Element raise {
  match s.nodes.get(90) {
    Some(inst) => inst.element
    None => fail("no carousel")
  }
}

///|
/// The track (in the viewport), previous, next and pagination parts.
fn car_parts(
  s : @element.ComponentSurface,
) -> (@element.Element, @element.Element, @element.Element, @element.Element) raise {
  let parts = car_root(s).parts()
  (parts[0].parts()[0], parts[1], parts[2], parts[3])
}

///|
/// The slide parts, in order.
fn car_slides(s : @element.ComponentSurface) -> Array[@element.Element] raise {
  car_parts(s).0.parts()
}

///|
fn carousel_settle(el : @element.Element) -> Unit {
  for _ in 0..<600 {
    if !el.step_motion(1.0 / 60.0) {
      break
    }
  }
}

///|
fn carousel_pan(
  phase : String,
  dx : Double,
  velocity : Double,
) -> @element.PanSample {
  // One move from the down: the translation is the move (the track claims
  // a drag once it passed the slop along its axis).
  @element.PanSample::make(phase, dx, 0.0, dx, 0.0, velocity, 0.0, 0.0, 0.0)
}

///|
/// The host laid the viewport part out `w`x`h` (`on_layout`).
fn car_layout(
  s : @element.ComponentSurface,
  w : Double,
  h : Double,
) -> Unit raise {
  let viewport = car_root(s).parts()[0]
  ignore(
    s.deliver_layouts([
      (viewport.id, @element.LayoutFrame::new(x=0.0, y=0.0, width=w, height=h)),
    ]),
  )
}

///|
/// The host laid the slide parts out at `xs`, `w` wide.
fn car_layout_slides(
  s : @element.ComponentSurface,
  xs : Array[Double],
  w : Double,
) -> Unit raise {
  let slides = car_slides(s)
  ignore(
    s.deliver_layouts(
      xs.mapi((i, x) => {
        (
          slides[i].id,
          @element.LayoutFrame::new(x~, y=0.0, width=w, height=100.0),
        )
      }),
    ),
  )
}

///|
/// Three 200-point slides under an app `index` of 0.
fn carousel_surface() -> @element.ComponentSurface raise {
  car(3, [("index", Number(0.0)), ("slide_size", Number(200.0))])
}

///|
fn carousel_surface_track(
  s : @element.ComponentSurface,
) -> @element.Element raise {
  car_parts(s).0
}

///|
fn car_change(i : Double) -> @element.EmittedEvent {
  @element.EmittedEvent::change_number(i)
}

///|
test "track: rests held to the range, shared rests are one stop" {
  // Three per view in a 300-point viewport: the last two rest with the third.
  let t = @element.CarouselTrack::new(5, 100.0, 0.0, 300.0)
  assert_eq(t.snaps, [0.0, 100.0, 200.0, 200.0, 200.0])
  assert_eq(t.max, 200.0)
  assert_eq(t.period, None)
  assert_eq(t.first_at(4), 2)
  assert_eq(t.step_from(5, 0, true, false), Some(1))
  assert_eq(t.step_from(5, 2, true, false), None)
  assert_eq(t.step_from(5, 4, false, false), Some(1))
  assert_eq(t.step_from(5, 2, true, true), Some(0))
  assert_eq(t.step_from(5, 0, false, true), Some(2))
  assert_eq(t.last_stop(5), Some(2))
  assert_eq(t.nearest(160.0), Some(2))
  assert_eq(t.nearest(40.0), Some(0))
  // One slide per fling; a slow release takes the nearest.
  assert_eq(t.release(5, 0, 40.0, 600.0), Some(1))
  assert_eq(t.release(5, 0, 40.0, 0.0), Some(0))
  assert_eq(t.release(5, 1, 160.0, 0.0), Some(2))
  assert_eq(t.release(5, 2, 220.0, 900.0), Some(2))
  assert_eq(t.rubber(-100.0), -35.0)
  assert_eq(t.rubber(300.0), 235.0)
  assert_eq(t.rubber(150.0), 150.0)
  // With a gap: the content ends at the last slide, not its gap.
  let g = @element.CarouselTrack::new(3, 110.0, 10.0, 100.0)
  assert_eq(g.snaps, [0.0, 110.0, 220.0])
  // Unknown step: one slide at a time, around the ends while looping.
  let u = @element.CarouselTrack::new(3, 0.0, 0.0, 0.0)
  assert_eq(u.snaps, [])
  assert_eq(u.step_from(3, 2, true, false), None)
  assert_eq(u.step_from(3, 2, true, true), Some(0))
  assert_eq(u.step_from(3, 0, false, true), Some(2))
  assert_eq(u.last_stop(3), Some(2))
  assert_eq(u.step_from(1, 0, true, true), None)
}

///|
test "track: measured slides of any length rest where they start" {
  // Laid out from x = 10: 100, 50 and 100 wide, 10 apart, in 150 points.
  let t = @element.CarouselTrack::from_frames(
    [(10.0, 100.0), (120.0, 50.0), (180.0, 100.0)],
    150.0,
  )
  assert_eq(t.snaps, [0.0, 110.0, 120.0])
  assert_eq(t.max, 120.0)
  assert_eq(t.slides, [(0.0, 100.0), (110.0, 50.0), (170.0, 100.0)])
}

///|
test "track: a seamless loop repeats the rests every period" {
  let t = @element.CarouselTrack::new(3, 100.0, 0.0, 100.0, looping=true)
  assert_eq(t.period, Some(300.0))
  assert_eq(t.snaps, [0.0, 100.0, 200.0])
  // Past the last slide is the first, one period on.
  assert_eq(t.nearest_at(290.0), Some((0, 300.0)))
  assert_eq(t.cycle_of(290.0), 1)
  assert_eq(t.cycle_of(-90.0), -1)
  assert_eq(t.rest_toward(0, 200.0, 1), Some(300.0))
  assert_eq(t.rest_toward(2, 0.0, -1), Some(-100.0))
  assert_eq(t.rubber(-150.0), -150.0)
  // Each slide is drawn in the period nearest the viewport's center.
  assert_eq(t.shift(0, 200.0), 300.0)
  assert_eq(t.shift(2, 200.0), 0.0)
  assert_eq(t.shift(2, -100.0), -300.0)
  // A fling crosses the seam; a slow release rests on the nearest.
  assert_eq(t.release_at(3, 2, 210.0, 900.0), Some((0, 300.0)))
  assert_eq(t.release_at(3, 2, 230.0, 0.0), Some((2, 200.0)))
  // Too few slides to span the viewport and one more: not seamless.
  let short = @element.CarouselTrack::new(2, 100.0, 0.0, 150.0, looping=true)
  assert_eq(short.period, None)
}

///|
test "carousel slides: each child in a slide part named by its place" {
  let s = car(0, [("slide_class", Number(12.0))])
  assert_eq(car_slides(s).length(), 0)
  for i in 0..<3 {
    ignore(s.insert_child(90, 1000 + i, 0))
  }
  let ops = s.take_ops()
  let slides = car_slides(s)
  assert_eq(slides.length(), 3)
  for i, el in slides {
    assert_eq(el.role, @core.AX_ROLE_GROUP)
    assert_true(ops.contains(Insert(parent=el.id, child=1000 + i, before=-1)))
    assert_true(ops.contains(SetStyle(id=el.id, style=12)))
  }
  assert_true(
    ops.contains(SetAccessibilityLabel(id=slides[1].id, label="2 of 3")),
  )
  // A fourth slide: each is named again.
  ignore(s.insert_child(90, 1003, 0))
  let ops = s.take_ops()
  assert_true(
    ops.contains(SetAccessibilityLabel(id=slides[0].id, label="1 of 4")),
  )
  // Before layout a slide is the viewport's width over slides per view;
  // laid out, the points.
  let full = @spec.PERCENT_BASE.to_double() + @spec.PERCENT_SCALE.to_double()
  assert_eq(slides[0].layout_value(@core.PROP_WIDTH), Some(full))
  assert_eq(slides[0].layout_value(@core.PROP_SHRINK), Some(0.0))
  set(s, 90, "slides_per_view", Some(Number(2.0)))
  set(s, 90, "gap", Some(Number(10.0)))
  car_layout(s, 210.0, 100.0)
  assert_eq(slides[0].layout_value(@core.PROP_WIDTH), Some(100.0))
  set(s, 90, "axis", Some(String("vertical")))
  assert_eq(slides[0].layout_value(@core.PROP_WIDTH), None)
  assert_eq(slides[0].layout_value(@core.PROP_HEIGHT), Some(45.0))
}

///|
test "carousel one slide: the controls are disabled and report nothing" {
  let s = car(1, [])
  let root = car_root(s)
  assert_eq(root.role, @core.AX_ROLE_REGION)
  assert_eq(root.value, Some(@element.Number(0.0)))
  let (_, prev, next, pagination) = car_parts(s)
  assert_true(prev.disabled)
  assert_true(next.disabled)
  assert_true(pagination.hidden)
  assert_eq(s.press(next.id), [])
  assert_eq(s.press(prev.id), [])
}

///|
test "carousel uncontrolled: controls and keys step, Home and End jump" {
  let s = car(3, [])
  let (_, prev, next, _) = car_parts(s)
  assert_true(prev.disabled)
  assert_eq(s.press(next.id), [car_change(1.0)])
  assert_eq(s.number_value(90), 1.0)
  assert_false(prev.disabled)
  assert_eq(s.press(prev.id), [car_change(0.0)])
  assert_eq(s.key(90, "ArrowRight").1, [car_change(1.0)])
  assert_eq(s.key(90, "End").1, [car_change(2.0)])
  assert_true(next.disabled)
  assert_eq(s.press(next.id), [])
  assert_eq(s.key(90, "ArrowRight").1, [])
  // Keys on a control reach the carousel.
  assert_eq(s.key(prev.id, "Home").1, [car_change(0.0)])
  // A slide removed while shown: held to the slides there are.
  assert_eq(s.key(90, "End").1, [car_change(2.0)])
  assert_true(s.remove_child(1002))
  assert_eq(s.number_value(90), 1.0)
}

///|
test "carousel looping wraps both ways" {
  let s = car(3, [("looping", Bool(true))])
  let (_, prev, next, _) = car_parts(s)
  assert_eq(s.press(prev.id), [car_change(2.0)])
  assert_eq(s.press(next.id), [car_change(0.0)])
  assert_eq(s.key(90, "ArrowLeft").1, [car_change(2.0)])
}

///|
test "carousel vertical: Up and Down step, Left and Right are not its keys" {
  let s = car(3, [("axis", String("vertical")), ("slide_size", Number(50.0))])
  let (track, _, _, _) = car_parts(s)
  let (handled, events) = s.key(90, "ArrowDown")
  assert_true(handled)
  assert_eq(events, [car_change(1.0)])
  carousel_settle(track)
  assert_eq(track.translation(), (0.0, -50.0))
  let (handled, _) = s.key(90, "ArrowRight")
  assert_false(handled)
  assert_eq(s.key(90, "ArrowUp").1, [car_change(0.0)])
}

///|
test "carousel controlled: reports the change and shows the app's index" {
  let s = car(3, [("index", Number(0.0))])
  let (_, _, next, _) = car_parts(s)
  assert_eq(s.press(next.id), [car_change(1.0)])
  assert_eq(s.number_value(90), 0.0)
  set(s, 90, "index", Some(Number(1.0)))
  assert_eq(s.number_value(90), 1.0)
  // A new index of the app's reports nothing.
  set(s, 90, "index", Some(Number(2.0)))
  assert_eq(s.number_value(90), 2.0)
}

///|
test "carousel springs the track to the slide; opens on default_index" {
  let s = car(4, [("slide_size", Number(100.0)), ("default_index", Number(2.0))])
  let (track, _, next, _) = car_parts(s)
  assert_eq(s.number_value(90), 2.0)
  assert_eq(track.translation(), (-200.0, 0.0))
  assert_false(track.motion_springing())
  assert_eq(s.press(next.id), [car_change(3.0)])
  assert_true(track.motion_springing())
  carousel_settle(track)
  assert_eq(track.translation(), (-300.0, 0.0))
  // Slides twice as long: on the same slide at once.
  set(s, 90, "slide_size", Some(Number(200.0)))
  assert_false(track.motion_springing())
  assert_eq(track.translation(), (-600.0, 0.0))
  // Once moved, `default_index` is no longer its index.
  set(s, 90, "default_index", Some(Number(0.0)))
  assert_eq(s.number_value(90), 3.0)
}

///|
test "carousel with no step yet: the layout inset moves the track by viewports" {
  let s = car(3, [("gap", Number(10.0))])
  let (track, _, next, _) = car_parts(s)
  ignore(s.take_ops())
  ignore(s.press(next.id))
  let ops = s.take_ops()
  // Back one viewport (the signed percent window), and one gap.
  let back = -(@spec.PERCENT_BASE.to_double() + @spec.PERCENT_SCALE.to_double())
  assert_true(
    ops.contains(
      SetBaseLayout(id=track.id, props=[
        (@core.PROP_FLEX_DIR, @spec.ENUMS_FLEX_DIR_ROW.to_double()),
        (@core.PROP_GAP, 10.0),
        (@core.PROP_INSET_L, back),
        (@core.PROP_INSET_T, 0.0),
      ]),
    ),
  )
  assert_eq(track.translation(), (-10.0, 0.0))
  // Laid out, the 200-point viewport gives the step: the translation takes
  // over, at once.
  car_layout(s, 200.0, 100.0)
  assert_eq(track.translation(), (-210.0, 0.0))
  assert_false(track.motion_springing())
  assert_true(
    s
    .take_ops()
    .contains(
      SetBaseLayout(id=track.id, props=[
        (@core.PROP_FLEX_DIR, @spec.ENUMS_FLEX_DIR_ROW.to_double()),
        (@core.PROP_GAP, 10.0),
        (@core.PROP_INSET_L, 0.0),
        (@core.PROP_INSET_T, 0.0),
      ]),
    ),
  )
}

///|
test "carousel measures its slides: the rests are where they are laid out" {
  let s = car(3, [])
  let (track, _, next, _) = car_parts(s)
  car_layout(s, 200.0, 100.0)
  // The app's classes made them 150 wide, 10 apart, after a 20-point inset.
  car_layout_slides(s, [20.0, 180.0, 340.0], 150.0)
  assert_eq(s.press(next.id), [car_change(1.0)])
  carousel_settle(track)
  assert_eq(track.translation(), (-160.0, 0.0))
  // The end of the range: the last slide's end at the viewport's.
  assert_eq(s.press(next.id), [car_change(2.0)])
  carousel_settle(track)
  assert_eq(track.translation(), (-270.0, 0.0))
}

///|
test "carousel swipe: follows the finger, snaps on release, one per fling" {
  let s = car(3, [])
  let (track, _, _, _) = car_parts(s)
  let id = track.id
  // The 200-point viewport is the step.
  car_layout(s, 200.0, 100.0)
  assert_eq(s.pan_sample(id, carousel_pan("down", 0.0, 0.0)), [])
  assert_eq(s.pan_sample(id, carousel_pan("move", -120.0, 0.0)), [
    @element.EmittedEvent::named("drag_start"),
  ])
  assert_eq(track.translation(), (-120.0, 0.0))
  assert_eq(s.pan_sample(id, carousel_pan("up", 0.0, 0.0)), [
    @element.EmittedEvent::named("drag_end"),
    car_change(1.0),
  ])
  assert_eq(s.number_value(90), 1.0)
  carousel_settle(track)
  assert_eq(track.translation(), (-200.0, 0.0))
  // A short fling moves one slide.
  ignore(s.pan_sample(id, carousel_pan("down", 0.0, 0.0)))
  ignore(s.pan_sample(id, carousel_pan("move", -30.0, 0.0)))
  assert_eq(s.pan_sample(id, carousel_pan("up", 0.0, -800.0)), [
    @element.EmittedEvent::named("drag_end"),
    car_change(2.0),
  ])
  carousel_settle(track)
  // Past the end: rubber-banded, back on release, no change.
  ignore(s.pan_sample(id, carousel_pan("down", 0.0, 0.0)))
  ignore(s.pan_sample(id, carousel_pan("move", -100.0, 0.0)))
  assert_eq(track.translation(), (-435.0, 0.0))
  assert_eq(s.pan_sample(id, carousel_pan("up", 0.0, 0.0)), [
    @element.EmittedEvent::named("drag_end"),
  ])
  carousel_settle(track)
  assert_eq(track.translation(), (-400.0, 0.0))
  // A tap is no drag.
  ignore(s.pan_sample(id, carousel_pan("down", 0.0, 0.0)))
  assert_eq(s.pan_sample(id, carousel_pan("up", 0.0, 0.0)), [])
}

///|
test "carousel seamless loop: the slides cross the seam, the track stays near the middle" {
  let s = car(3, [("looping", Bool(true))])
  let (track, prev, next, _) = car_parts(s)
  car_layout(s, 100.0, 100.0)
  car_layout_slides(s, [0.0, 100.0, 200.0], 100.0)
  let slides = car_slides(s)
  // Back from the first: the last slide comes in from before it.
  assert_eq(s.press(prev.id), [car_change(2.0)])
  carousel_settle(track)
  assert_eq(track.translation(), (-200.0, 0.0))
  // The first slide is drawn a period on, after the last.
  assert_eq(slides[0].translation(), (300.0, 0.0))
  assert_eq(slides[2].translation(), (0.0, 0.0))
  // On from the last: the first comes in after it.
  assert_eq(s.press(next.id), [car_change(0.0)])
  carousel_settle(track)
  assert_eq(track.translation(), (0.0, 0.0))
  assert_eq(slides[2].translation(), (-300.0, 0.0))
  // A drag back across the seam rests on the last slide.
  ignore(s.pan_sample(track.id, carousel_pan("down", 0.0, 0.0)))
  ignore(s.pan_sample(track.id, carousel_pan("move", 60.0, 0.0)))
  assert_eq(track.translation(), (60.0, 0.0))
  assert_eq(s.pan_sample(track.id, carousel_pan("up", 0.0, 0.0)), [
    @element.EmittedEvent::named("drag_end"),
    car_change(2.0),
  ])
  carousel_settle(track)
  assert_eq(track.translation(), (100.0, 0.0))
  assert_eq(slides[2].translation(), (-300.0, 0.0))
}

///|
test "carousel controlled swipe: shown until answered, back if the app keeps its index" {
  let s = carousel_surface()
  let track = carousel_surface_track(s)
  assert_eq(s.pan_sample(track.id, carousel_pan("down", 0.0, 0.0)), [])
  assert_eq(s.pan_sample(track.id, carousel_pan("move", -150.0, 0.0)), [
    @element.EmittedEvent::named("drag_start"),
  ])
  assert_eq(s.pan_sample(track.id, carousel_pan("up", 0.0, 0.0)), [
    @element.EmittedEvent::named("drag_end"),
    car_change(1.0),
  ])
  assert_eq(s.number_value(90), 1.0)
  carousel_settle(track)
  assert_eq(track.translation(), (-200.0, 0.0))
  // The guest heard the change and had its turn; the app kept 0: the
  // track springs back.
  assert_false(s.run_after_answer())
  s.note_delivered()
  assert_true(s.run_after_answer())
  assert_eq(s.number_value(90), 0.0)
  assert_true(track.motion_springing())
  carousel_settle(track)
  assert_eq(track.translation(), (0.0, 0.0))
  // The app follows: it stays.
  ignore(s.pan_sample(track.id, carousel_pan("down", 0.0, 0.0)))
  ignore(s.pan_sample(track.id, carousel_pan("move", -150.0, 0.0)))
  ignore(s.pan_sample(track.id, carousel_pan("up", 0.0, 0.0)))
  carousel_settle(track)
  set(s, 90, "index", Some(Number(1.0)))
  s.note_delivered()
  assert_true(s.run_after_answer())
  assert_eq(s.number_value(90), 1.0)
  assert_false(track.motion_springing())
  assert_eq(track.translation(), (-200.0, 0.0))
}

///|
test "carousel pagination: a dot per slide, an indicator on the dot shown" {
  let s = car(3, [("pagination", Bool(true))])
  let (_, _, _, pagination) = car_parts(s)
  assert_false(pagination.hidden)
  assert_eq(pagination.role, @core.AX_ROLE_GROUP)
  // The dots, then the indicator.
  let parts = pagination.parts()
  assert_eq(parts.length(), 4)
  let dots = [parts[0], parts[1], parts[2]]
  let indicator = parts[3]
  let selected = (el : @element.Element) => {
    (el.states & @element.STATE_SELECTED) != 0
  }
  assert_true(selected(dots[0]))
  // No indicator without its class.
  assert_true(indicator.hidden)
  set(s, 90, "indicator_class", Some(Number(12.0)))
  ignore(s.take_ops())
  assert_false(indicator.hidden)
  assert_eq(s.press(dots[2].id), [car_change(2.0)])
  assert_false(selected(dots[0]))
  assert_true(selected(dots[2]))
  assert_true(
    s
    .take_ops()
    .iter()
    .any(op => {
      op is Follow(id=i, target=t, ..) && i == indicator.id && t == dots[2].id
    }),
  )
  ignore(s.insert_child(90, 1003, 0))
  assert_eq(pagination.parts().length(), 5)
}

///|
test "carousel: a control turning disabled with the focus hands it to the carousel" {
  let s = car(2, [])
  let (_, _, next, _) = car_parts(s)
  ignore(s.focus(next.id, true))
  ignore(s.take_ops())
  assert_eq(s.press(next.id), [car_change(1.0)])
  assert_true(next.disabled)
  assert_true(s.take_ops().contains(Focus(id=90)))
}
