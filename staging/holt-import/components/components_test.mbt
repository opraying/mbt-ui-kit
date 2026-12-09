///|
priv struct CompTraceSink {
  mut next_id : Int32
  texts : Map[Int32, String]
  classes : Map[Int32, String]
  num_props : Array[(Int32, Double)]
}

///|
fn CompTraceSink::new() -> CompTraceSink {
  { next_id: 2, texts: Map([]), classes: Map([]), num_props: [], }
}

///|
fn CompTraceSink::sink(self : CompTraceSink) -> @view.TreeSink {
  {
    create_node: fn(_) {
      let id = self.next_id
      self.next_id = id + 1
      id
    },
    insert_before: fn(_, _, _) { () },
    remove_child: fn(_, _) { () },
    destroy_node: fn(id) {
      self.texts.remove(id) |> ignore
      self.classes.remove(id) |> ignore
    },
    set_text: fn(id, t) { self.texts.set(id, t) },
    set_prop_num: fn(_, p, v) { self.num_props.push((p, v)) },
    set_prop_str: fn(id, k, v) { if k == "class" { self.classes.set(id, v) } },
    set_events: fn(_, _) { () },
    set_canvas_rgba: fn(_, _, _, _) { () },
    set_canvas_draw_batch: None,
    unset_prop_num: None,
    request_frame: fn() { () },
  }
}

///|
test "holt/components renders Light-mode semantic controls and DesignSystemSpec recipes" {
  @view.reset_app_runtime()
  @view.set_app_appearance_dark(false)
  let pal = @components.kit_default_palette()
  assert_true(pal == @theme.resolve_palette(@theme.Apple, @theme.Light))

  let trace = CompTraceSink::new()
  let checked = @view.create_signal(true)
  let sw = @view.create_signal(false)
  let sl = @view.create_signal(50.0)
  let step = @view.create_signal(3)
  let otp = @state.OtpState::new(length=4)
  let sel = @view.create_signal("mbt")
  let cal = @view.create_signal(@state.CalDate::new(2026, 11, 25))
  let mounted = @view.mount_view_tree(trace.sink(), supports_classes=true, fn() {
    @view.column(children=[
      @components.kit_button("Save", variant=Primary),
      @components.kit_button("Cancel", variant=Secondary),
      @components.checkbox("Agree", checked, id="c-chk"),
      @components.switch_control("Notify", sw, id="c-sw"),
      @components.slider_bar("Vol", sl, id="c-sl"),
      @components.stepper_control(step, label="Copies", id="c-st"),
      @components.otp_input(otp, id="c-otp"),
      @components.select_dropdown(
        [@state.SelectOption::new("mbt", "MoonBit")],
        sel,
        id="c-sel",
      ),
      @components.calendar_grid(cal, id="c-cal"),
    ])
  })
  let mut has_check = false
  let mut has_ascii_box = false
  trace.texts.each(fn(_, t) {
    if t == "✓" {
      has_check = true
    }
    if t == "[x]" || t == "ON" || t == "OFF" {
      has_ascii_box = true
    }
  })
  assert_true(has_check)
  assert_eq(has_ascii_box, false)

  let mut saw_border_secondary = false
  for _id, cls in trace.classes {
    if cls.contains("bg-elevated") && cls.contains("border-line") {
      saw_border_secondary = true
    }
    assert_eq(cls.contains("bg-slate-"), false)
    assert_eq(cls.contains("text-white"), false)
  }
  assert_true(saw_border_secondary)
  mounted.unmount()
}

///|
test "holt/components migrated Pro widgets render directly from holt/components" {
  @view.reset_app_runtime()
  @view.set_app_appearance_dark(false)
  let trace = CompTraceSink::new()
  let dt_cols = @state.TableColumns::new([
    @state.ColumnSpec::new("name", "Name"),
  ])
  let col_sig = @view.create_signal(0x2563EBU)
  let tree_sel : @view.Signal[String?] = @view.create_signal(None)
  let sb_state = @state.SidebarShellState::new(
    [
      @state.SidebarSection::new("main", "Main", [
        @state.SidebarItem::new("home", "Home"),
      ]),
    ],
    selected_id="home",
  )
  let mounted = @view.mount_view_tree(trace.sink(), supports_classes=true, fn() {
    @view.column(children=[
      @components.icon_by_name("search", size=16.0),
      @components.metric_card("Latency", fn() { "4.2ms" }),
      @components.code_view("let x = 1"),
      @components.color_picker(col_sig),
      @components.data_table(dt_cols, fn() {
        [@components.DataTableRow::new("r1", ["Button"])]
      }),
      @components.tree_view(
        fn() { [@state.TreeItem::new("root", "Root", "root")] },
        tree_sel,
      ),
      @components.title_bar("Holt"),
      @components.sidebar_shell(sb_state, fn() { @view.text("Body") }),
    ])
  })
  let mut saw_latency = false
  trace.texts.each(fn(_, t) { if t == "Latency" { saw_latency = true } })
  assert_true(saw_latency)
  mounted.unmount()
}

///|
test "sidebar_shell applies dual-side safe area and dismisses drawer on Escape" {
  @view.reset_app_runtime()
  @view.set_viewport_size(390.0, 844.0)
  @view.set_safe_area_insets(
    @view.SafeAreaInsets::new(top=59.0, right=62.0, bottom=34.0, left=16.0),
  )
  let trace = CompTraceSink::new()
  let sb_state = @state.SidebarShellState::new(
    [
      @state.SidebarSection::new("s", "Nav", [
        @state.SidebarItem::new("a", "Alpha"),
      ]),
    ],
    selected_id="a",
    mode=@state.SidebarMode::Auto,
  )
  let open_sig = @view.create_signal(true)
  let mounted = @view.mount_view_tree(trace.sink(), fn() {
    @components.sidebar_shell(
      sb_state,
      fn() { @view.text("Main") },
      drawer_open=Some(open_sig),
      safe_area_left=true,
      id="sb",
    )
  })
  // Both left and right safe area insets applied on main content when in Drawer mode
  let mut saw_right_pad = false
  let mut saw_left_pad = false
  for kv in trace.num_props {
    if kv.0 == @core.PROP_PADDING_R && kv.1 == 62.0 {
      saw_right_pad = true
    }
    if kv.0 == @core.PROP_PADDING_L && kv.1 == 16.0 {
      saw_left_pad = true
    }
  }
  assert_true(saw_right_pad)
  assert_true(saw_left_pad)
  assert_true(open_sig.get())
  // Pressing Escape closes the drawer cleanly
  mounted.dispatch_frame_buttons(0U, ["Escape"])
  assert_false(open_sig.get())
  mounted.unmount()
}

///|
test "sidebar_shell NativeSplit emits NATIVE_WIDGET_SIDEBAR props with Split fallback" {
  @view.reset_app_runtime()
  @view.set_viewport_size(1200.0, 800.0)
  let trace = CompTraceSink::new()
  let sb_state = @state.SidebarShellState::new(
    [
      @state.SidebarSection::new("nav", "Workspace", [
        @state.SidebarItem::new("inbox", "Inbox"),
      ]),
    ],
    selected_id="inbox",
    mode=@state.SidebarMode::NativeSplit,
    width=260.0,
    min_width=200.0,
    max_width=380.0,
  )
  let mounted = @view.mount_view_tree(trace.sink(), fn() {
    @components.sidebar_shell(
      sb_state,
      fn() { @view.text("Detail") },
      id="native-sb",
    )
  })
  let mut saw_kind = false
  let mut saw_min = false
  let mut saw_max = false
  let mut saw_val = false
  for kv in trace.num_props {
    if kv.0 == @core.PROP_NATIVE_KIND &&
      kv.1 == @spec.NATIVE_WIDGET_SIDEBAR.to_double() {
      saw_kind = true
    }
    if kv.0 == @core.PROP_NATIVE_MIN && kv.1 == 200.0 {
      saw_min = true
    }
    if kv.0 == @core.PROP_NATIVE_MAX && kv.1 == 380.0 {
      saw_max = true
    }
    if kv.0 == @core.PROP_NATIVE_VALUE && kv.1 == 260.0 {
      saw_val = true
    }
  }
  assert_true(saw_kind)
  assert_true(saw_min)
  assert_true(saw_max)
  assert_true(saw_val)
  // Both rail and detail content remain mounted for Split fallback on non-Apple / headless hosts
  let mut saw_inbox = false
  let mut saw_detail = false
  trace.texts.each(fn(_, t) {
    if t == "Inbox" {
      saw_inbox = true
    }
    if t == "Detail" {
      saw_detail = true
    }
  })
  assert_true(saw_inbox)
  assert_true(saw_detail)
  mounted.unmount()
}

///|
test "Wave 4B DesignSystemSpec theme switching drives button lg, badge tones, callout, toast, segmented, calendar, popover, and text_area" {
  @view.reset_app_runtime()
  let trace_def = CompTraceSink::new()
  let toast_open = @view.create_signal(true)
  let pop_open = @view.create_signal(true)
  let seg = @view.create_signal("a")
  let cal = @view.create_signal(@state.CalDate::new(2026, 12, 8))
  let note = @view.create_signal("hello")
  let render_all = fn() {
    @view.column(children=[
      @components.kit_button("Large", variant=Primary, size=Lg, id="w4b-lg"),
      @components.badge("N", tone=Neutral, id="w4b-bn"),
      @components.badge("I", tone=Info, id="w4b-bi"),
      @components.badge("S", tone=Success, id="w4b-bs"),
      @components.badge("W", tone=Warning, id="w4b-bw"),
      @components.badge("D", tone=Danger, id="w4b-bd"),
      @components.callout("Neutral", "Body", tone=Neutral, id="w4b-cn"),
      @components.callout("Warn", "Body", tone=Warning, id="w4b-cw"),
      @components.callout("Err", "Body", tone=Danger, id="w4b-cd"),
      @components.toast_banner(
        toast_open,
        message=fn() { "Saved" },
        id="w4b-toast",
      ),
      @components.breadcrumb_bar(
        [("Home", fn() { () }), ("Docs", fn() { () })],
        id="w4b-bc",
      ),
      @components.segmented_control(
        [("a", "Alpha"), ("b", "Beta")],
        seg,
        id="w4b-seg",
      ),
      @components.popover(
        pop_open,
        trigger=@view.text("Trig"),
        content=fn() { @view.text("Pop") },
        id="w4b-pop",
      ),
      @components.calendar_grid(cal, id="w4b-cal"),
      @components.text_area(note, label="Note", id="w4b-ta"),
    ])
  }
  let m_def = @view.mount_view_tree(
    trace_def.sink(),
    supports_classes=true,
    render_all,
  )
  let mut saw_lg_h = false
  let mut saw_lg_txt = false
  for _id, cls in trace_def.classes {
    assert_eq(cls.contains("bg-slate-"), false)
    assert_eq(cls.contains("text-white"), false)
    if cls.contains("h-(--control-h-lg)") {
      saw_lg_h = true
    }
    if cls.contains("text-sm") && cls.contains("font-bold") {
      saw_lg_txt = true
    }
  }
  assert_true(saw_lg_h)
  assert_true(saw_lg_txt)
  m_def.unmount()

  @view.reset_app_runtime()
  @view.set_app_design_system(@style.eightbit_design_system())
  let trace_eb = CompTraceSink::new()
  let m_eb = @view.mount_view_tree(
    trace_eb.sink(),
    supports_classes=true,
    render_all,
  )
  let mut eightbit_square_count = 0
  let mut eightbit_mono_count = 0
  for _id, cls in trace_eb.classes {
    if cls.contains("rounded-none") && cls.contains("corner-square") {
      eightbit_square_count += 1
    }
    if cls.contains("font-mono") {
      eightbit_mono_count += 1
    }
  }
  assert_true(eightbit_square_count >= 10)
  assert_true(eightbit_mono_count >= 10)
  m_eb.unmount()
  @view.reset_app_runtime()
}
