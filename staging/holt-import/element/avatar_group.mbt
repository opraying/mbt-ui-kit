///|
/// `AvatarGroup`: a row of avatars that shows the first few and stands for
/// the rest. Its children are the avatars (any
/// views, in order): each goes into an item part of its own
/// (`Element::children_each`, styled `itemClass`), and the items past the
/// first `limit` (default 3, at least 1) are hidden and out of the layout.
/// While `total` (default: the number of children) is greater than the
/// avatars shown, an overflow part after them shows `+N` (`overflowClass`)
/// which screen readers read as `overflowAccessibilityLabel` when set ("5
/// more people"). The group is a `group` for screen readers named
/// `accessibilityLabel`; the overlap (a negative margin on the items)
/// the rings are the app's classes. No events; not focusable.

///|
pub(all) struct AvatarGroupProps {
  /// At most this many avatars show (default 3, at least 1).
  limit : Prop[Double]
  /// How many people the group stands for. Unset ⇒ the number of children.
  total : Prop[Double?]
  accessibility_label : Prop[String?]
  item_class : Prop[Int32]
  overflow_class : Prop[Int32]
  overflow_accessibility_label : Prop[String?]
}

///|
pub fn AvatarGroupProps::default() -> AvatarGroupProps {
  {
    limit: Prop::value(3.0),
    total: Prop::value(None),
    accessibility_label: Prop::value(None),
    item_class: Prop::value(NO_STYLE),
    overflow_class: Prop::value(NO_STYLE),
    overflow_accessibility_label: Prop::value(None),
  }
}

///|
pub(all) struct AvatarGroup {
  mark : Unit
}

///|
pub fn AvatarGroup::new() -> AvatarGroup {
  { mark: (), }
}

///|
pub fn AvatarGroup::component_spec() -> ComponentSpec {
  {
    name: "element::AvatarGroup",
    js_name: "AvatarGroup",
    props: [
      PropSpec::value("limit", optional=true, ty=Number),
      PropSpec::value("total", optional=true, ty=Number),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("item_class", optional=true, ty=StyleClass),
      PropSpec::value("overflow_class", optional=true, ty=StyleClass),
      PropSpec::value("overflow_accessibility_label", optional=true, ty=Text),
      PropSpec::slot("children"),
    ],
    events: [],
  }
}

///|
/// Hold `limit` to at least 1 (`NaN` → 3).
pub fn AvatarGroup::clamp_limit(v : Double) -> Int32 {
  let n = if v != v { 3 } else { v.to_int() }
  if n < 1 {
    1
  } else {
    n
  }
}

///|
/// Non-negative whole total (`NaN` / negative → 0).
pub fn AvatarGroup::clamp_total(v : Double) -> Int32 {
  let n = if v != v { 0 } else { v.to_int() }
  if n < 0 {
    0
  } else {
    n
  }
}

///|
pub fn AvatarGroup::view(props : AvatarGroupProps, cx : Scope) -> Element {
  let limit = () => AvatarGroup::clamp_limit(props.limit.get())
  let root = Element::new(cx)
    .role(@core.AX_ROLE_GROUP)
    .optional_accessibility_label(props.accessibility_label)
    .focusable(() => false)
    // One item per child; those past `limit` make no layout.
    .children_each(cx, at => {
      Element::new(cx)
      .style(() => props.item_class.get())
      .focusable(() => false)
      .hidden(() => at.index() >= limit())
    })
  let count = match cx.child_list("children") {
    Some(list) => () => list.count()
    None => () => 0
  }
  let shown = () => {
    let n = count()
    let l = limit()
    if n < l {
      n
    } else {
      l
    }
  }
  let total = () => {
    match props.total.get() {
      Some(t) => AvatarGroup::clamp_total(t)
      None => count()
    }
  }
  root.child(
    Element::text_node(cx)
    .role(@core.AX_ROLE_TEXT)
    .optional_accessibility_label(props.overflow_accessibility_label)
    .style(() => props.overflow_class.get())
    .focusable(() => false)
    .hidden(() => total() <= shown())
    .text(() => {
      let more = total() - shown()
      if more > 0 {
        "+\{more}"
      } else {
        ""
      }
    }),
  )
}

///|
pub fn AvatarGroup::register(reg : Registry) -> Result[Unit, String] {
  reg.register(AvatarGroup::new())
}

///|
pub impl Component for AvatarGroup with fn spec() -> ComponentSpec {
  AvatarGroup::component_spec()
}

///|
pub impl Component for AvatarGroup with fn view(props : Props, cx : Scope) -> Element {
  AvatarGroup::view(
    {
      limit: props.number_or_prop("limit", 3.0),
      total: props.number_prop("total"),
      accessibility_label: props.string_prop("accessibilityLabel"),
      item_class: props.style_id("item_class"),
      overflow_class: props.style_id("overflow_class"),
      overflow_accessibility_label: props.string_prop(
        "overflow_accessibility_label",
      ),
    },
    cx,
  )
}
