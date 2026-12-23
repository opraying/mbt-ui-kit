///|
/// The side of a pane its line is on.
priv enum PaneSide {
  AtLeft
  AtRight
  AtTop
  AtBottom
}

///|
/// A pane edge that can be moved. `clamp` holds a size against the limits and
/// the room there is now.
priv struct PaneEdge {
  side : PaneSide
  get : () -> Double
  set : (Double) -> Unit
  clamp : (Double) -> Double
  reset : Double
  label : String
  testid : String
}

///|
/// Width and height of a `layout` payload (`x,y,w,h`).
fn parse_size(raw : String) -> (Double, Double)? {
  let parts = raw.split(",").to_array()
  if parts.length() < 4 {
    return None
  }
  let w = @string.parse_double(parts[2]) catch { _ => return None }
  let h = @string.parse_double(parts[3]) catch { _ => return None }
  Some((w, h))
}

///|
/// A pane of its own size with a line along one side. What is taken hold of is
/// wider than the line; it lies over the pane, so the line itself costs a point.
fn[Msg, R] sized_pane(
  edge : PaneEdge,
  content : @Ui.ViewNode[Msg, R],
  testid~ : String,
  on_settled? : (Double) -> Unit,
) -> @Ui.ViewNode[Msg, R] {
  let part = fn(key : String) { @skin.part_class(@skin.default_design(), key) }
  let upright = edge.side is (AtLeft | AtRight)
  let name = match edge.side {
    AtLeft => "Left"
    AtRight => "Right"
    AtTop => "Top"
    AtBottom => "Bottom"
  }
  // Which way the pane grows.
  let sign = if edge.side is (AtRight | AtBottom) { 1.0 } else { -1.0 }
  let now = fn() { (edge.clamp)((edge.get)()) }
  let settle = fn() { if on_settled is Some(f) { f(now()) } }
  let from : Ref[Double?] = Ref(None)
  // The pointer may leave the line on the way; it stays marked.
  let held = @Ui.owned_signal(false)
  let pan = fn(raw : String) {
    if from.val is Some(start) && parse_pan_deltas(raw) is Some((dx, dy)) {
      let by = if upright { dx } else { dy }
      (edge.set)((edge.clamp)(start + sign * by))
    }
  }
  let step = fn(to : Double) {
    (edge.set)((edge.clamp)(to))
    settle()
  }
  let grip : @Ui.ViewNode[Msg, R] = @UiKitAuthoring.comp_with_identity(
      @Ui.ViewBuilder::make("ui:row_button"),
      edge.testid,
      None,
      None,
    )
    .prop_str("class", part("split.grip" + name))
    .attr("role", "separator")
    .attr("aria-label", edge.label)
    .attr("aria-orientation", if upright { "vertical" } else { "horizontal" })
    .dyn_attr("aria-valuenow", fn() { now().round().to_int().to_string() })
    .prop_bool("pan_enabled", true)
    .prop_num("pan_threshold", 0.0)
    .prop_str("pan_axis", if upright { "horizontal" } else { "vertical" })
    .on_ex("pan_start", fn(ev) {
      from.val = Some(now())
      ignore(held.set(true))
      pan(ev.value())
      None
    })
    .on_ex("pan_move", fn(ev) {
      pan(ev.value())
      None
    })
    .on_ex("pan_end", fn(_) {
      if from.val is Some(_) {
        from.val = None
        ignore(held.set(false))
        settle()
      }
      None
    })
    // Taken away on the way: as if it had not been moved.
    .on_ex("pan_cancel", fn(_) {
      if from.val is Some(start) {
        from.val = None
        ignore(held.set(false))
        (edge.set)(start)
      }
      None
    })
    .on_ex("dblclick", fn(_) {
      step(edge.reset)
      None
    })
    .on_ex("keydown", fn(ev) {
      let by = sign * (if ev.shift_key() { 50.0 } else { 10.0 })
      match ev.key() {
        "ArrowLeft" if upright => step(now() - by)
        "ArrowRight" if upright => step(now() + by)
        "ArrowUp" if !upright => step(now() - by)
        "ArrowDown" if !upright => step(now() + by)
        "Home" => step(0.0)
        "End" => step(1.0e6)
        _ => return None
      }
      ev.mark_default_prevented()
      None
    })
    .children([
      @Ui.ViewBuilder::make("ui:vstack")
      .dyn_attr("ui_prop:class", fn() {
        part(
          (if upright { "split.lineUpright" } else { "split.lineFlat" }) +
          (if held.get() { "Held" } else { "" }),
        )
      })
      .to_node(),
    ])
  @UiKitAuthoring.comp_with_identity(
    @Ui.ViewBuilder::make("ui:vstack"),
    testid,
    None,
    None,
  )
  .prop_str(
    "class",
    part(if upright { "split.sized" } else { "split.sizedFlat" }),
  )
  .dyn_attr(if upright { "ui_prop:width" } else { "ui_prop:height" }, fn() {
    now().to_string()
  })
  .children([
    @Ui.ViewBuilder::make("ui:vstack")
    .prop_str("class", part("split.content" + name))
    .children([content]),
    grip,
  ])
}
