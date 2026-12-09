///|
/// `Progress`: unstyled linear progress. Guest
/// `value` is **0..1**. Look is `class` / `trackClass` / `indicatorClass`.
/// No press event: the app owns the value.

///|
pub(all) struct ProgressProps {
  /// Determinate fraction in `[0, 1]`. Ignored while indeterminate.
  value : Prop[Double]
  /// Unknown extent: no a11y "now"; indicator width left to the app class.
  indeterminate : Prop[Bool]
  track_class : Prop[Int32]
  indicator_class : Prop[Int32]
  /// VoiceOver label.
  accessibility_label : Prop[String?]
}

///|
pub fn ProgressProps::default() -> ProgressProps {
  {
    value: Prop::value(0.0),
    indeterminate: Prop::value(false),
    track_class: Prop::value(NO_STYLE),
    indicator_class: Prop::value(NO_STYLE),
    accessibility_label: Prop::value(None),
  }
}

///|
pub fn ProgressProps::clamped(self : ProgressProps) -> Double {
  let v = self.value.get()
  if v != v {
    0.0
  } else if v < 0.0 {
    0.0
  } else if v > 1.0 {
    1.0
  } else {
    v
  }
}

///|
pub(all) struct Progress {
  mark : Unit
}

///|
pub fn Progress::new() -> Progress {
  { mark: (), }
}

///|
pub fn Progress::component_spec() -> ComponentSpec {
  {
    name: "element::Progress",
    js_name: "Progress",
    props: [
      PropSpec::value("value", optional=true, ty=Number),
      PropSpec::value("indeterminate", optional=true, ty=Bool),
      PropSpec::value("track_class", optional=true, ty=StyleClass),
      PropSpec::value("indicator_class", optional=true, ty=StyleClass),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [],
  }
}

///|
pub fn Progress::view(props : ProgressProps, cx : Scope) -> Element {
  let fraction = () => props.clamped()
  let indeterminate = () => props.indeterminate.get()
  Element::new(cx)
  .role(@core.AX_ROLE_PROGRESSBAR)
  .optional_accessibility_label(props.accessibility_label)
  .range(() => (0.0, 1.0))
  .value(() => if indeterminate() { None } else { Some(Number(fraction())) })
  .child(
    Element::new(cx)
    .flex_row()
    .flex_1()
    .style(() => props.track_class.get())
    .child(
      Element::new(cx)
      .style(() => props.indicator_class.get())
      .layout_follows(@core.PROP_WIDTH, () => {
        if indeterminate() {
          Some(-0.35)
        } else {
          let f = fraction()
          if f <= 0.0 {
            Some(0.0)
          } else {
            Some(-f)
          }
        }
      })
      .value(() => if indeterminate() { None } else { Some(Number(fraction())) }),
    ),
  )
  .slot("children")
}

///|
pub fn Progress::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Progress::new())
}

///|
pub impl Component for Progress with fn spec() -> ComponentSpec {
  Progress::component_spec()
}

///|
pub impl Component for Progress with fn view(props : Props, cx : Scope) -> Element {
  Progress::view(
    {
      value: props.number_or_prop("value", 0.0),
      indeterminate: props.bool("indeterminate"),
      track_class: props.style_id("track_class"),
      indicator_class: props.style_id("indicator_class"),
      accessibility_label: props.string_prop("accessibilityLabel"),
    },
    cx,
  )
}
