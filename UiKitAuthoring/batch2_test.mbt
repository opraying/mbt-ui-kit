///|
/// P6a batch 2: `CalendarGrid` / `DatePicker` / `TimeField` /
/// `ColorPicker` / `EmojiPicker` registry entries mount under a bound
/// `KitEnv`; user events and agent `act()` drive the same funnel.

///|
pub struct Batch2Model {
  env_ref : @UiKitAuthoring.KitEnvRef
  date_sig : @Reactive.Signal[@UiKitBehaviors.CalDate]
  pick_sig : @Reactive.Signal[@UiKitBehaviors.CalDate]
  time_sig : @Reactive.Signal[@UiKitBehaviors.TimeOfDay]
  color_sig : @Reactive.Signal[UInt32]
  emoji_sig : @Reactive.Signal[String]
  log : Ref[Array[String]]
}

///|
fn make_batch2_model(env : @UiKitAuthoring.KitEnv) -> Batch2Model {
  {
    env_ref: @UiKitAuthoring.KitEnvRef::new(env),
    date_sig: @Reactive.Signal::new(@UiKitBehaviors.CalDate::new(2026, 12, 15)),
    pick_sig: @Reactive.Signal::new(@UiKitBehaviors.CalDate::new(2026, 12, 15)),
    time_sig: @Reactive.Signal::new(@UiKitBehaviors.TimeOfDay::new(10, 30)),
    color_sig: @Reactive.Signal::new(0xef4444U),
    emoji_sig: @Reactive.Signal::new(""),
    log: Ref([]),
  }
}

///|
fn make_batch2_comp(
  model : Batch2Model,
) -> @Ui.UiComp[Unit, Batch2Model, Unit, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "Batch2App",
    init=fn(ctx) { ctx.set(model) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    shares=[
      @UiKitAuthoring.kit_env_share(fn(m : Batch2Model) { Some(m.env_ref) }),
    ],
    view=fn(h, model) {
      h
      .el("ui:vstack")
      .children([
        @UiKitAuthoring.calendar_grid(
          selected=@Ui.Bind::signal(model.date_sig),
          on_change=fn(d) { model.log.val.push("cal:\{d.format_iso()}") },
          testid="cal",
        ),
        @UiKitAuthoring.date_picker(
          selected=@Ui.Bind::signal(model.pick_sig),
          on_change=fn(d) { model.log.val.push("pick:\{d.format_iso()}") },
          testid="pick",
        ),
        @UiKitAuthoring.time_field(
          value=@Ui.Bind::signal(model.time_sig),
          on_change=fn(t) { model.log.val.push("time:\{t.format_24h()}") },
          testid="time",
        ),
        @UiKitAuthoring.color_picker(
          value=@Ui.Bind::signal(model.color_sig),
          on_change=fn(_v) { model.log.val.push("color") },
          testid="color",
        ),
        @UiKitAuthoring.emoji_picker(
          selected=@Ui.Bind::signal(model.emoji_sig),
          on_select=fn(g) { model.log.val.push("emoji:\{g}") },
          testid="emoji",
        ),
      ])
    },
  )
}

///|
async test "batch2: calendar nav + day select, datepicker open/select closes" {
  let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
  let model = make_batch2_model(env)
  let root = @UiTesting.mount_test_root(make_batch2_comp(model), ())
  root.settle()
  assert_true(root.html().contains("December 2026"))

  root.fire(@UiTesting.Locator::test_id("cal-next"), "click")
  root.settle()
  assert_true(root.html().contains("January 2027"))
  root.fire(@UiTesting.Locator::test_id("cal-prev"), "click")
  root.settle()
  assert_true(root.html().contains("December 2026"))

  root.fire(@UiTesting.Locator::test_id("cal-day-20"), "click")
  root.settle()
  assert_eq(model.date_sig.peek(), @UiKitBehaviors.CalDate::new(2026, 12, 20))
  assert_true(model.log.val.contains("cal:2026-12-20"))

  // DatePicker: closed -> open shows the panel (its own calendar ids),
  // picking a day closes it and fires on_change.
  assert_false(root.exists(@UiTesting.Locator::test_id("pick-cal-day-18")))
  root.fire(@UiTesting.Locator::test_id("pick"), "click")
  root.settle()
  assert_true(root.exists(@UiTesting.Locator::test_id("pick-cal-day-18")))
  root.fire(@UiTesting.Locator::test_id("pick-cal-day-18"), "click")
  root.settle()
  assert_eq(model.pick_sig.peek(), @UiKitBehaviors.CalDate::new(2026, 12, 18))
  assert_true(model.log.val.contains("pick:2026-12-18"))
  assert_false(root.exists(@UiTesting.Locator::test_id("pick-cal-day-18")))
  root.dispose()
}

///|
async test "batch2: agent actions for calendar/date/time/color/emoji" {
  let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
  let model = make_batch2_model(env)
  let root = @UiTesting.mount_test_root(make_batch2_comp(model), ())
  root.settle()

  let cal = find_snap(env, "CalendarGrid")
  assert_eq(
    env.agents.act(cal.id, "next_month"),
    Ok(Json::string("2027-01-01")),
  )
  assert_eq(
    env.agents.act(cal.id, "select_day", payload=Json::string("2027-01-09")),
    Ok(Json::string("2027-01-09")),
  )
  assert_eq(model.date_sig.peek(), @UiKitBehaviors.CalDate::new(2027, 1, 9))
  assert_true(
    env.agents.act(cal.id, "select_day", payload=Json::string("nope"))
    is InvalidAction(_),
  )

  let pick = find_snap(env, "DatePicker")
  assert_eq(env.agents.act(pick.id, "open"), Ok(Json::boolean(true)))
  root.settle()
  assert_true(root.exists(@UiTesting.Locator::test_id("pick-cal-day-9")))
  assert_eq(
    env.agents.act(pick.id, "select_day", payload=Json::string("2027-01-03")),
    Ok(Json::string("2027-01-03")),
  )
  root.settle()
  assert_false(root.exists(@UiTesting.Locator::test_id("pick-cal-day-9")))
  assert_true(model.log.val.contains("pick:2027-01-03"))

  let time = find_snap(env, "TimeField")
  assert_eq(
    env.agents.act(time.id, "step_hour", payload=Json::number(2.0)),
    Ok(Json::string("12:30")),
  )
  assert_eq(
    env.agents.act(time.id, "step_minute", payload=Json::number(45.0)),
    Ok(Json::string("13:15")),
  )
  assert_eq(
    env.agents.act(time.id, "set_value", payload=Json::string("09:05")),
    Ok(Json::string("09:05")),
  )
  assert_true(model.log.val.contains("time:09:05"))
  assert_true(
    env.agents.act(time.id, "set_value", payload=Json::string("banana"))
    is InvalidAction(_),
  )

  let color = find_snap(env, "ColorPicker")
  assert_eq(
    env.agents.act(
      color.id,
      "set_value",
      payload=Json::number(0x3b82f6U.to_double()),
    ),
    Ok(Json::number(0x3b82f6U.to_double())),
  )
  assert_eq(model.color_sig.peek(), 0x3b82f6U)

  let emoji = find_snap(env, "EmojiPicker")
  assert_eq(
    env.agents.act(emoji.id, "select", payload=Json::string("🚀")),
    Ok(Json::string("🚀")),
  )
  root.settle()
  assert_eq(model.emoji_sig.peek(), "🚀")
  assert_true(model.log.val.contains("emoji:🚀"))
  assert_true(
    env.agents.act(emoji.id, "select", payload=Json::string("no emoji"))
    is InvalidAction(_),
  )
  assert_eq(
    env.agents.act(emoji.id, "search", payload=Json::string("fire")),
    Ok(Json::boolean(true)),
  )
  root.settle()
  assert_true(root.exists(@UiTesting.Locator::test_id("emoji-item-fire")))
  root.dispose()
}

///|
async test "calendar: the arrow keys go through the days, Return picks, limits hold" {
  let sig = @Reactive.Signal::new(@UiKitBehaviors.CalDate::new(2026, 12, 30))
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "CalendarKeys",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitAuthoring.calendar_grid(
        selected=@Ui.Bind::signal(sig),
        today=@UiKitBehaviors.CalDate::new(2027, 1, 2),
        max=@UiKitBehaviors.CalDate::new(2027, 1, 5),
        first_day_of_week=1,
        testid="cal",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  let days = @UiTesting.Locator::test_id("cal-days")
  root.settle()
  // The days around the month are there to pick as well.
  assert_true(root.exists(@UiTesting.Locator::test_id("cal-out-2027-01-01")))
  root.fire(days, "focus")
  root.press_key(days, "ArrowDown")
  root.settle()
  assert_true(root.html().contains("January 2027"))
  assert_true(root.html().contains("aria-current=\"date\""))
  // The 6th is past the limit.
  root.press_key(days, "Enter")
  assert_eq(sig.peek().format_iso(), "2026-12-30")
  root.press_key(days, "ArrowLeft")
  root.press_key(days, "ArrowLeft")
  root.press_key(days, "Enter")
  root.settle()
  assert_eq(sig.peek().format_iso(), "2027-01-04")
  root.fire(@UiTesting.Locator::test_id("cal-title"), "click")
  root.settle()
  root.fire(@UiTesting.Locator::test_id("cal-prev"), "click")
  root.settle()
  root.fire(@UiTesting.Locator::test_id("cal-month-3"), "click")
  root.settle()
  assert_true(root.html().contains("March 2026"))
  root.dispose()
}

///|
async test "batch2: time/color/emoji user events" {
  let env = @UiKitAuthoring.builtin_env(@skin.default_skin())
  let model = make_batch2_model(env)
  let root = @UiTesting.mount_test_root(make_batch2_comp(model), ())
  root.settle()

  // Hours first; the arrows step, digits go on to the minutes by themselves.
  let time = @UiTesting.Locator::test_id("time")
  let press = fn(key : String) { root.press_key(time, key) }
  root.fire(time, "focus")
  press("ArrowUp")
  assert_eq(model.time_sig.peek().format_24h(), "11:30")
  root.fire(@UiTesting.Locator::test_id("time-dec"), "click")
  assert_eq(model.time_sig.peek().format_24h(), "10:30")
  for key in ["0", "9", "4", "5"] {
    press(key)
  }
  assert_eq(model.time_sig.peek().format_24h(), "09:45")
  // 7 can begin no two-digit minute: it is the minute.
  press("7")
  assert_eq(model.time_sig.peek().format_24h(), "09:07")
  press("ArrowLeft")
  press("3")
  assert_eq(model.time_sig.peek().format_24h(), "03:07")
  press("ArrowDown")
  assert_eq(model.time_sig.peek().format_24h(), "03:06")
  root.settle()

  let plane = @UiTesting.Locator::test_id("color-plane")
  root.fire_value(plane, "layout", "0,0,216,116")
  root.fire_value(plane, "pointerdown", "208,8")
  root.fire_value(plane, "pointermove", "108,8")
  root.fire_value(plane, "pointerup", "8,108")
  root.settle()
  // Black: no hue in the colour, but the picker still knows the red it had.
  assert_eq(model.color_sig.peek(), 0U)
  root.fire_value(plane, "pointermove", "208,8")
  assert_eq(model.color_sig.peek(), 0U)
  root.fire_value(plane, "pointerdown", "208,8")
  assert_eq(model.color_sig.peek(), 0xff0000U)
  root.fire_value(@UiTesting.Locator::test_id("color-hex"), "input", "#10b981")
  assert_eq(model.color_sig.peek(), 0x10b981U)
  root.settle()

  root.fire(@UiTesting.Locator::test_id("color-swatch-3"), "click")
  root.settle()
  assert_eq(model.color_sig.peek(), 0x3b82f6U)
  assert_true(model.log.val.contains("color"))

  root.fire(@UiTesting.Locator::test_id("emoji-tab-gestures"), "click")
  root.settle()
  assert_true(root.exists(@UiTesting.Locator::test_id("emoji-item-thumbs-up")))
  root.fire(@UiTesting.Locator::test_id("emoji-item-clap"), "click")
  root.settle()
  assert_eq(model.emoji_sig.peek(), "👏")
  assert_true(model.log.val.contains("emoji:👏"))

  root.fire_value(@UiTesting.Locator::test_id("emoji-search"), "input", "fire")
  root.settle()
  assert_true(root.exists(@UiTesting.Locator::test_id("emoji-item-fire")))
  assert_false(root.exists(@UiTesting.Locator::test_id("emoji-item-clap")))
  root.dispose()
}

///|
async test "carousel: a drag or a flick turns one slide, a short one goes back" {
  let sig = @Reactive.Signal::new(0)
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "CarouselDrag",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitAuthoring.carousel(
        ["one", "two", "three"].map(fn(s) {
          @Ui.ViewBuilder::make("ui:label").prop_str("text", s).to_node()
        }),
        active_index=@Ui.Bind::signal(sig),
        looping=false,
        testid="car",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  let view = @UiTesting.Locator::test_id("car-viewport")
  root.settle()
  root.fire_value(view, "layout", "0,0,300,96")
  let drag = async fn(dx : String, vx : String) {
    root.fire_value(view, "pan_start", "0,0,0,0,0,0,0,0,1")
    root.fire_value(view, "pan_move", "0,0,0,0,\{dx},0,\{vx},0,1")
    root.fire_value(view, "pan_end", "0,0,0,0,\{dx},0,\{vx},0,0")
    root.settle()
  }
  drag("-60", "0")
  assert_eq(sig.peek(), 0)
  drag("-120", "0")
  assert_eq(sig.peek(), 1)
  drag("-40", "-900")
  assert_eq(sig.peek(), 2)
  // Nothing behind the last one.
  drag("-200", "0")
  assert_eq(sig.peek(), 2)
  drag("150", "0")
  assert_eq(sig.peek(), 1)
  root.dispose()
}

///|
async test "EmojiPicker: down from the search, along the rows, Return picks" {
  let picked : Array[String] = []
  let app : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "EmojiKeys",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @UiKitAuthoring.emoji_picker(
        items=["a", "b", "c", "d", "e", "f", "g", "h", "i", "j"].map(fn(n) {
          @UiKitBehaviors.EmojiItem::new(n, n + "-name", Food)
        }),
        on_select=fn(g) { picked.push(g) },
        testid="e",
      )
    },
  )
  let root = @UiTesting.mount_test_root(app, ())
  root.settle()
  root.fire(@UiTesting.Locator::test_id("e-tab-food"), "click")
  root.settle()
  let search = @UiTesting.Locator::test_id("e-search")
  // "a"; below it "i"; nothing below, so it stays; "j"; up to "b".
  for
    key in [
      "ArrowDown", "Enter", "ArrowDown", "ArrowDown", "Enter", "ArrowRight", "ArrowUp",
      "Enter",
    ] {
    root.press_key(search, key)
    root.settle()
  }
  assert_eq(picked, ["a", "i", "b"])
  // Up from the first row leaves the pictures; Return picks nothing then.
  root.press_key(search, "ArrowUp")
  root.press_key(search, "Enter")
  root.settle()
  assert_eq(picked.length(), 3)
  root.dispose()
}
