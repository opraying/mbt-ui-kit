///|
/// Uniform ("prop bag") component entries (§4, P4c): the migration path for
/// the built-in catalog. A bag entry's props are a `@spec.PropBag` plus an
/// event sink and a state-sync sink; the same entry renders for the
/// MoonBit-native thin functions and for guest hosts (`UiKitHost`), so the
/// two paths share one implementation by construction.
///
/// * `emit(name, args)` reports a component event (`change`, `select`, …).
/// * State (spec v11 §0.3): a render reads a stateful key with
///   `BagCtx::state*` and writes it with `BagCtx::set_state`. A key the
///   caller bound (`binds`, from a typed `@Ui.Bind`) reads and writes the
///   binding; an unbound key lives in a per-instance cell seeded from the
///   bag (a new bag value from the owner re-seeds it).
/// * `sync(key, value)` is the write-back sink for unbound state: guest
///   hosts write it into the instance props; MoonBit callers ignore it.

///|
/// Props of a bag entry. Equality is by `bag` (and `design` name); the
/// sinks are callbacks and excluded (§3.2).
pub(all) struct BagProps {
  bag : @spec.PropBag
  design : @tw.DesignSystemSpec?
  slots : Map[String, @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]]
  slot_outlet : ((String, String) -> @Ui.ViewNode[Silent, @Ui.NoEnv]?)?
  has_slot_fn : ((String) -> Bool)?
  slot_rev : Int32
  emit : (String, Array[@spec.PropValue]) -> Unit
  sync : (String, @spec.PropValue) -> Unit
  refresh : () -> Unit
  binds : Map[String, BagBind]
}

///|
/// A type-erased two-way binding for one bag key, made from a typed
/// `@Ui.Bind` (`BagBind::num` / `int` / `bool` / `str` / `str_array`).
/// Thin functions also put the bind's current value into the bag, so props
/// equality covers snapshot binds; signal-backed binds compare by signal.
pub struct BagBind {
  priv get : () -> @spec.PropValue
  priv set : (@spec.PropValue) -> Unit
  priv source : Int32?
}

///|
/// Bind a `Double` key.
pub fn BagBind::num(b : @Ui.Bind[Double]) -> BagBind {
  {
    get: fn() { Num(b.get()) },
    set: fn(v) { if v is Num(n) { b.set(n) } },
    source: b.signal_id(),
  }
}

///|
/// Bind an `Int` key (carried as `Num` in the bag).
pub fn BagBind::int(b : @Ui.Bind[Int32]) -> BagBind {
  {
    get: fn() { Num(b.get().to_double()) },
    set: fn(v) { if v is Num(n) { b.set(n.to_int()) } },
    source: b.signal_id(),
  }
}

///|
/// Bind a `Bool` key.
pub fn BagBind::bool(b : @Ui.Bind[Bool]) -> BagBind {
  {
    get: fn() { Bool(b.get()) },
    set: fn(v) { if v is Bool(x) { b.set(x) } },
    source: b.signal_id(),
  }
}

///|
/// Bind a `String` key.
pub fn BagBind::str(b : @Ui.Bind[String]) -> BagBind {
  {
    get: fn() { Str(b.get()) },
    set: fn(v) { if v is Str(s) { b.set(s) } },
    source: b.signal_id(),
  }
}

///|
/// Bind a string-array key (carried as a JSON array in the bag).
pub fn BagBind::str_array(b : @Ui.Bind[Array[String]]) -> BagBind {
  {
    get: fn() { encode_str_array(b.get()) },
    set: fn(v) { b.set(bag_str_array(@spec.PropBag::of([("v", v)]), "v")) },
    source: b.signal_id(),
  }
}

///|
/// Build `BagProps` with no-op sinks and empty named slots by default.
pub fn BagProps::new(
  bag : @spec.PropBag,
  design? : @tw.DesignSystemSpec,
  slots~ : Map[String, @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]] = Map([]),
  slot_outlet? : (String, String) -> @Ui.ViewNode[Silent, @Ui.NoEnv]?,
  has_slot_fn? : (String) -> Bool,
  slot_rev~ : Int32 = 0,
  emit? : (String, Array[@spec.PropValue]) -> Unit,
  sync? : (String, @spec.PropValue) -> Unit,
  refresh? : () -> Unit,
  binds~ : Map[String, BagBind] = Map([]),
) -> BagProps {
  {
    bag,
    design,
    slots,
    slot_outlet,
    has_slot_fn,
    slot_rev,
    emit: emit.unwrap_or(fn(_, _) { () }),
    sync: sync.unwrap_or(fn(_, _) { () }),
    refresh: refresh.unwrap_or(fn() { () }),
    binds,
  }
}

///|
/// The one props key shared by every bag entry.
pub let bag_props_key : @Ui.SlotKey[BagProps] = @Ui.SlotKey::new()

///|
fn bag_props_eq(a : BagProps, b : BagProps) -> Bool {
  if !a.slots.is_empty() || !b.slots.is_empty() {
    return false
  }
  a.bag == b.bag &&
  a.slot_rev == b.slot_rev &&
  (match (a.design, b.design) {
    (None, None) => true
    (Some(x), Some(y)) => x.name == y.name
    _ => false
  }) &&
  (a.slot_outlet is Some(_)) == (b.slot_outlet is Some(_)) &&
  bag_binds_eq(a.binds, b.binds)
}

///|
/// Binds are equal when they cover the same keys with the same sources
/// (snapshot values are compared through the bag).
fn bag_binds_eq(a : Map[String, BagBind], b : Map[String, BagBind]) -> Bool {
  if a.length() != b.length() {
    return false
  }
  for k, x in a {
    match b.get(k) {
      Some(y) => if x.source != y.source { return false }
      None => return false
    }
  }
  true
}

///|
/// Render context of a bag entry: the resolved design, palette, props and
/// the event / sync sinks (always the latest props' sinks).
pub struct BagCtx {
  env : KitEnv
  design : @tw.DesignSystemSpec
  props : @spec.PropBag
  priv props_of : () -> BagProps
  priv cells : BagCells
}

///|
/// Per-instance mutable cells of a bag entry, created once in setup and
/// shared by every render of that instance (measured geometry, drag flags).
priv struct BagCells {
  nums : Map[String, Ref[Double]]
  flags : Map[String, Ref[Bool]]
  texts : Map[String, Ref[String]]
  states : Map[String, StateCell]
  rev : @Reactive.Signal[Int32]
}

///|
/// Unbound state of one key: `seed` is the bag value the cell was seeded
/// from; `live` the value the component set since (shown until the owner
/// passes a different bag value).
priv struct StateCell {
  mut seed : @spec.PropValue?
  mut live : @spec.PropValue?
}

///|
fn BagCells::state_of(
  self : BagCells,
  key : String,
  bag_value : @spec.PropValue?,
) -> StateCell {
  match self.states.get(key) {
    Some(cell) => {
      if cell.seed != bag_value {
        cell.seed = bag_value
        cell.live = None
      }
      cell
    }
    None => {
      let cell = { seed: bag_value, live: None, }
      self.states[key] = cell
      cell
    }
  }
}

///|
/// The effective value of a stateful key: the binding, else the cell's
/// live value, else the bag value.
fn bag_state(p : BagProps, cells : BagCells, key : String) -> @spec.PropValue? {
  match p.binds.get(key) {
    Some(b) => Some((b.get)())
    None => {
      let bag_value = p.bag.get(key)
      match cells.state_of(key, bag_value).live {
        Some(v) => Some(v)
        None => bag_value
      }
    }
  }
}

///|
/// Write a stateful key: through the binding when bound (the owner
/// re-renders), else into the instance cell (re-rendering the instance)
/// plus the `sync` / `refresh` write-back sinks (guest hosts).
fn bag_set_state(
  p : BagProps,
  cells : BagCells,
  key : String,
  value : @spec.PropValue,
  render~ : Bool = true,
) -> Unit {
  match p.binds.get(key) {
    Some(b) => (b.set)(value)
    None => {
      let cell = cells.state_of(key, p.bag.get(key))
      cell.live = Some(value)
      (p.sync)(key, value)
      if render {
        (p.refresh)()
        ignore(cells.rev.set(cells.rev.peek() + 1))
      }
    }
  }
}

///|
/// The bag with every stateful key replaced by its effective value (agent
/// snapshots and commands see what the user sees).
fn bag_effective(p : BagProps, cells : BagCells) -> @spec.PropBag {
  let mut bag = p.bag
  for k, _ in cells.states {
    match bag_state(p, cells, k) {
      Some(v) => bag = bag.set(k, v)
      None => ()
    }
  }
  for k, b in p.binds {
    bag = bag.set(k, (b.get)())
  }
  bag
}

///|
/// The effective value of stateful key `key` (see `BagProps`): reads a
/// signal-backed binding tracked, so the instance re-renders on change.
pub fn BagCtx::state(self : BagCtx, key : String) -> @spec.PropValue? {
  bag_state((self.props_of)(), self.cells, key)
}

///|
/// Numeric state (`default` when absent or not a number).
pub fn BagCtx::state_num(
  self : BagCtx,
  key : String,
  default~ : Double = 0.0,
) -> Double {
  match self.state(key) {
    Some(v) => @spec.PropBag::of([("v", v)]).num_opt("v").unwrap_or(default)
    None => default
  }
}

///|
/// Integer state.
pub fn BagCtx::state_int(
  self : BagCtx,
  key : String,
  default~ : Int32 = 0,
) -> Int32 {
  self.state_num(key, default=default.to_double()).to_int()
}

///|
/// Boolean state.
pub fn BagCtx::state_bool(
  self : BagCtx,
  key : String,
  default~ : Bool = false,
) -> Bool {
  match self.state(key) {
    Some(Bool(b)) => b
    _ => default
  }
}

///|
/// String state.
pub fn BagCtx::state_str(
  self : BagCtx,
  key : String,
  default~ : String = "",
) -> String {
  match self.state(key) {
    Some(Str(s)) => s
    _ => default
  }
}

///|
/// String-array state (JSON array, or a JSON-encoded string as guests send).
pub fn BagCtx::state_str_array(self : BagCtx, key : String) -> Array[String] {
  match self.state(key) {
    Some(v) => bag_str_array(@spec.PropBag::of([("v", v)]), "v")
    None => []
  }
}

///|
/// Set stateful key `key` (see `BagProps`). Events are separate: report
/// them with `emit`. `render=false` skips re-rendering an unbound key's
/// instance (live text edits the native field already shows).
pub fn BagCtx::set_state(
  self : BagCtx,
  key : String,
  value : @spec.PropValue,
  render~ : Bool = true,
) -> Unit {
  bag_set_state((self.props_of)(), self.cells, key, value, render~)
}

///|
/// Re-render this instance locally (no owner round-trip): for self-drawn
/// controls whose shown state lives in per-instance cells.
pub fn BagCtx::invalidate(self : BagCtx) -> Unit {
  ignore(self.cells.rev.set(self.cells.rev.peek() + 1))
}

///|
/// A per-instance numeric cell named `key` (created at `init` on first use).
/// Survives re-renders of the same mounted instance; not part of props.
pub fn BagCtx::num_cell(
  self : BagCtx,
  key : String,
  init~ : Double = 0.0,
) -> Ref[Double] {
  match self.cells.nums.get(key) {
    Some(r) => r
    None => {
      let r = Ref(init)
      self.cells.nums[key] = r
      r
    }
  }
}

///|
/// A per-instance boolean cell named `key` (see `num_cell`).
pub fn BagCtx::flag_cell(
  self : BagCtx,
  key : String,
  init~ : Bool = false,
) -> Ref[Bool] {
  match self.cells.flags.get(key) {
    Some(r) => r
    None => {
      let r = Ref(init)
      self.cells.flags[key] = r
      r
    }
  }
}

///|
/// A per-instance string cell named `key` (see `num_cell`).
pub fn BagCtx::text_cell(
  self : BagCtx,
  key : String,
  init~ : String = "",
) -> Ref[String] {
  match self.cells.texts.get(key) {
    Some(r) => r
    None => {
      let r = Ref(init)
      self.cells.texts[key] = r
      r
    }
  }
}

///|
/// The current skin palette for the env appearance.
pub fn BagCtx::palette(self : BagCtx) -> @skin.SemanticPalette {
  self.env.palette()
}

///|
/// Whether the env is in dark appearance.
pub fn BagCtx::dark(self : BagCtx) -> Bool {
  self.env.dark.get()
}

///|
/// Report a component event to the owner.
pub fn BagCtx::emit(
  self : BagCtx,
  name : String,
  args : Array[@spec.PropValue],
) -> Unit {
  ((self.props_of)().emit)(name, args)
}

///|
/// Report a controlled-state change to the owner.
pub fn BagCtx::sync(
  self : BagCtx,
  key : String,
  value : @spec.PropValue,
) -> Unit {
  ((self.props_of)().sync)(key, value)
}

///|
/// Ask the owner to re-render after controlled-state changes (`sync`).
/// Live text edits (`Input` typing) sync without refreshing.
pub fn BagCtx::refresh(self : BagCtx) -> Unit {
  ((self.props_of)().refresh)()
}

///|
/// A user change of stateful key `key`: write it (`set_state`: the binding
/// when bound, else the instance cell plus the guest `sync` sink), report
/// `event`, then re-render an unbound instance.
pub fn BagCtx::commit(
  self : BagCtx,
  key : String,
  value : @spec.PropValue,
  event : String,
  args : Array[@spec.PropValue],
) -> Unit {
  let bound = (self.props_of)().binds.contains(key)
  self.set_state(key, value, render=false)
  self.emit(event, args)
  if !bound {
    self.refresh()
    self.invalidate()
  }
}

///|
/// String prop of the rendered bag.
pub fn BagCtx::str(
  self : BagCtx,
  key : String,
  default~ : String = "",
) -> String {
  self.props.str(key, default~)
}

///|
/// Boolean prop of the rendered bag.
pub fn BagCtx::bool(
  self : BagCtx,
  key : String,
  default~ : Bool = false,
) -> Bool {
  self.props.bool(key, default~)
}

///|
/// Numeric prop of the rendered bag.
pub fn BagCtx::num(
  self : BagCtx,
  key : String,
  default~ : Double = 0.0,
) -> Double {
  self.props.num(key, default~)
}

///|
/// Integer prop of the rendered bag (accepts numeric or numeric-string props).
pub fn BagCtx::int(self : BagCtx, key : String, default~ : Int32 = 0) -> Int32 {
  match self.props.num_opt(key) {
    Some(n) => n.to_int()
    None => default
  }
}

///|
/// Structured JSON prop of the rendered bag (parses `Str` JSON payloads or returns `Json` directly).
pub fn BagCtx::json(self : BagCtx, key : String) -> Json? {
  self.props.json(key)
}

///|
/// String-array prop decoded from a JSON array (empty when absent or invalid).
pub fn BagCtx::str_array(self : BagCtx, key : String) -> Array[String] {
  match self.props.json(key) {
    Some(Array(xs)) => {
      let out : Array[String] = []
      for item in xs {
        if item is String(s) {
          out.push(s)
        }
      }
      out
    }
    _ => []
  }
}

///|
/// Two-element string pair array decoded from a JSON array of `[a, b]` pairs.
pub fn BagCtx::pairs(self : BagCtx, key : String) -> Array[(String, String)] {
  match self.props.json(key) {
    Some(Array(rows)) => {
      let out : Array[(String, String)] = []
      for row in rows {
        match row {
          Array([String(a), String(b), ..]) => out.push((a, b))
          _ => ()
        }
      }
      out
    }
    _ => []
  }
}

///|
/// Non-empty string prop of the rendered bag.
pub fn BagCtx::text_opt(self : BagCtx, key : String) -> String? {
  bag_text_opt(self.props, key)
}

///|
/// The `testid` prop (non-empty) of the rendered bag.
pub fn BagCtx::testid(self : BagCtx) -> String? {
  bag_text_opt(self.props, "testid")
}

///|
/// The guest styling extra `class` prop.
pub fn BagCtx::extra_class(self : BagCtx) -> String {
  self.props.str("class")
}

///|
/// Resolve a named child slot across both Mode 3 (`BagProps.slots`) and
/// Mode 1/2 (`BagProps.slot_outlet`), forwarding optional container layout
/// `class` across Mode 3 wrappers and Mode 1/2 slot outlets/hosts.
pub fn BagCtx::slot(
  self : BagCtx,
  name : String,
  class~ : String = "",
) -> @Ui.ViewNode[Silent, @Ui.NoEnv]? {
  let p = (self.props_of)()
  match p.slots.get(name) {
    Some(n) => {
      let inner = content_slot(n)
      if class.is_empty() {
        Some(inner)
      } else {
        Some(
          @Ui.ViewBuilder::make("ui:vstack")
          .prop_str("class", class)
          .children([inner]),
        )
      }
    }
    None =>
      match p.slot_outlet {
        Some(f) => f(name, class)
        None => None
      }
  }
}

///|
/// Resolve a named child slot (with optional container `class`) or
/// `@Ui.ViewNode::empty()` when absent.
pub fn BagCtx::slot_or_empty(
  self : BagCtx,
  name : String,
  class~ : String = "",
) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
  self.slot(name, class~).unwrap_or(@Ui.ViewNode::empty())
}

///|
/// Whether the named child slot has attached content in Mode 3 (`BagProps.slots`)
/// or Mode 1/2 (`BagProps.has_slot_fn`).
pub fn BagCtx::has_slot(self : BagCtx, name : String) -> Bool {
  let p = (self.props_of)()
  if p.slots.contains(name) {
    return true
  }
  match p.has_slot_fn {
    Some(f) => f(name)
    None => false
  }
}

///|
/// Apply a command outcome to the owner: patches through `sync`, events
/// through `emit`, then `refresh` when anything was patched.
pub fn BagOutcome::apply_to(self : BagOutcome, props : BagProps) -> Unit {
  for p in self.patch {
    (props.sync)(p.0, p.1)
  }
  for e in self.events {
    (props.emit)(e.0, e.1)
  }
  if !self.patch.is_empty() {
    (props.refresh)()
  }
}

///|
/// An inert inner message for stateless renderers that need a `Msg` value
/// for a callback slot: it carries nothing and dispatching it is a no-op
/// (events leave through `emit`/`sync`, never through the message).
pub fn BagCtx::inert(_self : BagCtx) -> Silent {
  { fwd: None, }
}

///|
/// A bag render function.
pub type BagRender = (BagCtx) -> @Ui.ViewNode[Silent, @Ui.NoEnv]

///|
/// A component-command interpreter: `(tag, bag, action, arg)` to an outcome.
pub type BagCommandFn = (String, @spec.PropBag, String, String) -> Result[
  BagOutcome,
  BagCommandError,
]

///|
fn bag_setup(
  render : BagRender,
  spec : @spec.ComponentSpec,
  command : BagCommandFn,
) -> SetupFn[BagProps] {
  fn(_env, props_of, registrar) {
    bag_setups.val += 1
    let cells : BagCells = {
      nums: Map([]),
      flags: Map([]),
      texts: Map([]),
      states: Map([]),
      rev: @Reactive.Graph::default_graph().signal(0),
    }
    registrar.register(bag_agent_hooks(spec.js_name, props_of, cells, command))
    fn(_h, env2, _p) {
      ignore(cells.rev.get())
      bag_renders.val += 1
      let p = props_of()
      let design = match p.design {
        Some(d) => d
        None => env2.design()
      }
      render({ env: env2, design, props: p.bag, props_of, cells, })
    }
  }
}

///|
/// Define a bag entry for `spec` with a Styled render (and optionally a
/// System render). `command` interprets agent actions (default:
/// `bag_command`, the built-in catalog interpreter); third-party
/// components supply their own for custom actions.
pub fn define_bag_component(
  spec : @spec.ComponentSpec,
  styled : BagRender,
  system? : BagRender,
  command? : BagCommandFn,
) -> ComponentDef[BagProps] {
  let command = command.unwrap_or(bag_command)
  let def = match system {
    Some(sys) =>
      define_component_with_key(
        spec,
        bag_setup(styled, spec, command),
        bag_props_key,
        impls=[Styled, System],
        props_eq=bag_props_eq,
        system_setup=bag_setup(sys, spec, command),
      )
    None =>
      define_component_with_key(
        spec,
        bag_setup(styled, spec, command),
        bag_props_key,
        props_eq=bag_props_eq,
      )
  }
  // Bag renders read callbacks through `BagCtx` at event time, so the
  // host may reuse its last view on equal props (P5).
  { ..def, cache_view: true, bag_command: Some(command), }
}

///|
fn json_arg_string(payload : Json) -> String {
  match payload {
    String(s) => s
    Number(n, ..) => n.to_string()
    True => "true"
    False => "false"
    Null => ""
    other => other.stringify()
  }
}

///|
fn bag_agent_hooks(
  tag : String,
  props_of : () -> BagProps,
  cells : BagCells,
  command : BagCommandFn,
) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      match bag_effective(props_of(), cells).to_json() {
        Object(m) => m
        _ => Map([])
      }
    },
    invoke=fn(action, payload, _source) {
      let p = props_of()
      match
        command(tag, bag_effective(p, cells), action, json_arg_string(payload)) {
        Ok(out) => {
          // Patches are state writes (binding or instance cell), exactly
          // like a user edit; events go to the owner.
          for kv in out.patch {
            bag_set_state(p, cells, kv.0, kv.1, render=false)
          }
          for e in out.events {
            (p.emit)(e.0, e.1)
          }
          if !out.patch.is_empty() {
            (p.refresh)()
            ignore(cells.rev.set(cells.rev.peek() + 1))
          }
          Ok(Json::string(out.result))
        }
        Err(BadCommandArgs(msg)) => InvalidAction(msg)
        Err(UnsupportedCommand(msg)) => InvalidAction(msg)
        Err(CommandDenied(msg)) => Denied(msg)
      }
    },
  )
}

///|
/// Mount a bag entry directly (thin-function helper). Unprovided trees use
/// the slot-default env; the binding comes from the env.
pub fn[Msg, R] mount_bag(
  entry : RegistryEntry,
  props : BagProps,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  mount_component(entry, bag_props_key, props, key?)
}

///|
/// Mount the bag entry registered as `name` in the `KitEnv` in scope
/// (the binding/registry of the nearest `kit_env_share`), falling back to
/// `fallback` (the static catalog entry) when the env registry does not
/// hold `name` or no env is provided. Used by the generated thin functions.
pub fn[Msg, R] mount_bag_named(
  name : String,
  fallback : RegistryEntry,
  props : BagProps,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  with_kit_env(fn(env) {
    mount_in_env(
      env,
      env.registry.get(name).unwrap_or(fallback),
      bag_props_key,
      props,
      key?,
    )
  })
}

///|
/// Mount a bag entry with named Mode-3 content slots, packing each slot's
/// subtree via `pack_content` + `content_on_emit(ck)`.
pub fn[Msg, R] mount_bag_slots(
  entry : RegistryEntry,
  props : BagProps,
  slots : Array[(String, @Ui.ViewNode[Msg, R])],
  key? : String,
  content_key? : @Ui.SlotKey[Msg],
) -> @Ui.ViewNode[Msg, R] {
  let ck : @Ui.SlotKey[Msg] = match content_key {
    Some(k) => k
    None => @Ui.SlotKey::new()
  }
  mount_component(
    entry,
    bag_props_key,
    { ..props, slots: pack_slots(props, slots, ck), },
    key?,
    on_emit=content_on_emit(ck),
  )
}

///|
/// The bag's own slots plus `slots`, each packed for content key `ck`.
fn[Msg, R] pack_slots(
  props : BagProps,
  slots : Array[(String, @Ui.ViewNode[Msg, R])],
  ck : @Ui.SlotKey[Msg],
) -> Map[String, @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]] {
  let packed : Map[String, @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]] = Map([])
  props.slots.each(fn(k, v) { packed[k] = v })
  for pair in slots {
    packed[pair.0] = pack_content(pair.1, ck)
  }
  packed
}

///|
/// Mount the bag entry registered as `name` in the env (falling back to
/// `fallback`) together with named Mode-3 content slots.
pub fn[Msg, R] mount_bag_named_slots(
  name : String,
  fallback : RegistryEntry,
  props : BagProps,
  slots : Array[(String, @Ui.ViewNode[Msg, R])],
  key? : String,
  content_key? : @Ui.SlotKey[Msg],
) -> @Ui.ViewNode[Msg, R] {
  let ck : @Ui.SlotKey[Msg] = match content_key {
    Some(k) => k
    None => @Ui.SlotKey::new()
  }
  let packed = pack_slots(props, slots, ck)
  with_kit_env(fn(env) {
    mount_in_env(
      env,
      env.registry.get(name).unwrap_or(fallback),
      bag_props_key,
      { ..props, slots: packed, },
      key?,
      on_emit=content_on_emit(ck),
    )
  })
}

///|
/// Result of a component command on a bag: the textual result, the state
/// patches to apply and the events to report, in order.
pub(all) struct BagOutcome {
  result : String
  patch : Array[(String, @spec.PropValue)]
  events : Array[(String, Array[@spec.PropValue])]
}

///|
/// Component command failure.
#derive(Eq, Debug)
pub(all) enum BagCommandError {
  BadCommandArgs(String)
  UnsupportedCommand(String)
  CommandDenied(String)
}

///|
/// Non-empty string prop (empty strings count as absent).
pub fn bag_text_opt(bag : @spec.PropBag, key : String) -> String? {
  match bag.str_opt(key) {
    Some(s) if !s.is_empty() => Some(s)
    _ => None
  }
}

///|
/// `[(id, label)]` pairs from a structured prop: strings, `[id, label]`
/// tuples or `{id|value, label|title}` objects.
pub fn bag_pairs(bag : @spec.PropBag, key : String) -> Array[(String, String)] {
  let out : Array[(String, String)] = []
  guard bag.json(key) is Some(Array(arr)) else { return out }
  for item in arr {
    match item {
      String(s) => out.push((s, s))
      Array([String(id), String(lbl), ..]) => out.push((id, lbl))
      Object(obj) => {
        let id = match obj.get("id") {
          Some(String(s)) => s
          _ =>
            match obj.get("value") {
              Some(String(s)) => s
              _ => ""
            }
        }
        let lbl = match obj.get("label") {
          Some(String(s)) => s
          _ =>
            match obj.get("title") {
              Some(String(s)) => s
              _ => id
            }
        }
        if !id.is_empty() || !lbl.is_empty() {
          out.push((id, lbl))
        }
      }
      _ => ()
    }
  }
  out
}

///|
/// String array from a structured prop.
pub fn bag_str_array(bag : @spec.PropBag, key : String) -> Array[String] {
  let out : Array[String] = []
  guard bag.json(key) is Some(Array(arr)) else { return out }
  for item in arr {
    match item {
      String(s) => out.push(s)
      _ => ()
    }
  }
  out
}

///|
/// JSON-encode a string array as a `Str` prop value.
pub fn encode_str_array(items : Array[String]) -> @spec.PropValue {
  Str(Json::array(items.map(Json::string)).stringify())
}

///|
/// Toggle `target` in `items`; returns the new list and whether it is now in.
pub fn toggle_in_array(
  items : Array[String],
  target : String,
) -> (Array[String], Bool) {
  let next : Array[String] = []
  let mut removed = false
  for item in items {
    if item == target {
      removed = true
    } else {
      next.push(item)
    }
  }
  if !removed {
    next.push(target)
  }
  (next, !removed)
}

///|
fn parse_bool_arg(raw : String) -> Bool? {
  match raw.trim().to_owned().to_lower() {
    "true" | "1" => Some(true)
    "false" | "0" => Some(false)
    _ => None
  }
}

///|
fn toggle_tree_row(
  bag : @spec.PropBag,
  row_id : String,
) -> (Bool, (String, @spec.PropValue)) {
  match bag.json("rows") {
    Some(Array(arr)) => {
      let mut found = false
      let mut now_expanded = true
      let updated : Array[Json] = Array(capacity=arr.length())
      for item in arr {
        match item {
          Object(obj) => {
            let id_match = match obj.get("id") {
              Some(String(s)) => s == row_id
              _ => false
            }
            if id_match {
              found = true
              let was_exp = match obj.get("expanded") {
                Some(True) => true
                _ => false
              }
              now_expanded = !was_exp
              let next_obj : Map[String, Json] = Map([])
              obj.each(fn(k, v) { next_obj.set(k, v) })
              next_obj.set("expanded", Json::boolean(now_expanded))
              updated.push(Json::object(next_obj))
            } else {
              updated.push(item)
            }
          }
          _ => updated.push(item)
        }
      }
      if found {
        return (now_expanded, ("rows", Str(Json::array(updated).stringify())))
      }
    }
    _ => ()
  }
  let (next_ids, now_expanded) = toggle_in_array(
    bag_str_array(bag, "expanded_ids"),
    row_id,
  )
  (now_expanded, ("expanded_ids", encode_str_array(next_ids)))
}

///|
/// The generic component command interpreter shared by guest hosts and
/// agent actions (§3.4 single channel). Pure: returns the patches/events
/// for the caller to apply. Host-structural commands (navigation stack /
/// split) are not handled here.
pub fn bag_command(
  tag : String,
  bag : @spec.PropBag,
  action : String,
  arg : String,
) -> Result[BagOutcome, BagCommandError] {
  let patch : Array[(String, @spec.PropValue)] = []
  let events : Array[(String, Array[@spec.PropValue])] = []
  fn done(result : String) -> Result[BagOutcome, BagCommandError] {
    Ok({ result, patch, events, })
  }
  match @spec.to_snake_case(action) {
    "open" => {
      patch.push(("open", Bool(true)))
      done("")
    }
    "close" => {
      patch.push(("open", Bool(false)))
      done("")
    }
    "dismiss" => {
      patch.push(("open", Bool(false)))
      events.push(("dismiss", []))
      done("")
    }
    "press" => {
      if !bag.bool("disabled") {
        events.push(("press", []))
      }
      done("")
    }
    "set_checked" => {
      guard parse_bool_arg(arg) is Some(next) else {
        return Err(
          BadCommandArgs("set_checked expects boolean arg, got: \{arg}"),
        )
      }
      patch.push(("checked", Bool(next)))
      events.push(("change", [Bool(next)]))
      done(next.to_string())
    }
    "clear" => {
      patch.push(("value", Str("")))
      if tag == "Combobox" || tag == "CommandPalette" {
        patch.push(("query", Str("")))
        events.push(("query", [Str("")]))
      } else {
        events.push(("input", [Str("")]))
      }
      done("")
    }
    "increment" | "decrement" as canon => {
      let min_v = bag.num("min", default=0.0)
      let max_v = bag.num("max", default=100.0)
      let lo = if min_v <= max_v { min_v } else { max_v }
      let hi = if min_v <= max_v { max_v } else { min_v }
      let cur = bag.num("value", default=bag.num("num_value", default=lo))
      let raw_step = bag.num("step", default=1.0)
      let step = if raw_step > 0.0 { raw_step } else { 1.0 }
      let delta = if canon == "increment" { step } else { -step }
      let next = (cur + delta).max(lo).min(hi)
      patch.push(("value", Num(next)))
      patch.push(("num_value", Num(next)))
      events.push(("change", [Num(next)]))
      done(next.to_string())
    }
    "toggle" =>
      if tag == "Switch" || tag == "Checkbox" {
        let next = !bag.bool("checked")
        patch.push(("checked", Bool(next)))
        events.push(("change", [Bool(next)]))
        done(next.to_string())
      } else if tag == "ToggleGroup" {
        let now_on = if bag.has("selected_ids") {
          let (next_ids, on) = toggle_in_array(
            bag_str_array(bag, "selected_ids"),
            arg,
          )
          patch.push(("selected_ids", encode_str_array(next_ids)))
          if on {
            patch.push(("active", Str(arg)))
            patch.push(("value", Str(arg)))
          } else if bag.str("active") == arg {
            patch.push(("active", Str("")))
            patch.push(("value", Str("")))
          }
          on
        } else {
          let cur = bag.str("active", default=bag.str("value"))
          let on = cur != arg
          let next_val = if on { arg } else { "" }
          patch.push(("active", Str(next_val)))
          patch.push(("value", Str(next_val)))
          on
        }
        events.push(("toggle", [Str(arg)]))
        done(now_on.to_string())
      } else if tag == "Accordion" {
        let now_open = if bag.has("open_ids") {
          let (next_ids, on) = toggle_in_array(
            bag_str_array(bag, "open_ids"),
            arg,
          )
          patch.push(("open_ids", encode_str_array(next_ids)))
          if on {
            patch.push(("active", Str(arg)))
          } else if bag.str("active") == arg {
            patch.push(("active", Str("")))
          }
          on
        } else {
          let on = bag.str("active") != arg
          patch.push(("active", Str(if on { arg } else { "" })))
          on
        }
        events.push(("toggle", [Str(arg)]))
        done(now_open.to_string())
      } else if tag == "Chip" {
        let next = !bag.bool("selected")
        patch.push(("selected", Bool(next)))
        events.push(("change", [Bool(next)]))
        done(next.to_string())
      } else if tag == "TreeView" {
        let (now_expanded, p) = toggle_tree_row(bag, arg)
        patch.push(p)
        events.push(("toggle", [Str(arg)]))
        done(now_expanded.to_string())
      } else {
        let next = !bag.bool("open")
        patch.push(("open", Bool(next)))
        done(next.to_string())
      }
    "select" => {
      if tag == "Tabs" || tag == "NavTabs" {
        patch.push(("active", Str(arg)))
      } else {
        patch.push(("value", Str(arg)))
        patch.push(("selected", Str(arg)))
        patch.push(("selected_id", Str(arg)))
        patch.push(("open", Bool(false)))
      }
      done(arg)
    }
    "set_value" =>
      if tag == "Combobox" || tag == "CommandPalette" {
        patch.push(("query", Str(arg)))
        patch.push(("value", Str(arg)))
        events.push(("query", [Str(arg)]))
        done(arg)
      } else if tag == "Slider" {
        guard @spec.PropBag::of([("v", Str(arg))]).num_opt("v") is Some(raw_v) else {
          return Err(
            BadCommandArgs("slider set_value expects numeric arg, got: \{arg}"),
          )
        }
        let min_v = bag.num("min", default=0.0)
        let max_v = bag.num("max", default=100.0)
        let lo = if min_v <= max_v { min_v } else { max_v }
        let hi = if min_v <= max_v { max_v } else { min_v }
        let clamped = raw_v.max(lo).min(hi)
        patch.push(("value", Num(clamped)))
        patch.push(("num_value", Num(clamped)))
        events.push(("change", [Num(clamped)]))
        done(clamped.to_string())
      } else {
        patch.push(("value", Str(arg)))
        if tag == "Input" || tag == "TextArea" {
          events.push(("input", [Str(arg)]))
        }
        done(arg)
      }
    "refresh" if tag == "PullToRefresh" => {
      if !bag.bool("disabled") && !bag.bool("refreshing") {
        patch.push(("refreshing", Bool(true)))
        events.push(("refresh", []))
      }
      done("")
    }
    "add" | "remove" as op if tag == "TokenInput" => {
      let t = arg.trim().to_owned()
      guard t != "" else {
        return Err(BadCommandArgs("\{op} expects a non-empty token"))
      }
      if bag.bool("disabled") {
        return Err(CommandDenied("TokenInput is disabled"))
      }
      let cur = bag_str_array(bag, "tokens")
      let has = cur.contains(t)
      if op == "add" && !has {
        cur.push(t)
        patch.push(("tokens", encode_str_array(cur)))
        events.push(("add", [Str(t)]))
      } else if op == "remove" && has {
        let next = cur.filter(fn(x) { x != t })
        patch.push(("tokens", encode_str_array(next)))
        events.push(("remove", [Str(t)]))
      }
      done(t)
    }
    _ =>
      Err(
        UnsupportedCommand("unsupported component command \{action} on \{tag}"),
      )
  }
}

///|
let bag_setups : Ref[Int32] = Ref(0)

///|
let bag_renders : Ref[Int32] = Ref(0)

///|
/// Process-wide count of bag-entry instance setups (one per mounted
/// instance; P5 performance baseline).
pub fn bag_setup_count() -> Int32 {
  bag_setups.val
}

///|
/// Process-wide count of bag-entry renders (P5 performance baseline: a
/// props change re-renders only the affected instance).
pub fn bag_render_count() -> Int32 {
  bag_renders.val
}
