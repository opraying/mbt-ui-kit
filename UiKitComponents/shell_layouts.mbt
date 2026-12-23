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
/// Two panes with a line between them that can be moved: dragged, stepped with
/// the arrow keys (Shift for bigger steps, Home and End for the limits) and put
/// back with a double click. The first pane keeps its size when the view
/// changes its own; the second gets the rest, and never less than
/// `min_second_size`.
///
/// It draws nothing but the line. `total_extent` is only a stand-in until the
/// view has been laid out once.
pub fn[Msg, R] split_view(
  first : () -> @Ui.ViewNode[Msg, R],
  second : () -> @Ui.ViewNode[Msg, R],
  size_px? : @Ui.Bind[Double],
  initial_size_px~ : Double = 240.0,
  axis~ : @behaviors.SplitAxis = @behaviors.Horizontal,
  min_size~ : Double = 120.0,
  max_size~ : Double = 600.0,
  min_second_size~ : Double = 0.0,
  total_extent~ : Double = 800.0,
  rtl~ : Bool = false,
  testid~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let part_id = fn(name : String) {
    if testid.is_empty() {
      ""
    } else {
      testid + "-" + name
    }
  }
  @Ui.reactive_scoped(key="split:" + testid, fn() {
    let own = @Ui.owned_signal(initial_size_px)
    let extent = @Ui.owned_signal(total_extent)
    let get = fn() {
      match size_px {
        Some(bn) => bn.get()
        None => own.get()
      }
    }
    let set = fn(v : Double) {
      match size_px {
        Some(bn) => bn.set(v)
        None => ignore(own.set(v))
      }
    }
    let reset = match size_px {
      Some(bn) => bn.peek()
      None => initial_size_px
    }
    let edge : PaneEdge = {
      side: match axis {
        @behaviors.Horizontal => if rtl { AtLeft } else { AtRight }
        @behaviors.Vertical => AtBottom
      },
      get,
      set,
      clamp: fn(v) {
        @behaviors.clamp_split_px(
          v,
          min_size,
          max_size,
          extent.get(),
          divider_px=min_second_size,
        )
      },
      reset,
      label: "Resize",
      testid: part_id("divider"),
    }
    let root = @UiKitAuthoring.comp_with_identity(
        @Ui.ViewBuilder::make("ui:hstack"),
        testid,
        None,
        None,
      )
      .prop_str(
        "class",
        @skin.part_class(
          @skin.default_design(),
          match axis {
            @behaviors.Horizontal => "split.root"
            @behaviors.Vertical => "split.rootVertical"
          },
        ),
      )
      .on_ex("layout", fn(ev) {
        if parse_size(ev.value()) is Some((w, h)) {
          let now = if axis == @behaviors.Horizontal { w } else { h }
          if now > 0.0 && now != extent.peek() {
            ignore(extent.set(now))
          }
        }
        None
      })
    let root = if axis == @behaviors.Horizontal {
      root
      .attr("dir", if rtl { "rtl" } else { "ltr" })
      .attr("data-rtl", if rtl { "true" } else { "false" })
    } else {
      root
    }
    root.children([
      sized_pane(edge, first(), testid=part_id("first")),
      @UiKitAuthoring.comp_box(
        id=part_id("second"),
        class=@skin.part_class(@skin.default_design(), "split.pane"),
        children=[second()],
      ),
    ])
  })
}

///|
/// Where a panel stands in the state of its area. `read(track)` is `None`
/// once it is gone from there.
priv struct DockSpot {
  tab_id : (String) -> String
  read : (Bool) -> @behaviors.DockPanelState?
  write : (@behaviors.DockPanelState) -> Unit
}

///|
fn DockSpot::child(self : DockSpot, i : Int32) -> DockSpot {
  {
    tab_id: self.tab_id,
    read: fn(track) {
      match (self.read)(track) {
        Some(p) => p.children.get(i)
        None => None
      }
    },
    write: fn(next) {
      guard (self.read)(false) is Some(p) && i < p.children.length() else {
        return
      }
      let children = p.children.copy()
      children[i] = next
      (self.write)({ ..p, children, })
    },
  }
}

///|
fn DockSpot::active(
  self : DockSpot,
  track~ : Bool,
  initial : Int32,
  count : Int32,
) -> Int32 {
  let at = match (self.read)(track) {
    Some({ info: @behaviors.Tabs(active_index~), .. }) => active_index
    _ => initial
  }
  at.max(0).min(count - 1)
}

///|
fn[Msg, R] render_dock_panel(
  panel : @behaviors.DockPanelState,
  spot : DockSpot,
  render_leaf : (String) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  match panel.info {
    @behaviors.Panel(id~) => render_leaf(id)
    @behaviors.Tabs(active_index~) => {
      if panel.children.is_empty() {
        return @UiKitAuthoring.comp_box(class="flex-1")
      }
      let count = panel.children.length()
      let names = panel.children.map(fn(c) {
        match c.info {
          @behaviors.Panel(id~) => id
          _ => c.panel_name
        }
      })
      @Ui.reactive_scoped(key="dock_tabs:" + names.join("|"), fn() {
        // The state of the area says which one shows, so that a layout that was
        // saved comes back as it was left.
        let active = fn() { spot.active(track=true, active_index, count) }
        let tab_bar : Array[@Ui.ViewNode[Msg, R]] = []
        for i in 0..<panel.children.length() {
          let idx = i
          let tab_label = names[i]
          tab_bar.push(
            @UiKitAuthoring.comp_with_identity(
              @Ui.ViewBuilder::make("ui:row_button"),
              (spot.tab_id)(tab_label),
              None,
              None,
            )
            .attr("role", "tab")
            .dyn_attr("aria-selected", fn() { (active() == idx).to_string() })
            .dyn_attr("ui_prop:class", fn() {
              dock_part(
                if active() == idx {
                  "dock.tabActive"
                } else {
                  "dock.tab"
                },
              )
            })
            .on_ex("click", fn(_) {
              if (spot.read)(false) is Some(p) &&
                spot.active(track=false, active_index, count) != idx {
                (spot.write)({ ..p, info: @behaviors.Tabs(active_index=idx), })
              }
              None
            })
            .children([
              @UiKitAuthoring.comp_text(
                tab_label,
                class=dock_part("dock.tabLabel"),
              ),
            ]),
          )
        }
        let active_body = @Ui.reactive_dyn(
          key="dock-tabs-" + panel.panel_name,
          fn() {
            let idx = active()
            render_dock_panel(panel.children[idx], spot.child(idx), render_leaf)
          },
        )
        @UiKitAuthoring.comp_col(class="w-full h-full flex-1", children=[
          @Ui.ViewBuilder::make("ui:hstack")
          .prop_str("class", dock_part("dock.tabs"))
          .attr("role", "tablist")
          .children(tab_bar),
          // The room below the tabs, however little: what is too tall is cut off
          // at the bottom and does not slide under them.
          @UiKitAuthoring.comp_col(
            class="w-full flex-1 basis-0 min-h-0 overflow-hidden",
            children=[active_body],
          ),
        ])
      })
    }
    @behaviors.Stack(sizes~, axis~) => {
      // Shares of the room, as they were saved.
      let kids = panel.children.mapi(fn(i, c) {
        let line = match (i, axis) {
          (0, _) => ""
          (_, @behaviors.Horizontal) => " border-l border-border"
          (_, @behaviors.Vertical) => " border-t border-border"
        }
        @Ui.ViewBuilder::make("ui:vstack")
        .prop_str("class", "basis-0 min-w-0 min-h-0 overflow-hidden" + line)
        .prop_num(
          "flex_grow",
          if i < sizes.length() && sizes[i] > 0.0 {
            sizes[i]
          } else {
            1.0
          },
        )
        .children([render_dock_panel(c, spot.child(i), render_leaf)])
      })
      match axis {
        @behaviors.Horizontal =>
          @UiKitAuthoring.comp_row(class="w-full h-full flex-1", children=kids)
        @behaviors.Vertical =>
          @UiKitAuthoring.comp_col(class="w-full h-full flex-1", children=kids)
      }
    }
  }
}

///|
fn dock_part(key : String) -> String {
  @skin.part_class(@skin.default_design(), key)
}

///|
/// A centre with panels docked to its edges. The open panels are resized like
/// the panes of a `split_view`; `state` gets the new size when the drag ends,
/// so the panels are not built anew on the way.
pub fn[Msg, R] dock_area(
  state : @Ui.Bind[@behaviors.DockAreaState],
  render_panel~ : (String) -> @Ui.ViewNode[Msg, R],
  rtl~ : Bool = false,
  testid~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let part_id = fn(name : String) {
    if testid.is_empty() {
      ""
    } else {
      testid + "-" + name
    }
  }
  let tab_id = fn(name : String) { part_id("tab-" + name) }
  @Ui.reactive_scoped(key="dock:" + testid, fn() {
    let width = @Ui.owned_signal(0.0)
    let height = @Ui.owned_signal(0.0)
    let live = [
      @Ui.owned_signal(0.0),
      @Ui.owned_signal(0.0),
      @Ui.owned_signal(0.0),
    ]
    let docked = fn(d : @behaviors.DockEdgeState, name : String) {
      let (slot, side, room) = match d.placement {
        @behaviors.Right => (1, if rtl { AtRight } else { AtLeft }, width)
        @behaviors.Bottom => (2, AtTop, height)
        _ => (0, if rtl { AtLeft } else { AtRight }, width)
      }
      let size = live[slot]
      if size.peek() != d.size {
        ignore(size.set(d.size))
      }
      let edge : PaneEdge = {
        side,
        get: fn() { size.get() },
        set: fn(v) { ignore(size.set(v)) },
        clamp: fn(v) {
          @behaviors.clamp_split_px(
            v,
            @behaviors.DOCK_MIN_SIZE,
            1.0e6,
            room.get(),
            divider_px=@behaviors.DOCK_MIN_SIZE,
          )
        },
        reset: @behaviors.DOCK_DEFAULT_SIZE,
        label: "Resize \{name} panel",
        testid: part_id(name + "-divider"),
      }
      sized_pane(
        edge,
        render_dock_panel(
          d.panel,
          {
            tab_id,
            read: fn(track) {
              let st = if track { state.get() } else { state.peek() }
              st.edge(d.placement).map(fn(e) { e.panel })
            },
            write: fn(panel) {
              state.set(state.peek().with_panel(d.placement, panel))
            },
          },
          render_panel,
        ),
        testid=part_id(name),
        on_settled=fn(v) {
          let st = state.peek()
          let next = st.resize_dock(d.placement, v)
          if next != st {
            state.set(next)
          }
        },
      )
    }
    @Ui.reactive_dyn(key="dock-" + testid, fn() {
      let st = state.get()
      let middle : Array[@Ui.ViewNode[Msg, R]] = []
      if st.left_dock is Some(d) && d.open {
        middle.push(docked(d, "left"))
      }
      middle.push(
        @UiKitAuthoring.comp_box(
          id=part_id("center"),
          class=dock_part("split.pane"),
          children=[
            render_dock_panel(
              st.center,
              {
                tab_id,
                read: fn(track) {
                  let st = if track { state.get() } else { state.peek() }
                  Some(st.center)
                },
                write: fn(panel) {
                  state.set(state.peek().with_panel(@behaviors.Center, panel))
                },
              },
              render_panel,
            ),
          ],
        ),
      )
      if st.right_dock is Some(d) && d.open {
        middle.push(docked(d, "right"))
      }
      let outer : Array[@Ui.ViewNode[Msg, R]] = [
        @Ui.ViewBuilder::make("ui:hstack")
        .prop_str("class", dock_part("dock.middle"))
        .attr("dir", if rtl { "rtl" } else { "ltr" })
        .children(middle),
      ]
      if st.bottom_dock is Some(d) && d.open {
        outer.push(docked(d, "bottom"))
      }
      @UiKitAuthoring.comp_with_identity(
        @Ui.ViewBuilder::make("ui:vstack"),
        testid,
        None,
        None,
      )
      .prop_str("class", dock_part("dock.root"))
      .on_ex("layout", fn(ev) {
        if parse_size(ev.value()) is Some((w, h)) {
          if w != width.peek() {
            ignore(width.set(w))
          }
          if h != height.peek() {
            ignore(height.set(h))
          }
        }
        None
      })
      .children(outer)
    })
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
                @UiKitAuthoring.with_kit_env(fn(env) {
                  let color = env.palette().muted
                  @Ui.reactive_dyn(key="fold-" + s_id, fn() {
                    let _ = rev.get()
                    @UiKitAuthoring.fold_mark(sec.open, color~)
                  })
                }),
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
            @Ui.ViewBuilder::make("ui:vstack")
            .prop_str("class", "w-full gap-1 overflow-hidden")
            .dyn_attr("ui_prop:animate_layout", fn() {
              let _ = rev.get()
              sec.open.to_string()
            })
            .children(sec_children),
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
  let root_tag = if is_native_split { "ui:custom:sidebar" } else { "ui:hstack" }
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
