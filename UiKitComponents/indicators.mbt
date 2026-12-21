///|
/// Indicator catalog components (Styled): `Meter`, `Rating`,
/// `PageIndicator` (§6.6 gaps: platforms have a native control, the
/// catalog had none).

///|
/// HTML meter region tone: "good" when the value sits in the optimum
/// region, "warn" one region away, "danger" two away; "neutral" when no
/// thresholds are given.
fn meter_tone(
  value : Double,
  min : Double,
  max : Double,
  low : Double?,
  high : Double?,
  optimum : Double?,
) -> String {
  if low is None && high is None && optimum is None {
    return "neutral"
  }
  let lo = match low {
    Some(l) => if l < min { min } else if l > max { max } else { l }
    None => min
  }
  let hi = match high {
    Some(h) => if h > max { max } else if h < lo { lo } else { h }
    None => max
  }
  let opt = optimum.unwrap_or((min + max) / 2.0)
  // 0 = below low, 1 = between, 2 = above high
  let region = fn(v : Double) -> Int32 {
    if v < lo {
      0
    } else if v > hi {
      2
    } else {
      1
    }
  }
  let d = region(value) - region(opt)
  let dist = if d < 0 { -d } else { d }
  match dist {
    0 => "good"
    1 => "warn"
    _ => "danger"
  }
}

///|
fn render_meter(c : BagCtx) -> KitNode {
  let min = c.num("min")
  let max = c.num("max", default=1.0)
  let raw = c.num("value")
  let value = if raw < min { min } else if raw > max { max } else { raw }
  let span = max - min
  let ratio = if span > 0.0 { (value - min) / span } else { 0.0 }
  let tone = meter_tone(
    value,
    min,
    max,
    c.props.num_opt("low"),
    c.props.num_opt("high"),
    c.props.num_opt("optimum"),
  )
  let kids : Array[KitNode] = []
  match c.text_opt("label") {
    Some(l) => kids.push(part_label(c, "meter-label", "meter.label", l))
    None => ()
  }
  let fill_cls = @skin.part_class(c.design, "meter.fill.\{tone}")
  let fill = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "meter-fill")
    .attr("data-state", tone)
    .class_name(fill_cls)
    .prop_str("class", fill_cls)
    .prop_num("flex_grow", ratio)
    .to_node()
  let rest = @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "meter-rest")
    .class_name("h-full")
    .prop_str("class", "h-full")
    .prop_num("flex_grow", 1.0 - ratio)
    .to_node()
  let track_cls = @skin.part_class(c.design, "meter.track")
  kids.push(
    @Ui.ViewBuilder::make("ui:hstack")
    .attr("data-slot", "meter-track")
    .attr("role", "meter")
    .attr("aria-valuemin", min.to_string())
    .attr("aria-valuemax", max.to_string())
    .attr("aria-valuenow", value.to_string())
    .class_name(track_cls)
    .prop_str("class", track_cls)
    .children([fill, rest]),
  )
  let root_cls = @skin.part_class(c.design, "meter.root", extra=c.extra_class())
  with_bag_testid(
    @Ui.ViewBuilder::make("ui:vstack")
    .attr("data-slot", "meter-root")
    .attr("data-state", tone)
    .class_name(root_cls)
    .prop_str("class", root_cls),
    c,
  ).children(kids)
}

///|
fn render_rating(c : BagCtx) -> KitNode {
  let max = c.int("max", default=5)
  let max = if max < 1 { 1 } else { max }
  let value = c.state_int("value")
  let value = if value < 0 { 0 } else if value > max { max } else { value }
  let disabled = c.bool("disabled")
  let read_only = c.bool("read_only")
  let interactive = !disabled && !read_only
  let star_cls = @skin.part_class(c.design, "rating.star")
  let stars : Array[KitNode] = []
  for i in 1..<=max {
    let on = i <= value
    let glyph = part_label(
      c,
      "rating-glyph",
      if on {
        "rating.glyph.on"
      } else {
        "rating.glyph.off"
      },
      if on {
        "★"
      } else {
        "☆"
      },
    )
    let mut b = @Ui.ViewBuilder::make("ui:row_button")
      .attr("data-slot", "rating-star")
      .attr("role", "radio")
      .attr("aria-checked", if i == value { "true" } else { "false" })
      .attr("aria-label", "\{i} of \{max}")
      .attr("data-state", if on { "on" } else { "off" })
      .class_name(star_cls)
      .prop_str("class", star_cls)
      .key("star-\{i}")
    match c.testid() {
      Some(t) =>
        b = b.attr("data-testid", "\{t}-\{i}").prop_str("testid", "\{t}-\{i}")
      None => ()
    }
    if interactive {
      b = b.on_ex("click", fn(_) {
        c.set_state("value", Num(i.to_double()))
        c.emit("change", [Num(i.to_double())])
        None
      })
    } else {
      b = b.bool_attr("disabled", true).prop_bool("disabled", true)
    }
    stars.push(b.children([glyph]))
  }
  let root_cls = @skin.part_class(
    c.design,
    "rating.root",
    extra=if disabled {
      "opacity-40 \{c.extra_class()}".trim().to_owned()
    } else {
      c.extra_class()
    },
  )
  let mut root = @Ui.ViewBuilder::make("ui:hstack")
    .attr("data-slot", "rating-root")
    .attr("role", "radiogroup")
    .class_name(root_cls)
    .prop_str("class", root_cls)
  match c.text_opt("label") {
    Some(l) => root = root.attr("aria-label", l)
    None => ()
  }
  if read_only {
    root = root.attr("aria-readonly", "true")
  }
  with_bag_testid(root, c).children(stars)
}

///|
fn render_page_indicator(c : BagCtx) -> KitNode {
  let count = c.int("count")
  let page = c.state_int("page")
  let disabled = c.bool("disabled")
  let dots : Array[KitNode] = []
  for i in 0..<count {
    let active = i == page
    let cls = @skin.part_class(
      c.design,
      if active {
        "pageindicator.dot.active"
      } else {
        "pageindicator.dot"
      },
    )
    let mut b = @Ui.ViewBuilder::make("ui:row_button")
      .attr("data-slot", "pageindicator-dot")
      .attr("role", "tab")
      .attr("aria-selected", if active { "true" } else { "false" })
      .attr("aria-label", "Page \{i + 1} of \{count}")
      .class_name(cls)
      .prop_str("class", cls)
      .prop_bool("selected", active)
      .key("dot-\{i}")
    if active {
      b = b.attr("data-state", "active")
    }
    match c.testid() {
      Some(t) =>
        b = b.attr("data-testid", "\{t}-\{i}").prop_str("testid", "\{t}-\{i}")
      None => ()
    }
    if disabled {
      b = b.bool_attr("disabled", true).prop_bool("disabled", true)
    } else if !active {
      b = b.on_ex("click", fn(_) {
        c.commit("page", Num(i.to_double()), "change", [Num(i.to_double())])
        None
      })
    }
    dots.push(b.to_node())
  }
  let root_cls = @skin.part_class(
    c.design,
    "pageindicator.root",
    extra=c.extra_class(),
  )
  with_bag_testid(
    @Ui.ViewBuilder::make("ui:hstack")
    .attr("data-slot", "pageindicator-root")
    .attr("role", "tablist")
    .class_name(root_cls)
    .prop_str("class", root_cls),
    c,
  ).children(dots)
}
