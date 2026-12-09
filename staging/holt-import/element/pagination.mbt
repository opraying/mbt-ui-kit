///|
/// `Pagination`: the pages of a set, a navigation landmark with no look
/// its own.
/// - **The pages shown** (`visiblePages`, at least 5, the default): every
/// page while they fit, else the first and the last, the current one with
/// as many pages on each side as fit, and an ellipsis for each run
/// pages left out (`pagination_items`).
/// - **Items**: Previous, the pages and ellipses, then the `children` slot
/// (the page in words while `compact`, a field to go to a page) and Next.
/// `itemClass` styles each (`selected:` on the current page, `disabled:`
/// what takes no press, `focus:` with the keyboard on it). A page shows
/// its number, an ellipsis `…`, Previous / Next their accessibility labels
/// (`previousAccessibilityLabel`, `nextAccessibilityLabel`), else `‹`
/// `›`. `compact` shows Previous, the children and Next only.
/// - **Places, not pages**: the row holds a place for each item it can show
/// (`visiblePages` + 2), each with a page and (past the first) an
/// ellipsis view of which it shows one (`Element::hidden`); a page change
/// changes what the places show and makes no view. The places are made
/// again only when their number changes.
/// - **The page**: `page` (controlled: the app sets it in `change`), else
/// its own from `defaultPage`, held to `1..=totalPages`. A press on a
/// page, Previous or Next reports `change(page)`; the current page is
/// never reported; Previous on the first page and Next on the last are
/// disabled, and `disabled` makes every item inert.
/// - **The keyboard**: each page, Previous and Next is a stop of the focus.
/// A page pressed from the keyboard keeps the focus once it is the
/// current page, wherever it lands in the row, and so does the first
/// the last page when Previous or Next turns to it (and becomes
/// disabled).
/// Screen readers hear a navigation named `accessibilityLabel`, the current
/// page selected.

///|
pub(all) struct PaginationProps {
  /// App-controlled page when set (`Some`, 1-based). `None` ⇒ uncontrolled `own`.
  page : Prop[Double?]
  /// Seed for `own` (read once, when the view runs).
  default_page : Prop[Double]
  /// How many pages there are (default 1, clamped to ≥ 1).
  total : Prop[Double]
  /// Most page numbers shown at once (default 5, clamped to ≥ 5).
  visible : Prop[Double]
  disabled : Prop[Bool]
  /// Only Previous, the children and Next.
  compact : Prop[Bool]
  accessibility_label : Prop[String?]
  previous_label : Prop[String?]
  next_label : Prop[String?]
  item_class : Prop[Int32]
  /// The app set `render_item`: each item shows the app's render of its
  /// state (`PaginationItemState`) instead of its text.
  render_item : Prop[Bool]
}

///|
pub fn PaginationProps::default() -> PaginationProps {
  {
    page: Prop::value(None),
    default_page: Prop::value(1.0),
    total: Prop::value(1.0),
    visible: Prop::value(5.0),
    disabled: Prop::value(false),
    compact: Prop::value(false),
    accessibility_label: Prop::value(None),
    previous_label: Prop::value(None),
    next_label: Prop::value(None),
    item_class: Prop::value(NO_STYLE),
    render_item: Prop::value(false),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum PaginationEvent {
  Change(Double)
}

///|
pub fn PaginationEvent::name(self : PaginationEvent) -> String {
  match self {
    Change(_) => "change"
  }
}

///|
pub fn PaginationEvent::number(self : PaginationEvent) -> Double {
  match self {
    Change(v) => v
  }
}

///|
/// A destination a pagination shows (`pagination_items`).
#derive(Eq, Debug)
pub(all) enum PaginationItem {
  /// A page, by its number (from 1).
  Page(Int32)
  /// Pages left out between two shown ones: `start` included, `end` not.
  Ellipsis(Int32, Int32)
}

///|
pub(all) struct Pagination {
  mark : Unit
}

///|
pub fn Pagination::new() -> Pagination {
  { mark: (), }
}

///|
pub fn Pagination::component_spec() -> ComponentSpec {
  {
    name: "element::Pagination",
    js_name: "Pagination",
    props: [
      PropSpec::value("page", optional=true, ty=Number),
      PropSpec::value("default_page", optional=true, ty=Number),
      PropSpec::value("total_pages", optional=true, ty=Number),
      PropSpec::value("visible_pages", optional=true, ty=Number),
      PropSpec::value("compact", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("previous_accessibility_label", optional=true, ty=Text),
      PropSpec::value("next_accessibility_label", optional=true, ty=Text),
      PropSpec::value("item_class", optional=true, ty=StyleClass),
      PropSpec::renderer("render_item", ts="PaginationItemState"),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("change", payload=Number)],
  }
}

///|
/// Hold `total` to at least 1 (`NaN` / non-positive → 1).
pub fn Pagination::clamp_total(v : Double) -> Int32 {
  let n = if v != v { 1 } else { v.to_int() }
  if n < 1 {
    1
  } else {
    n
  }
}

///|
/// Hold `visible` to at least 5 (`NaN` → 5).
pub fn Pagination::clamp_visible(v : Double) -> Int32 {
  let n = if v != v { 5 } else { v.to_int() }
  if n < 5 {
    5
  } else {
    n
  }
}

///|
/// Hold `page` to `1..=total` (`NaN` / below 1 → 1).
pub fn Pagination::clamp_page(page : Double, total : Int32) -> Int32 {
  let n = if page != page { 1 } else { page.to_int() }
  if n < 1 {
    1
  } else if n > total {
    total
  } else {
    n
  }
}

///|
/// Most item places for `visible` (pages + two ellipses).
pub fn Pagination::places(visible : Int32) -> Int32 {
  Pagination::clamp_visible(visible.to_double()) + 2
}

///|
/// Items shown on `page` of `total` with at most `visible` page numbers.
pub fn Pagination::pagination_items(
  page : Int32,
  total_pages : Int32,
  visible_pages : Int32,
) -> Array[PaginationItem] {
  let total = if total_pages < 1 { 1 } else { total_pages }
  let current = if page < 1 { 1 } else if page > total { total } else { page }
  if total <= 1 {
    return []
  }
  let visible = if visible_pages < 5 { 5 } else { visible_pages }
  if total <= visible {
    let out : Array[PaginationItem] = []
    for p = 1; p <= total; p = p + 1 {
      out.push(Page(p))
    }
    return out
  }
  let side = (visible - 3) / 2
  let start = if current <= side + 1 {
    2
  } else if current > total - side - 1 {
    total - side - 1
  } else {
    current - side
  }
  let end = if current >= total - side {
    total - 1
  } else if current <= side + 1 {
    side + 2
  } else {
    current + side
  }
  let items : Array[PaginationItem] = [Page(1)]
  if start > 2 {
    items.push(Ellipsis(2, start))
  }
  for p = start; p <= end; p = p + 1 {
    items.push(Page(p))
  }
  if end < total - 1 {
    items.push(Ellipsis(end + 1, total))
  }
  items.push(Page(total))
  items
}

///|
/// What `render_item` draws an item from.
const PAGINATION_ITEM_TS_DECL : String = "export type PaginationItemState = { kind: \"previous\" | \"page\" | \"ellipsis\" | \"next\"; page: number; start?: number; end?: number; current: boolean; disabled: boolean };"

///|
/// An item's state for `render_item`: what it is (`kind`), the page it
/// shows or goes to, an ellipsis's `start` / `end`, whether it is the
/// current page and whether it takes no press.
fn pagination_item_json(
  kind : String,
  page : Int32,
  range? : (Int32, Int32),
  current~ : Bool = false,
  disabled~ : Bool,
) -> Json {
  let out : Map[String, Json] = {
    "kind": Json::string(kind),
    "page": Json::number(page.to_double()),
    "current": Json::boolean(current),
    "disabled": Json::boolean(disabled),
  }
  match range {
    Some((start, end)) => {
      out["start"] = Json::number(start.to_double())
      out["end"] = Json::number(end.to_double())
    }
    None => ()
  }
  Json::object(out)
}

///|
/// Which item has the keyboard focus: Previous, Next, or a place.
const PAGINATION_PREVIOUS : Int32 = -1

///|
const PAGINATION_NEXT : Int32 = -2

///|
/// `Pager`: the props, the instance's own page, and where the
/// keyboard focus is.
pub struct PaginationCtl {
  props : PaginationProps
  own : @reactive.Signal[Double]
  /// The item with the keyboard focus (`PAGINATION_*` or a place), if any.
  priv focused : Ref[Int32?]
  /// A press from the keyboard asked for page `to` from page `from`: the
  /// focus goes to the place showing `to` once it is the current page.
  priv follow : @reactive.Signal[(Int32, Int32)?]
}

///|
/// Pages there are (tracked).
pub fn PaginationCtl::total(self : PaginationCtl) -> Int32 {
  Pagination::clamp_total(self.props.total.get())
}

///|
fn PaginationCtl::total_peek(self : PaginationCtl) -> Int32 {
  Pagination::clamp_total(self.props.total.peek())
}

///|
/// The page shown: controlled when set, else `own` (tracked), clamped.
pub fn PaginationCtl::shown(self : PaginationCtl) -> Int32 {
  let total = self.total()
  match self.props.page.get() {
    Some(v) => Pagination::clamp_page(v, total)
    None => Pagination::clamp_page(self.own.get(), total)
  }
}

///|
fn PaginationCtl::shown_peek(self : PaginationCtl) -> Int32 {
  let total = self.total_peek()
  match self.props.page.peek() {
    Some(v) => Pagination::clamp_page(v, total)
    None => Pagination::clamp_page(self.own.peek(), total)
  }
}

///|
/// Items for the shown page (tracked).
pub fn PaginationCtl::items(self : PaginationCtl) -> Array[PaginationItem] {
  Pagination::pagination_items(
    self.shown(),
    self.total(),
    Pagination::clamp_visible(self.props.visible.get()),
  )
}

///|
/// `None` when disabled, out of range or the shown page; else
/// `Change(next)`, and `own.set` only when uncontrolled.
pub fn PaginationCtl::request(
  self : PaginationCtl,
  next : Int32,
) -> PaginationEvent? {
  if self.props.disabled.peek() {
    return None
  }
  let total = self.total_peek()
  if next < 1 || next > total || next == self.shown_peek() {
    return None
  }
  if self.props.page.peek() is None {
    ignore(self.own.set(next.to_double()))
  }
  Some(Change(next.to_double()))
}

///|
/// Notes that item `item` took (`true`) or left the keyboard focus.
fn PaginationCtl::focus(self : PaginationCtl, item : Int32, on : Bool) -> Unit {
  if on {
    self.focused.val = Some(item)
  } else if self.focused.val == Some(item) {
    self.focused.val = None
  }
}

///|
/// Reports `next` as the user's pick from item `from`; a pick made with
/// the keyboard on `from` keeps the focus on the page it brings.
fn Pagination::pick(
  ctl : PaginationCtl,
  cx : Scope,
  next : Int32,
  from : Int32,
) -> Unit {
  let current = ctl.shown_peek()
  let total = ctl.total_peek()
  match ctl.request(next) {
    Some(Change(n)) => {
      if ctl.focused.val == Some(from) {
        // A page lands at another place; Previous and Next go disabled at
        // the ends: the focus follows the page there.
        let follows = from >= 0 || next == 1 || next == total
        if follows {
          ignore(ctl.follow.set(Some((current, next))))
        }
      }
      cx.emit_event(EmittedEvent::change_number(n))
    }
    None => ()
  }
}

///|
/// Previous or Next.
fn Pagination::step_part(
  ctl : PaginationCtl,
  cx : Scope,
  previous : Bool,
) -> Element {
  let item = if previous { PAGINATION_PREVIOUS } else { PAGINATION_NEXT }
  let at_end = () => {
    if previous {
      ctl.shown() <= 1
    } else {
      ctl.shown() >= ctl.total()
    }
  }
  let disabled = () => ctl.props.disabled.get() || at_end()
  let label = if previous {
    ctl.props.previous_label
  } else {
    ctl.props.next_label
  }
  // The page it goes to: the current one at the ends.
  let target = () => {
    let shown = ctl.shown()
    if at_end() {
      shown
    } else if previous {
      shown - 1
    } else {
      shown + 1
    }
  }
  let custom = () => ctl.props.render_item.get()
  Element::new(cx)
  .role(@core.AX_ROLE_BUTTON)
  .optional_accessibility_label(label)
  .style(() => ctl.props.item_class.get())
  .disabled(disabled)
  .text(() => {
    if custom() {
      return ""
    }
    match label.get() {
      Some(s) if s.length() > 0 => s
      _ => if previous { "‹" } else { "›" }
    }
  })
  .render_child(
    cx,
    prop="render_item",
    key=if previous { "previous" } else { "next" },
    on=custom,
    value=() => {
      pagination_item_json(
        if previous {
          "previous"
        } else {
          "next"
        },
        target(),
        disabled=disabled(),
      )
    },
  )
  .on_focus(() => ctl.focus(item, true))
  .on_blur(() => ctl.focus(item, false))
  .on_press(() => {
    let shown = ctl.shown_peek()
    let next = if previous { shown - 1 } else { shown + 1 }
    Pagination::pick(ctl, cx, next, item)
  })
}

///|
fn Pagination::item_at(
  items : Array[PaginationItem],
  at : Int32,
) -> PaginationItem? {
  if at < 0 || at >= items.length() {
    None
  } else {
    Some(items[at])
  }
}

///|
/// Place `at`: a page view and (past the first place, which always holds
/// page 1) an ellipsis view, which show the item the place holds, if any.
fn Pagination::place_parts(
  ctl : PaginationCtl,
  cx : Scope,
  at : Int32,
) -> Array[Element] {
  let item = () => Pagination::item_at(ctl.items(), at)
  let number = () => {
    match item() {
      Some(Page(p)) => Some(p)
      _ => None
    }
  }
  let page_shown = () => number() is Some(_) && !ctl.props.compact.get()
  let current = () => number() == Some(ctl.shown())
  let custom = () => ctl.props.render_item.get()
  let page = Element::new(cx)
    .role(@core.AX_ROLE_BUTTON)
    .style(() => ctl.props.item_class.get())
    .disabled(() => ctl.props.disabled.get())
    .selected(current)
    .hidden(() => !page_shown())
    .text(() => {
      // Empty while hidden: no page a place does not show stays in the tree.
      match (page_shown(), number()) {
        (true, Some(p)) if !custom() => p.to_string()
        _ => ""
      }
    })
    // A hidden place does not call the app's `render_item`.
    .render_child(
      cx,
      prop="render_item",
      key="page-\{at}",
      on=() => custom() && page_shown(),
      value=() => {
        pagination_item_json(
          "page",
          number().unwrap_or(0),
          current=current(),
          disabled=ctl.props.disabled.get(),
        )
      },
    )
    .on_focus(() => ctl.focus(at, true))
    .on_blur(() => ctl.focus(at, false))
    .on_press(() => {
      match number() {
        Some(p) => Pagination::pick(ctl, cx, p, at)
        None => ()
      }
    })
  // The keyboard comes here when a press from it asked for the page shown
  // here, once it is the current one.
  ignore(
    cx.graph.render_effect(() => {
      match ctl.follow.get() {
        Some((_, to)) =>
          if page_shown() && number() == Some(to) && ctl.shown() == to {
            cx.graph.untrack(() => {
              ignore(ctl.follow.set(None))
              match ctl.focused.val {
                Some(f) if f != at => page.take_focus()
                _ => ()
              }
            })
          }
        None => ()
      }
    }),
  )
  if at == 0 {
    return [page]
  }
  let range = () => {
    match item() {
      Some(Ellipsis(start, end)) => Some((start, end))
      _ => None
    }
  }
  let ellipsis_shown = () => range() is Some(_) && !ctl.props.compact.get()
  let ellipsis = Element::new(cx)
    .style(() => ctl.props.item_class.get())
    .focusable(() => false)
    .hidden(() => !ellipsis_shown())
    .text(() => if ellipsis_shown() && !custom() { "…" } else { "" })
    .render_child(
      cx,
      prop="render_item",
      key="ellipsis-\{at}",
      on=() => custom() && ellipsis_shown(),
      value=() => {
        let (start, end) = range().unwrap_or((0, 0))
        pagination_item_json(
          "ellipsis",
          start,
          range=(start, end),
          disabled=ctl.props.disabled.get(),
        )
      },
    )
  [page, ellipsis]
}

///|
/// Runs once: seeds `own`, makes Previous, the places (again when their
/// number changes), the children slot and Next.
pub fn Pagination::view(props : PaginationProps, cx : Scope) -> Element {
  let total0 = Pagination::clamp_total(props.total.peek())
  let ctl : PaginationCtl = {
    props,
    own: cx.graph.signal(
      Pagination::clamp_page(props.default_page.peek(), total0).to_double(),
    ),
    focused: { val: None, },
    follow: cx.graph.signal(None),
  }
  // A press the app answered with another page than the one asked for
  // leaves the focus where it is.
  ignore(
    cx.graph.render_effect(() => {
      let current = ctl.shown()
      cx.graph.untrack(() => {
        match ctl.follow.peek() {
          Some((from, to)) if current != from && current != to =>
            ignore(ctl.follow.set(None))
          _ => ()
        }
      })
    }),
  )
  let root = Element::new(cx)
    .role(@core.AX_ROLE_NAVIGATION)
    .optional_accessibility_label(props.accessibility_label)
    .flex_row()
    .disabled(() => props.disabled.get())
    .value(() => Some(Number(ctl.shown().to_double())))
    .child(Pagination::step_part(ctl, cx, true))
  let places = root.region()
  // The places' rows go before this node (out of the layout), the guest's
  // children after it: a slot cannot follow a region directly.
  let root = root
    .child(Element::new(cx).focusable(() => false).hidden(() => true))
    .slot("children")
    .child(Pagination::step_part(ctl, cx, false))
  let count = cx.graph.memo(() => {
    Pagination::places(Pagination::clamp_visible(props.visible.get()))
  })
  ignore(
    cx.graph.render_effect(() => {
      let n = count.get()
      let parts : Array[Element] = []
      for at = 0; at < n; at = at + 1 {
        parts.append(Pagination::place_parts(ctl, cx, at))
      }
      places.set(parts)
    }),
  )
  root
}

///|
pub fn Pagination::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Pagination::new())
}

///|
pub impl Component for Pagination with fn spec() -> ComponentSpec {
  Pagination::component_spec()
}

///|
pub impl Component for Pagination with fn view(props : Props, cx : Scope) -> Element {
  Pagination::view(
    {
      page: props.number_prop("page"),
      default_page: props.number_or_prop("default_page", 1.0),
      total: props.number_or_prop("total_pages", 1.0),
      visible: props.number_or_prop("visible_pages", 5.0),
      disabled: props.bool("disabled"),
      compact: props.bool("compact"),
      accessibility_label: props.string_prop("accessibilityLabel"),
      previous_label: props.string_prop("previous_accessibility_label"),
      next_label: props.string_prop("next_accessibility_label"),
      item_class: props.style_id("item_class"),
      render_item: props.bool("render_item"),
    },
    cx,
  )
}
