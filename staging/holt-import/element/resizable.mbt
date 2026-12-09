///|
/// Reduced unstyled `Resizable` panel group: comma-separated panel sizes,
/// one drag handle between panel 0 and 1, no collapse / keyboard / nested
/// groups. Optional controlled `sizes`, `default_sizes` → `own`, `axis`
/// (read once), `min`, `disabled`. Typed `Change(string)`.

///|
pub(all) struct ResizableProps {
  /// App-controlled sizes when set (`Some`). `None` ⇒ uncontrolled `own`.
  sizes : Prop[String?]
  /// Seed for `own` (read once, when the view runs).
  default_sizes : Prop[String]
  /// `"horizontal"` (default) or `"vertical"`; read once at view.
  axis : Prop[String]
  /// Floor on each panel's size (same units as `sizes`). Default 0.
  min : Prop[Double]
  disabled : Prop[Bool]
}

///|
pub fn ResizableProps::default() -> ResizableProps {
  {
    sizes: Prop::value(None),
    default_sizes: Prop::value("1,1"),
    axis: Prop::value("horizontal"),
    min: Prop::value(0.0),
    disabled: Prop::value(false),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum ResizableEvent {
  Change(String)
}

///|
pub fn ResizableEvent::name(self : ResizableEvent) -> String {
  match self {
    Change(_) => "change"
  }
}

///|
pub fn ResizableEvent::text(self : ResizableEvent) -> String {
  match self {
    Change(s) => s
  }
}

///|
pub(all) struct Resizable {
  mark : Unit
}

///|
pub fn Resizable::new() -> Resizable {
  { mark: (), }
}

///|
pub fn Resizable::component_spec() -> ComponentSpec {
  {
    name: "element::Resizable",
    js_name: "Resizable",
    props: [
      PropSpec::value("sizes", optional=true, ty=Text),
      PropSpec::value("default_sizes", optional=true, ty=Text),
      PropSpec::value("axis", optional=true, ty=Text),
      PropSpec::value("min", optional=true, ty=Number),
      PropSpec::value("disabled", optional=true, ty=Bool),
    ],
    events: [EventSpec::new("change", payload=Text)],
  }
}

///|
/// Parse a comma-separated sizes string into at least two finite panel
/// weights. Non-finite / unparsable tokens are dropped; fewer than two
/// numbers yields `[1, 1]`.
pub fn Resizable::parse_sizes(text : String) -> Array[Double] {
  let out : Array[Double] = []
  for token in split_values(text) {
    match parse_number(token) {
      None => ()
      Some(v) => if !(v.is_nan() || v.is_inf()) { out.push(v) }
    }
  }
  if out.length() < 2 {
    [1.0, 1.0]
  } else {
    out
  }
}

///|
/// Canonical comma-separated sizes: `number_text` per weight (`1` not
/// `1.0`, shortest stable decimal otherwise).
pub fn Resizable::format_sizes(sizes : Array[Double]) -> String {
  let parts : Array[String] = []
  for v in sizes {
    parts.push(number_text(v))
  }
  join_values(parts)
}

///|
fn resizable_sum(sizes : Array[Double]) -> Double {
  let mut s = 0.0
  for v in sizes {
    s = s + v
  }
  s
}

///|
/// Clamp the first two panels to `>= min` while keeping their pairwise sum.
fn resizable_clamp_pair(
  a : Double,
  b : Double,
  min_v : Double,
) -> (Double, Double) {
  let floor = if min_v != min_v || min_v < 0.0 { 0.0 } else { min_v }
  let pair = a + b
  if pair < floor + floor {
    (pair / 2.0, pair / 2.0)
  } else {
    let lo = floor
    let hi = pair - floor
    let a2 = if a < lo { lo } else if a > hi { hi } else { a }
    (a2, pair - a2)
  }
}

///|
/// Move the boundary after panel 0: add `(delta / track) * sum` to panel 0
/// and subtract it from panel 1, then clamp both to `>= min` while keeping
/// their sum. Panels beyond index 1 are unchanged.
pub fn Resizable::drag(
  sizes : Array[Double],
  delta : Double,
  track : Double,
  min_v : Double,
) -> Array[Double] {
  if sizes.length() < 2 {
    return Resizable::parse_sizes("")
  }
  let t = if track > 0.0 { track } else { 300.0 }
  let total = resizable_sum(sizes)
  let change = delta / t * total
  let next = sizes.copy()
  let (a, b) = resizable_clamp_pair(next[0] + change, next[1] - change, min_v)
  next[0] = a
  next[1] = b
  next
}

///|
/// `Ctl`: controlled prop and the instance's own sizes string.
pub struct ResizableCtl {
  props : ResizableProps
  own : @reactive.Signal[String]
  horizontal : Bool
}

///|
/// The sizes shown: controlled when set, else `own` (tracked).
pub fn ResizableCtl::shown(self : ResizableCtl) -> String {
  match self.props.sizes.get() {
    Some(s) => Resizable::format_sizes(Resizable::parse_sizes(s))
    None => self.own.get()
  }
}

///|
fn ResizableCtl::shown_peek(self : ResizableCtl) -> String {
  match self.props.sizes.peek() {
    Some(s) => Resizable::format_sizes(Resizable::parse_sizes(s))
    None => self.own.peek()
  }
}

///|
/// `None` when disabled or unchanged; else `Change(next)` and `own.set`
/// only when uncontrolled.
pub fn ResizableCtl::request(
  self : ResizableCtl,
  next : String,
) -> ResizableEvent? {
  if self.props.disabled.peek() {
    return None
  }
  if next == self.shown_peek() {
    return None
  }
  if self.props.sizes.peek() is None {
    ignore(self.own.set(next))
  }
  Some(Change(next))
}

///|
fn Resizable::emit_change(
  ctl : ResizableCtl,
  cx : Scope,
  next : String,
) -> Unit {
  match ctl.request(next) {
    Some(Change(s)) => cx.emit_event(EmittedEvent::change_string(s))
    None => ()
  }
}

///|
fn Resizable::panel_part(cx : Scope, index : Int32) -> Element {
  Element::new(cx).role(@core.AX_ROLE_GROUP).slot("panel\{index}")
}

///|
fn Resizable::handle_part(cx : Scope) -> Element {
  Element::new(cx).role(@core.AX_ROLE_SEPARATOR).focusable(() => false)
}

///|
/// Runs once: seeds `own`, captures axis, builds panel/handle parts, binds
/// shown value and pan.
pub fn Resizable::view(props : ResizableProps, cx : Scope) -> Element {
  let seed = Resizable::format_sizes(
    Resizable::parse_sizes(props.default_sizes.peek()),
  )
  let ctl : ResizableCtl = {
    props,
    own: cx.graph.signal(seed),
    horizontal: props.axis.peek() != "vertical",
  }
  let panels = Resizable::parse_sizes(seed)
  let root = Element::new(cx)
    .role(@core.AX_ROLE_GROUP)
    .disabled(() => props.disabled.get())
    .value(() => Some(String(ctl.shown())))
  let n = panels.length()
  for i in 0..<n {
    ignore(root.child(Resizable::panel_part(cx, i)))
    if i + 1 < n {
      ignore(root.child(Resizable::handle_part(cx)))
    }
  }
  ignore(
    root.on_pan_sample(sample => {
      if sample.phase != "move" {
        return
      }
      if props.disabled.peek() {
        return
      }
      let track = if ctl.horizontal {
        if sample.width > 0.0 {
          sample.width
        } else {
          300.0
        }
      } else if sample.height > 0.0 {
        sample.height
      } else {
        300.0
      }
      let delta = if ctl.horizontal { sample.dx } else { sample.dy }
      let cur = Resizable::parse_sizes(ctl.shown_peek())
      let next = Resizable::format_sizes(
        Resizable::drag(cur, delta, track, props.min.peek()),
      )
      Resizable::emit_change(ctl, cx, next)
    }),
  )
  root
}

///|
pub fn Resizable::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Resizable::new())
}

///|
fn resizable_text_or(
  props : Props,
  name : String,
  default : String,
) -> Prop[String] {
  let decode = (v : PropValue?) => {
    match v {
      Some(String(s)) => s
      Some(Number(n)) => number_text(n)
      Some(Bool(b)) => if b { "true" } else { "false" }
      Some(Json(j)) => json_text(j)
      None => default
    }
  }
  {
    read: () => decode(props.get(name)),
    untracked: () => decode(props.peek(name)),
  }
}

///|
fn resizable_axis_prop(props : Props) -> Prop[String] {
  let decode = (v : PropValue?) => {
    match v {
      Some(String(s)) => s
      _ => "horizontal"
    }
  }
  {
    read: () => decode(props.get("axis")),
    untracked: () => decode(props.peek("axis")),
  }
}

///|
pub impl Component for Resizable with fn spec() -> ComponentSpec {
  Resizable::component_spec()
}

///|
pub impl Component for Resizable with fn view(props : Props, cx : Scope) -> Element {
  Resizable::view(
    {
      sizes: props.string_prop("sizes"),
      default_sizes: resizable_text_or(props, "default_sizes", "1,1"),
      axis: resizable_axis_prop(props),
      min: props.number_or_prop("min", 0.0),
      disabled: props.bool("disabled"),
    },
    cx,
  )
}
