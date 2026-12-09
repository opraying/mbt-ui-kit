///|
/// Product-facing `List`: Scroll root with Fenwick window bookkeeping via
/// `@layout.ListState` on the surface. Cell recycling / `__holt_list` Mount
/// deferred — S1 exposes count/estimated/window helpers only.

///|
pub(all) struct ListProps {
  /// Virtual item count (default 0).
  item_count : Prop[Double]
  /// Estimated main-axis size per item (default 50).
  estimated_size : Prop[Double]
  /// Horizontal main axis (default vertical).
  horizontal : Prop[Bool]
}

///|
pub fn ListProps::default() -> ListProps {
  {
    item_count: Prop::value(0.0),
    estimated_size: Prop::value(50.0),
    horizontal: Prop::value(false),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum ListEvent {
  Scroll
  LoadMore
  LoadMoreAtStart
}

///|
pub fn ListEvent::name(self : ListEvent) -> String {
  match self {
    Scroll => "scroll"
    LoadMore => "loadMore"
    LoadMoreAtStart => "loadMoreAtStart"
  }
}

///|
pub(all) struct List {
  mark : Unit
}

///|
pub fn List::new() -> List {
  { mark: (), }
}

///|
pub fn List::component_spec() -> ComponentSpec {
  {
    name: "element::List",
    js_name: "List",
    props: [
      PropSpec::value("item_count", optional=true, ty=Number),
      PropSpec::value("estimated_size", optional=true, ty=Number),
      PropSpec::value("horizontal", optional=true, ty=Bool),
      PropSpec::value("columns", optional=true, ty=Number),
      PropSpec::value("inverted", optional=true, ty=Bool),
      PropSpec::value("paced", optional=true, ty=Bool),
      PropSpec::value("end_threshold", optional=true, ty=Number),
      PropSpec::value("start_threshold", optional=true, ty=Number),
      PropSpec::value("loads_at_start", optional=true, ty=Bool),
      // `maintainVisibleContentPosition.autoscrollToTopThreshold`: within this many px of the end, growth keeps the end.
      PropSpec::value("follow_end", optional=true, ty=Number),
      // Main-axis content padding and item gap.
      PropSpec::value("padding_start", optional=true, ty=Number),
      PropSpec::value("padding_end", optional=true, ty=Number),
      PropSpec::value("gap", optional=true, ty=Number),
      // `stickyHeaderIndices`: item indices that pin at the top while their
      // section shows ("0,12,30", or one number). One column, not inverted.
      PropSpec::value("sticky_headers", optional=true, ty=Any),
      PropSpec::slot("children"),
    ],
    events: [
      EventSpec::new("scroll", payload=Void),
      EventSpec::new("loadMore", payload=Void),
      EventSpec::new("loadMoreAtStart", payload=Void),
    ],
  }
}

///|
/// Root is the host Scroll node (NSScrollView), same as `Scroll`. ListState
/// lives on `ComponentSurface`; the view holds no window bookkeeping.
pub fn List::view(props : ListProps, cx : Scope) -> Element {
  let _ = props
  let _ = cx
  Element::new(cx).slot("children")
}

///|
pub fn List::register(reg : Registry) -> Result[Unit, String] {
  reg.register(List::new())
}

///|
pub impl Component for List with fn spec() -> ComponentSpec {
  List::component_spec()
}

///|
pub impl Component for List with fn view(props : Props, cx : Scope) -> Element {
  List::view(
    {
      item_count: props.number_or_prop("item_count", 0.0),
      estimated_size: props.number_or_prop("estimated_size", 50.0),
      horizontal: props.bool("horizontal"),
    },
    cx,
  )
}

///|
fn list_count_u32(n : Double) -> UInt32 {
  if n <= 0.0 {
    0U
  } else {
    n.to_int().reinterpret_as_uint()
  }
}

///|
/// Item indices of a `sticky_headers` value: one number, or numbers split by
/// commas / spaces (`"0, 12,30"`). Negative or non-numeric parts are skipped.
pub fn list_sticky_indices(value : PropValue?) -> Array[UInt32] {
  let out : Array[UInt32] = []
  match value {
    Some(Number(n)) => if n >= 0.0 { out.push(list_count_u32(n)) }
    Some(String(s)) => {
      let mut acc = -1
      for ch in s {
        if ch >= '0' && ch <= '9' {
          let d = ch.to_int() - '0'.to_int()
          acc = if acc < 0 { d } else { acc * 10 + d }
        } else {
          if acc >= 0 {
            out.push(acc.reinterpret_as_uint())
          }
          acc = -1
        }
      }
      if acc >= 0 {
        out.push(acc.reinterpret_as_uint())
      }
    }
    _ => ()
  }
  out
}

///|
/// The sticky rows of List `id` for the platform to pin, as
/// `(cell, start, end)` scroll-offset ranges (`ListState::sticky_cells`):
/// `Some` when the set changed since the last call, `Some([])` to clear,
/// `None` when unchanged or `id` is not a List. Reads the `sticky_headers`
/// prop first, so a prop change shows here without another hook.
pub fn ComponentSurface::list_sticky_cells(
  self : ComponentSurface,
  id : Int32,
) -> Array[(Int32, Double, Double)]? {
  match (self.lists.get(id), self.nodes.get(id)) {
    (Some(state), Some(inst)) => {
      state.set_sticky(list_sticky_indices(inst.props.peek("sticky_headers")))
      match state.sticky_cells() {
        None => None
        Some(ranges) =>
          Some(ranges.map(r => (r.cell.reinterpret_as_int(), r.start, r.end)))
      }
    }
    _ => None
  }
}
