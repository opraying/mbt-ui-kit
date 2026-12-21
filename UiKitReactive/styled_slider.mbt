///|
/// Self-drawn (Styled) slider: every pixel comes from the caller's skin part
/// classes (`root` / `track` / `range` / `thumb`); no native slider widget is
/// involved. Pointer press/drag and WAI-ARIA keys drive `SliderModel`
/// (`UiKitBehaviors`), so stepping, clamping and key handling match the
/// headless model exactly.
///
/// Geometry: the root measures its own width through the `layout` event
/// and the thumb its own width, so a pointer x maps to the fraction
/// `(x - thumb/2) / (width - thumb)` — the same position the thumb is drawn
/// at (range `flex_grow = f`, thumb, rest `flex_grow = 1 - f`).
///
/// The geometry cells must outlive re-renders of the same instance (a value
/// change re-renders, the frame usually does not), so callers keep one
/// `SliderGeometry` per mounted instance.

///|
/// Per-instance measured geometry and drag state of a `styled_slider`.
pub(all) struct SliderGeometry {
  track_w : Ref[Double]
  thumb_w : Ref[Double]
  dragging : Ref[Bool]
}

///|
/// Fresh, unmeasured geometry.
pub fn SliderGeometry::new() -> SliderGeometry {
  { track_w: Ref(0.0), thumb_w: Ref(0.0), dragging: Ref(false), }
}

///|
/// Geometry over caller-owned cells (e.g. per-instance bag cells).
pub fn SliderGeometry::of_cells(
  track_w~ : Ref[Double],
  thumb_w~ : Ref[Double],
  dragging~ : Ref[Bool],
) -> SliderGeometry {
  { track_w, thumb_w, dragging, }
}

///|
/// Fraction `[0, 1]` under local pointer `x` (unmeasured width falls back to
/// `SLIDER_FALLBACK_LENGTH`).
pub fn SliderGeometry::fraction_at(self : SliderGeometry, x : Double) -> Double {
  let w = if self.track_w.val > 0.0 {
    self.track_w.val
  } else {
    @UiKitBehaviors.SLIDER_FALLBACK_LENGTH
  }
  let t = self.thumb_w.val.max(0.0).min(w)
  let usable = w - t
  if usable <= 0.0 {
    return 0.0
  }
  ((x - t / 2.0) / usable).max(0.0).min(1.0)
}

///|
fn slider_ratio(v : Double, min : Double, max : Double) -> Double {
  if max <= min {
    0.0
  } else {
    ((v - min) / (max - min)).max(0.0).min(1.0)
  }
}

///|
fn parse_xy_payload(raw : String) -> (Double, Double)? {
  let parts : Array[String] = []
  for p in raw.split(",") {
    parts.push(p.to_owned())
  }
  if parts.length() < 2 {
    return None
  }
  match (parse_slider_double(parts[0]), parse_slider_double(parts[1])) {
    (Some(x), Some(y)) => Some((x, y))
    _ => None
  }
}

///|
fn parse_layout_w(raw : String) -> Double? {
  let parts : Array[String] = []
  for p in raw.split(",") {
    parts.push(p.to_owned())
  }
  if parts.length() != 4 {
    return None
  }
  parse_slider_double(parts[2])
}

///|
/// Self-drawn Styled slider (`role="slider"`). `value` is read at render
/// (and by `dyn_attr`, so a signal-backed getter updates in place).
/// `on_change` / `on_change_msg` fire with the snapped next value on press,
/// drag, arrow/Page/Home/End keys and a direct set-value (`change`); nothing
/// fires when `disabled`.
pub fn[Msg, R] styled_slider(
  value : () -> Double,
  geometry~ : SliderGeometry = SliderGeometry::new(),
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 1.0,
  disabled~ : Bool = false,
  root_class~ : String = "",
  track_class~ : String = "",
  range_class~ : String = "",
  thumb_class~ : String = "",
  accessibility_label~ : String? = None,
  on_change~ : ((Double) -> Unit)? = None,
  on_change_msg? : (Double) -> Msg,
  class~ : String = "",
  key? : String,
  testid? : String,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let ratio = fn() { slider_ratio(value(), min, max) }
  let model_of = fn() {
    @UiKitBehaviors.SliderModel::new(
      value=Single(value()),
      min~,
      max~,
      step~,
      disabled~,
    )
  }
  let deliver = fn(next : @UiKitBehaviors.SliderValue?) -> Msg? {
    match next {
      Some(v) => {
        let n = v.end()
        match on_change {
          Some(cb) => cb(n)
          None => ()
        }
        match on_change_msg {
          Some(f) => Some(f(n))
          None => None
        }
      }
      None => None
    }
  }
  let root_cls = if class.is_empty() {
    root_class
  } else if root_class.is_empty() {
    class
  } else {
    root_class + " " + class
  }
  let mut b : @Ui.ViewBuilder[Msg, R] = slider_el(
      "ui:row_button",
      "slider-root",
      role="slider",
      state=if disabled { "disabled" } else { "idle" },
      disabled~,
      class=root_cls,
      id~,
      testid?,
      key?,
      accessibility_label~,
    )
    .attr("aria-valuemin", min.to_string())
    .attr("aria-valuemax", max.to_string())
    .dyn_attr("aria-valuenow", fn() { value().to_string() })
    .on_ex("layout", fn(p) {
      match parse_layout_w(p.value()) {
        Some(w) => geometry.track_w.val = w
        None => ()
      }
      None
    })
  if !disabled {
    b = b
      .on_ex("pointerdown", fn(p) {
        match parse_xy_payload(p.value()) {
          Some((x, _)) => {
            geometry.dragging.val = true
            deliver(model_of().press_at_fraction(geometry.fraction_at(x)))
          }
          None => None
        }
      })
      .on_ex("pointermove", fn(p) {
        if !geometry.dragging.val {
          return None
        }
        match parse_xy_payload(p.value()) {
          Some((x, _)) =>
            deliver(model_of().drag_to_fraction(geometry.fraction_at(x)))
          None => None
        }
      })
      .on_ex("pointerup", fn(p) {
        if !geometry.dragging.val {
          return None
        }
        geometry.dragging.val = false
        match parse_xy_payload(p.value()) {
          Some((x, _)) =>
            deliver(model_of().drag_to_fraction(geometry.fraction_at(x)))
          None => None
        }
      })
      .on_ex("pointercancel", fn(_) {
        geometry.dragging.val = false
        None
      })
      .on_ex("keydown", fn(p) {
        let (handled, next) = model_of().handle_key(p.key())
        if handled {
          p.mark_default_prevented()
        }
        deliver(next)
      })
      // Direct set-value (assistive tech / automation, host `ChangeNum`):
      // snapped and clamped like a press at that value.
      .on_ex("change", fn(p) {
        match parse_slider_double(p.value()) {
          Some(v) if max > min =>
            deliver(model_of().press_at_fraction((v - min) / (max - min)))
          _ => None
        }
      })
  }
  let range : @Ui.ViewNode[Msg, R] = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "slider-range")
    .prop_str("class", range_class)
    .class_name(range_class)
    .dyn_attr("ui_prop:flex_grow", fn() { ratio().to_string() })
    .to_node()
  let thumb_cls = if thumb_class.is_empty() {
    "shrink-0"
  } else {
    thumb_class + " shrink-0"
  }
  let thumb : @Ui.ViewNode[Msg, R] = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "slider-thumb")
    .prop_str("class", thumb_cls)
    .class_name(thumb_cls)
    .on_ex("layout", fn(p) {
      match parse_layout_w(p.value()) {
        Some(w) => geometry.thumb_w.val = w
        None => ()
      }
      None
    })
    .to_node()
  let rest : @Ui.ViewNode[Msg, R] = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "slider-rest")
    .prop_str("class", "h-full")
    .dyn_attr("ui_prop:flex_grow", fn() { (1.0 - ratio()).max(0.0).to_string() })
    .to_node()
  // Rail: the track with the filled range; the thumb rides on an overlay row
  // (`absolute inset-0`) so its frame stays inside the root, never the 6pt rail.
  let track : @Ui.ViewNode[Msg, R] = @Ui.ViewBuilder::make("ui:hstack")
    .attr("data-slot", "slider-track")
    .prop_str("class", track_class)
    .class_name(track_class)
    .children([range, rest])
  let lead : @Ui.ViewNode[Msg, R] = @Ui.ViewBuilder::make("ui:vstack")
    .prop_str("class", "h-full")
    .dyn_attr("ui_prop:flex_grow", fn() { ratio().to_string() })
    .to_node()
  let tail : @Ui.ViewNode[Msg, R] = @Ui.ViewBuilder::make("ui:vstack")
    .prop_str("class", "h-full")
    .dyn_attr("ui_prop:flex_grow", fn() { (1.0 - ratio()).max(0.0).to_string() })
    .to_node()
  let overlay_cls = "absolute inset-0 flex-row items-center"
  let overlay : @Ui.ViewNode[Msg, R] = @Ui.ViewBuilder::make("ui:hstack")
    .attr("data-slot", "slider-thumb-row")
    .prop_str("class", overlay_cls)
    .class_name(overlay_cls)
    .children([lead, thumb, tail])
  b.children([track, overlay])
}

///|
fn slider_testid(testid : String?, id : String) -> String? {
  match testid {
    Some(t) if !t.is_empty() => Some(t)
    _ => if !id.is_empty() { Some(id) } else { None }
  }
}

///|
fn[Msg, R] slider_el(
  tag : String,
  slot : String,
  role~ : String = "",
  state~ : String = "",
  disabled~ : Bool = false,
  class~ : String = "",
  id~ : String = "",
  testid? : String,
  key? : String,
  accessibility_label~ : String? = None,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = @Ui.ViewBuilder::make(tag).attr(
    "data-slot", slot,
  )
  if !class.is_empty() {
    b = b.class_name(class).prop_str("class", class)
  }
  if !role.is_empty() {
    b = b.attr("role", role)
  }
  if !state.is_empty() {
    b = b.attr("data-state", state).prop_str("data_state", state)
  }
  if disabled {
    b = b.bool_attr("disabled", true).prop_bool("disabled", true)
  }
  match accessibility_label {
    Some(lbl) if !lbl.is_empty() => b = b.attr("aria-label", lbl)
    _ => ()
  }
  match slider_testid(testid, id) {
    Some(tid) => b = b.attr("data-testid", tid).prop_str("testid", tid)
    None => ()
  }
  match key {
    Some(k) if !k.is_empty() => b = b.key(k)
    _ => ()
  }
  b
}

///|
fn parse_slider_double(raw : String) -> Double? {
  let s = raw.trim().to_owned()
  if s.is_empty() {
    return None
  }
  let mut neg = false
  let mut started = false
  let mut seen_dot = false
  let mut frac_div = 1.0
  let mut acc = 0.0
  for ch in s {
    if !started && ch == '-' {
      neg = true
      started = true
    } else if ch >= '0' && ch <= '9' {
      started = true
      let d = (ch.to_int() - '0'.to_int()).to_double()
      if seen_dot {
        frac_div = frac_div * 10.0
        acc = acc + d / frac_div
      } else {
        acc = acc * 10.0 + d
      }
    } else if ch == '.' && !seen_dot {
      seen_dot = true
      started = true
    } else {
      return None
    }
  }
  if !started {
    None
  } else if neg {
    Some(-acc)
  } else {
    Some(acc)
  }
}
