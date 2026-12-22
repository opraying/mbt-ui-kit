///|
/// Stateful controlled-input entries (P6a batch 1): `SegmentedControl`
/// and `StepperControl`, migrated from `UiKitReactive` as typed registry
/// entries. Both follow the `Switch` pilot shape (§3.2): the value is a
/// caller-owned `Signal` prop, changes (user and agent) go through one
/// `apply` funnel that sets the signal and fires the single `on_change`
/// channel with its `ActionSource`, and renders re-read the latest props
/// through `props_of()` instead of render-captured copies. Visual
/// output (tags, part keys, classes, identity attrs) mirrors the
/// `UiKitReactive` originals; the difference is that classes now resolve
/// against the bound `KitEnv` design instead of the Default fallback.

///|
/// Identity used for an entry root: explicit `testid` wins, otherwise
/// the legacy `id` doubles as the testid (the `UiKitReactive`
/// `comp_with_identity` fallback the originals relied on).
fn eff_testid(id : String, testid : String) -> String {
  if !testid.is_empty() {
    testid
  } else {
    id
  }
}

///|
fn slot_testid(id : String, testid : String) -> String? {
  let eff = eff_testid(id, testid)
  if eff.is_empty() {
    None
  } else {
    Some(eff)
  }
}

///|
/// Stamp `id` (+ derived testid) on a plain builder, mirroring
/// `comp_with_identity(builder, id, None, None)`.
fn[Msg, R] with_identity(
  builder : @Ui.ViewBuilder[Msg, R],
  id : String,
) -> @Ui.ViewBuilder[Msg, R] {
  if id.is_empty() {
    builder
  } else {
    builder.attr("id", id).attr("data-testid", id).prop_str("testid", id)
  }
}

///|
fn[Msg, R] text_el(
  content : String,
  class~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make("ui:label").prop_str("text", content)
  if !class.is_empty() {
    b = b.prop_str("class", class)
  }
  b.text_child(content)
}

///|
fn[Msg, R] dyn_text_el(
  compute : () -> String,
  class~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make("ui:label").dyn_attr(
    "ui_prop:text", compute,
  )
  if !class.is_empty() {
    b = b.prop_str("class", class)
  }
  b.dyn_text_child(compute)
}

///|
/// `SegmentedControl` props. `selected` is the caller-owned value
/// signal (the store, as in the `UiKitReactive` original);
/// `on_change` is the single change channel.
pub(all) struct SegmentedControlProps {
  segments : Array[@spec.Item]
  icons_only : Bool
  selected : @Ui.Bind[String]?
  initial : String
  on_change : ((String, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let segmented_control_props_key : @Ui.SlotKey[SegmentedControlProps] = @Ui.SlotKey::new()

///|
fn segmented_control_props_eq(
  a : SegmentedControlProps,
  b : SegmentedControlProps,
) -> Bool {
  a.segments == b.segments &&
  a.icons_only == b.icons_only &&
  same_bind(a.selected, b.selected) &&
  a.initial == b.initial &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
/// The single change funnel: set the bound state, then fire the
/// latest `on_change`.
fn segmented_apply(
  props_of : () -> SegmentedControlProps,
  internal : @Reactive.Signal[String],
  key : String,
  source : @spec.ActionSource,
  fire_same~ : Bool,
) -> String {
  let p = props_of()
  let state = bound(p.selected, internal)
  let cur = state.peek()
  if cur == key && !fire_same {
    return cur
  }
  state.set(key)
  match p.on_change {
    Some(cb) => cb(key, source)
    None => ()
  }
  key
}

///|
fn segmented_agent_hooks(
  props_of : () -> SegmentedControlProps,
  internal : @Reactive.Signal[String],
) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      Map([
        ("selected", Json::string(bound(p.selected, internal).peek())),
        (
          "segments",
          Json::array(
            p.segments.map(fn(pair) {
              Json::array([Json::string(pair.id), Json::string(pair.label)])
            }),
          ),
        ),
      ])
    },
    invoke=fn(action, payload, source) {
      match action {
        "select" => {
          let target : String? = match payload {
            String(s) => Some(s)
            _ => None
          }
          match target {
            Some(key) => {
              let known = props_of().segments.any(fn(pair) {
                pair.id == key && !pair.disabled
              })
              if !known {
                InvalidAction("unknown segment for SegmentedControl: " + key)
              } else {
                let now = segmented_apply(
                  props_of,
                  internal,
                  key,
                  source,
                  fire_same=false,
                )
                Ok(Json::string(now))
              }
            }
            None =>
              InvalidAction(
                "select expects a string payload for SegmentedControl",
              )
          }
        }
        _ => InvalidAction("unsupported SegmentedControl action: " + action)
      }
    },
  )
}

///|
fn segmented_control_setup(
  _env : KitEnv,
  props_of : () -> SegmentedControlProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, SegmentedControlProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal = @Reactive.Graph::default_graph().signal(props_of().initial)
  registrar.register(segmented_agent_hooks(props_of, internal))
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let cur = bound(p.selected, internal).get()
    let nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for seg in p.segments {
      let (key, label) = (seg.id, seg.label)
      let on = cur == key
      let lbl_cls = if on {
        @skin.part_class(
          design,
          "segment.label",
          extra="font-bold text-primary-foreground",
        )
      } else {
        @skin.part_class(design, "segment.label", extra="text-foreground")
      }
      let btn_cls = if on {
        @skin.part_class(
          design,
          "segment.root",
          extra="bg-primary hover:bg-primary selected:bg-primary shadow-sm",
        )
      } else {
        @skin.part_class(
          design,
          "segment.root",
          extra=if seg.disabled {
            "opacity-50 hover:bg-transparent"
          } else {
            ""
          },
        )
      }
      let lbl = slot_el("ui:label", "segment-label", lbl_cls)
        .prop_str("text", label)
        .text_child(label)
      let btn = slot_el(
          "ui:row_button",
          "segment-root",
          btn_cls,
          role="tab",
          state=if on { "selected" } else { "idle" },
          disabled=seg.disabled,
          testid="\{p.id}-\{key}",
        )
        .attr("aria-selected", if on { "true" } else { "false" })
        .on_ex("click", fn(_) {
          if seg.disabled {
            return None
          }
          ignore(
            segmented_apply(
              props_of,
              internal,
              key,
              @spec.ActionSource::User,
              fire_same=true,
            ),
          )
          None
        })
      nodes.push(
        with_item_name(btn, label, icons_only=p.icons_only).children(
          item_face(seg.icon, lbl, ink=lbl_cls, icons_only=p.icons_only),
        ),
      )
    }
    slot_el(
      "ui:hstack",
      "segment-track",
      @skin.part_class(design, "segment.track", extra="w-fit"),
      role="tablist",
      testid?=slot_testid(p.id, p.testid),
    ).children(nodes)
  }
}

///|
/// The `SegmentedControl` component definition (Styled).
pub fn segmented_control_def() -> ComponentDef[SegmentedControlProps] {
  define_component_with_key(
    @spec.segmented_control_spec(),
    segmented_control_setup,
    segmented_control_props_key,
    props_eq=segmented_control_props_eq,
    cache_view=true,
  )
}

///|
/// One of a few choices, side by side. With `icons_only` the icons of the
/// segments show, and their labels are only read aloud.
pub fn[Msg, R] segmented_control(
  segments~ : Array[@spec.Item] = [],
  selected? : @Ui.Bind[String],
  initial~ : String = "",
  on_change? : (String) -> Unit,
  icons_only~ : Bool = false,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-segmented" } else { testid }
  let props : SegmentedControlProps = {
    segments: segments.filter(fn(it) { !it.separator }),
    icons_only,
    selected,
    initial,
    on_change: match on_change {
      Some(cb) => Some(fn(v, _src) { cb(v) })
      None => None
    },
    id,
    testid,
  }
  mount_registered("SegmentedControl", segmented_control_props_key, props, key?)
}

///|
/// A step button with nowhere to go.
fn at_limit(at_end : Bool) -> String {
  if at_end {
    "opacity-40 hover:bg-card"
  } else {
    ""
  }
}

///|
/// `StepperControl` props: caller-owned `value` signal plus static
/// `[min, max]`/`step` configuration and an optional leading label.
pub(all) struct StepperControlProps {
  value : @Ui.Bind[Int32]?
  initial : Int32
  min : Int32
  max : Int32
  step : Int32
  label : String
  on_change : ((Int32, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let stepper_control_props_key : @Ui.SlotKey[StepperControlProps] = @Ui.SlotKey::new()

///|
fn stepper_control_props_eq(
  a : StepperControlProps,
  b : StepperControlProps,
) -> Bool {
  same_bind(a.value, b.value) &&
  a.initial == b.initial &&
  a.min == b.min &&
  a.max == b.max &&
  a.step == b.step &&
  a.label == b.label &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
/// Clamp and apply through the single change funnel; returns the
/// clamped value now held.
fn stepper_apply(
  props_of : () -> StepperControlProps,
  internal : @Reactive.Signal[Int32],
  raw : Int32,
  source : @spec.ActionSource,
  fire_same~ : Bool,
) -> Int32 {
  let p = props_of()
  let state = bound(p.value, internal)
  let clamped = raw.max(p.min).min(p.max)
  if clamped == state.peek() && !fire_same {
    return clamped
  }
  state.set(clamped)
  match p.on_change {
    Some(cb) => cb(clamped, source)
    None => ()
  }
  clamped
}

///|
fn stepper_agent_hooks(
  props_of : () -> StepperControlProps,
  internal : @Reactive.Signal[Int32],
) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      Map([
        ("value", Json::number(bound(p.value, internal).peek().to_double())),
        ("min", Json::number(p.min.to_double())),
        ("max", Json::number(p.max.to_double())),
        ("step", Json::number(p.step.to_double())),
      ])
    },
    invoke=fn(action, payload, source) {
      match action {
        "increment" => {
          let p = props_of()
          let now = stepper_apply(
            props_of,
            internal,
            bound(p.value, internal).peek() + p.step,
            source,
            fire_same=true,
          )
          Ok(Json::number(now.to_double()))
        }
        "decrement" => {
          let p = props_of()
          let now = stepper_apply(
            props_of,
            internal,
            bound(p.value, internal).peek() - p.step,
            source,
            fire_same=true,
          )
          Ok(Json::number(now.to_double()))
        }
        "set_value" => {
          let target : Int32? = match payload {
            Number(n, ..) => Some(n.to_int())
            _ => None
          }
          match target {
            Some(v) => {
              let now = stepper_apply(
                props_of,
                internal,
                v,
                source,
                fire_same=false,
              )
              Ok(Json::number(now.to_double()))
            }
            None =>
              InvalidAction(
                "set_value expects a number payload for StepperControl",
              )
          }
        }
        _ => InvalidAction("unsupported StepperControl action: " + action)
      }
    },
  )
}

///|
fn stepper_control_setup(
  _env : KitEnv,
  props_of : () -> StepperControlProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, StepperControlProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal = @Reactive.Graph::default_graph().signal(props_of().initial)
  registrar.register(stepper_agent_hooks(props_of, internal))
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let now = bound(p.value, internal).get()
    // The same box as `NumberInput`. At an end the button only fades: it may
    // hold the focus.
    let btn_cls = fn(at_end : Bool) {
      @skin.part_class(
        design,
        "stepper.button",
        extra="w-[30px] h-full bg-card \{at_limit(at_end)}",
      )
    }
    let dec = slot_el(
        "ui:row_button",
        "stepper-button",
        btn_cls(now <= p.min),
        role="button",
        testid="\{p.id}-dec",
      )
      .attr("aria-label", "Decrement")
      .on_ex("click", fn(_) {
        let cur = props_of()
        ignore(
          stepper_apply(
            props_of,
            internal,
            bound(cur.value, internal).peek() - cur.step,
            @spec.ActionSource::User,
            fire_same=true,
          ),
        )
        None
      })
      .children([glyph_view(Minus, color=env.palette().label, size=12)])
    let inc = slot_el(
        "ui:row_button",
        "stepper-button",
        btn_cls(now >= p.max),
        role="button",
        testid="\{p.id}-inc",
      )
      .attr("aria-label", "Increment")
      .on_ex("click", fn(_) {
        let cur = props_of()
        ignore(
          stepper_apply(
            props_of,
            internal,
            bound(cur.value, internal).peek() + cur.step,
            @spec.ActionSource::User,
            fire_same=true,
          ),
        )
        None
      })
      .children([glyph_view(Plus, color=env.palette().label, size=12)])
    let control = slot_el(
      "ui:hstack",
      "stepper-control",
      @skin.part_class(
        design,
        "stepper.control",
        extra="items-center w-fit h-9 shadow-(--shadow-raised)",
      ),
      role="spinbutton",
    ).children([
      dec,
      comp_col(class="w-[1px] h-full bg-border"),
      slot_el(
        "ui:vstack",
        "stepper-value-box",
        @skin.part_class(
          design,
          "stepper.valueBox",
          extra="min-w-[44px] h-full shrink-0 border-x-0 bg-transparent",
        ),
      ).children([
        slot_el(
          "ui:label",
          "stepper-value-text",
          @skin.part_class(
            design,
            "stepper.valueText",
            extra="text-sm font-sans font-medium tabular-nums",
          ),
        )
        .dyn_attr("ui_prop:text", fn() {
          "\{bound(props_of().value, internal).get()}"
        })
        .dyn_text_child(fn() { "\{bound(props_of().value, internal).get()}" }),
      ]),
      comp_col(class="w-[1px] h-full bg-border"),
      inc,
    ])
    if p.label == "" {
      slot_el(
        "ui:hstack",
        "stepper-root",
        "items-center w-fit",
        testid?=slot_testid(p.id, p.testid),
      ).children([control])
    } else {
      slot_el(
        "ui:hstack",
        "stepper-root",
        "items-center gap-3 w-fit",
        testid?=slot_testid(p.id, p.testid),
      ).children([
        text_el(p.label, class="text-[12px] font-semibold text-foreground"),
        control,
      ])
    }
  }
}

///|
/// `StepperControl` setup (System): the value as plain text beside the native

///|
/// The `StepperControl` component definition (Styled).
pub fn stepper_control_def() -> ComponentDef[StepperControlProps] {
  define_component_with_key(
    @spec.stepper_control_spec(),
    stepper_control_setup,
    stepper_control_props_key,
    props_eq=stepper_control_props_eq,
    cache_view=true,
  )
}

///|
/// Thin mount function for `StepperControl` (the codegen shape, §4).
pub fn[Msg, R] stepper_control(
  value? : @Ui.Bind[Int32],
  initial~ : Int32 = 0,
  min~ : Int32 = 0,
  max~ : Int32 = 100,
  step~ : Int32 = 1,
  label~ : String = "",
  on_change? : (Int32) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-stepper" } else { testid }
  let props : StepperControlProps = {
    value,
    initial,
    min,
    max,
    step,
    label,
    on_change: match on_change {
      Some(cb) => Some(fn(v, _src) { cb(v) })
      None => None
    },
    id,
    testid,
  }
  mount_registered("StepperControl", stepper_control_props_key, props, key?)
}
