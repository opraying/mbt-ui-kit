///|
/// Color/emoji entries (P6a batch 2, continued): `ColorPicker` and
/// `EmojiPicker`, migrated from `UiKitReactive` as typed registry
/// entries. Both keep the originals' structure and firing semantics:
/// the color entry keeps a colour model beside the caller's value
/// (a grey has no hue of its own; the model remembers the last one), and the emoji entry owns
/// category/query/recent state in setup while the selection signal
/// stays caller-owned when provided.

///|
/// `ColorPicker` props.
pub(all) struct ColorPickerProps {
  value : @Ui.Bind[UInt32]?
  initial : UInt32
  swatches : Array[UInt32]
  on_change : ((UInt32, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let color_picker_props_key : @Ui.SlotKey[ColorPickerProps] = @Ui.SlotKey::new()

///|
fn color_picker_props_eq(a : ColorPickerProps, b : ColorPickerProps) -> Bool {
  same_bind(a.value, b.value) &&
  a.initial == b.initial &&
  a.swatches == b.swatches &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn color_set(
  props_of : () -> ColorPickerProps,
  internal : @Reactive.Signal[UInt32],
  model_ref : Ref[@behaviors.ColorModel],
  rev : @Reactive.Signal[Int32],
  next : @behaviors.ColorModel,
  source : @spec.ActionSource,
) -> UInt32 {
  let u = next.rgb.to_u32()
  let p = props_of()
  let state = bound(p.value, internal)
  let changed = state.peek() != u
  model_ref.val = next
  // The hue of a grey changes nothing but the picker itself.
  ignore(rev.set(rev.peek() + 1))
  state.set(u)
  if changed {
    match p.on_change {
      Some(cb) => cb(u, source)
      None => ()
    }
  }
  u
}

///|
/// `#rgb` or `#rrggbb`, with or without the `#`.
fn parse_hex_color(raw : String) -> UInt32? {
  let digits : Array[UInt32] = []
  for c in raw.trim() {
    match c {
      '#' if digits.is_empty() => ()
      '0'..<='9' => digits.push(c.to_uint() - '0'.to_uint())
      'a'..<='f' => digits.push(c.to_uint() - 'a'.to_uint() + 10U)
      'A'..<='F' => digits.push(c.to_uint() - 'A'.to_uint() + 10U)
      _ => return None
    }
  }
  match digits {
    [r, g, b] => Some(((r * 17U) << 16) | ((g * 17U) << 8) | (b * 17U))
    [_, _, _, _, _, _] => Some(digits.fold(init=0U, fn(n, d) { (n << 4) | d }))
    _ => None
  }
}

///|
fn color_agent_hooks(
  props_of : () -> ColorPickerProps,
  internal : @Reactive.Signal[UInt32],
  model_ref : Ref[@behaviors.ColorModel],
  rev : @Reactive.Signal[Int32],
) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      let cur = bound(p.value, internal).peek()
      Map([
        ("value", Json::number(cur.to_double())),
        ("hex", Json::string(hex6(cur))),
      ])
    },
    invoke=fn(action, payload, source) {
      match action {
        "set_value" => {
          let target : UInt32? = match payload {
            Number(n, ..) => Some(n.to_int().reinterpret_as_uint() & 0xFFFFFFU)
            _ => None
          }
          match target {
            Some(u) => {
              let now = color_set(
                props_of,
                internal,
                model_ref,
                rev,
                model_ref.val.follow_rgb(@behaviors.Rgb::from_u32(u)),
                source,
              )
              Ok(Json::number(now.to_double()))
            }
            None =>
              InvalidAction(
                "set_value expects a number payload for ColorPicker",
              )
          }
        }
        _ => InvalidAction("unsupported ColorPicker action: " + action)
      }
    },
  )
}

///|
fn color_picker_setup(
  _env : KitEnv,
  props_of : () -> ColorPickerProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, ColorPickerProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let p0 = props_of()
  let internal = graph.signal(p0.initial)
  let model_ref : Ref[@behaviors.ColorModel] = {
    val: @behaviors.ColorModel::from_u32(bound(p0.value, internal).peek()),
  }
  let rev = graph.signal(0)
  registrar.register(color_agent_hooks(props_of, internal, model_ref, rev))
  let plane = DragBox::new(COLOR_THUMB)
  let hue_bar = DragBox::new(COLOR_THUMB)
  let typed = Ref("")
  // The model, brought up to a colour the owner has set.
  let hsv = fn() {
    ignore(rev.get())
    let now = bound(props_of().value, internal).get()
    if model_ref.val.rgb.to_u32() != now {
      model_ref.val = model_ref.val.follow_rgb(@behaviors.Rgb::from_u32(now))
    }
    model_ref.val.hsv
  }
  let put = fn(h : Double, s : Double, v : Double) {
    ignore(
      color_set(
        props_of,
        internal,
        model_ref,
        rev,
        model_ref.val.with_hsv({
          h: h.max(0.0).min(359.99),
          s: s.max(0.0).min(100.0),
          v: v.max(0.0).min(100.0),
          a: 1.0,
        }),
        @spec.ActionSource::User,
      ),
    )
  }
  let put_rgb = fn(u : UInt32) {
    ignore(
      color_set(
        props_of,
        internal,
        model_ref,
        rev,
        model_ref.val.follow_rgb(@behaviors.Rgb::from_u32(u)),
        @spec.ActionSource::User,
      ),
    )
  }
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let cur_color = bound(p.value, internal).get()
    let hue = hsv().h
    let pure = @behaviors.hsv_to_rgb({ h: hue, s: 100.0, v: 100.0, a: 1.0, }).to_u32()
    let layer = fn(cls : String) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      @Ui.ViewBuilder::make("ui:vstack")
      .prop_str("class", "absolute inset-0 rounded-(--radius-control) " + cls)
      .to_node()
    }
    let thumb = fn(color : UInt32) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      slot_el(
        "ui:vstack",
        "color-thumb",
        @skin.part_class(design, "colorpicker.thumb") + " bg-[\{hex6(color)}]",
      ).to_node()
    }
    // Saturation goes across, brightness up.
    let plane_node = plane
      .wire(
        slot_el(
          "ui:row_button",
          "color-plane",
          @skin.part_class(design, "colorpicker.plane"),
          role="slider",
          testid="\{p.id}-plane",
        ),
        fn(x, y) { put(hsv().h, x * 100.0, (1.0 - y) * 100.0) },
      )
      .attr("aria-label", "Saturation and brightness")
      .on_ex("keydown", fn(ev) {
        let by = if ev.shift_key() { 10.0 } else { 1.0 }
        let c = hsv()
        match ev.key() {
          "ArrowLeft" => put(c.h, c.s - by, c.v)
          "ArrowRight" => put(c.h, c.s + by, c.v)
          "ArrowUp" => put(c.h, c.s, c.v + by)
          "ArrowDown" => put(c.h, c.s, c.v - by)
          _ => return None
        }
        ev.mark_default_prevented()
        None
      })
      .children([
        layer("bg-[\{hex6(pure)}]"),
        layer("bg-linear-to-r from-[#ffffff] to-[#ffffff00]"),
        layer("bg-linear-to-t from-[#000000] to-[#00000000]"),
        plane.thumb_at(
          fn() { hsv().s / 100.0 },
          fn() { 1.0 - hsv().v / 100.0 },
          thumb(cur_color),
        ),
      ])
    let stops = [
      "#ff0000", "#ffff00", "#00ff00", "#00ffff", "#0000ff", "#ff00ff", "#ff0000",
    ]
    let parts = Array::makei(6, fn(i) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      @Ui.ViewBuilder::make("ui:vstack")
      .prop_str(
        "class",
        "flex-1 h-full bg-linear-to-r from-[\{stops[i]}] to-[\{stops[i + 1]}]",
      )
      .to_node()
    })
    let hue_node = hue_bar
      .wire(
        slot_el(
          "ui:row_button",
          "color-hue",
          @skin.part_class(design, "colorpicker.hue"),
          role="slider",
          testid="\{p.id}-hue",
        ),
        fn(x, _) { put(x * 360.0, hsv().s, hsv().v) },
      )
      .attr("aria-label", "Hue")
      .attr("aria-valuemin", "0")
      .attr("aria-valuemax", "360")
      .dyn_attr("aria-valuenow", fn() { "\{hsv().h.round().to_int()}" })
      .on_ex("keydown", fn(ev) {
        let by = if ev.shift_key() { 10.0 } else { 1.0 }
        let c = hsv()
        match ev.key() {
          "ArrowLeft" | "ArrowDown" => put(c.h - by, c.s, c.v)
          "ArrowRight" | "ArrowUp" => put(c.h + by, c.s, c.v)
          _ => return None
        }
        ev.mark_default_prevented()
        None
      })
      .children([
        @Ui.ViewBuilder::make("ui:hstack")
        .prop_str(
          "class", "absolute inset-0 flex-row rounded-full overflow-hidden",
        )
        .children(parts),
        hue_bar.thumb_at(fn() { hsv().h / 360.0 }, fn() { 0.5 }, thumb(pure)),
      ])
    let hex = hex6(cur_color)
    let hex_field = slot_el(
        "ui:text_field",
        "input-root",
        @skin.part_class(
          design,
          "input.root",
          extra="flex-1 min-w-0 h-8 px-2 text-xs font-mono",
        ),
        role="textbox",
        testid="\{p.id}-hex",
      )
      .attr("aria-label", "Hex colour")
      .prop_str("value", hex)
      .attr("value", hex)
      .on_ex("input", fn(ev) {
        typed.val = ev.value()
        // Six digits are a colour; until then it is still being typed.
        if ev.value().trim().length() >= 6 {
          match parse_hex_color(ev.value()) {
            Some(u) => put_rgb(u)
            None => ()
          }
        }
        None
      })
      .on_ex("keydown", fn(ev) {
        // Return takes the short form as well.
        if ev.key() == "Enter" {
          match parse_hex_color(typed.val) {
            Some(u) => put_rgb(u)
            None => ()
          }
        }
        None
      })
      .to_node()
    let kids : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
      plane_node,
      hue_node,
      comp_row(class="w-full items-center gap-2", children=[
        slot_el(
          "ui:vstack",
          "color-preview",
          @skin.part_class(design, "colorpicker.preview") + " bg-[\{hex}]",
          testid="\{p.id}-preview",
        ).to_node(),
        hex_field,
      ]),
    ]
    if !p.swatches.is_empty() {
      let swatches : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      for i, sw in p.swatches {
        swatches.push(
          slot_el(
            "ui:row_button",
            "color-swatch",
            @skin.part_class(
              design,
              "colorpicker.swatch",
              extra=if sw == cur_color {
                "ring-2 ring-ring ring-offset-2 ring-offset-background"
              } else {
                ""
              },
            ) +
            " bg-[\{hex6(sw)}]",
            role="button",
            state=if sw == cur_color { "checked" } else { "idle" },
            testid="\{p.id}-swatch-\{i}",
          )
          .attr("aria-label", hex6(sw))
          .on_ex("click", fn(_) {
            put_rgb(sw)
            None
          })
          .to_node(),
        )
      }
      kids.push(comp_row(class="w-full flex-wrap gap-2", children=swatches))
    }
    slot_el(
      "ui:vstack",
      "color-root",
      @skin.part_class(design, "colorpicker.root"),
      testid?=slot_testid(p.id, p.testid),
    ).children(kids)
  }
}

///|
/// Width of the round marks on the plane and the hue bar.
const COLOR_THUMB : Double = 16.0

///|
/// The `ColorPicker` component definition (Styled).
pub fn color_picker_def() -> ComponentDef[ColorPickerProps] {
  define_component_with_key(
    @spec.color_picker_spec(),
    color_picker_setup,
    color_picker_props_key,
    props_eq=color_picker_props_eq,
    cache_view=true,
  )
}

///|
/// Thin mount function for `ColorPicker` (the codegen shape, §4).
pub fn[Msg, R] color_picker(
  value? : @Ui.Bind[UInt32],
  initial~ : UInt32 = 0x3b82f6U,
  swatches~ : Array[UInt32] = [
    0xef4444U, 0xf59e0bU, 0x10b981U, 0x3b82f6U, 0x6366f1U, 0xec4899U, 0xf8fafcU,
    0x0f172aU,
  ],
  on_change? : (UInt32) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-color-picker" } else { testid }
  let props : ColorPickerProps = {
    value,
    initial,
    swatches,
    on_change: match on_change {
      Some(cb) => Some(fn(v, _src) { cb(v) })
      None => None
    },
    id,
    testid,
  }
  mount_registered("ColorPicker", color_picker_props_key, props, key?)
}

///|
/// `EmojiPicker` props. `selected` is the optional caller-owned
/// selection signal (an internal one is created in setup when absent,
/// as in the `UiKitReactive` original).
pub(all) struct EmojiPickerProps {
  items : Array[@behaviors.EmojiItem]
  initial_recent : Array[String]
  selected : @Ui.Bind[String]?
  initial_selected : String
  placeholder : String
  on_select : ((String, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let emoji_picker_props_key : @Ui.SlotKey[EmojiPickerProps] = @Ui.SlotKey::new()

///|
fn emoji_picker_props_eq(a : EmojiPickerProps, b : EmojiPickerProps) -> Bool {
  a.items == b.items &&
  a.initial_recent == b.initial_recent &&
  same_bind(a.selected, b.selected) &&
  a.initial_selected == b.initial_selected &&
  a.placeholder == b.placeholder &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn emoji_agent_hooks(
  props_of : () -> EmojiPickerProps,
  internal_selected : @Reactive.Signal[String],
  query_sig : @Reactive.Signal[String],
  recent_sig : @Reactive.Signal[Array[String]],
) -> AgentHooks {
  let eff_selected = fn() -> Bound[String] {
    bound(props_of().selected, internal_selected)
  }
  let pick = fn(glyph : String, source : @spec.ActionSource) -> Unit {
    let p = props_of()
    ignore(eff_selected().set(glyph))
    ignore(
      recent_sig.set(@behaviors.push_recent_emoji(recent_sig.peek(), glyph)),
    )
    match p.on_select {
      Some(cb) => cb(glyph, source)
      None => ()
    }
  }
  AgentHooks::new(
    state=fn() {
      Map([
        ("selected", Json::string(eff_selected().peek())),
        ("query", Json::string(query_sig.peek())),
        (
          "recent",
          Json::array(recent_sig.peek().map(fn(g) { Json::string(g) })),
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
            Some(glyph) => {
              let known = props_of().items.any(fn(it) { it.glyph == glyph })
              if !known {
                InvalidAction("unknown emoji glyph for EmojiPicker: " + glyph)
              } else {
                pick(glyph, source)
                Ok(Json::string(glyph))
              }
            }
            None =>
              InvalidAction("select expects a glyph payload for EmojiPicker")
          }
        }
        "search" => {
          let target : String? = match payload {
            String(s) => Some(s)
            _ => None
          }
          match target {
            Some(q) => {
              ignore(query_sig.set(q))
              Ok(Json::boolean(true))
            }
            None =>
              InvalidAction("search expects a string payload for EmojiPicker")
          }
        }
        _ => InvalidAction("unsupported EmojiPicker action: " + action)
      }
    },
  )
}

///|
fn emoji_picker_setup(
  _env : KitEnv,
  props_of : () -> EmojiPickerProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, EmojiPickerProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let active_cat = graph.signal(@behaviors.EmojiCategory::Smileys)
  let query_sig = graph.signal("")
  let recent_sig = graph.signal(props_of().initial_recent.copy())
  let internal_selected = graph.signal(props_of().initial_selected)
  registrar.register(
    emoji_agent_hooks(props_of, internal_selected, query_sig, recent_sig),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_selected = bound(p.selected, internal_selected)
    let handle_pick = fn(glyph : String) -> Unit {
      let cur = props_of()
      let sig = bound(cur.selected, internal_selected)
      ignore(sig.set(glyph))
      ignore(
        recent_sig.set(@behaviors.push_recent_emoji(recent_sig.peek(), glyph)),
      )
      match cur.on_select {
        Some(cb) => cb(glyph, @spec.ActionSource::User)
        None => ()
      }
    }
    let query_now = query_sig.get()
    let search_row = comp_row(class="w-full items-center gap-2", children=[
      slot_el(
        "ui:text_field",
        "emoji-search",
        @skin.part_class(design, "input.root", extra="flex-1 min-w-0"),
        role="textbox",
        testid="\{p.id}-search",
      )
      .prop_str("value", "")
      .attr("placeholder", p.placeholder)
      .prop_str("placeholder", p.placeholder)
      .dyn_attr("ui_prop:value", fn() { query_sig.get() })
      .on_ex("input", fn(ev) {
        ignore(query_sig.set(ev.value()))
        None
      })
      .to_node(),
      if query_now != "" {
        ghost_button(design, "Clear", "\{p.id}-search-clear", fn() {
          ignore(query_sig.set(""))
        })
      } else {
        @Ui.ViewNode::empty()
      },
    ])
    let cur_cat = active_cat.get()
    let tab_nodes : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for cat in @behaviors.all_emoji_categories() {
      let is_active = cat == cur_cat
      let cid = @behaviors.emoji_category_id(cat)
      let lbl = @behaviors.emoji_category_label(cat)
      let btn_cls = if is_active {
        @skin.part_class(
          design,
          "button.root.primary.sm",
          extra="px-2.5 h-[28px] shrink-0",
        )
      } else {
        @skin.part_class(
          design,
          "button.root.ghost.sm",
          extra="px-2.5 h-[28px] shrink-0",
        )
      }
      let txt_cls = if is_active {
        @skin.part_class(
          design,
          "button.label.primary",
          extra="text-[12px] font-semibold",
        )
      } else {
        @skin.part_class(
          design,
          "button.label.ghost",
          extra="text-[12px] font-medium",
        )
      }
      tab_nodes.push(
        slot_el(
          "ui:row_button",
          "emoji-tab",
          btn_cls,
          role="tab",
          testid="\{p.id}-tab-\{cid}",
        )
        .attr("aria-label", "Emoji category " + lbl)
        .on_ex("click", fn(_) {
          ignore(active_cat.set(cat))
          None
        })
        .children([text_el(lbl, class=txt_cls)]),
      )
    }
    let tabs_row = comp_row(
      class="w-full flex-wrap items-center gap-1.5",
      children=tab_nodes,
    )
    let filtered = @behaviors.filter_emojis(p.items, cur_cat, query_now)
    let sel = eff_selected.get()
    let grid : @Ui.ViewNode[Silent, @Ui.NoEnv] = if filtered.is_empty() {
      comp_row(
        id="\{p.id}-empty",
        class="w-full py-4 items-center justify-center",
        children=[
          text_el(
            "No matching emoji",
            class="text-[12px] text-muted-foreground",
          ),
        ],
      )
    } else {
      let cells : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      for item in filtered {
        let glyph = item.glyph
        let cell_cls = if sel == glyph {
          "w-[36px] h-[34px] rounded-(--radius-control) bg-primary items-center justify-center shrink-0"
        } else {
          "w-[36px] h-[34px] rounded-(--radius-control) bg-elevated border border-border items-center justify-center shrink-0"
        }
        cells.push(
          slot_el(
            "ui:row_button",
            "emoji-cell",
            cell_cls,
            role="button",
            testid="\{p.id}-item-\{item.name}",
          )
          .attr("aria-label", item.name)
          .on_ex("click", fn(_) {
            handle_pick(glyph)
            None
          })
          .children([text_el(glyph, class="text-base")]),
        )
      }
      comp_row(
        id="\{p.id}-grid",
        class="w-full flex-wrap items-center gap-1.5",
        children=cells,
      )
    }
    let rec = recent_sig.get()
    let recent_bar : @Ui.ViewNode[Silent, @Ui.NoEnv] = if rec.is_empty() {
      @Ui.ViewNode::empty()
    } else {
      let pills : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
        text_el(
          "Recent",
          class="text-[11px] font-semibold text-muted-foreground shrink-0",
        ),
      ]
      for i in 0..<rec.length() {
        let glyph = rec[i]
        pills.push(
          slot_el(
            "ui:row_button",
            "emoji-recent",
            "w-[30px] h-[28px] rounded-(--radius-control) bg-elevated border border-border items-center justify-center shrink-0",
            role="button",
            testid="\{p.id}-recent-\{i}",
          )
          .attr("aria-label", "Recent emoji " + glyph)
          .on_ex("click", fn(_) {
            handle_pick(glyph)
            None
          })
          .children([text_el(glyph, class="text-sm text-foreground")]),
        )
      }
      comp_row(
        id="\{p.id}-recent-bar",
        class="w-full flex-wrap items-center gap-1.5 pt-1 border-t border-border",
        children=pills,
      )
    }
    slot_el(
      "ui:vstack",
      "emoji-root",
      @skin.part_class(design, "card.root", extra="w-full p-3 gap-2.5"),
      testid?=slot_testid(p.id, p.testid),
    ).children([search_row, tabs_row, grid, recent_bar])
  }
}

///|
pub fn emoji_picker_def() -> ComponentDef[EmojiPickerProps] {
  define_component_with_key(
    @spec.emoji_picker_spec(),
    emoji_picker_setup,
    emoji_picker_props_key,
    props_eq=emoji_picker_props_eq,
    cache_view=true,
  )
}

///|
/// Thin mount function for `EmojiPicker` (the codegen shape, §4).
pub fn[Msg, R] emoji_picker(
  items~ : Array[@behaviors.EmojiItem] = @behaviors.default_emoji_catalog(),
  initial_recent~ : Array[String] = ["👍", "🚀", "✨", "✅"],
  selected? : @Ui.Bind[String],
  initial_selected~ : String = "",
  placeholder~ : String = "Search emoji...",
  on_select? : (String) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-emoji-picker" } else { testid }
  let props : EmojiPickerProps = {
    items,
    initial_recent,
    selected,
    initial_selected,
    placeholder,
    on_select: match on_select {
      Some(cb) => Some(fn(v, _src) { cb(v) })
      None => None
    },
    id,
    testid,
  }
  mount_registered("EmojiPicker", emoji_picker_props_key, props, key?)
}
