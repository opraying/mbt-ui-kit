///|
/// Pilot content-slot component: `Dialog` (Component Authoring Spec §4
/// N11, gate ⑤; P2 pilot). Visibility runs through `UiKitBehaviors`
/// `PresenceState` (`Closed -> Starting -> Open -> Ending -> Closed`): with
/// `animated=true` the panel mounts with `data-starting`, stays mounted with
/// `data-ending` while closing, and `transitionend` / `animationend` on the
/// panel advance the phase; with `animated=false` (default) both edges are
/// immediate. The `content` field is an erased `@Ui.ViewNode[@Ui.Dyn, NoEnv]`
/// subtree packed by the thin mount function via `pack_content` (default
/// carrier key + `@Ui.ViewNode::forget_env`) and bridged into the host's `Silent` tree by `content_slot`; content
/// messages reach the application through `HostMsg::Forward` and the
/// thin function's `content_on_emit` clawback (latest closure wins across
/// parent re-renders, per the 0.5.5 `on_emit` coordination update).
/// A non-empty `title` adds a header row (title + `Close` button); Escape
/// on the panel dismisses through the same channel as backdrop clicks.

///|
/// Props of the `Dialog` pilot. `open` binds visibility (a caller signal
/// or a model snapshot + setter); when absent the internal signal, seeded
/// from `initial`, drives visibility.
/// `content` is the erased application subtree; `on_close` is the single
/// dismissal callback channel (§3.4), shared by backdrop clicks and
/// agent `close`.
pub(all) struct DialogProps {
  open : @Ui.Bind[Bool]?
  initial : Bool
  content : @Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]
  on_close : ((@spec.ActionSource) -> Unit)?
  on_submit : ((@spec.ActionSource) -> Unit)?
  testid : String
  animated : Bool
  title : String
}

///|
/// The one static props key for `Dialog` (the codegen shape: a
/// module-level `pub let` per component).
pub let dialog_props_key : @Ui.SlotKey[DialogProps] = @Ui.SlotKey::new()

///|
/// `Dialog` props equality: the bind by `Bind::same`, config by
/// `==`, callback and content excluded (the erased `ViewNode` only
/// supports physical comparison; the host re-renders on every parent
/// push regardless, and each push carries the freshly packed content).
fn dialog_props_eq(a : DialogProps, b : DialogProps) -> Bool {
  same_bind(a.open, b.open) &&
  a.initial == b.initial &&
  a.testid == b.testid &&
  a.animated == b.animated &&
  a.title == b.title
}

///|
/// Current effective open value from the latest props.
fn dialog_current(
  props_of : () -> DialogProps,
  internal : @Reactive.Signal[Bool],
) -> Bool {
  bound(props_of().open, internal).peek()
}

///|
/// Close through the single dismissal channel: writes `false` through the
/// bind (or the internal signal when unbound), then invokes the latest
/// `on_close`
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
  bound(latest.open, internal).set(false)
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
  let graph = @Reactive.Graph::default_graph()
  let internal = graph.signal(props_of().initial)
  let presence = @behaviors.PresenceState::new(
    initial_open=dialog_current(props_of, internal),
  )
  // Bumped by transition/animation end events; read in render so a phase
  // advance re-renders. Presence itself is synced in render (idempotent for
  // a given `open`, so the effect's tracking pass is harmless).
  let phase_rev = graph.signal(0)
  let advance = fn() {
    if presence.is_starting() {
      ignore(presence.on_enter_frame())
      ignore(phase_rev.set(phase_rev.peek() + 1))
    } else if presence.is_ending() {
      ignore(presence.on_exit_complete())
      ignore(phase_rev.set(phase_rev.peek() + 1))
    }
  }
  registrar.register(
    AgentHooks::new(
      state=fn() {
        Map([
          ("open", Json::boolean(dialog_current(props_of, internal))),
          ("phase", Json::string(presence_phase_name(presence.phase()))),
        ])
      },
      invoke=fn(action, _payload, source) {
        match action {
          "open" => {
            bound(props_of().open, internal).set(true)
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
    let design = env2.design()
    let is_open = bound(p.open, internal).get()
    ignore(phase_rev.get())
    ignore(
      presence.sync(
        open=is_open,
        reduce_motion=!p.animated,
        has_exit_transition=p.animated,
      ),
    )
    if !presence.is_mounted() {
      // A key of its own: patched in place, the backdrop would never be
      // removed and so never animate out.
      slot_el(
        "ui:fragment",
        "dialog-root",
        "hidden",
        state="closed",
        key="closed",
      ).to_node()
    } else {
      let state = presence.data_state()
      let tid = if p.testid.is_empty() { None } else { Some(p.testid) }
      let panel_cls = @skin.part_class(design, "dialog.panel")
      let backdrop_cls = @skin.part_class(
        design,
        "dialog.backdrop",
        extra=dialog_backdrop_layout,
      )
      let mut panel_b = slot_el(
        "ui:vstack",
        "dialog-panel",
        panel_cls,
        role="dialog",
        state~,
        testid?=tid,
      )
      if presence.is_starting() {
        panel_b = panel_b.attr("data-starting", "")
      }
      if presence.is_ending() {
        panel_b = panel_b.attr("data-ending", "")
      }
      if p.animated {
        panel_b = panel_b
          .on_ex("transitionend", fn(_) {
            advance()
            None
          })
          .on_ex("animationend", fn(_) {
            advance()
            None
          })
      }
      panel_b = panel_b
        .on_ex("keydown", fn(ev) {
          match ev.key() {
            "Escape" =>
              ignore(dialog_close(props_of, internal, @spec.ActionSource::User))
            // From a text field, or with nothing focused. A focused button
            // presses itself.
            "Enter" if !ev.is_composing() &&
              props_of().on_submit is Some(submit) =>
              submit(@spec.ActionSource::User)
            _ => ()
          }
          None
        })
        // A click inside the panel must not reach the backdrop's dismiss.
        .on_ex("click", fn(ev) {
          ev.stop_propagation()
          None
        })
      let body : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      if !p.title.is_empty() {
        body.push(
          dialog_header(design, p.title, tid, fn() {
            ignore(dialog_close(props_of, internal, @spec.ActionSource::User))
          }),
        )
      }
      body.push(content_slot(p.content))
      let panel = panel_b.children(body)
      slot_el("ui:vstack", "dialog-backdrop", backdrop_cls, state~, key="open")
      .on_ex("click", fn(_) {
        ignore(dialog_close(props_of, internal, @spec.ActionSource::User))
        None
      })
      .children([panel])
    }
  }
}

///|
/// Window-level layer of a `Dialog` / `CommandPalette` backdrop: `fixed`
/// hoists it into the host's top layer so it covers the window, not just the
/// enclosing card. Structural, so it stays here rather than in the
/// `dialog.backdrop` part (the part carries only the dim): the tailwind
/// default design already defines `dialog.backdrop` and `part_class`
/// prefers the design's value, so a layout kept in the SkinCore table would
/// be lost on designs that are not composed through a `Skin`.
let dialog_backdrop_layout : String = "fixed inset-0 z-50 w-full h-full items-center justify-center p-6 starting:opacity-0 transition-opacity duration-150"

///|
/// Title row of a titled `Dialog`: the title plus a ghost `Close` button
/// (testid `<testid>-close`) that funnels into the dismissal channel.
fn dialog_header(
  design : @tw.DesignSystemSpec,
  title : String,
  testid : String?,
  close : () -> Unit,
) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
  let close_tid = testid.map(fn(t) { t + "-close" })
  let close_btn = slot_el(
      "ui:row_button",
      "dialog-close",
      @skin.part_class(design, "button.root.ghost.sm"),
      role="button",
      testid?=close_tid,
    )
    .on_ex("keydown", fn(ev) {
      if ev.key() == "Enter" {
        ev.stop_propagation()
      }
      None
    })
    .on_ex("click", fn(_) {
      close()
      None
    })
    .children([
      slot_el(
        "ui:label",
        "dialog-close-label",
        @skin.part_class(design, "button.label.ghost.sm"),
      )
      .prop_str("text", "Close")
      .text_child("Close"),
    ])
  comp_row(class="w-full items-center justify-between gap-4", children=[
    text_el(title, class=@skin.part_class(design, "card.title")),
    close_btn,
  ])
}

///|
/// Wire name of a Presence phase (agent snapshot `phase` state).
fn presence_phase_name(p : @behaviors.PresencePhase) -> String {
  match p {
    Closed => "closed"
    Starting => "starting"
    Open => "open"
    Ending => "ending"
  }
}

///|
/// The `Dialog` component definition (Styled impl only; the coverage
/// matrix records System as missing, so a System binding is a
/// construction-time `MissingImpl`).
pub fn dialog_def() -> ComponentDef[DialogProps] {
  define_component_with_key(
    @spec.dialog_spec(),
    dialog_setup,
    dialog_props_key,
    props_eq=dialog_props_eq,
  )
}

///|
/// Thin mount function for `Dialog` (the codegen shape, §4): packs the
/// application `content` subtree (`pack_content`), mounts the registered
/// host entry, and claws content messages back with `content_on_emit`.
/// Reads the env from `kit_env_slot`. Content messages need no key, even
/// from per-render components (`reactive_dyn` / `reactive_scoped`); see
/// `pack_content`.
///
/// `open`: `@Ui.Bind::signal(sig)` or `@Ui.Bind::of(value, set)` binds
/// visibility (every dismissal writes `false` through it, then calls
/// `on_close`); unbound, the dialog keeps its own state from `initial`.
///
/// `on_submit` is the default action, the one Return stands for: give it what
/// the primary button does. It does not close the dialog, so it can refuse.
pub fn[Msg, R] dialog(
  content : @Ui.ViewNode[Msg, R],
  open? : @Ui.Bind[Bool],
  initial~ : Bool = false,
  title~ : String = "",
  on_close? : (@spec.ActionSource) -> Unit,
  on_submit? : (@spec.ActionSource) -> Unit,
  testid~ : String = "",
  animated~ : Bool = false,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let props : DialogProps = {
    open,
    initial,
    content: pack_content(content),
    on_close,
    on_submit,
    testid,
    animated,
    title,
  }
  mount_registered(
    "Dialog",
    dialog_props_key,
    props,
    key?,
    on_emit=content_on_emit(),
  )
}
