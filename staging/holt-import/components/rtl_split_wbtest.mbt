///|
/// White-box tests for RTL logical mirroring in `sidebar_shell`, `split_view`,
/// and `dock_area` when switching `L10nCatalog` between LTR (EN) and RTL (AR).

///|
priv struct RtlPropSink {
  mut next_id : Int32
  num_props : Map[Int32, Map[Int32, Double]]
  str_props : Map[Int32, Map[String, String]]
  ids : Map[String, Int32]
}

///|
fn RtlPropSink::new() -> RtlPropSink {
  { next_id: 2, num_props: Map([]), str_props: Map([]), ids: Map([]), }
}

///|
fn RtlPropSink::prop_num(
  self : RtlPropSink,
  node_id : Int32,
  prop : Int32,
) -> Double? {
  match self.num_props.get(node_id) {
    Some(m) => m.get(prop)
    None => None
  }
}

///|
fn RtlPropSink::sink(self : RtlPropSink) -> @view.TreeSink {
  {
    create_node: fn(_) {
      let id = self.next_id
      self.next_id = id + 1
      self.num_props.set(id, Map([]))
      self.str_props.set(id, Map([]))
      id
    },
    insert_before: fn(_, _, _) { () },
    remove_child: fn(_, _) { () },
    destroy_node: fn(id) {
      ignore(self.num_props.remove(id))
      ignore(self.str_props.remove(id))
    },
    set_text: fn(_, _) { () },
    set_prop_num: fn(id, prop, val) {
      let m = match self.num_props.get(id) {
        Some(existing) => existing
        None => {
          let fresh : Map[Int32, Double] = Map([])
          self.num_props.set(id, fresh)
          fresh
        }
      }
      m.set(prop, val)
    },
    set_prop_str: fn(id, prop, val) {
      let m = match self.str_props.get(id) {
        Some(existing) => existing
        None => {
          let fresh : Map[String, String] = Map([])
          self.str_props.set(id, fresh)
          fresh
        }
      }
      m.set(prop, val)
      if (prop == "id" || prop == "testID" || prop == "testId") && val != "" {
        self.ids.set(val, id)
      }
    },
    set_events: fn(_, _) { () },
    set_canvas_rgba: fn(_, _, _, _) { () },
    set_canvas_draw_batch: None,
    unset_prop_num: None,
    request_frame: fn() { () },
  }
}

///|
test "sidebar_shell mirrors PROP_DIRECTION and NativeSplit RTL flag on L10nCatalog AR switch" {
  @view.reset_app_runtime()
  let en = @view.L10nCatalog::new("en-US", [("nav", "Navigation")])
  let ar = @view.L10nCatalog::new("ar-SA", [("nav", "التنقل")])
  @view.set_app_locale(en)
  @view.set_viewport_size(1280.0, 800.0)
  let sink = RtlPropSink::new()
  let st = @state.SidebarShellState::new(
    [
      @state.SidebarSection::new("main", "Main", [
        @state.SidebarItem::new("home", "Home"),
      ]),
    ],
    mode=@state.NativeSplit,
    width=240.0,
  )
  let mounted = @view.mount_view_tree(sink.sink(), fn() {
    sidebar_shell(st, fn() { @view.text("Body") }, id="rtl-shell")
  })
  let shell_id = sink.ids.get("rtl-shell").unwrap()
  assert_eq(sink.prop_num(shell_id, @core.PROP_DIRECTION), Some(0.0))
  assert_eq(sink.prop_num(shell_id, @core.PROP_NATIVE_DATE_MODE), Some(0.0))

  // Switch L10nCatalog to Arabic (RTL): both layout direction and NativeSplit RTL mirror automatically.
  @view.set_app_locale(ar)
  assert_eq(sink.prop_num(shell_id, @core.PROP_DIRECTION), Some(1.0))
  assert_eq(sink.prop_num(shell_id, @core.PROP_NATIVE_DATE_MODE), Some(1.0))

  // Switch back to English (LTR).
  @view.set_app_locale(en)
  assert_eq(sink.prop_num(shell_id, @core.PROP_DIRECTION), Some(0.0))
  assert_eq(sink.prop_num(shell_id, @core.PROP_NATIVE_DATE_MODE), Some(0.0))
  mounted.unmount()
}

///|
test "split_view mirrors PROP_DIRECTION and reverses horizontal divider drag in RTL" {
  @view.reset_app_runtime()
  let en = @view.L10nCatalog::new("en", [])
  let ar = @view.L10nCatalog::new("ar", [])
  @view.set_app_locale(en)
  let sink = RtlPropSink::new()
  let size_sig = @view.create_signal(240.0)
  let mounted = @view.mount_view_tree(sink.sink(), fn() {
    split_view(
      fn() { @view.text("Primary") },
      fn() { @view.text("Secondary") },
      size_px=Some(size_sig),
      axis=@state.Horizontal,
      min_size=120.0,
      max_size=600.0,
      total_extent=800.0,
      id="rtl-split",
    )
  })
  let split_id = sink.ids.get("rtl-split").unwrap()
  let divider_id = sink.ids.get("rtl-split-divider").unwrap()
  assert_eq(sink.prop_num(split_id, @core.PROP_DIRECTION), Some(0.0))

  // LTR drag right (+40px) grows primary pane (240 -> 280).
  mounted.dispatch_ui_event(
    divider_id,
    @core.EVENT_KIND_PRESS_DOWN,
    "pointerDown",
    "240.0,50.0,0",
  )
  mounted.dispatch_ui_event(
    divider_id,
    @core.EVENT_KIND_MOUSE_MOVE,
    "pointerMove",
    "280.0,50.0,0",
  )
  mounted.dispatch_ui_event(
    divider_id,
    @core.EVENT_KIND_PRESS_UP,
    "pointerUp",
    "280.0,50.0,0",
  )
  assert_eq(size_sig.peek(), 280.0)

  // Switch to Arabic (RTL): PROP_DIRECTION flips to 1.0 and primary pane is on the right.
  @view.set_app_locale(ar)
  assert_eq(sink.prop_num(split_id, @core.PROP_DIRECTION), Some(1.0))

  // RTL drag left (-30px) grows right-side primary pane (280 -> 310).
  mounted.dispatch_ui_event(
    divider_id,
    @core.EVENT_KIND_PRESS_DOWN,
    "pointerDown",
    "520.0,50.0,0",
  )
  mounted.dispatch_ui_event(
    divider_id,
    @core.EVENT_KIND_MOUSE_MOVE,
    "pointerMove",
    "490.0,50.0,0",
  )
  mounted.dispatch_ui_event(
    divider_id,
    @core.EVENT_KIND_PRESS_UP,
    "pointerUp",
    "490.0,50.0,0",
  )
  assert_eq(size_sig.peek(), 310.0)

  // Restore LTR for subsequent tests.
  @view.set_app_locale(en)
  assert_eq(sink.prop_num(split_id, @core.PROP_DIRECTION), Some(0.0))
  mounted.unmount()
}
