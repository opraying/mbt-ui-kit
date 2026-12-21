///|
/// TerminalView, Carousel, and CollapsingHeader typed registry entries (P6a batch 3).

///|
fn terminal_tone_class(tone : @behaviors.TerminalTone) -> String {
  match tone {
    Info => "text-[12px] font-mono text-info"
    Success => "text-[12px] font-mono text-success"
    Warn => "text-[12px] font-mono text-warning"
    Error => "text-[12px] font-mono text-destructive"
    Dim => "text-[12px] font-mono text-muted-foreground"
  }
}

///|
fn terminal_tone_prefix(tone : @behaviors.TerminalTone) -> String {
  match tone {
    Info => "INFO"
    Success => "OK  "
    Warn => "WARN"
    Error => "ERR "
    Dim => "DIM "
  }
}

///|
pub(all) struct TerminalViewProps {
  lines : @Ui.Bind[Array[@behaviors.TerminalLine]]?
  initial : Array[@behaviors.TerminalLine]
  title : String
  prompt : String
  placeholder : String
  max_lines : Int32
  on_command : ((String, @spec.ActionSource) -> Unit)?
  on_clear : ((@spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let terminal_view_props_key : @Ui.SlotKey[TerminalViewProps] = @Ui.SlotKey::new()

///|
fn terminal_view_props_eq(a : TerminalViewProps, b : TerminalViewProps) -> Bool {
  same_bind(a.lines, b.lines) &&
  a.initial.length() == b.initial.length() &&
  a.title == b.title &&
  a.prompt == b.prompt &&
  a.placeholder == b.placeholder &&
  a.max_lines == b.max_lines &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn terminal_clear(
  props_of : () -> TerminalViewProps,
  internal : @Reactive.Signal[Array[@behaviors.TerminalLine]],
  source : @spec.ActionSource,
) -> Bool {
  let p = props_of()
  bound(p.lines, internal).set([])
  match p.on_clear {
    Some(cb) => cb(source)
    None => ()
  }
  true
}

///|
fn terminal_submit(
  props_of : () -> TerminalViewProps,
  internal : @Reactive.Signal[Array[@behaviors.TerminalLine]],
  draft : @Reactive.Signal[String],
  raw_cmd : String,
  source : @spec.ActionSource,
) -> Bool {
  let cmd = raw_cmd.trim().to_owned()
  if cmd.is_empty() {
    return false
  }
  ignore(draft.set(""))
  if cmd == "clear" {
    return terminal_clear(props_of, internal, source)
  }
  let p = props_of()
  let state = bound(p.lines, internal)
  state.set(
    @behaviors.append_terminal_line(
      state.peek(),
      @behaviors.TerminalLine::new("\{p.prompt} \{cmd}", tone=Info),
      max_lines=p.max_lines,
    ),
  )
  match p.on_command {
    Some(cb) => cb(cmd, source)
    None =>
      state.set(
        @behaviors.append_terminal_line(
          state.peek(),
          @behaviors.TerminalLine::new("echo: \{cmd}", tone=Dim),
          max_lines=p.max_lines,
        ),
      )
  }
  true
}

///|
fn terminal_view_setup(
  _env : KitEnv,
  props_of : () -> TerminalViewProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, TerminalViewProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let internal = graph.signal(props_of().initial)
  let draft = graph.signal("")
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        let buf = bound(p.lines, internal).peek()
        Map([
          ("title", Json::string(p.title)),
          ("line_count", Json::number(buf.length().to_double())),
          ("lines", Json::array(buf.map(fn(l) { Json::string(l.text) }))),
        ])
      },
      invoke=fn(action, payload, source) {
        match action {
          "submit_command" =>
            match payload {
              String(cmd) =>
                Ok(
                  Json::boolean(
                    terminal_submit(props_of, internal, draft, cmd, source),
                  ),
                )
              _ =>
                InvalidAction(
                  "submit_command expects a string payload for TerminalView",
                )
            }
          "clear" =>
            Ok(Json::boolean(terminal_clear(props_of, internal, source)))
          _ => InvalidAction("unsupported TerminalView action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let buf = bound(p.lines, internal).get()
    let header = comp_row(
      class="w-full items-center justify-between gap-2 pb-1.5 border-b border-border",
      children=[
        comp_row(class="items-center gap-2", children=[
          text_el(
            p.title,
            class="text-[12px] font-mono font-bold text-foreground",
          ),
          text_el(
            "\{buf.length()} lines",
            class="text-[11px] font-mono text-muted-foreground",
          ),
        ]),
        ghost_button(design, "Clear", "\{eff_id}-clear", fn() {
          ignore(terminal_clear(props_of, internal, @spec.ActionSource::User))
        }),
      ],
    )
    let output_area : @Ui.ViewNode[Silent, @Ui.NoEnv] = if buf.is_empty() {
      comp_row(
        id="\{eff_id}-empty",
        class="w-full py-3 px-2 rounded-(--radius-control) bg-background border border-border",
        children=[
          text_el(
            "Buffer cleared. Enter a command below.",
            class="text-[12px] font-mono text-muted-foreground",
          ),
        ],
      )
    } else {
      let rows : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      for i in 0..<buf.length() {
        let line = buf[i]
        rows.push(
          comp_row(id="\{eff_id}-line-\{i}", class="w-full items-start gap-2", children=[
            text_el(
              terminal_tone_prefix(line.tone),
              class="text-[10px] font-mono font-bold text-muted-foreground shrink-0",
            ),
            text_el(
              line.text,
              class=terminal_tone_class(line.tone) + " flex-1 min-w-0",
            ),
          ]),
        )
      }
      slot_el(
        "ui:vstack",
        "terminal-buffer",
        @skin.part_class(design, "terminal.buffer"),
        testid="\{eff_id}-buffer",
      ).children(rows)
    }
    let input_node = with_identity(
        @Ui.ViewBuilder::make("ui:text_field"),
        "\{eff_id}-input",
      )
      .attr("role", "textbox")
      .prop_str("value", draft.peek())
      .prop_str("placeholder", p.placeholder)
      .prop_str(
        "class",
        @skin.part_class(
          design,
          "input.root",
          extra="flex-1 min-w-0 font-mono text-[12px]",
        ),
      )
      .dyn_attr("ui_prop:value", fn() { draft.get() })
      .on_ex("input", fn(ev) {
        ignore(draft.set(ev.value()))
        None
      })
      .on_ex("submit", fn(ev) {
        ignore(
          terminal_submit(
            props_of,
            internal,
            draft,
            ev.value(),
            @spec.ActionSource::User,
          ),
        )
        None
      })
      .to_node()
    let run_btn = slot_el(
        "ui:row_button",
        "terminal-run",
        @skin.part_class(design, "button.root.primary.sm"),
        role="button",
        testid="\{eff_id}-run",
      )
      .on_ex("click", fn(_) {
        ignore(
          terminal_submit(
            props_of,
            internal,
            draft,
            draft.peek(),
            @spec.ActionSource::User,
          ),
        )
        None
      })
      .children([
        slot_el(
          "ui:label",
          "terminal-run-label",
          @skin.part_class(design, "button.label.primary.sm"),
        )
        .prop_str("text", "Run")
        .text_child("Run"),
      ])
    let prompt_row = comp_row(class="w-full items-center gap-2 pt-1", children=[
      text_el(
        p.prompt,
        class="text-[12px] font-mono font-bold text-info shrink-0",
      ),
      input_node,
      run_btn,
    ])
    slot_el(
      "ui:vstack",
      "terminal-root",
      @skin.part_class(design, "terminal.root"),
      role="region",
      testid=eff_id,
    ).children([header, output_area, prompt_row])
  }
}

///|
pub fn terminal_view_def() -> ComponentDef[TerminalViewProps] {
  define_component_with_key(
    @spec.terminal_view_spec(),
    terminal_view_setup,
    terminal_view_props_key,
    props_eq=terminal_view_props_eq,
    cache_view=true,
  )
}

///|
pub fn[Msg, R] terminal_view(
  lines? : @Ui.Bind[Array[@behaviors.TerminalLine]],
  initial~ : Array[@behaviors.TerminalLine] = [],
  title~ : String = "Terminal",
  prompt~ : String = "$",
  placeholder~ : String = "Enter command...",
  max_lines~ : Int32 = 200,
  on_command? : (String, @spec.ActionSource) -> Unit,
  on_clear? : (@spec.ActionSource) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-terminal-view" } else { testid }
  let props : TerminalViewProps = {
    lines,
    initial,
    title,
    prompt,
    placeholder,
    max_lines,
    on_command,
    on_clear,
    id,
    testid,
  }
  mount_registered("TerminalView", terminal_view_props_key, props, key?)
}

///|
pub(all) struct CarouselProps {
  slides : Array[@Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]]
  active_index : @Ui.Bind[Int32]?
  initial : Int32
  looping : Bool
  show_dots : Bool
  on_change : ((Int32, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let carousel_props_key : @Ui.SlotKey[CarouselProps] = @Ui.SlotKey::new()

///|
fn carousel_props_eq(a : CarouselProps, b : CarouselProps) -> Bool {
  same_bind(a.active_index, b.active_index) &&
  a.initial == b.initial &&
  a.slides.length() == b.slides.length() &&
  a.looping == b.looping &&
  a.show_dots == b.show_dots &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn carousel_current_idx(
  props_of : () -> CarouselProps,
  internal : @Reactive.Signal[Int32],
) -> Int32 {
  bound(props_of().active_index, internal).peek()
}

///|
fn carousel_go_to(
  props_of : () -> CarouselProps,
  internal : @Reactive.Signal[Int32],
  next : Int32,
  source : @spec.ActionSource,
) -> Int32 {
  let p = props_of()
  let count = p.slides.length()
  if count <= 0 {
    return 0
  }
  let clamped = if next < 0 {
    0
  } else if next >= count {
    count - 1
  } else {
    next
  }
  let sig = bound(p.active_index, internal)
  ignore(sig.set(clamped))
  match p.on_change {
    Some(cb) => cb(clamped, source)
    None => ()
  }
  clamped
}

///|
fn carousel_step(
  props_of : () -> CarouselProps,
  internal : @Reactive.Signal[Int32],
  delta : Int32,
  source : @spec.ActionSource,
) -> Int32 {
  let p = props_of()
  let count = p.slides.length()
  if count <= 0 {
    return 0
  }
  let cur = carousel_current_idx(props_of, internal)
  let next = @behaviors.carousel_step_index(
    cur,
    delta,
    count,
    looping=p.looping,
  )
  carousel_go_to(props_of, internal, next, source)
}

///|
fn carousel_setup(
  _env : KitEnv,
  props_of : () -> CarouselProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, CarouselProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let internal = graph.signal(props_of().initial)
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        Map([
          (
            "active_index",
            Json::number(carousel_current_idx(props_of, internal).to_double()),
          ),
          ("count", Json::number(p.slides.length().to_double())),
        ])
      },
      invoke=fn(action, payload, source) {
        match action {
          "next" =>
            Ok(
              Json::number(
                carousel_step(props_of, internal, 1, source).to_double(),
              ),
            )
          "prev" =>
            Ok(
              Json::number(
                carousel_step(props_of, internal, -1, source).to_double(),
              ),
            )
          "select" =>
            match payload {
              Number(n, ..) =>
                Ok(
                  Json::number(
                    carousel_go_to(props_of, internal, n.to_int(), source).to_double(),
                  ),
                )
              _ =>
                InvalidAction("select expects an integer payload for Carousel")
            }
          _ => InvalidAction("unsupported Carousel action: " + action)
        }
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let eff_id = eff_testid(p.id, p.testid)
    let count = p.slides.length()
    let idx = bound(p.active_index, internal).get()
    let slide_node : @Ui.ViewNode[Silent, @Ui.NoEnv] = if count == 0 {
      text_el("No slides", class="text-[12px] text-muted-foreground")
    } else {
      let safe = if idx < 0 {
        0
      } else if idx >= count {
        count - 1
      } else {
        idx
      }
      content_slot(p.slides[safe])
    }
    let footer : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [
      slot_el(
        "ui:row_button",
        "carousel-prev",
        @skin.part_class(design, "button.root.secondary.sm"),
        role="button",
        testid="\{eff_id}-prev",
      )
      .on_ex("click", fn(_) {
        ignore(carousel_step(props_of, internal, -1, @spec.ActionSource::User))
        None
      })
      .children([
        slot_el(
          "ui:label",
          "carousel-prev-label",
          @skin.part_class(design, "button.label.secondary.sm"),
        )
        .prop_str("text", "‹ Prev")
        .text_child("‹ Prev"),
      ]),
    ]
    if p.show_dots && count > 0 {
      let dots : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      for i in 0..<count {
        let dot_cls = if idx == i {
          "w-[10px] h-[10px] rounded-full bg-primary"
        } else {
          "w-[10px] h-[10px] rounded-full bg-border hover:bg-muted"
        }
        dots.push(
          with_identity(
            @Ui.ViewBuilder::make("ui:row_button"),
            "\{eff_id}-dot-\{i}",
          )
          .attr("role", "button")
          .attr("aria-label", "Slide \{i + 1}")
          .prop_str("class", dot_cls)
          .on_ex("click", fn(_) {
            ignore(
              carousel_go_to(props_of, internal, i, @spec.ActionSource::User),
            )
            None
          })
          .to_node(),
        )
      }
      footer.push(comp_row(class="items-center gap-1.5", children=dots))
    } else {
      footer.push(
        text_el(
          if count == 0 {
            "0 / 0"
          } else {
            "\{idx + 1} / \{count}"
          },
          class="text-[12px] font-mono text-muted-foreground",
        ),
      )
    }
    footer.push(
      slot_el(
        "ui:row_button",
        "carousel-next",
        @skin.part_class(design, "button.root.secondary.sm"),
        role="button",
        testid="\{eff_id}-next",
      )
      .on_ex("click", fn(_) {
        ignore(carousel_step(props_of, internal, 1, @spec.ActionSource::User))
        None
      })
      .children([
        slot_el(
          "ui:label",
          "carousel-next-label",
          @skin.part_class(design, "button.label.secondary.sm"),
        )
        .prop_str("text", "Next ›")
        .text_child("Next ›"),
      ]),
    )
    slot_el(
      "ui:vstack",
      "carousel-root",
      @skin.part_class(design, "carousel.root"),
      role="region",
      testid=eff_id,
    ).children([
      slot_el(
        "ui:vstack",
        "carousel-viewport",
        @skin.part_class(design, "carousel.viewport"),
        testid="\{eff_id}-viewport",
      ).children([slide_node]),
      comp_row(
        class="w-full items-center justify-between gap-2",
        children=footer,
      ),
    ])
  }
}

///|
pub fn carousel_def() -> ComponentDef[CarouselProps] {
  define_component_with_key(
    @spec.carousel_spec(),
    carousel_setup,
    carousel_props_key,
    props_eq=carousel_props_eq,
  )
}

///|
pub fn[Msg, R] carousel(
  slides : Array[@Ui.ViewNode[Msg, R]],
  active_index? : @Ui.Bind[Int32],
  initial~ : Int32 = 0,
  looping~ : Bool = true,
  show_dots~ : Bool = true,
  on_change? : (Int32, @spec.ActionSource) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-carousel" } else { testid }
  let props : CarouselProps = {
    slides: slides.map(fn(s) { pack_content(s) }),
    active_index,
    initial,
    looping,
    show_dots,
    on_change,
    id,
    testid,
  }
  mount_registered(
    "Carousel",
    carousel_props_key,
    props,
    key?,
    on_emit=content_on_emit(),
  )
}

///|
pub(all) struct CollapsingHeaderProps {
  title : String
  scroll_offset : @Ui.Bind[Double]?
  initial : Double
  subtitle : String
  expanded_height : Double
  collapsed_height : Double
  collapse_range : Double
  trailing : Array[@Ui.ViewNode[@Ui.Dyn, @Ui.NoEnv]]
  id : String
  testid : String
}

///|
pub let collapsing_header_props_key : @Ui.SlotKey[CollapsingHeaderProps] = @Ui.SlotKey::new()

///|
fn collapsing_header_props_eq(
  a : CollapsingHeaderProps,
  b : CollapsingHeaderProps,
) -> Bool {
  a.title == b.title &&
  same_bind(a.scroll_offset, b.scroll_offset) &&
  a.initial == b.initial &&
  a.subtitle == b.subtitle &&
  a.expanded_height == b.expanded_height &&
  a.collapsed_height == b.collapsed_height &&
  a.collapse_range == b.collapse_range &&
  a.trailing.length() == b.trailing.length() &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn collapsing_header_setup(
  _env : KitEnv,
  props_of : () -> CollapsingHeaderProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, CollapsingHeaderProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let internal = @Reactive.Graph::default_graph().signal(props_of().initial)
  registrar.register(
    AgentHooks::new(
      state=fn() {
        let p = props_of()
        let sy = bound(p.scroll_offset, internal).peek()
        Map([
          ("title", Json::string(p.title)),
          ("scroll_offset", Json::number(sy)),
          (
            "progress",
            Json::number(
              @behaviors.collapsing_header_progress(
                sy,
                collapse_range=p.collapse_range,
              ),
            ),
          ),
          (
            "height",
            Json::number(
              @behaviors.collapsing_header_height(
                sy,
                expanded_height=p.expanded_height,
                collapsed_height=p.collapsed_height,
                collapse_range=p.collapse_range,
              ),
            ),
          ),
        ])
      },
      invoke=fn(action, _payload, _source) {
        InvalidAction("unsupported CollapsingHeader action: " + action)
      },
    ),
  )
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let sy = bound(p.scroll_offset, internal).get()
    let progress = @behaviors.collapsing_header_progress(
      sy,
      collapse_range=p.collapse_range,
    )
    let cur_h = @behaviors.collapsing_header_height(
      sy,
      expanded_height=p.expanded_height,
      collapsed_height=p.collapsed_height,
      collapse_range=p.collapse_range,
    )
    let trailing_nodes = p.trailing.map(content_slot)
    let title_row = comp_row(
      class="w-full items-center justify-between gap-2 px-3 shrink-0",
      children=[
        text_el(p.title, class="text-base font-semibold text-foreground"),
        comp_row(class="items-center gap-1.5 shrink-0", children=trailing_nodes),
      ],
    )
    let body : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = [title_row]
    if !p.subtitle.is_empty() && progress < 0.85 {
      body.push(
        text_el(
          p.subtitle,
          class="px-3 text-[12px] text-muted-foreground leading-snug shrink-0",
        ),
      )
    }
    body.push(
      text_el(
        "\{cur_h.round().to_int()} pt · scroll \{sy.round().to_int()}",
        class="px-3 pb-2 text-[11px] font-mono text-muted-foreground shrink-0",
      ),
    )
    slot_el(
      "ui:vstack",
      "collapsing-header-root",
      @skin.part_class(design, "collapsing_header.root"),
      role="banner",
      testid?=slot_testid(p.id, p.testid),
    )
    .prop_num("height", cur_h)
    .children(body)
  }
}

///|
pub fn collapsing_header_def() -> ComponentDef[CollapsingHeaderProps] {
  define_component_with_key(
    @spec.collapsing_header_spec(),
    collapsing_header_setup,
    collapsing_header_props_key,
    props_eq=collapsing_header_props_eq,
  )
}

///|
pub fn[Msg, R] collapsing_header(
  title : String,
  scroll_offset? : @Ui.Bind[Double],
  initial~ : Double = 0.0,
  subtitle~ : String = "",
  expanded_height~ : Double = 96.0,
  collapsed_height~ : Double = 48.0,
  collapse_range~ : Double = 80.0,
  trailing~ : Array[@Ui.ViewNode[Msg, R]] = [],
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-collapsing-header" } else { testid }
  let props : CollapsingHeaderProps = {
    title,
    scroll_offset,
    initial,
    subtitle,
    expanded_height,
    collapsed_height,
    collapse_range,
    trailing: trailing.map(fn(t) { pack_content(t) }),
    id,
    testid,
  }
  mount_registered(
    "CollapsingHeader",
    collapsing_header_props_key,
    props,
    key?,
    on_emit=content_on_emit(),
  )
}
