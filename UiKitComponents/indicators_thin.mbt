///|
/// `Meter` (catalog entry; see `@spec.find_component_spec("Meter")`):
/// scalar gauge in `min`..`max`. `low` / `high` / `optimum` follow
/// HTML `<meter>` and pick the fill tone (good / warn / danger).
pub fn[PProps, Msg, R] meter(
  h : @Ui.ViewCtx[PProps],
  value~ : Double = 0.0,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  low? : Double,
  high? : Double,
  optimum? : Double,
  label~ : String = "",
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let fields : Array[(String, @spec.PropValue)] = [
    ("value", Num(value)),
    ("min", Num(min)),
    ("max", Num(max)),
    ("label", Str(label)),
  ]
  match low {
    Some(v) => fields.push(("low", Num(v)))
    None => ()
  }
  match high {
    Some(v) => fields.push(("high", Num(v)))
    None => ()
  }
  match optimum {
    Some(v) => fields.push(("optimum", Num(v)))
    None => ()
  }
  @UiKitAuthoring.mount_bag_named(
    h,
    "Meter",
    fallback_entry("Meter"),
    @UiKitAuthoring.BagProps::new(
      common_props(@spec.PropBag::of(fields), testid, class),
    ),
    key?,
  )
}

///|
fn int_change_emit(
  on_change : ((Int32) -> Unit)?,
) -> (String, Array[@spec.PropValue]) -> Unit {
  fn(ev, args) {
    match (ev, args, on_change) {
      ("change", [Num(v), ..], Some(f)) => f(v.to_int())
      _ => ()
    }
  }
}

///|
/// `Rating` (catalog entry; see `@spec.find_component_spec("Rating")`):
/// `max` stars, the value filled; pressing star `i` sets the value to `i`
/// and reports `on_change(i)`. `value` binds the value (spec v11 §0.3);
/// without it the component keeps it, starting at `initial`.
pub fn[PProps, Msg, R] rating(
  h : @Ui.ViewCtx[PProps],
  value? : @Ui.Bind[Int32],
  initial~ : Int32 = 0,
  max~ : Int32 = 5,
  read_only~ : Bool = false,
  disabled~ : Bool = false,
  label~ : String = "",
  on_change? : (Int32) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let current = match value {
    Some(b) => b.peek()
    None => initial
  }
  let bag = @spec.PropBag::of([
    ("value", Num(current.to_double())),
    ("max", Num(max.to_double())),
    ("read_only", Bool(read_only)),
    ("disabled", Bool(disabled)),
    ("label", Str(label)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "Rating",
    fallback_entry("Rating"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=int_change_emit(on_change),
      binds=bind_one("value", value.map(@UiKitAuthoring.BagBind::int)),
    ),
    key?,
  )
}

///|
/// `PageIndicator` (catalog entry; see
/// `@spec.find_component_spec("PageIndicator")`): `count` dots, `page`
/// (0-based) active; pressing a dot emits `on_change(index)`.
pub fn[PProps, Msg, R] page_indicator(
  h : @Ui.ViewCtx[PProps],
  count~ : Int32,
  page~ : Int32 = 0,
  disabled~ : Bool = false,
  on_change? : (Int32) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("count", Num(count.to_double())),
    ("page", Num(page.to_double())),
    ("disabled", Bool(disabled)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "PageIndicator",
    fallback_entry("PageIndicator"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=int_change_emit(on_change),
    ),
    key?,
  )
}
