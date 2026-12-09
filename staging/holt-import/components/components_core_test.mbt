///|
priv struct KitTraceSink {
  mut next_id : Int32
  texts : Map[Int32, String]
  children : Map[Int32, Array[Int32]]
}

///|
fn KitTraceSink::new() -> KitTraceSink {
  let children : Map[Int32, Array[Int32]] = Map([])
  children.set(1, [])
  { next_id: 2, texts: Map([]), children, }
}

///|
fn KitTraceSink::sink(self : KitTraceSink) -> @view.TreeSink {
  {
    create_node: fn(_) {
      let id = self.next_id
      self.next_id = id + 1
      self.children.set(id, [])
      id
    },
    insert_before: fn(parent, child, before) {
      let arr = self.children.get(parent).unwrap_or([])
      arr.retain(fn(x) { x != child })
      if before > 0 {
        let mut idx = -1
        for i in 0..<arr.length() {
          if arr[i] == before {
            idx = i
            break
          }
        }
        if idx >= 0 {
          arr.insert(idx, child)
        } else {
          arr.push(child)
        }
      } else {
        arr.push(child)
      }
    },
    remove_child: fn(parent, child) {
      match self.children.get(parent) {
        Some(a) => a.retain(fn(x) { x != child })
        None => ()
      }
    },
    destroy_node: fn(id) {
      self.children.remove(id)
      self.texts.remove(id)
    },
    set_text: fn(id, t) { self.texts.set(id, t) },
    set_prop_num: fn(_, _, _) { () },
    set_prop_str: fn(_, _, _) { () },
    set_events: fn(_, _) { () },
    set_canvas_rgba: fn(_, _, _, _) { () },
    set_canvas_draw_batch: None,
    unset_prop_num: None,
    request_frame: fn() { () },
  }
}

///|
test "holt/components controls, overlays, and markdown_document render on native+js" {
  @view.reset_app_runtime()
  let trace = KitTraceSink::new()
  let checked = @view.create_signal(false)
  let modal_open = @view.create_signal(false)
  let tab = @view.create_signal(0)
  let acc_open = @view.create_signal(false)
  let mounted = @view.mount_view_tree(trace.sink(), fn() {
    @components.card(title="Kit Showcase", children=[
      @components.badge("v1", tone=@components.Success),
      @components.checkbox("Accept", checked, id="chk"),
      @components.tabs_bar([("a", "Alpha"), ("b", "Beta")], tab),
      @components.accordion_item("Details", acc_open, fn() {
        @view.text("expanded-body")
      }),
      @components.modal_dialog(modal_open, title="Confirm", body=fn() {
        @view.text("modal-inside")
      }),
      @components.markdown_document(
        "# Heading\n\nHello **MoonBit**!\n\n```mbt\nlet x = 1\n```\n",
      ),
    ])
  })

  let contains_text = fn(s : String) -> Bool {
    let mut hit = false
    trace.texts.each(fn(_k, v) { if v == s { hit = true } })
    hit
  }
  assert_true(contains_text("Kit Showcase"))
  assert_true(contains_text("Heading"))
  assert_true(contains_text("let x = 1"))
  assert_eq(contains_text("expanded-body"), false)

  acc_open.set(true)
  assert_true(contains_text("expanded-body"))

  modal_open.set(true)
  assert_true(contains_text("modal-inside"))
  modal_open.set(false)
  assert_eq(contains_text("modal-inside"), false)

  mounted.unmount()
}

///|
test "holt/components Phase 8.2 full widget parity mount + tokenizers + charts" {
  @view.reset_app_runtime()
  let trace = KitTraceSink::new()
  let dt_cols = @state.TableColumns::new([
    @state.ColumnSpec::new("k", "Key", pin=@state.Left),
    @state.ColumnSpec::new("v", "Value", pin=@state.Center, grow=1.0),
  ])
  let tree_sel : @view.Signal[String?] = @view.create_signal(None)
  let sb_state = @state.SidebarShellState::new(
    [
      @state.SidebarSection::new("main", "Main", [
        @state.SidebarItem::new("home", "Home"),
      ]),
    ],
    selected_id="home",
  )
  let cmd_state = @state.CommandPaletteState::new([
    @state.CommandItem::new("save", "Save File", shortcut="Cmd+S"),
  ])
  let cmd_open = @view.create_signal(false)
  let sel_val = @view.create_signal("a")
  let step_val = @view.create_signal(2)
  let seg_val = @view.create_signal("day")
  let combo_state = @state.ComboboxState::new([
    @state.SelectOption::new("mbt", "MoonBit"),
  ])
  let date_val = @view.create_signal(@state.CalDate::new(2026, 11, 24))
  let time_val = @view.create_signal(@state.TimeOfDay::new(14, 30))
  let col_val = @view.create_signal(0x3b82f6U)
  let otp_state = @state.OtpState::new(length=4)
  let note_val = @view.create_signal("hello")
  let radio_val = @view.create_signal("r1")
  let form_pw = @form.Field::new("", name="pw")
  let dock_sig = @view.create_signal(
    @state.DockAreaState::new(@state.DockPanelState::leaf("editor")),
  )
  let tc = @theme.ThemeController::new()

  let mounted = @view.mount_view_tree(trace.sink(), fn() {
    @view.column(children=[
      @components.title_bar("Holt", theme=Some(tc)),
      @components.data_table(dt_cols, fn() {
        [@components.DataTableRow::new("r1", ["a", "1"])]
      }),
      @components.tree_view(
        fn() { [@state.TreeItem::new("n1", "Node1", "d")] },
        tree_sel,
      ),
      @components.split_view(fn() { @view.text("L") }, fn() { @view.text("R") }),
      @components.dock_area(dock_sig, render_panel=fn(k) { @view.text(k) }),
      @components.sidebar_shell(
        sb_state,
        fn() { @view.text("body") },
        theme=Some(tc),
      ),
      @components.command_palette(cmd_state, cmd_open),
      @components.select_dropdown(
        [@state.SelectOption::new("a", "Alpha")],
        sel_val,
      ),
      @components.stepper_control(step_val),
      @components.segmented_control([("day", "Day"), ("wk", "Week")], seg_val),
      @components.combobox(combo_state),
      @components.date_picker(date_val),
      @components.time_field(time_val),
      @components.color_picker(col_val),
      @components.otp_input(otp_state),
      @components.text_area(note_val, label="Notes", max_length=Some(100)),
      @components.progress_bar(fn() { 50.0 }, label="Build"),
      @components.progress_ring(fn() { 75.0 }),
      @components.spinner(label="Loading"),
      @components.radio_group([("r1", "One"), ("r2", "Two")], radio_val),
      @components.form_text_input(form_pw, label="Secret", secure=true),
      @components.metric_card("FPS", fn() { "60" }),
      @components.bar_chart([Some(10.0), Some(20.0), None]),
      @components.stacked_bar([
        @components.StackedSegment::new("JS", 4.0, @components.SeriesAccent),
        @components.StackedSegment::new(
          "Layout",
          6.0,
          @components.SeriesSuccess,
        ),
      ]),
      @components.frame_timeline(
        [{ stages: [2.0, 3.0], }],
        [@components.SeriesAccent, @components.SeriesSuccess],
        { start: 0, count: 1, },
      ),
      @components.code_view("fn main() { let x = 42 // hi\n}"),
    ])
  })

  let toks = @components.tokenize_code_line("let s = \"hi\" // comment")
  assert_true(toks.length() >= 4)
  assert_eq(toks[0].tone, @components.Keyword)
  let heights = @components.bar_heights([Some(5.0), Some(10.0)], 40.0)
  assert_eq(heights[1], 40.0)
  mounted.unmount()
}

///|
test "holt/components toggle_group, empty_state, and pagination render and update reactively" {
  @view.reset_app_runtime()
  let trace = KitTraceSink::new()
  let single = @view.create_signal(["notes"])
  let multi = @view.create_signal(["bold"])
  let page = @view.create_signal(5)
  let action_hits = Ref(0)

  // Verify pure pagination token windowing across start / middle / end / edge bounds
  assert_eq(@components.pagination_tokens(1, 0), [])
  assert_eq(@components.pagination_tokens(1, 3), [
    @components.Page(1),
    @components.Page(2),
    @components.Page(3),
  ])
  assert_eq(@components.pagination_tokens(5, 12), [
    @components.Page(1),
    @components.Ellipsis,
    @components.Page(4),
    @components.Page(5),
    @components.Page(6),
    @components.Ellipsis,
    @components.Page(12),
  ])
  assert_eq(@components.pagination_tokens(1, 12), [
    @components.Page(1),
    @components.Page(2),
    @components.Page(3),
    @components.Ellipsis,
    @components.Page(12),
  ])
  assert_eq(@components.pagination_tokens(12, 12), [
    @components.Page(1),
    @components.Ellipsis,
    @components.Page(10),
    @components.Page(11),
    @components.Page(12),
  ])

  let mounted = @view.mount_view_tree(trace.sink(), fn() {
    @view.column(children=[
      @components.toggle_group(
        [
          @components.ToggleItem::new("notes", "Notes"),
          @components.ToggleItem::new("proofs", "Proofs"),
          @components.ToggleItem::new("locked", "Locked", disabled=true),
        ],
        single,
        multiple=false,
        id="tg-single",
      ),
      @components.toggle_group(
        [
          @components.ToggleItem::new("bold", "Bold"),
          @components.ToggleItem::new("italic", "Italic"),
        ],
        multi,
        multiple=true,
        id="tg-multi",
      ),
      @components.empty_state(
        "No notes yet",
        description="Draft folder is empty.",
        icon=Some(@icons.IconId::Sparkles),
        action_label="New note",
        on_action=Some(fn() { action_hits.val = action_hits.val + 1 }),
        id="es-demo",
      ),
      @components.pagination(page, 12, id="pg-demo"),
    ])
  })

  let contains_text = fn(s : String) -> Bool {
    let mut hit = false
    trace.texts.each(fn(_k, v) { if v == s { hit = true } })
    hit
  }
  assert_true(contains_text("Notes"))
  assert_true(contains_text("Proofs"))
  assert_true(contains_text("Bold"))
  assert_true(contains_text("No notes yet"))
  assert_true(contains_text("Draft folder is empty."))
  assert_true(contains_text("New note"))
  assert_true(contains_text("Prev"))
  assert_true(contains_text("5"))
  assert_true(contains_text("…"))
  assert_true(contains_text("Next"))

  page.set(1)
  assert_true(contains_text("2"))
  page.set(12)
  assert_true(contains_text("11"))
  mounted.unmount()
}
