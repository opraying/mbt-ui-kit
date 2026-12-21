///|
/// Host-free styled shell layout components (`title_bar`, `split_view`,
/// `dock_area`, `sidebar_shell`) moved from `holt/UiComponents` into
/// `opraying/ui-kit/UiKitComponents` (v12). Uses `@Ui.Bind[T]`,
/// `@UiKitAuthoring.comp_*`, and Tailwind semantic tokens — zero host imports.

///|
fn parse_pan_deltas(raw : String) -> (Double, Double)? {
  let parts : Array[StringView] = []
  for part in raw.split(",") {
    parts.push(part)
  }
  if parts.length() < 6 {
    return None
  }
  let dx = @string.parse_double(parts[4]) catch { _ => return None }
  let dy = @string.parse_double(parts[5]) catch { _ => return None }
  Some((dx, dy))
}

///|
/// Window `TitleBar` with optional drag region (`__window_drag`), leading and
/// trailing slots, subtitle, and `window_active` dimming.
pub fn[Msg, R] title_bar(
  title : String,
  subtitle~ : String = "",
  leading~ : Array[@Ui.ViewNode[Msg, R]] = [],
  trailing~ : Array[@Ui.ViewNode[Msg, R]] = [],
  height~ : Double = 40.0,
  draggable~ : Bool = true,
  window_active~ : Bool = true,
  testid~ : String = "kit-title-bar",
) -> @Ui.ViewNode[Msg, R] {
  let title_cls = if window_active {
    "text-[12] font-bold truncate text-label"
  } else {
    "text-[12] font-bold truncate text-muted"
  }
  let cc : Array[@Ui.ViewNode[Msg, R]] = [
    @UiKitAuthoring.comp_text(title, class=title_cls),
  ]
  if subtitle != "" {
    cc.push(
      @UiKitAuthoring.comp_text(subtitle, class="text-[12] truncate text-muted"),
    )
  }
  let mut b = @UiKitAuthoring.comp_with_identity(
      @Ui.ViewBuilder::make("ui:hstack"),
      testid,
      None,
      None,
    )
    .prop_str(
      "class", "w-full px-3 items-center justify-between gap-3 bg-surface",
    )
    .prop_num("height", height)
  if draggable {
    b = b.prop_bool("__window_drag", true)
  }
  b.children([
    @UiKitAuthoring.comp_row(class="items-center gap-2", children=leading),
    @UiKitAuthoring.comp_row(class="items-center gap-2", children=cc),
    @UiKitAuthoring.comp_row(class="items-center gap-2", children=trailing),
  ])
}

///|
/// Styled resizable `SplitView` built over `@behaviors.clamp_split_px` and
/// `@Ui.Bind[Double]`.
pub fn[Msg, R] split_view(
  first : () -> @Ui.ViewNode[Msg, R],
  second : () -> @Ui.ViewNode[Msg, R],
  size_px? : @Ui.Bind[Double],
  initial_size_px~ : Double = 240.0,
  axis~ : @behaviors.SplitAxis = @behaviors.Horizontal,
  min_size~ : Double = 120.0,
  max_size~ : Double = 600.0,
  total_extent~ : Double = 800.0,
  rtl~ : Bool = false,
  testid~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let build_split = fn(
    get_size : () -> Double,
    peek_size : () -> Double,
    set_size : (Double) -> Unit,
  ) -> @Ui.ViewNode[Msg, R] {
    let drag_active : Ref[Bool] = { val: false, }
    let drag_start_size : Ref[Double] = { val: initial_size_px, }
    let pane1_builder = @UiKitAuthoring.comp_with_identity(
      @Ui.ViewBuilder::make("ui:vstack"),
      if testid != "" {
        testid + "-first"
      } else {
        ""
      },
      None,
      None,
    ).prop_str("class", "overflow-hidden bg-elevated")
    let sized_pane1 = match axis {
      @behaviors.Horizontal =>
        pane1_builder.dyn_attr("ui_prop:width", fn() {
          @behaviors.clamp_split_px(
            get_size(),
            min_size,
            max_size,
            total_extent,
          ).to_string()
        })
      @behaviors.Vertical =>
        pane1_builder.dyn_attr("ui_prop:height", fn() {
          @behaviors.clamp_split_px(
            get_size(),
            min_size,
            max_size,
            total_extent,
          ).to_string()
        })
    }
    let pane1 = sized_pane1.children([first()])
    let pane2 = @UiKitAuthoring.comp_box(
      id=if testid != "" { testid + "-second" } else { "" },
      class="flex-1 overflow-hidden bg-surface",
      children=[second()],
    )
    let apply_pan = fn(ev : @Ui.DomEventPayload) {
      match parse_pan_deltas(ev.value()) {
        Some((dx, dy)) => {
          let raw_delta = match axis {
            @behaviors.Horizontal => dx
            @behaviors.Vertical => dy
          }
          let delta = match axis {
            @behaviors.Horizontal => if rtl { -raw_delta } else { raw_delta }
            @behaviors.Vertical => raw_delta
          }
          let next = @behaviors.clamp_split_px(
            drag_start_size.val + delta,
            min_size,
            max_size,
            total_extent,
          )
          set_size(next)
        }
        None => ()
      }
    }
    let mut div_b = @UiKitAuthoring.comp_with_identity(
        @Ui.ViewBuilder::make("ui:row_button"),
        if testid != "" {
          testid + "-divider"
        } else {
          ""
        },
        None,
        None,
      )
      .attr("role", "separator")
      .prop_bool("pan_enabled", true)
      .prop_num("pan_threshold", 0.0)
      .prop_str(
        "pan_axis",
        match axis {
          @behaviors.Horizontal => "horizontal"
          @behaviors.Vertical => "vertical"
        },
      )
      .on_ex("click", fn(_) {
        if !drag_active.val {
          let cur = peek_size()
          let next = cur + 24.0
          set_size(if next > max_size { min_size } else { next })
        }
        None
      })
      .on_ex("pan_start", fn(ev) {
        drag_active.val = true
        drag_start_size.val = peek_size()
        apply_pan(ev)
        None
      })
      .on_ex("pan_move", fn(ev) {
        if drag_active.val {
          apply_pan(ev)
        }
        None
      })
      .on_ex("pan_end", fn(_) {
        drag_active.val = false
        None
      })
    div_b = match axis {
      @behaviors.Horizontal =>
        div_b
        .prop_num("width", @behaviors.SPLIT_DIVIDER_PX)
        .prop_str(
          "class", "h-full items-center justify-center bg-line hover:bg-accent",
        )
      @behaviors.Vertical =>
        div_b
        .prop_num("height", @behaviors.SPLIT_DIVIDER_PX)
        .prop_str(
          "class", "w-full items-center justify-center bg-line hover:bg-accent",
        )
    }
    let divider_node = div_b.to_node()
    let root_cls = match axis {
      @behaviors.Horizontal =>
        "w-full h-full flex-row items-stretch rounded-(--radius-control) border border-line overflow-hidden"
      @behaviors.Vertical =>
        "w-full h-full flex-col items-stretch rounded-(--radius-control) border border-line overflow-hidden"
    }
    let mut root_b = @UiKitAuthoring.comp_with_identity(
      @Ui.ViewBuilder::make("ui:hstack"),
      testid,
      None,
      None,
    ).prop_str("class", root_cls)
    if axis == @behaviors.Horizontal {
      let dir = if rtl { "rtl" } else { "ltr" }
      let rtl_str = if rtl { "true" } else { "false" }
      root_b = root_b.attr("dir", dir).attr("data-rtl", rtl_str)
    }
    root_b.children([pane1, divider_node, pane2])
  }
  match size_px {
    Some(bn) =>
      build_split(fn() { bn.get() }, fn() { bn.peek() }, fn(v) { bn.set(v) })
    None =>
      @Ui.reactive_scoped(key="split:" + testid, fn() {
        let sig = @Ui.owned_signal(initial_size_px)
        build_split(fn() { sig.get() }, fn() { sig.peek() }, fn(v) {
          ignore(sig.set(v))
        })
      })
  }
}

///|
fn[Msg, R] render_dock_panel(
  panel : @behaviors.DockPanelState,
  render_leaf : (String) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  match panel.info {
    @behaviors.Panel(id~) => render_leaf(id)
    @behaviors.Tabs(active_index~) => {
      if panel.children.is_empty() {
        return @UiKitAuthoring.comp_box(class="flex-1")
      }
      @Ui.reactive_scoped(key="dock_tabs:" + panel.panel_name, fn() {
        let active_sig = @Ui.owned_signal(
          active_index.max(0).min(panel.children.length() - 1),
        )
        let tab_bar : Array[@Ui.ViewNode[Msg, R]] = []
        for i in 0..<panel.children.length() {
          let idx = i
          let tab_label = match panel.children[i].info {
            @behaviors.Panel(id~) => id
            _ => panel.children[i].panel_name
          }
          tab_bar.push(
            @UiKitAuthoring.comp_with_identity(
              @Ui.ViewBuilder::make("ui:row_button"),
              "",
              None,
              None,
            )
            .attr("role", "tab")
            .dyn_attr("ui_prop:class", fn() {
              let bg_cls = if active_sig.get() == idx {
                "bg-elevated"
              } else {
                "bg-surface"
              }
              "px-3 py-1 rounded-t-md " + bg_cls
            })
            .on_ex("click", fn(_) {
              ignore(active_sig.set(idx))
              None
            })
            .children([
              @UiKitAuthoring.comp_text(
                tab_label,
                class="text-[12] font-semibold text-label",
              ),
            ]),
          )
        }
        let active_body = @Ui.reactive_dyn(
          key="dock-tabs-" + panel.panel_name,
          fn() {
            let idx = active_sig.get()
            render_dock_panel(panel.children[idx], render_leaf)
          },
        )
        @UiKitAuthoring.comp_col(class="w-full h-full flex-1", children=[
          @UiKitAuthoring.comp_row(
            class="w-full px-2 pt-1 gap-1 bg-surface",
            children=tab_bar,
          ),
          active_body,
        ])
      })
    }
    @behaviors.Stack(axis~, ..) => {
      let kids = panel.children.map(fn(c) {
        render_dock_panel(c, render_leaf)
      })
      match axis {
        @behaviors.Horizontal =>
          @UiKitAuthoring.comp_row(
            class="w-full h-full flex-1 gap-1",
            children=kids,
          )
        @behaviors.Vertical =>
          @UiKitAuthoring.comp_col(
            class="w-full h-full flex-1 gap-1",
            children=kids,
          )
      }
    }
  }
}

///|
/// Styled multi-region `DockArea` built over `@behaviors.DockAreaState` and
/// `@Ui.Bind`.
pub fn[Msg, R] dock_area(
  state : @Ui.Bind[@behaviors.DockAreaState],
  render_panel~ : (String) -> @Ui.ViewNode[Msg, R],
  rtl~ : Bool = false,
  testid~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  @Ui.reactive_dyn(key="dock-" + testid, fn() {
    let st = state.get()
    let middle_row : Array[@Ui.ViewNode[Msg, R]] = []
    match st.left_dock {
      Some(d) if d.open =>
        middle_row.push(
          @UiKitAuthoring.comp_box(
            id=if testid != "" { testid + "-left" } else { "" },
            class="h-full overflow-hidden bg-surface",
            width=Some(d.size),
            children=[render_dock_panel(d.panel, render_panel)],
          ),
        )
      _ => ()
    }
    middle_row.push(
      @UiKitAuthoring.comp_box(
        id=if testid != "" { testid + "-center" } else { "" },
        class="flex-1 h-full overflow-hidden bg-canvas",
        children=[render_dock_panel(st.center, render_panel)],
      ),
    )
    match st.right_dock {
      Some(d) if d.open =>
        middle_row.push(
          @UiKitAuthoring.comp_box(
            id=if testid != "" { testid + "-right" } else { "" },
            class="h-full overflow-hidden bg-surface",
            width=Some(d.size),
            children=[render_dock_panel(d.panel, render_panel)],
          ),
        )
      _ => ()
    }
    let dir = if rtl { "rtl" } else { "ltr" }
    let middle = @UiKitAuthoring.comp_with_identity(
        @Ui.ViewBuilder::make("ui:hstack"),
        "",
        None,
        None,
      )
      .prop_str("class", "w-full flex-1 gap-1")
      .attr("dir", dir)
      .children(middle_row)
    let outer : Array[@Ui.ViewNode[Msg, R]] = [middle]
    match st.bottom_dock {
      Some(d) if d.open =>
        outer.push(
          @UiKitAuthoring.comp_box(
            id=if testid != "" { testid + "-bottom" } else { "" },
            class="w-full overflow-hidden bg-surface",
            height=Some(d.size),
            children=[render_dock_panel(d.panel, render_panel)],
          ),
        )
      _ => ()
    }
    @UiKitAuthoring.comp_col(
      id=testid,
      class="w-full h-full gap-1 bg-canvas",
      children=outer,
    )
  })
}

///|
/// Responsive Styled `SidebarShell` (`Plain` / `Inset`, `Auto` / `Split` /
/// `Drawer` / `NativeSplit`, collapsible rail, section headers, safe-area
/// inset avoidance, and RTL mirroring without remounting `content()`).
pub fn[Msg, R] sidebar_shell(
  state : @behaviors.SidebarShellState,
  content : () -> @Ui.ViewNode[Msg, R],
  mode? : @behaviors.SidebarMode,
  drawer_open? : @Ui.Bind[Bool],
  initial_drawer_open~ : Bool = false,
  safe_area_left~ : Bool = false,
  rtl~ : Bool = false,
  viewport_width~ : Double = 1024.0,
  item_id_prefix~ : String = "",
  on_select? : (String) -> Unit,
  testid~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let content_slot = content()
  let is_native_split = match mode {
    Some(@behaviors.NativeSplit) => true
    Some(_) => false
    None => state.mode == @behaviors.NativeSplit
  }
  let resolve_is_drawer = fn() -> Bool {
    match mode {
      Some(explicit) =>
        match explicit {
          @behaviors.Auto => viewport_width < state.breakpoint
          @behaviors.Drawer => true
          @behaviors.Split | @behaviors.NativeSplit => false
        }
      None => state.is_drawer(viewport_width)
    }
  }
  let scoped_chrome = @Ui.reactive_scoped(
    key=if testid != "" { "sidebar-shell:" + testid } else { "sidebar-shell" },
    fn() {
      let rev = @Ui.owned_signal(0)
      let is_drawer_open = fn() -> Bool {
        match drawer_open {
          Some(bn) => bn.get()
          None => {
            let _ = rev.get()
            state.drawer_open || initial_drawer_open
          }
        }
      }
      let set_drawer_open = fn(open : Bool) -> Unit {
        if open {
          state.open_drawer()
        } else {
          state.close_drawer()
        }
        match drawer_open {
          Some(bn) => bn.set(open)
          None => ()
        }
        ignore(rev.set(rev.peek() + 1))
      }
      let build_rail = fn(is_drawer : Bool) -> @Ui.ViewNode[Msg, R] {
        let sec_nodes : Array[@Ui.ViewNode[Msg, R]] = []
        for sec in state.sections {
          let s_id = sec.id
          let item_nodes : Array[@Ui.ViewNode[Msg, R]] = []
          for it in sec.items {
            let item_id = it.id
            let item_badge = it.badge
            let item_test_id = if item_id_prefix != "" {
              "\{item_id_prefix}\{item_id}"
            } else if testid != "" {
              "\{testid}-item-\{item_id}"
            } else {
              ""
            }
            let lbl = @Ui.ViewBuilder::make("ui:label")
              .prop_str("text", it.label)
              .dyn_attr("ui_prop:class", fn() {
                let _ = rev.get()
                let color_cls = if it.disabled {
                  "text-muted"
                } else if state.selected_id == item_id {
                  "text-on-accent"
                } else {
                  "text-label"
                }
                "text-[12] font-semibold truncate " + color_cls
              })
              .text_child(it.label)
            let row_children : Array[@Ui.ViewNode[Msg, R]] = [lbl]
            if item_badge != "" {
              row_children.push(
                @Ui.ViewBuilder::make("ui:label")
                .prop_str("text", item_badge)
                .dyn_attr("ui_prop:class", fn() {
                  let _ = rev.get()
                  let color_cls = if state.selected_id == item_id {
                    "text-on-accent"
                  } else {
                    "text-muted"
                  }
                  "text-[12] font-semibold shrink-0 " + color_cls
                })
                .text_child(item_badge),
              )
            }
            let mut item_b = @UiKitAuthoring.comp_with_identity(
                @Ui.ViewBuilder::make("ui:row_button"),
                item_test_id,
                None,
                None,
              )
              .attr("role", "treeitem")
              .dyn_attr("ui_prop:class", fn() {
                let _ = rev.get()
                let base = "w-full h-8 px-2.5 rounded-md flex-row items-center justify-between shrink-0 "
                if state.selected_id == item_id {
                  base + "bg-accent"
                } else {
                  base + "bg-transparent hover:bg-hover"
                }
              })
            if it.disabled {
              item_b = item_b
                .prop_bool("disabled", true)
                .attr("aria-disabled", "true")
            } else {
              item_b = item_b.on_ex("click", fn(_) {
                ignore(state.select(item_id))
                if is_drawer {
                  set_drawer_open(false)
                } else {
                  ignore(rev.set(rev.peek() + 1))
                }
                match on_select {
                  Some(cb) => cb(item_id)
                  None => ()
                }
                None
              })
            }
            item_nodes.push(item_b.children(row_children))
          }
          let sec_children : Array[@Ui.ViewNode[Msg, R]] = []
          if sec.title != "" {
            let hdr_children : Array[@Ui.ViewNode[Msg, R]] = [
              @UiKitAuthoring.comp_text(
                sec.title,
                class="text-[12] font-bold text-muted",
              ),
            ]
            if sec.collapsible {
              hdr_children.push(
                @UiKitAuthoring.comp_dyn_text(
                  fn() {
                    let _ = rev.get()
                    if sec.open {
                      "−"
                    } else {
                      "+"
                    }
                  },
                  class="text-[12] text-muted",
                ),
              )
            }
            sec_children.push(
              @UiKitAuthoring.comp_pressable(
                class="w-full px-2 py-1 flex-row items-center justify-between shrink-0",
                on_click=if sec.collapsible {
                  Some(fn() {
                    ignore(state.toggle_section(s_id))
                    ignore(rev.set(rev.peek() + 1))
                  })
                } else {
                  None
                },
                children=hdr_children,
              ),
            )
          }
          sec_children.push(
            @Ui.reactive_show(
              fn() {
                let _ = rev.get()
                sec.open || !sec.collapsible
              },
              fn() {
                @UiKitAuthoring.comp_col(
                  class="w-full gap-0.5",
                  children=item_nodes,
                )
              },
              key="sec-" + s_id,
            ),
          )
          sec_nodes.push(
            @UiKitAuthoring.comp_col(
              class="w-full gap-1",
              children=sec_children,
            ),
          )
        }
        let pad_cls = if is_drawer {
          "p-2 border-line shadow-lg"
        } else {
          match state.style {
            @behaviors.Inset => "p-2 m-2 rounded-xl border border-line"
            @behaviors.Plain => "p-2 border-line"
          }
        }
        let needs_edge_border = is_drawer || state.style == @behaviors.Plain
        let base_w = if is_drawer {
          state.width.min(280.0)
        } else {
          state.width
        }
        let rail_id = if testid != "" {
          if is_drawer {
            testid + "-drawer-rail"
          } else {
            testid + "-rail"
          }
        } else {
          ""
        }
        let mut rail_b = @UiKitAuthoring.comp_with_identity(
            @Ui.ViewBuilder::make("ui:scroll"),
            rail_id,
            None,
            None,
          )
          .prop_bool("vertical", true)
          .prop_num("width", base_w)
        if safe_area_left {
          rail_b = rail_b.prop_bool("titlebar_safe_area", true)
        }
        if needs_edge_border {
          let border_cls = if rtl { " border-l" } else { " border-r" }
          rail_b = rail_b.prop_str(
            "class",
            "h-full shrink-0 gap-3 bg-surface \{pad_cls}" + border_cls,
          )
        } else {
          rail_b = rail_b.prop_str(
            "class",
            "h-full shrink-0 gap-3 bg-surface \{pad_cls}",
          )
        }
        rail_b.children(sec_nodes)
      }

      let split_sidebar = @Ui.reactive_show(
        fn() {
          let _ = rev.get()
          !resolve_is_drawer() && !state.collapsed
        },
        fn() { build_rail(false) },
        key="sidebar-split-" + testid,
      )
      let drawer_overlay = @Ui.reactive_show(
        fn() { resolve_is_drawer() && is_drawer_open() },
        fn() {
          let backdrop = @UiKitAuthoring.comp_pressable(
            id=if testid != "" { testid + "-backdrop" } else { "" },
            class="flex-1 h-full bg-black/40",
            role="presentation",
            on_click=Some(fn() { set_drawer_open(false) }),
          )
          @UiKitAuthoring.comp_with_identity(
            @Ui.ViewBuilder::make("ui:hstack"),
            if testid != "" {
              testid + "-drawer-overlay"
            } else {
              ""
            },
            None,
            None,
          )
          .prop_str("class", "fixed inset-0 z-50 w-full h-full")
          .attr("dir", if rtl { "rtl" } else { "ltr" })
          .on_ex("keydown", fn(ev) {
            if ev.key() == "Escape" {
              set_drawer_open(false)
            }
            None
          })
          .children([build_rail(true), backdrop])
        },
        key="sidebar-drawer-" + testid,
      )
      @Ui.ViewNode::fragment([split_sidebar, drawer_overlay])
    },
  )
  let main_pad = match state.style {
    @behaviors.Inset =>
      "flex-1 min-w-0 h-full m-2 rounded-xl overflow-hidden bg-canvas"
    @behaviors.Plain => "flex-1 min-w-0 h-full overflow-hidden bg-canvas"
  }
  let content_view = @UiKitAuthoring.comp_box(
    id=if testid != "" { testid + "-content" } else { "" },
    class=main_pad,
    children=[content_slot],
  )
  let root_tag = if is_native_split {
    "ui:custom:sidebar"
  } else {
    "ui:hstack"
  }
  let mut root_b = @UiKitAuthoring.comp_with_identity(
      @Ui.ViewBuilder::make(root_tag),
      testid,
      None,
      None,
    )
    .prop_str(
      "class", "relative w-full h-full flex-row overflow-hidden bg-surface",
    )
    .attr("dir", if rtl { "rtl" } else { "ltr" })
    .attr("data-rtl", if rtl { "true" } else { "false" })
  if is_native_split {
    root_b = root_b
      .prop_num("nativeKind", 19.0)
      .prop_num("nativeMin", state.min_width)
      .prop_num("nativeMax", state.max_width)
      .dyn_attr("data-native-value", fn() {
        if state.collapsed {
          "0"
        } else {
          state.width.to_string()
        }
      })
  }
  root_b.children([scoped_chrome, content_view])
}
