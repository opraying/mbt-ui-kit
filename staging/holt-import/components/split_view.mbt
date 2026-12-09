///|
/// Styled `split_view` and `dock_area` components built over `@state.SplitNode`
/// and `@state.DockAreaState`.

///|
pub fn split_view(
  first : () -> @view.ViewNode,
  second : () -> @view.ViewNode,
  size_px~ : @view.Signal[Double]? = None,
  axis~ : @state.SplitAxis = @state.Horizontal,
  min_size~ : Double = 120.0,
  max_size~ : Double = 600.0,
  total_extent~ : Double = 800.0,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let _ = palette
  let is_rtl = fn() -> Bool {
    @view.app_locale_signal().get().direction == @view.TextDirection::Rtl
  }
  let build_split = fn(size_sig : @view.Signal[Double]) -> @view.ViewNode {
    let drag_active : Ref[Bool] = { val: false, }
    let drag_start_size : Ref[Double] = { val: 240.0, }
    let drag_start_pos : Ref[Double] = { val: 0.0, }
    let pane1 = @view.view(
      id=if id != "" { id + "-first" } else { "" },
      class="overflow-hidden bg-elevated",
      children=[first()],
    )
    let pane2 = @view.view(
      id=if id != "" { id + "-second" } else { "" },
      class="flex-1 overflow-hidden bg-surface",
      children=[second()],
    )
    let sized_pane1 = match axis {
      @state.Horizontal =>
        pane1.dyn_prop(@core.PROP_WIDTH, fn() {
          @state.clamp_split_px(
            size_sig.get(),
            min_size,
            max_size,
            total_extent,
          )
        })
      @state.Vertical =>
        pane1.dyn_prop(@core.PROP_HEIGHT, fn() {
          @state.clamp_split_px(
            size_sig.get(),
            min_size,
            max_size,
            total_extent,
          )
        })
    }
    let divider_handle = @view.pressable(
        id=if id != "" { id + "-divider" } else { "" },
        class="items-center justify-center bg-line hover:bg-accent",
        on_click=Some(fn() {
          if !drag_active.val {
            size_sig.update(fn(cur) {
              let next = cur + 24.0
              if next > max_size {
                min_size
              } else {
                next
              }
            })
          }
        }),
        children=[],
      )
      .on_pointer_down(fn(lx, ly, _btn) {
        drag_active.val = true
        drag_start_size.val = size_sig.peek()
        drag_start_pos.val = match axis {
          @state.Horizontal => lx
          @state.Vertical => ly
        }
      })
      .on_pointer_move(fn(lx, ly) {
        if drag_active.val {
          let cur_pos = match axis {
            @state.Horizontal => lx
            @state.Vertical => ly
          }
          let raw_delta = cur_pos - drag_start_pos.val
          let delta = match axis {
            @state.Horizontal => if is_rtl() { -raw_delta } else { raw_delta }
            @state.Vertical => raw_delta
          }
          let next = @state.clamp_split_px(
            drag_start_size.val + delta,
            min_size,
            max_size,
            total_extent,
          )
          size_sig.set(next)
        }
      })
      .on_pointer_up(fn(_lx, _ly, _btn) { drag_active.val = false })
    let sized_divider = match axis {
      @state.Horizontal => divider_handle.w(@state.SPLIT_DIVIDER_PX).h_full()
      @state.Vertical => divider_handle.h(@state.SPLIT_DIVIDER_PX).w_full()
    }
    let root_cls = match axis {
      @state.Horizontal =>
        "w-full h-full flex-row items-stretch rounded-(--radius-control) border border-line overflow-hidden"
      @state.Vertical =>
        "w-full h-full flex-col items-stretch rounded-(--radius-control) border border-line overflow-hidden"
    }
    let root = @view.view(id~, class=root_cls, children=[
      sized_pane1, sized_divider, pane2,
    ])
    match axis {
      @state.Horizontal =>
        root.dyn_prop(@core.PROP_DIRECTION, fn() {
          if is_rtl() {
            1.0
          } else {
            0.0
          }
        })
      @state.Vertical => root
    }
  }
  match size_px {
    Some(s) => build_split(s)
    None =>
      @view.scoped(
        tag=if id != "" { "split_view:" + id } else { "split_view" },
        fn() { build_split(@view.create_signal(240.0)) },
      )
  }
}

///|
fn render_dock_panel(
  panel : @state.DockPanelState,
  render_leaf : (String) -> @view.ViewNode,
  pal : @theme.SemanticPalette,
) -> @view.ViewNode {
  match panel.info {
    @state.Panel(id~) => render_leaf(id)
    @state.Tabs(active_index~) => {
      if panel.children.length() == 0 {
        return @view.view(class="flex-1")
      }
      @view.scoped(tag="dock_tabs:" + panel.panel_name, fn() {
        let active_sig = @view.create_signal(
          active_index.max(0).min(panel.children.length() - 1),
        )
        let tab_bar : Array[@view.ViewNode] = []
        for i in 0..<panel.children.length() {
          let idx = i
          let tab_label = match panel.children[i].info {
            @state.Panel(id~) => id
            _ => panel.children[i].panel_name
          }
          tab_bar.push(
            @view.pressable(
              class="px-3 py-1 rounded-t-md",
              on_click=Some(fn() { active_sig.set(idx) }),
              children=[
                @view.text(tab_label, class="text-[12] font-semibold").text_color(
                  pal.label,
                ),
              ],
            ).dyn_bg(fn() {
              if active_sig.get() == idx {
                pal.raised
              } else {
                pal.panel
              }
            }),
          )
        }
        @view.column(class="w-full h-full flex-1", children=[
          @view.row(class="w-full px-2 pt-1 gap-1", children=tab_bar).bg(
            pal.panel,
          ),
          @view.dyn_view(fn() {
            let idx = active_sig.get()
            render_dock_panel(panel.children[idx], render_leaf, pal)
          }),
        ])
      })
    }
    @state.Stack(axis~, ..) => {
      let kids = panel.children.map(fn(c) {
        render_dock_panel(c, render_leaf, pal)
      })
      match axis {
        @state.Horizontal =>
          @view.row(class="w-full h-full flex-1 gap-1", children=kids)
        @state.Vertical =>
          @view.column(class="w-full h-full flex-1 gap-1", children=kids)
      }
    }
  }
}

///|
/// Styled multi-region DockArea built over `@state.DockAreaState`.
pub fn dock_area(
  state : @view.Signal[@state.DockAreaState],
  render_panel~ : (String) -> @view.ViewNode,
  palette~ : @theme.SemanticPalette? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let pal = match palette {
    Some(p) => p
    None => kit_default_palette()
  }
  @view.dyn_view(fn() {
    let st = state.get()
    let rtl = @view.app_locale_signal().get().direction ==
      @view.TextDirection::Rtl
    let middle_row : Array[@view.ViewNode] = []
    match st.left_dock {
      Some(d) if d.open =>
        middle_row.push(
          @view.view(
            id=if id != "" { id + "-left" } else { "" },
            class="h-full overflow-hidden",
            children=[render_dock_panel(d.panel, render_panel, pal)],
          )
          .w(d.size)
          .bg(pal.panel),
        )
      _ => ()
    }
    middle_row.push(
      @view.view(
        id=if id != "" { id + "-center" } else { "" },
        class="flex-1 h-full overflow-hidden",
        children=[render_dock_panel(st.center, render_panel, pal)],
      ).bg(pal.canvas),
    )
    match st.right_dock {
      Some(d) if d.open =>
        middle_row.push(
          @view.view(
            id=if id != "" { id + "-right" } else { "" },
            class="h-full overflow-hidden",
            children=[render_dock_panel(d.panel, render_panel, pal)],
          )
          .w(d.size)
          .bg(pal.panel),
        )
      _ => ()
    }
    let outer : Array[@view.ViewNode] = [
      @view.row(class="w-full flex-1 gap-1", children=middle_row).with_prop(
        @core.PROP_DIRECTION,
        if rtl {
          1.0
        } else {
          0.0
        },
      ),
    ]
    match st.bottom_dock {
      Some(d) if d.open =>
        outer.push(
          @view.view(
            id=if id != "" { id + "-bottom" } else { "" },
            class="w-full overflow-hidden",
            children=[render_dock_panel(d.panel, render_panel, pal)],
          )
          .h(d.size)
          .bg(pal.panel),
        )
      _ => ()
    }
    @view.column(id~, class="w-full h-full gap-1", children=outer).bg(
      pal.canvas,
    )
  })
}
