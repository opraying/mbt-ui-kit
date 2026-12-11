///|
/// Pilot content-slot component: `Dialog` (Component Authoring Spec §4
/// N11, gate ⑤). Presence-lite for P1: the panel renders only while open
/// (conditional render + `data-state` attrs) — no enter/exit animation
/// states. The `content` field is an erased `@Ui.ViewNode[@Ui.Dyn, NoEnv]`
/// subtree packed by the thin mount function via `pack_content` (per-call
/// `SlotKey[Msg]` + `@Ui.ViewNode::forget_env` from `opraying/ui@0.5.5`)
/// and bridged into the host's `Silent` tree by `content_slot`; content
/// messages reach the application through `HostMsg::Forward` and the
/// thin function's `content_on_emit` clawback (latest closure wins across
/// parent re-renders, per the 0.5.5 `on_emit` coordination update).

///|
/// Props of the `Dialog` pilot. `open` is the controlled signal; when
/// absent the internal signal (seeded closed) drives visibility.
/// `content` is the erased application subtree; `on_close` is the single
/// dismissal callback channel (§3.4), shared by backdrop clicks and
/// agent `close`.
pub(all) struct DialogProps {
  open : @Reactive.Signal[Bool]?
  content : @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]
  on_close : ((@spec.ActionSource) -> Unit)?
  testid : String
}

///|
/// The one static props key for `Dialog` (the codegen shape: a
/// module-level `pub let` per component).
pub let dialog_props_key : @Ui.SlotKey[DialogProps] = @Ui.SlotKey::new()

///|
/// `Dialog` props equality: `Signal` by physical identity, config by
/// `==`, callback and content excluded (the erased `ViewNode` only
/// supports physical comparison; the host re-renders on every parent
/// push regardless, and each push carries the freshly packed content).
fn dialog_props_eq(a : DialogProps, b : DialogProps) -> Bool {
  let open_eq = match (a.open, b.open) {
    (Some(x), Some(y)) => physical_equal(x, y)
    (None, None) => true
    _ => false
  }
  open_eq && a.testid == b.testid
}

///|
/// Current effective open value from the latest props.
fn dialog_current(
  props_of : () -> DialogProps,
  internal : @Reactive.Signal[Bool],
) -> Bool {
  let p = props_of()
  p.open.unwrap_or(internal).peek()
}

///|
/// Close through the single dismissal channel: updates the internal
/// signal only when uncontrolled, then invokes the latest `on_close`
/// with `source`. Returns whether the dialog was open. Backdrop clicks,
/// agent `close`, and programmatic closes all funnel here.
fn dialog_close(
  props_of : () -> DialogProps,
  internal : @Reactive.Signal[Bool],
  source : @spec.ActionSource,
) -> Bool {
  if !dialog_current(props_of, internal) {
    return false
  }
  let latest = props_of()
  match latest.open {
    Some(_) => ()
    None => ignore(internal.set(false))
  }
  match latest.on_close {
    Some(cb) => cb(source)
    None => ()
  }
  true
}

///|
/// `Dialog` setup: creates the uncontrolled internal signal once, then
/// renders backdrop+panel only while open. Content messages are never
/// produced here — they flow through `content_slot`'s `Silent` bridge.
fn dialog_setup(
  _env : KitEnv,
  props_of : () -> DialogProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, DialogProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal = @Reactive.Graph::default_graph().signal(false)
  registrar.register(
    AgentHooks::new(
      state=fn() {
        Map([("open", Json::boolean(dialog_current(props_of, internal)))])
      },
      invoke=fn(action, _payload, source) {
        match action {
          "open" => {
            match props_of().open {
              Some(_) => ()
              None => ignore(internal.set(true))
            }
            Ok(Json::boolean(dialog_current(props_of, internal)))
          }
          "close" => {
            ignore(dialog_close(props_of, internal, source))
            Ok(Json::boolean(dialog_current(props_of, internal)))
          }
          _ => InvalidAction("unsupported Dialog action: " + action)
        }
      },
    ),
  )
  fn(_h, env2, _props) {
    let p = props_of()
    let design = env2.design.get()
    let is_open = p.open.unwrap_or(internal).get()
    if !is_open {
      slot_el("ui:fragment", "dialog-root", "", state="closed").to_node()
    } else {
      let tid = if p.testid.is_empty() { None } else { Some(p.testid) }
      let panel_cls = @recipes.part_class(design, "dialog.panel")
      let backdrop_cls = @recipes.part_class(design, "dialog.backdrop")
      let panel = slot_el(
        "ui:vstack",
        "dialog-panel",
        panel_cls,
        role="dialog",
        state="open",
        testid?=tid,
      ).children([content_slot(p.content)])
      slot_el("ui:vstack", "dialog-backdrop", backdrop_cls, state="open")
      .on_ex("click", fn(_) {
        ignore(dialog_close(props_of, internal, @spec.ActionSource::User))
        None
      })
      .children([panel])
    }
  }
}

///|
/// The `Dialog` component definition (Styled impl only in P1).
pub fn dialog_def() -> ComponentDef[DialogProps] {
  define_component_with_key(
    @spec.dialog_spec(),
    dialog_setup,
    dialog_props_key,
    impls=[Styled],
    props_eq=dialog_props_eq,
  )
}

///|
/// Thin mount function for `Dialog` (the codegen shape, §4): packs the
/// application `content` subtree under a `SlotKey[Msg]`
/// (`pack_content` + `@Ui.ViewNode::forget_env`), mounts the registered
/// host entry, and claws content messages back with `content_on_emit`
/// under the same key. Reads the env from `kit_env_slot`.
///
/// `content_key`: the key content messages travel under. When omitted, a
/// fresh key is minted per call, which is enough for content made of plain
/// elements and statically-defined components (each parent render re-packs
/// the content and refreshes the clawback together). Pass a stable,
/// module-level key (one `pub let k : @Ui.SlotKey[AppMsg] = @Ui.SlotKey::new()`
/// per application `Msg` type is enough, and may be shared by every
/// content slot of that app) whenever the content contains components that
/// are created fresh on every render — e.g. `UiKitReactive`
/// `reactive_dyn` / `reactive_scoped` based widgets. Such instances are
/// retained across parent renders with their mount-time emit chain
/// (`opraying/ui` ≥ 0.5.8), which still packs with the key of the render
/// that mounted them; with a per-call key the refreshed clawback cannot
/// unpack those messages and they are dropped. A stable key keeps both
/// sides on the same key.
pub fn[PProps, Msg, R] dialog(
  h : @Ui.ViewCtx[PProps],
  content : @Ui.ViewNode[Msg, R],
  open? : @Reactive.Signal[Bool],
  on_close? : (@spec.ActionSource) -> Unit,
  testid~ : String = "",
  key? : String,
  content_key? : @Ui.SlotKey[Msg],
) -> @Ui.ViewNode[Msg, R] {
  let content_key : @Ui.SlotKey[Msg] = match content_key {
    Some(k) => k
    None => @Ui.SlotKey::new()
  }
  let props : DialogProps = {
    open,
    content: pack_content(content, content_key),
    on_close,
    testid,
  }
  let cannot_render = "Dialog cannot render"
  match h.read_shared(kit_env_slot) {
    Some(env_ref) =>
      match env_ref.env() {
        Some(env) =>
          match env.registry.get("Dialog") {
            Some(entry) =>
              mount_component(
                h,
                entry,
                dialog_props_key,
                props,
                key?,
                on_emit=content_on_emit(content_key),
              )
            None =>
              diagnostic_node(
                h,
                "UiKitAuthoring: Dialog not registered in KitEnv.registry; " +
                cannot_render,
              )
          }
        None =>
          diagnostic_node(
            h,
            "UiKitAuthoring: KitEnv provider present but empty; " +
            cannot_render,
          )
      }
    None =>
      diagnostic_node(
        h,
        "UiKitAuthoring: no KitEnv provided (bind kit_env_share at the " +
        "application root); " +
        cannot_render,
      )
  }
}
