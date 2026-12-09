///|
fn hidden_now(ops : Array[@element.TreeOp], id : Int32) -> Bool? {
  let mut last : Bool? = None
  for op in ops {
    match op {
      SetHidden(id=i, hidden~) if i == id => last = Some(hidden)
      _ => ()
    }
  }
  last
}

///|
/// The `status_change` statuses routed since the last call.
fn statuses(s : @element.ComponentSurface) -> Array[String] {
  s
  .take_routed_events()
  .filter_map(e => {
    guard e.1.name == "status_change" && e.1.json is Some(String(st)) else {
      None
    }
    Some(st)
  })
}

///|
test "avatar: image role labeled by name; initials in the fallback; an image part over it" {
  let s = kit()
  make(s, 9, "Avatar")
  let fallback = @element.FIRST_PART_ID
  let initials = fallback + 1
  let image = fallback + 2
  let ops = s.take_ops()
  assert_true(ops.contains(SetRole(id=9, role=@core.AX_ROLE_IMAGE)))
  assert_true(ops.contains(Insert(parent=9, child=fallback, before=-1)))
  assert_true(ops.contains(Create(id=image, kind=Image)))
  assert_true(ops.contains(Insert(parent=9, child=image, before=-1)))
  // No source: the image part is hidden and loads nothing.
  assert_eq(hidden_now(ops, image), Some(true))
  assert_false(
    ops.iter().any(op => op is SetImageSource(id=i, ..) && i == image),
  )
  assert_eq(s.slot(9, "fallback"), Some({ parent: fallback, before: -1, }))
  assert_eq(s.slot(9, "children"), Some({ parent: 9, before: -1, }))
  set(s, 9, "name", Some(String("Ada Lovelace")))
  let ops = s.take_ops()
  assert_true(ops.contains(SetAccessibilityLabel(id=9, label="Ada Lovelace")))
  assert_true(ops.contains(SetText(id=initials, text="AL")))
}

///|
test "avatar: src loads in the image part; its load events drive the status" {
  let s = kit()
  make(s, 9, "Avatar")
  let fallback = @element.FIRST_PART_ID
  let image = fallback + 2
  ignore(s.take_ops())
  set(s, 9, "src", Some(String("https://example.com/ada.png")))
  let ops = s.take_ops()
  assert_true(
    ops.contains(SetImageSource(id=image, uri="https://example.com/ada.png")),
  )
  assert_eq(hidden_now(ops, image), Some(false))
  assert_eq(statuses(s), ["loading"])
  // The host's load start says nothing new.
  ignore(s.image_load(image, Loading))
  assert_eq(statuses(s), [])
  // Loaded: the fallback goes, the image part shows `data-loaded`.
  let (taken, _) = s.image_load(image, Loaded)
  assert_true(taken)
  let ops = s.take_ops()
  assert_eq(hidden_now(ops, fallback), Some(true))
  assert_true(ops.contains(SetData(id=image, names=["loaded"])))
  assert_eq(statuses(s), ["loaded"])
  // Another source loads from the start; it fails: the fallback is back.
  set(s, 9, "src", Some(String("asset:/missing.png")))
  ignore(s.image_load(image, Error))
  assert_eq(hidden_now(s.take_ops(), fallback), Some(false))
  assert_eq(statuses(s), ["loading", "error"])
  // No source any more: idle.
  set(s, 9, "src", Some(String("")))
  let ops = s.take_ops()
  assert_true(ops.contains(SetImageSource(id=image, uri="")))
  assert_eq(hidden_now(ops, image), Some(true))
  assert_eq(statuses(s), ["idle"])
  // Not a part of a component: nobody hears it.
  assert_eq(s.image_load(9, Loaded), (false, []))
}

///|
test "avatar: the fallback waits fallback_delay while the image loads" {
  let s = kit()
  make(s, 9, "Avatar")
  let fallback = @element.FIRST_PART_ID
  let image = fallback + 2
  set(s, 9, "fallback_delay", Some(Number(200.0)))
  ignore(s.take_ops())
  set(s, 9, "src", Some(String("a.png")))
  assert_eq(hidden_now(s.take_ops(), fallback), Some(true))
  assert_eq(s.timer_wait_ms(0.0), Some(200.0))
  // Loaded in time: it never showed.
  ignore(s.image_load(image, Loaded))
  assert_eq(s.timer_wait_ms(0.0), None)
  set(s, 9, "src", Some(String("b.png")))
  ignore(s.take_ops())
  assert_true(s.tick_timers(200.0))
  assert_eq(hidden_now(s.take_ops(), fallback), Some(false))
  // An endless delay: no fallback while it loads.
  set(s, 9, "fallback_delay", Some(Number(3.0e9)))
  assert_eq(hidden_now(s.take_ops(), fallback), Some(true))
  assert_eq(s.timer_wait_ms(200.0), None)
}

///|
test "avatar: an empty label makes it decorative" {
  let s = kit()
  make(s, 9, "Avatar")
  ignore(s.take_ops())
  set(s, 9, "name", Some(String("Ada")))
  set(s, 9, "accessibilityLabel", Some(String("")))
  ignore(s.take_ops())
  assert_true(s.nodes.get(9).unwrap().element.ax_hidden())
  set(s, 9, "accessibilityLabel", None)
  assert_false(s.nodes.get(9).unwrap().element.ax_hidden())
}

///|
test "image part: source reports loading or idle, then the host's states" {
  let cx = @element.Scope::new()
  let seen : Array[String] = []
  let src = cx.graph.signal("")
  let el = @element.Element::image(cx)
    .on_load_state(st => seen.push(st.name()))
    .source(() => src.get())
  assert_eq(el.kind, Image)
  ignore(src.set("a.png"))
  assert_eq(el.image_source(), "a.png")
  ignore(src.set(""))
  assert_eq(seen, ["loading", "idle"])
  // Bound before the listener: the listener hears it is loading.
  let late : Array[String] = []
  ignore(
    @element.Element::image(cx)
    .source(() => "b.png")
    .on_load_state(st => late.push(st.name())),
  )
  assert_eq(late, ["loading"])
}
