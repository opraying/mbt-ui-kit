///|
/// `PullToRefresh` (catalog entry; see
/// `@spec.find_component_spec("PullToRefresh")`): scroll container whose
/// pull (or `refresh` action) emits `on_refresh`; feed `refreshing` back.
/// `indicator`: "auto" (native control; inline row on web), "native",
/// "inline".
pub fn[PProps, Msg, R] pull_to_refresh(
  h : @Ui.ViewCtx[PProps],
  refreshing~ : Bool = false,
  title~ : String = "",
  indicator~ : String = "auto",
  disabled~ : Bool = false,
  on_refresh? : () -> Unit,
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  testid~ : String = "",
  class~ : String = "",
  key? : String,
  content_key? : @Ui.SlotKey[Msg],
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("refreshing", Bool(refreshing)),
    ("title", Str(title)),
    ("indicator", Str(indicator)),
    ("disabled", Bool(disabled)),
  ])
  let slots : Array[(String, @Ui.ViewNode[Msg, R])] = []
  push_slot(slots, "default", children, column=true)
  @UiKitAuthoring.mount_bag_named_slots(
    h,
    "PullToRefresh",
    fallback_entry("PullToRefresh"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      _args,
    ) {
      match (ev, on_refresh) {
        ("refresh", Some(f)) => f()
        _ => ()
      }
    }),
    slots,
    key?,
    content_key?,
  )
}

///|
/// `TokenInput` (catalog entry; see `@spec.find_component_spec("TokenInput")`):
/// `tokens` as removable chips plus a draft field; Enter / comma commits.
pub fn[PProps, Msg, R] token_input(
  h : @Ui.ViewCtx[PProps],
  tokens~ : Array[String] = [],
  value~ : String = "",
  placeholder~ : String = "",
  disabled~ : Bool = false,
  on_add? : (String) -> Unit,
  on_remove? : (String) -> Unit,
  on_input? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("tokens", @UiKitAuthoring.encode_str_array(tokens)),
    ("value", Str(value)),
    ("placeholder", Str(placeholder)),
    ("disabled", Bool(disabled)),
  ])
  @UiKitAuthoring.mount_bag_named(
    h,
    "TokenInput",
    fallback_entry("TokenInput"),
    @UiKitAuthoring.BagProps::new(common_props(bag, testid, class), emit=fn(
      ev,
      args,
    ) {
      match (ev, args) {
        ("add", [Str(t), ..]) =>
          match on_add {
            Some(f) => f(t)
            None => ()
          }
        ("remove", [Str(t), ..]) =>
          match on_remove {
            Some(f) => f(t)
            None => ()
          }
        ("input", [Str(t), ..]) =>
          match on_input {
            Some(f) => f(t)
            None => ()
          }
        _ => ()
      }
    }),
    key?,
  )
}
