///|
/// `PullToRefresh` (catalog entry; see
/// `@spec.find_component_spec("PullToRefresh")`): scroll container whose
/// pull (or `refresh` action) emits `on_refresh`; feed `refreshing` back.
/// `indicator`: "auto" (native control; inline row on web), "native",
/// "inline".
pub fn[Msg, R] pull_to_refresh(
  refreshing? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  title~ : String = "",
  indicator~ : String = "auto",
  disabled~ : Bool = false,
  on_refresh? : () -> Unit,
  children~ : Array[@Ui.ViewNode[Msg, R]] = [],
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let bag = @spec.PropBag::of([
    ("refreshing", Bool(seed(refreshing, initial))),
    ("title", Str(title)),
    ("indicator", Str(indicator)),
    ("disabled", Bool(disabled)),
  ])
  let slots : Array[(String, @Ui.ViewNode[Msg, R])] = []
  push_slot(slots, "default", children, column=true)
  @UiKitAuthoring.mount_bag_named_slots(
    "PullToRefresh",
    fallback_entry("PullToRefresh"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      binds=bind_one(
        "refreshing",
        refreshing.map(@UiKitAuthoring.BagBind::bool),
      ),
      emit=fn(ev, _args) {
        match (ev, on_refresh) {
          ("refresh", Some(f)) => f()
          _ => ()
        }
      },
    ),
    slots,
    key?,
  )
}

///|
/// `TokenInput` (catalog entry; see `@spec.find_component_spec("TokenInput")`):
/// `tokens` as removable chips plus a draft field; Enter / comma commits.
/// `tokens` binds the token list and `value` the draft (spec v11 §0.3);
/// unbound, the component keeps them, starting at `initial_tokens` /
/// `initial_value`. `on_add` / `on_remove` / `on_input` report changes.
pub fn[Msg, R] token_input(
  tokens? : @Ui.Bind[Array[String]],
  initial_tokens~ : Array[String] = [],
  value? : @Ui.Bind[String],
  initial_value~ : String = "",
  placeholder~ : String = "",
  disabled~ : Bool = false,
  on_add? : (String) -> Unit,
  on_remove? : (String) -> Unit,
  on_input? : (String) -> Unit,
  testid~ : String = "",
  class~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let binds : Map[String, @UiKitAuthoring.BagBind] = Map([])
  let cur_tokens = match tokens {
    Some(b) => {
      binds["tokens"] = @UiKitAuthoring.BagBind::str_array(b)
      b.peek()
    }
    None => initial_tokens
  }
  let cur_value = match value {
    Some(b) => {
      binds["value"] = @UiKitAuthoring.BagBind::str(b)
      b.peek()
    }
    None => initial_value
  }
  let bag = @spec.PropBag::of([
    ("tokens", @UiKitAuthoring.encode_str_array(cur_tokens)),
    ("value", Str(cur_value)),
    ("placeholder", Str(placeholder)),
    ("disabled", Bool(disabled)),
  ])
  @UiKitAuthoring.mount_bag_named(
    "TokenInput",
    fallback_entry("TokenInput"),
    @UiKitAuthoring.BagProps::new(
      common_props(bag, testid, class),
      emit=fn(ev, args) {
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
      },
      binds~,
    ),
    key?,
  )
}
