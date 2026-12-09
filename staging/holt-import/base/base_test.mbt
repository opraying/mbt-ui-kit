///|
priv struct BaseTestSink {
  mut next_id : Int32
  nodes : Map[Int32, Array[Int32]]
  classes : Map[Int32, String]
}

///|
fn BaseTestSink::new() -> BaseTestSink {
  let nodes : Map[Int32, Array[Int32]] = Map([])
  nodes.set(1, [])
  { next_id: 2, nodes, classes: Map([]), }
}

///|
fn BaseTestSink::sink(self : BaseTestSink) -> @view.TreeSink {
  {
    create_node: fn(_) {
      let id = self.next_id
      self.next_id = id + 1
      self.nodes.set(id, [])
      id
    },
    insert_before: fn(parent, child, _before) {
      let arr = self.nodes.get(parent).unwrap_or([])
      arr.push(child)
      self.nodes.set(parent, arr)
    },
    remove_child: fn(parent, child) {
      match self.nodes.get(parent) {
        Some(a) => a.retain(fn(x) { x != child })
        None => ()
      }
    },
    destroy_node: fn(id) { self.nodes.remove(id) |> ignore },
    set_text: fn(_, _) { () },
    set_prop_num: fn(_, _, _) { () },
    set_prop_str: fn(id, k, v) { if k == "class" { self.classes.set(id, v) } },
    set_events: fn(_, _) { () },
    set_canvas_rgba: fn(_, _, _, _) { () },
    set_canvas_draw_batch: None,
    unset_prop_num: None,
    request_frame: fn() { () },
  }
}

///|
test "holt/base headless element wrappers mount cleanly with named slots and classes" {
  @view.reset_app_runtime()
  let trace = BaseTestSink::new()
  let checked = @view.create_signal(true)
  let slider_val = @view.create_signal(42.0)
  let step_val = @view.create_signal(3.0)
  let mounted = @view.mount_view_tree(trace.sink(), supports_classes=true, fn() {
    @view.column(children=[
      @base.button(
        class="px-3 py-1 bg-accent",
        children=[@view.text("Press")],
        id="b-btn",
      ),
      @base.checkbox(
        fn() { checked.get() },
        indicator_class="w-[16] h-[16]",
        indicator=[@view.text("✓")],
        id="b-chk",
      ),
      @base.switch_toggle(
        fn() { checked.get() },
        track_class="w-[36] h-[20]",
        thumb_class="w-[14] h-[14]",
        id="b-sw",
      ),
      @base.slider(fn() { slider_val.get() }, min=0.0, max=100.0, id="b-sl"),
      @base.stepper(
        fn() { step_val.get() },
        decrement=[@view.text("-")],
        increment=[@view.text("+")],
        id="b-st",
      ),
    ])
  })
  assert_true(trace.nodes.length() > 5)
  let mut saw_btn_class = false
  trace.classes.each(fn(_, v) {
    if v.contains("bg-accent") {
      saw_btn_class = true
    }
  })
  assert_true(saw_btn_class)
  mounted.unmount()
}

///|
test "holt/base extended element wrappers mount cleanly" {
  @view.reset_app_runtime()
  let trace = BaseTestSink::new()
  let txt = @view.create_signal("hello")
  let open = @view.create_signal(false)
  let page = @view.create_signal(1)
  let idx = @view.create_signal(0)
  let sizes = @view.create_signal("1,1")
  let color = @view.create_signal("#2563EB")
  let time = @view.create_signal("14:30")
  let mounted = @view.mount_view_tree(trace.sink(), supports_classes=true, fn() {
    @view.column(children=[
      @base.toolbar(children=[
        @base.toolbar_group(children=[
          @base.link(href=Some("https://holt.dev"), children=[
            @view.text("Docs"),
          ]),
        ]),
      ]),
      @base.secure_field(fn() { txt.get() }, id="b-sec"),
      @base.text_area(fn() { txt.get() }, id="b-ta"),
      @base.color_well(fn() { Some(color.get()) }, id="b-cw"),
      @base.color_field(fn() { color.get() }, id="b-cf"),
      @base.time_field(fn() { time.get() }, id="b-tf"),
      @base.scroll_area(children=[@base.kbd("Cmd+K")]),
      @base.hover_card(fn() { open.get() }, content=[@view.text("Tip")], children=[
        @view.text("Trigger"),
      ]),
      @base.sheet(fn() { open.get() }, children=[@view.text("Sheet body")]),
      @base.toast(children=[@view.text("Saved")]),
      @base.carousel(fn() { idx.get() }, children=[@view.text("Slide 1")]),
      @base.resizable(fn() { sizes.get() }),
      @base.pagination(fn() { page.get() }, total_pages=5),
      @base.table(children=[
        @base.table_header(children=[
          @base.table_row(children=[
            @base.table_head(children=[@view.text("H")]),
          ]),
        ]),
        @base.table_body(children=[
          @base.table_row(children=[
            @base.table_cell(children=[@view.text("C")]),
          ]),
        ]),
      ]),
    ])
  })
  assert_true(trace.nodes.length() > 15)
  mounted.unmount()
}
