///|
/// Date/time entries (P6a batch 2): `CalendarGrid`, `DatePicker`, and
/// `TimeField`, migrated from `UiKitReactive` as typed registry entries.
/// The calendar body is one shared render function used by both the
/// standalone grid and the date picker's popover panel (same tags, part
/// keys, classes, and identity attrs as the originals); `DatePicker`
/// adds the trigger + `ui:popover` shell that the original built with
/// its internal `build_overlay_box` helper. Values are caller-owned
/// signals; user and agent changes share one apply funnel per entry.

///|
fn month_name(m : Int32) -> String {
  match m {
    1 => "January"
    2 => "February"
    3 => "March"
    4 => "April"
    5 => "May"
    6 => "June"
    7 => "July"
    8 => "August"
    9 => "September"
    10 => "October"
    11 => "November"
    12 => "December"
    _ => ""
  }
}

///|
/// Small ghost button matching the `UiKitReactive` `styled_button`
/// output (`ui:row_button`, ghost/sm part keys) without mounting a
/// nested `Button` entry.
fn ghost_button(
  design : @tw.DesignSystemSpec,
  label : String,
  id : String,
  on_click : () -> Unit,
) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
  slot_el(
    "ui:row_button",
    "button-root",
    @skin.part_class(design, "button.root.ghost.sm"),
    role="button",
    testid=id,
  )
  .on_ex("click", fn(_) {
    on_click()
    None
  })
  .children([
    slot_el(
      "ui:label",
      "button-label",
      @skin.part_class(design, "button.label.ghost"),
    )
    .prop_str("text", label)
    .text_child(label),
  ])
}

///|
/// The popover shell `DatePicker` opens its panel in (the
/// `build_overlay_box` shape: `ui:popover`, open, bottom/start,
/// dismiss + Escape close).
fn[Msg, R] overlay_popover(
  panel : @Ui.ViewNode[Msg, R],
  id : String,
  on_close : () -> Unit,
  placement~ : @behaviors.OverlaySide = Bottom,
  hint~ : Bool = false,
  grow_to_anchor~ : Bool = false,
) -> @Ui.ViewNode[Msg, R] {
  @Ui.ViewBuilder::make("ui:popover")
  .attr("id", id)
  .attr("data-testid", id)
  .prop_str("testid", id)
  .prop_bool("open", true)
  .prop_str("placement", side_wire(placement))
  .prop_str("align", "start")
  .prop_num("offset", 4.0)
  .prop_bool("hint", hint)
  .prop_bool("grow_to_anchor", grow_to_anchor)
  .on_ex("dismiss", fn(_) {
    on_close()
    None
  })
  .on_ex("keydown", fn(ev) {
    if ev.key() == "Escape" {
      on_close()
    }
    None
  })
  .children([panel])
}

///|
/// What a calendar may offer; the same for `CalendarGrid` and `DatePicker`.
priv struct CalendarRules {
  today : @behaviors.CalDate?
  min : @behaviors.CalDate?
  max : @behaviors.CalDate?
  first_day_of_week : Int32
}

///|
/// Where the calendar is: the month shown, the day the arrow keys are on
/// (`None`: the chosen one) and whether it shows the months of the year.
priv struct CalendarView {
  month : @Reactive.Signal[@behaviors.CalDate]
  cursor : @Reactive.Signal[@behaviors.CalDate?]
  focused : @Reactive.Signal[Bool]
  months : @Reactive.Signal[Bool]
}

///|
fn CalendarView::new(at : @behaviors.CalDate) -> CalendarView {
  let graph = @Reactive.Graph::default_graph()
  {
    month: graph.signal(at.first_of_month()),
    cursor: graph.signal(None),
    focused: graph.signal(false),
    months: graph.signal(false),
  }
}

///|
/// Back to the month of `at`, as when a picker opens.
fn CalendarView::go(self : CalendarView, at : @behaviors.CalDate) -> Unit {
  ignore(self.month.set(at.first_of_month()))
  ignore(self.cursor.set(None))
  ignore(self.months.set(false))
}

///|
fn CalendarRules::model(
  self : CalendarRules,
  selected : @behaviors.CalDate,
) -> @behaviors.CalendarModel {
  let base = @behaviors.CalendarModelConfig::default()
  @behaviors.CalendarModel::new(
    value=Single(Some(selected)),
    today=self.today,
    config={
      ..base,
      first_day_of_week: self.first_day_of_week,
      disabled_matcher: if self.min is None && self.max is None {
        None
      } else {
        Some(Interval(before=self.min, after=self.max))
      },
    },
  )
}

///|
/// A small square button with a glyph, named for assistive technology.
fn glyph_button(
  env : KitEnv,
  glyph : Glyph,
  label : String,
  id : String,
  on_click : () -> Unit,
) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
  slot_el(
    "ui:row_button",
    "calendar-nav",
    @skin.part_class(env.design(), "calendar.nav"),
    role="button",
    testid=id,
  )
  .attr("aria-label", label)
  .on_ex("click", fn(ev) {
    ev.stop_propagation()
    on_click()
    None
  })
  .children([glyph_view(glyph, color=env.palette().muted)])
}

///|
/// Shared calendar body. `selected` is read during render, and `on_day` is the
/// entry's apply funnel (set + fire, with the entry's source). The days are one
/// Tab stop: arrows go by day and week, Home / End to the ends of the week,
/// Page Up / Down by month (with Shift by year), Return picks.
fn render_calendar(
  env : KitEnv,
  id : String,
  view : CalendarView,
  rules : CalendarRules,
  selected : Bound[@behaviors.CalDate],
  on_day : (@behaviors.CalDate) -> Unit,
  autofocus~ : Bool = false,
) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
  let design = env.design()
  let vm = view.month.get()
  let cur = selected.get()
  let by_month = view.months.get()
  let on = view.cursor.get().unwrap_or(cur)
  let model = rules.model(cur)
  let turn = fn(by : Int32) {
    ignore(
      view.month.set(
        view.month
        .peek()
        .add_months(if view.months.peek() { by * 12 } else { by }),
      ),
    )
    ignore(view.cursor.set(None))
  }
  let title = if by_month {
    "\{vm.year}"
  } else {
    "\{month_name(vm.month)} \{vm.year}"
  }
  let head = comp_row(class="w-full items-center justify-between", children=[
    glyph_button(env, ChevronLeft, "Previous", "\{id}-prev", fn() { turn(-1) }),
    slot_el(
      "ui:row_button",
      "calendar-title",
      @skin.part_class(design, "calendar.title"),
      role="button",
      testid="\{id}-title",
    )
    .on_ex("click", fn(_) {
      ignore(view.months.set(!view.months.peek()))
      None
    })
    .children([
      text_el(title, class=@skin.part_class(design, "calendar.titleText")),
    ]),
    glyph_button(env, ChevronRight, "Next", "\{id}-next", fn() { turn(1) }),
  ])
  let body = if by_month {
    let rows : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for r in 0..<4 {
      let row : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      for c in 0..<3 {
        let m = r * 3 + c + 1
        let is_sel = cur.year == vm.year && cur.month == m
        row.push(
          slot_el(
            "ui:row_button",
            "calendar-month",
            @skin.part_class(
              design,
              "calendar.month",
              extra=if is_sel { "bg-primary hover:bg-primary" } else { "" },
            ),
            role="button",
            testid="\{id}-month-\{m}",
          )
          .on_ex("click", fn(_) {
            ignore(view.month.set(@behaviors.CalDate::new(vm.year, m, 1)))
            ignore(view.months.set(false))
            None
          })
          .children([
            text_el(
              short_month(m),
              class="text-sm " +
                (if is_sel {
                  "text-primary-foreground"
                } else {
                  "text-foreground"
                }),
            ),
          ]),
        )
      }
      rows.push(comp_row(class="w-full gap-1", children=row))
    }
    comp_col(class="w-full gap-1", children=rows)
  } else {
    let names = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
    let heads = Array::makei(7, fn(i) {
      comp_col(class="flex-1 min-w-0 h-7 items-center justify-center", children=[
        text_el(
          names[(i + rules.first_day_of_week) % 7],
          class=@skin.part_class(design, "calendar.weekday"),
        ),
      ])
    })
    let weeks : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
    for week in @behaviors.calendar_weeks(vm, rules.first_day_of_week) {
      let cells : Array[@Ui.ViewNode[Silent, @Ui.NoEnv]] = []
      for d in week {
        let inside = d.month == vm.month && d.year == vm.year
        let is_sel = d == cur
        let is_today = rules.today == Some(d)
        let off = model.disabled(d)
        let lit = view.focused.get() && d == on
        let mut cell_cls = if is_sel {
          "bg-primary hover:bg-primary"
        } else if is_today {
          "bg-hover"
        } else {
          ""
        }
        if lit {
          cell_cls = cell_cls + " ring-2 ring-ring"
        }
        let text_cls = if is_sel {
          "font-semibold text-primary-foreground"
        } else if off {
          "text-muted-foreground opacity-40"
        } else if !inside {
          "text-muted-foreground opacity-70"
        } else if is_today {
          "font-semibold text-foreground"
        } else {
          "text-foreground"
        }
        let mut cell = slot_el(
            "ui:pressable",
            "calendar-day",
            @skin.part_class(design, "calendar.day", extra=cell_cls),
            role="gridcell",
            state=if is_sel { "selected" } else { "idle" },
            disabled=off,
            testid=if inside {
              "\{id}-day-\{d.day}"
            } else {
              "\{id}-out-\{d.format_iso()}"
            },
          )
          .attr("aria-label", "\{month_name(d.month)} \{d.day}, \{d.year}")
          .attr("aria-selected", if is_sel { "true" } else { "false" })
        if is_today {
          cell = cell.attr("aria-current", "date")
        }
        if !off {
          cell = cell.on_ex("click", fn(_) {
            ignore(view.month.set(d.first_of_month()))
            ignore(view.cursor.set(None))
            on_day(d)
            None
          })
        }
        cells.push(
          cell.children([
            text_el(
              "\{d.day}",
              class="text-sm tabular-nums text-center " + text_cls,
            ),
          ]),
        )
      }
      weeks.push(comp_row(class="w-full gap-0.5", children=cells))
    }
    comp_col(class="w-full", children=[
      comp_row(class="w-full gap-0.5", children=heads),
      slot_el(
        "ui:row_button",
        "calendar-days",
        "w-full flex-col gap-0.5 items-stretch",
        role="grid",
        testid="\{id}-days",
      )
      .attr("aria-label", title)
      .prop_bool("autofocus", autofocus)
      .on_ex("focus", fn(_) {
        ignore(view.focused.set(true))
        None
      })
      .on_ex("blur", fn(_) {
        ignore(view.focused.set(false))
        ignore(view.cursor.set(None))
        None
      })
      .on_ex("keydown", fn(ev) {
        let chosen = selected.peek()
        let m = rules.model(chosen)
        m.move_to(view.cursor.peek().unwrap_or(chosen))
        let (handled, picked) = m.handle_key(ev.key(), shift=ev.shift_key())
        if !handled {
          return None
        }
        ev.mark_default_prevented()
        ev.stop_propagation()
        // After a press on a day the focus is not shown until a key is used.
        ignore(view.focused.set(true))
        match picked {
          Some(Single(Some(d))) => {
            ignore(view.cursor.set(None))
            on_day(d)
          }
          _ => {
            ignore(view.cursor.set(Some(m.stop())))
            ignore(view.month.set(m.page().first_of_month()))
          }
        }
        None
      })
      .children(weeks),
    ])
  }
  comp_col(
    id=eff_testid(id, ""),
    class=@skin.part_class(
      design,
      "calendar.root",
      extra="shrink-0 w-fit h-fit",
    ),
    children=[head, body],
  )
}

///|
fn short_month(m : Int32) -> String {
  month_name(m).to_array()[:3]
  .iter()
  .map(fn(c) { c.to_string() })
  .collect()
  .join("")
}

///|
/// `CalendarGrid` props.
pub(all) struct CalendarGridProps {
  selected : @Ui.Bind[@behaviors.CalDate]?
  initial : @behaviors.CalDate
  today : @behaviors.CalDate?
  min : @behaviors.CalDate?
  max : @behaviors.CalDate?
  first_day_of_week : Int32
  on_change : ((@behaviors.CalDate, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let calendar_grid_props_key : @Ui.SlotKey[CalendarGridProps] = @Ui.SlotKey::new()

///|
fn calendar_grid_props_eq(a : CalendarGridProps, b : CalendarGridProps) -> Bool {
  same_bind(a.selected, b.selected) &&
  a.initial == b.initial &&
  a.today == b.today &&
  a.min == b.min &&
  a.max == b.max &&
  a.first_day_of_week == b.first_day_of_week &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn calendar_apply(
  props_of : () -> CalendarGridProps,
  internal : @Reactive.Signal[@behaviors.CalDate],
  day : @behaviors.CalDate,
  source : @spec.ActionSource,
  fire_same~ : Bool,
) -> @behaviors.CalDate {
  let p = props_of()
  let state = bound(p.selected, internal)
  if state.peek() == day && !fire_same {
    return day
  }
  state.set(day)
  match p.on_change {
    Some(cb) => cb(day, source)
    None => ()
  }
  day
}

///|
fn calendar_agent_hooks(
  props_of : () -> CalendarGridProps,
  internal : @Reactive.Signal[@behaviors.CalDate],
  view_month : @Reactive.Signal[@behaviors.CalDate],
) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      Map([
        (
          "selected",
          Json::string(bound(p.selected, internal).peek().format_iso()),
        ),
        ("view_month", Json::string(view_month.peek().format_iso())),
      ])
    },
    invoke=fn(action, payload, source) {
      match action {
        "prev_month" => {
          ignore(view_month.set(view_month.peek().add_months(-1)))
          Ok(Json::string(view_month.peek().format_iso()))
        }
        "next_month" => {
          ignore(view_month.set(view_month.peek().add_months(1)))
          Ok(Json::string(view_month.peek().format_iso()))
        }
        "select_day" => {
          let target : @behaviors.CalDate? = match payload {
            String(s) => @behaviors.CalDate::parse_iso(s)
            _ => None
          }
          match target {
            Some(day) => {
              ignore(view_month.set(day.first_of_month()))
              let now = calendar_apply(
                props_of,
                internal,
                day,
                source,
                fire_same=false,
              )
              Ok(Json::string(now.format_iso()))
            }
            None =>
              InvalidAction(
                "select_day expects an ISO date payload for CalendarGrid",
              )
          }
        }
        _ => InvalidAction("unsupported CalendarGrid action: " + action)
      }
    },
  )
}

///|
fn calendar_grid_setup(
  _env : KitEnv,
  props_of : () -> CalendarGridProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, CalendarGridProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let p0 = props_of()
  let internal = @Reactive.Graph::default_graph().signal(p0.initial)
  let seed = bound(p0.selected, internal).peek()
  let view = CalendarView::new(seed)
  registrar.register(calendar_agent_hooks(props_of, internal, view.month))
  fn(_h, env, _props) {
    let p = props_of()
    render_calendar(
      env,
      p.id,
      view,
      {
        today: p.today,
        min: p.min,
        max: p.max,
        first_day_of_week: p.first_day_of_week,
      },
      bound(p.selected, internal),
      fn(day) {
        ignore(
          calendar_apply(
            props_of,
            internal,
            day,
            @spec.ActionSource::User,
            fire_same=true,
          ),
        )
      },
    )
  }
}

///|
pub fn calendar_grid_def() -> ComponentDef[CalendarGridProps] {
  define_component_with_key(
    @spec.calendar_grid_spec(),
    calendar_grid_setup,
    calendar_grid_props_key,
    props_eq=calendar_grid_props_eq,
    cache_view=true,
  )
}

///|
/// Thin mount function for `CalendarGrid` (the codegen shape, §4).
pub fn[Msg, R] calendar_grid(
  selected? : @Ui.Bind[@behaviors.CalDate],
  initial~ : @behaviors.CalDate = @behaviors.CalDate::new(2026, 1, 1),
  today? : @behaviors.CalDate,
  min? : @behaviors.CalDate,
  max? : @behaviors.CalDate,
  first_day_of_week~ : Int32 = 0,
  on_change? : (@behaviors.CalDate) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-calendar" } else { testid }
  let props : CalendarGridProps = {
    selected,
    initial,
    today,
    min,
    max,
    first_day_of_week,
    on_change: match on_change {
      Some(cb) => Some(fn(v, _src) { cb(v) })
      None => None
    },
    id,
    testid,
  }
  mount_registered("CalendarGrid", calendar_grid_props_key, props, key?)
}

///|
/// `DatePicker` props.
pub(all) struct DatePickerProps {
  selected : @Ui.Bind[@behaviors.CalDate]?
  initial : @behaviors.CalDate
  today : @behaviors.CalDate?
  min : @behaviors.CalDate?
  max : @behaviors.CalDate?
  first_day_of_week : Int32
  on_change : ((@behaviors.CalDate, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let date_picker_props_key : @Ui.SlotKey[DatePickerProps] = @Ui.SlotKey::new()

///|
fn date_picker_props_eq(a : DatePickerProps, b : DatePickerProps) -> Bool {
  same_bind(a.selected, b.selected) &&
  a.initial == b.initial &&
  a.today == b.today &&
  a.min == b.min &&
  a.max == b.max &&
  a.first_day_of_week == b.first_day_of_week &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn date_apply(
  props_of : () -> DatePickerProps,
  internal : @Reactive.Signal[@behaviors.CalDate],
  open_sig : @Reactive.Signal[Bool],
  day : @behaviors.CalDate,
  source : @spec.ActionSource,
) -> @behaviors.CalDate {
  let p = props_of()
  bound(p.selected, internal).set(day)
  ignore(open_sig.set(false))
  match p.on_change {
    Some(cb) => cb(day, source)
    None => ()
  }
  day
}

///|
fn date_agent_hooks(
  props_of : () -> DatePickerProps,
  internal : @Reactive.Signal[@behaviors.CalDate],
  open_sig : @Reactive.Signal[Bool],
  view_month : @Reactive.Signal[@behaviors.CalDate],
) -> AgentHooks {
  let open_now = fn() -> Bool {
    let sel = bound(props_of().selected, internal).peek()
    ignore(view_month.set(sel.first_of_month()))
    ignore(open_sig.set(true))
    true
  }
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      Map([
        (
          "selected",
          Json::string(bound(p.selected, internal).peek().format_iso()),
        ),
        ("open", Json::boolean(open_sig.peek())),
      ])
    },
    invoke=fn(action, payload, source) {
      match action {
        "open" => Ok(Json::boolean(open_now()))
        "close" => {
          ignore(open_sig.set(false))
          Ok(Json::boolean(false))
        }
        "select_day" => {
          let target : @behaviors.CalDate? = match payload {
            String(s) => @behaviors.CalDate::parse_iso(s)
            _ => None
          }
          match target {
            Some(day) => {
              let now = date_apply(props_of, internal, open_sig, day, source)
              Ok(Json::string(now.format_iso()))
            }
            None =>
              InvalidAction(
                "select_day expects an ISO date payload for DatePicker",
              )
          }
        }
        _ => InvalidAction("unsupported DatePicker action: " + action)
      }
    },
  )
}

///|
fn date_picker_setup(
  _env : KitEnv,
  props_of : () -> DatePickerProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, DatePickerProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let open_sig = @Reactive.Graph::default_graph().signal(false)
  let p0 = props_of()
  let internal = @Reactive.Graph::default_graph().signal(p0.initial)
  let seed = bound(p0.selected, internal).peek()
  let view = CalendarView::new(seed)
  registrar.register(date_agent_hooks(props_of, internal, open_sig, view.month))
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let trigger = slot_el(
        "ui:row_button",
        "date-trigger",
        @skin.part_class(
          design,
          "select.trigger",
          extra="h-9 min-w-[148px] px-3 justify-between w-fit",
        ),
        role="button",
        testid=eff_testid(p.id, p.testid),
      )
      .on_ex("click", fn(_) {
        let cur = props_of()
        let opening = !open_sig.peek()
        if opening {
          let sel = bound(cur.selected, internal).peek()
          view.go(sel)
        }
        ignore(open_sig.set(opening))
        None
      })
      .children([
        dyn_text_el(
          fn() {
            let d = bound(props_of().selected, internal).get()
            "\{short_month(d.month)} \{d.day}, \{d.year}"
          },
          class="text-sm tabular-nums text-foreground",
        ),
        glyph_view(Calendar, color=env.palette().muted),
      ])
    let panel : @Ui.ViewNode[Silent, @Ui.NoEnv] = if open_sig.get() {
      overlay_popover(
        render_calendar(
          env,
          "\{p.id}-cal",
          view,
          {
            today: p.today,
            min: p.min,
            max: p.max,
            first_day_of_week: p.first_day_of_week,
          },
          bound(p.selected, internal),
          fn(day) {
            ignore(
              date_apply(
                props_of,
                internal,
                open_sig,
                day,
                @spec.ActionSource::User,
              ),
            )
          },
          autofocus=true,
        ),
        "\{p.id}-overlay",
        fn() { ignore(open_sig.set(false)) },
      )
    } else {
      @Ui.ViewNode::empty()
    }
    comp_col(children=[trigger, panel])
  }
}

///|
/// The `DatePicker` component definition (Styled).
pub fn date_picker_def() -> ComponentDef[DatePickerProps] {
  define_component_with_key(
    @spec.date_picker_spec(),
    date_picker_setup,
    date_picker_props_key,
    props_eq=date_picker_props_eq,
    cache_view=true,
  )
}

///|
/// Thin mount function for `DatePicker` (the codegen shape, §4).
pub fn[Msg, R] date_picker(
  selected? : @Ui.Bind[@behaviors.CalDate],
  initial~ : @behaviors.CalDate = @behaviors.CalDate::new(2026, 1, 1),
  today? : @behaviors.CalDate,
  min? : @behaviors.CalDate,
  max? : @behaviors.CalDate,
  first_day_of_week~ : Int32 = 0,
  on_change? : (@behaviors.CalDate) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-date-picker" } else { testid }
  let props : DatePickerProps = {
    selected,
    initial,
    today,
    min,
    max,
    first_day_of_week,
    on_change: match on_change {
      Some(cb) => Some(fn(v, _src) { cb(v) })
      None => None
    },
    id,
    testid,
  }
  mount_registered("DatePicker", date_picker_props_key, props, key?)
}

///|
/// `TimeField` props.
pub(all) struct TimeFieldProps {
  value : @Ui.Bind[@behaviors.TimeOfDay]?
  initial : @behaviors.TimeOfDay
  use_24h : Bool
  on_change : ((@behaviors.TimeOfDay, @spec.ActionSource) -> Unit)?
  id : String
  testid : String
}

///|
pub let time_field_props_key : @Ui.SlotKey[TimeFieldProps] = @Ui.SlotKey::new()

///|
fn time_field_props_eq(a : TimeFieldProps, b : TimeFieldProps) -> Bool {
  same_bind(a.value, b.value) &&
  a.initial == b.initial &&
  a.use_24h == b.use_24h &&
  a.id == b.id &&
  a.testid == b.testid
}

///|
fn time_apply(
  props_of : () -> TimeFieldProps,
  internal : @Reactive.Signal[@behaviors.TimeOfDay],
  next : @behaviors.TimeOfDay,
  source : @spec.ActionSource,
) -> @behaviors.TimeOfDay {
  let p = props_of()
  bound(p.value, internal).set(next)
  match p.on_change {
    Some(cb) => cb(next, source)
    None => ()
  }
  next
}

///|
fn time_agent_hooks(
  props_of : () -> TimeFieldProps,
  internal : @Reactive.Signal[@behaviors.TimeOfDay],
) -> AgentHooks {
  AgentHooks::new(
    state=fn() {
      let p = props_of()
      Map([
        ("value", Json::string(bound(p.value, internal).peek().format_24h())),
        ("use_24h", Json::boolean(p.use_24h)),
      ])
    },
    invoke=fn(action, payload, source) {
      match action {
        "step_hour" | "step_minute" => {
          let delta : Int32? = match payload {
            Number(n, ..) => Some(n.to_int())
            _ => None
          }
          match delta {
            Some(d) => {
              let cur = bound(props_of().value, internal).peek()
              let next = if action == "step_hour" {
                cur.step_hour(d)
              } else {
                cur.step_minute(d)
              }
              let now = time_apply(props_of, internal, next, source)
              Ok(Json::string(now.format_24h()))
            }
            None =>
              InvalidAction(
                "step actions expect a number payload for TimeField",
              )
          }
        }
        "set_value" => {
          let target : @behaviors.TimeOfDay? = match payload {
            String(s) => @behaviors.TimeOfDay::parse(s)
            _ => None
          }
          match target {
            Some(t) => {
              let now = time_apply(props_of, internal, t, source)
              Ok(Json::string(now.format_24h()))
            }
            None =>
              InvalidAction("set_value expects an HH:MM payload for TimeField")
          }
        }
        _ => InvalidAction("unsupported TimeField action: " + action)
      }
    },
  )
}

///|
fn time_field_setup(
  _env : KitEnv,
  props_of : () -> TimeFieldProps,
  registrar : AgentRegistrar,
) -> (@Ui.ViewCtx[@Ui.Dyn], KitEnv, TimeFieldProps) -> @Ui.ViewNode[
  Silent,
  @Ui.NoEnv,
] {
  let graph = @Reactive.Graph::default_graph()
  let internal = graph.signal(props_of().initial)
  registrar.register(time_agent_hooks(props_of, internal))
  let focused = graph.signal(false)
  // The part the keys go to: 0 hours, 1 minutes, 2 AM / PM.
  let part = graph.signal(0)
  // The first digit typed into it, while a second may follow.
  let digit : Ref[Int32?] = Ref(None)
  let put = fn(t : @behaviors.TimeOfDay) {
    ignore(time_apply(props_of, internal, t, @spec.ActionSource::User))
  }
  let now = fn() { bound(props_of().value, internal).peek() }
  let go = fn(to : Int32) {
    let last = if props_of().use_24h { 1 } else { 2 }
    digit.val = None
    ignore(part.set(to.max(0).min(last)))
  }
  let step = fn(by : Int32) {
    digit.val = None
    match part.peek() {
      0 => put(now().step_hour(by))
      1 => put(now().step_minute(by))
      _ => put(now().step_hour(12))
    }
  }
  let type_digit = fn(d : Int32) {
    let t = now()
    let hours = part.peek() == 0
    let use_24h = props_of().use_24h
    let top = if !hours { 59 } else if use_24h { 23 } else { 12 }
    let whole = match digit.val {
      Some(first) if first * 10 + d <= top => first * 10 + d
      _ => d
    }
    let more = digit.val is None && whole * 10 <= top
    if hours {
      let hour = if use_24h { whole } else { whole % 12 + t.hour / 12 * 12 }
      put(@behaviors.TimeOfDay::new(hour, t.minute, second=t.second))
    } else {
      put(@behaviors.TimeOfDay::new(t.hour, whole, second=t.second))
    }
    if more {
      digit.val = Some(d)
    } else {
      digit.val = None
      if hours {
        go(1)
      }
    }
  }
  fn(_h, env, _props) {
    let p = props_of()
    let design = env.design()
    let t = bound(p.value, internal).get()
    let two = fn(n : Int32) { if n < 10 { "0\{n}" } else { "\{n}" } }
    let segment = fn(
      index : Int32,
      text : String,
      id : String,
    ) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      let lit = focused.get() && part.get() == index
      slot_el(
        "ui:label",
        "time-value",
        @skin.part_class(
          design,
          "timefield.value",
          extra=if lit { "bg-primary text-primary-foreground" } else { "" },
        ),
        state=if lit { "active" } else { "idle" },
        testid="\{p.id}-\{id}",
      )
      .prop_str("text", text)
      .on_ex("pointerdown", fn(_) {
        go(index)
        None
      })
      .text_child(text)
    }
    let hour = if p.use_24h {
      two(t.hour)
    } else {
      "\{if t.hour % 12 == 0 { 12 } else { t.hour % 12 }}"
    }
    let kids = [
      segment(0, hour, "h"),
      text_el(":", class="text-sm text-muted-foreground"),
      segment(1, two(t.minute), "m"),
    ]
    if !p.use_24h {
      kids.push(segment(2, if t.hour < 12 { "AM" } else { "PM" }, "period"))
    }
    let arrow = fn(
      glyph : Glyph,
      label : String,
      by : Int32,
      id : String,
    ) -> @Ui.ViewNode[Silent, @Ui.NoEnv] {
      slot_el(
        "ui:pressable",
        "time-step",
        @skin.part_class(design, "timefield.step"),
        role="button",
        testid="\{p.id}-\{id}",
      )
      .attr("aria-label", label)
      .on_ex("click", fn(ev) {
        ev.stop_propagation()
        step(by)
        None
      })
      .children([glyph_view(glyph, color=env.palette().muted, size=10)])
    }
    kids.push(
      comp_col(class="ml-1.5 -mr-1 shrink-0", children=[
        arrow(ChevronUp, "Later", 1, "inc"),
        arrow(ChevronDown, "Earlier", -1, "dec"),
      ]),
    )
    slot_el(
      "ui:row_button",
      "time-root",
      @skin.part_class(design, "timefield.root"),
      role="spinbutton",
      testid?=slot_testid(p.id, p.testid),
    )
    .attr(
      "aria-valuetext",
      if p.use_24h {
        t.format_24h()
      } else {
        t.format_12h()
      },
    )
    .on_ex("focus", fn(_) {
      ignore(focused.set(true))
      None
    })
    .on_ex("blur", fn(_) {
      digit.val = None
      ignore(focused.set(false))
      None
    })
    .on_ex("keydown", fn(ev) {
      match ev.key() {
        "ArrowUp" => step(1)
        "ArrowDown" => step(-1)
        "ArrowLeft" => go(part.peek() - 1)
        "ArrowRight" | ":" => go(part.peek() + 1)
        "a" | "A" if part.peek() == 2 => if now().hour >= 12 { step(1) }
        "p" | "P" if part.peek() == 2 => if now().hour < 12 { step(1) }
        key =>
          match @behaviors.parse_number(key) {
            Some(n) if key.length() == 1 && part.peek() < 2 =>
              type_digit(n.to_int())
            _ => return None
          }
      }
      ev.mark_default_prevented()
      None
    })
    .children(kids)
  }
}

///|
pub fn time_field_def() -> ComponentDef[TimeFieldProps] {
  define_component_with_key(
    @spec.time_field_spec(),
    time_field_setup,
    time_field_props_key,
    props_eq=time_field_props_eq,
    cache_view=true,
  )
}

///|
/// Thin mount function for `TimeField` (the codegen shape, §4).
pub fn[Msg, R] time_field(
  value? : @Ui.Bind[@behaviors.TimeOfDay],
  initial~ : @behaviors.TimeOfDay = @behaviors.TimeOfDay::new(9, 0),
  use_24h~ : Bool = true,
  on_change? : (@behaviors.TimeOfDay) -> Unit,
  testid~ : String = "",
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-time-field" } else { testid }
  let props : TimeFieldProps = {
    value,
    initial,
    use_24h,
    on_change: match on_change {
      Some(cb) => Some(fn(v, _src) { cb(v) })
      None => None
    },
    id,
    testid,
  }
  mount_registered("TimeField", time_field_props_key, props, key?)
}
