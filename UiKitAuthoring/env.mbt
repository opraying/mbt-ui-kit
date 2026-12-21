///|
/// Component-authoring environment (Component Authoring Spec §3.8):
/// `KitEnv` (design/dark/window signals + binding policy + registry + agents)
/// delivered to descendants through the module-level `kit_env_slot`
/// `SharedSlot`, plus the `Silent` erased message type (§4 N13).
///
/// This package is a kernel package: zero `ui-host` / `ui-native` imports,
/// zero FFI (AGENTS.md invariant).

///|
/// Erased inner message type for kit-internal trees. There is deliberately
/// no public constructor: component authors cannot fabricate a `Silent`
/// value to fire `.on(event, msg)` handlers. Kit-owned nodes carry
/// `fwd=None`; the content-slot bridge (`content_slot`) carries `Some(dyn)`.
pub struct Silent {
  priv fwd : @Ui.Dyn?
}

///|
/// Registration validation failures. All authoring validation is reported
/// through `Result` at construction time (spec §4 error channel); rendering
/// never panics on a validated env.
#derive(Eq, Debug)
pub(all) enum RegisterError {
  DuplicateName(String)
  InvalidName(String)
  UnknownComponent(String)
  UnknownPartKey(String)
}

///|
/// The kit rendering environment (Component Authoring Spec v12 §0.8). Dynamic
/// parts are `Signal`s so a skin/dark change patches descendants without
/// remounting; `registry` and `agents` are structural. Styled components live
/// here; OS-native controls live in the separate `UiKitSystem` / `UiKit<Os>`
/// modules.
pub(all) struct KitEnv {
  skin : @Reactive.Signal[@skin.Skin]
  dark : @Reactive.Signal[Bool]
  window_active : @Reactive.Signal[Bool]
  registry : ComponentRegistry
  agents : @spec.AgentRegistry
}

///|
/// Build a `KitEnv` from plain values, allocating fresh unowned signals for
/// `skin` / `dark` / `window_active` (skin equality is by skin name, so
/// re-setting the same-named skin does not notify). These three signals are
/// the only theme source: there is no ambient/global theme (§3.7 v2).
pub fn KitEnv::new(
  skin : @skin.Skin,
  registry : ComponentRegistry,
  agents : @spec.AgentRegistry,
  dark~ : Bool = false,
  window_active~ : Bool = true,
) -> KitEnv {
  {
    skin: @Reactive.Signal::new_with(skin, same=fn(a, b) { a.name == b.name }),
    dark: @Reactive.Signal::new(dark),
    window_active: @Reactive.Signal::new(window_active),
    registry,
    agents,
  }
}

///|
/// The composed design system of the current skin (tracked read).
pub fn KitEnv::design(self : KitEnv) -> @tw.DesignSystemSpec {
  self.skin.get().design()
}

///|
/// The composed design system of the current skin (untracked read).
pub fn KitEnv::design_peek(self : KitEnv) -> @tw.DesignSystemSpec {
  self.skin.peek().design()
}

///|
/// The current skin's semantic palette for the current appearance
/// (tracked read of `skin` and `dark`).
pub fn KitEnv::palette(self : KitEnv) -> @skin.SemanticPalette {
  self.skin.get().palette_for(self.dark.get())
}

///|
/// Validate every registered slot's part key against this env's current
/// design system (§3.6): each `SlotSpec.part_key` must resolve to a
/// non-empty class list (the design's own parts map, falling back to the
/// Default base table exactly as rendering does). A misspelt key fails
/// here with `UnknownPartKey("<Component>.<slot>=<key>")` instead of
/// rendering silently unstyled. Pure check; reads the design untracked.
pub fn KitEnv::validate_parts(self : KitEnv) -> Result[Unit, RegisterError] {
  let design = self.design_peek()
  for entry in self.registry.entries() {
    for slot in entry.spec.slots {
      if !slot.unstyled && @skin.part_class(design, slot.part_key).is_empty() {
        return Err(
          UnknownPartKey(
            entry.spec.js_name + "." + slot.name + "=" + slot.part_key,
          ),
        )
      }
    }
  }
  Ok(())
}

///|
/// Root-env construction check (§3.6/§4): validates every slot part key.
pub fn KitEnv::validate(self : KitEnv) -> Result[Unit, RegisterError] {
  self.validate_parts()
}

///|
/// Upward message type of `kit_env_slot`. The kit env is read-only for
/// descendants in P1; the variant exists so the slot type is concrete.
#derive(Eq, Debug)
pub(all) enum KitInMsg {
  Noop
}

///|
/// Physical-identity wrapper around the (possibly absent) `KitEnv` stored in
/// an application model. Custom `Eq` (physical equality of the shared cell)
/// and `Show` keep `#derive(Eq, Show)` and model codecs working on models
/// that embed the env (§3.8, v7 review).
pub struct KitEnvRef {
  priv inner : Ref[KitEnv?]
}

///|
/// Wrap `env` in a shareable reference cell.
pub fn KitEnvRef::new(env : KitEnv) -> KitEnvRef {
  { inner: Ref(Some(env)), }
}

///|
/// An empty env reference (no provider value).
pub fn KitEnvRef::empty() -> KitEnvRef {
  { inner: Ref(None), }
}

///|
/// The currently wrapped env, if any.
pub fn KitEnvRef::env(self : KitEnvRef) -> KitEnv? {
  self.inner.val
}

///|
/// Replace the wrapped env in place (same `KitEnvRef` identity).
///
/// **Must be called before mount.** After mount, mutating the wrapped env
/// is invisible to descendants: the slot's `same=physical_equal` prunes
/// propagation because the `KitEnvRef` identity did not change. To change
/// the env of a mounted tree, derive a new env instead (e.g. store a new
/// `KitEnvRef` in the provider's model via `update`).
pub fn KitEnvRef::set_env_before_mount(self : KitEnvRef, env : KitEnv?) -> Unit {
  self.inner.val = env
}

///|
pub impl Eq for KitEnvRef with fn equal(self : KitEnvRef, other : KitEnvRef) -> Bool {
  physical_equal(self.inner, other.inner)
}

///|
pub impl Show for KitEnvRef with fn output(self : KitEnvRef, logger) {
  match self.inner.val {
    Some(_) => logger.write_string("KitEnvRef(Some)")
    None => logger.write_string("KitEnvRef(None)")
  }
}

///|
/// The one global kit-env slot. This MUST stay a module-level `pub let`:
/// `SharedSlot::make_with` allocates a fresh id per call, so a factory
/// function would give provider and readers different ids (§3.8).
pub let kit_env_slot : @Ui.SharedSlot[KitEnvRef?, KitInMsg] = @Ui.SharedSlot::make_with(
  "ui-kit/env",
  default=None,
  same=physical_equal,
)

///|
/// Bind `kit_env_slot` to a component's `Model` projection (§3.8). Attach
/// the result via `shares=[kit_env_share(...)]` on the application root
/// component (and on any subtree that overrides the env).
///
/// `project` must return a value already stored in the model (never build a
/// fresh `KitEnv` per call): the slot's `same=physical_equal` prunes
/// unchanged values, but a fresh wrapper per update would bump
/// `shared_rev` and invalidate the whole tree's render cache.
pub fn[Model, Msg] kit_env_share(
  project : (Model) -> KitEnvRef?,
) -> @Ui.SharedBinding[Model, Msg] {
  kit_env_slot.bind(project~)
}

///|
/// Bridge an erased content subtree into a kit-internal (`Silent`) tree:
/// every message the content emits is carried as `Silent { fwd: Some(dyn) }`
/// so the static host's view can re-emit it as `HostMsg::Forward` (§4 N13).
pub fn content_slot(
  content : @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv],
) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
  content.map(fn(d) { { fwd: Some(d), } })
}

///|
/// Pointer-shaped box for one application content message whose type has
/// been erased by `pack_content`'s default carrier.
priv struct ContentMsgBox[M] {
  msg : M
}

///|
/// Re-type a `ContentMsgBox` (unchecked). Only `content_on_emit` calls
/// this, under the invariant documented on `pack_content`. A checked
/// per-`Msg` key is not available: MoonBit has no runtime type identity, so
/// it would need a trait bound on every application `Msg` type. The
/// invariant is pinned by `content_carrier_test.mbt` instead.
fn[A, B] content_box_retype(box : ContentMsgBox[A]) -> ContentMsgBox[B] = "%identity"

///|
/// The process-wide default content key. One key for every application
/// `Msg` type: the box is re-typed on the way out (see `pack_content`).
let content_carrier : @Ui.SlotKey[ContentMsgBox[Unit]] = @Ui.SlotKey::new()

///|
/// Pack an application content subtree for a content slot: map its messages
/// into `@Ui.Dyn`, then erase the phantom `R` via
/// `@Ui.ViewNode::forget_env` (unsafe by intent — only this erasure layer
/// may call it). Pair with `content_on_emit` in the same thin function.
/// Correctness across parent re-renders relies on `opraying/ui` refreshing
/// a mounted child's `on_emit` during reconciliation (latest closure wins).
///
/// Default (no `key`): messages travel under one process-wide carrier
/// key, so content mounted in an earlier render still decodes after any
/// number of parent re-renders. This matters for components created fresh
/// on every render (`UiKitReactive` `reactive_dyn` / `reactive_scoped`,
/// app-defined per-render components): reconciliation retains the first
/// instance with its mount-time emit chain, so the packer that runs is the
/// one from the render that mounted it. A fresh per-call `SlotKey` would
/// make the latest clawback reject those messages; the carrier does not.
///
/// Invariant (why the carrier is safe): a packed message only ever reaches
/// the clawback of the container that packed it, and a container mounted
/// at one position is always called with one `Msg` type. Do not mount
/// two containers whose content has different `Msg` types at the same
/// position under the same key across renders (switch by `key` instead).
///
/// Escape hatch: pass the same explicit `key` to `pack_content` and
/// `content_on_emit` to get a typed, checked channel instead of the
/// carrier (custom hosts only; the facade never needs it).
pub fn[Msg, R] pack_content(
  content : @Ui.ViewNode[Msg, R],
  key? : @Ui.SlotKey[Msg],
) -> @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv] {
  let erased = @Ui.ViewNode::forget_env(content)
  match key {
    Some(k) => erased.map(fn(m) { k.pack(m) })
    None =>
      erased.map(fn(m) { content_carrier.pack(content_box_retype({ msg: m, })) })
  }
}

///|
/// Build the `on_emit` clawback for content packed with `pack_content`:
/// unpacks the erased host event back into the application's `Msg`.
/// Pass the same `key` as `pack_content` (omit both for the default).
pub fn[Msg] content_on_emit(key? : @Ui.SlotKey[Msg]) -> (@Ui.Dyn) -> Msg? {
  match key {
    Some(k) => fn(dyn_msg) { k.unpack(dyn_msg) }
    None =>
      fn(dyn_msg) {
        match content_carrier.unpack(dyn_msg) {
          Some(box) => {
            let typed : ContentMsgBox[Msg] = content_box_retype(box)
            Some(typed.msg)
          }
          None => None
        }
      }
  }
}
