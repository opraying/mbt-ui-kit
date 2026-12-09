///|
/// Responsive Styled SidebarShell (`Plain` / `Inset`, `Auto` / `Split` /
/// `Drawer` / `NativeSplit`, collapsible rail, section headers, dual-side
/// safe-area inset avoidance, Presence drawer transitions + Escape dismissal,
/// and live semantic theme tokens without remounting main content across
/// drawer toggles or orientation changes).

///|
pub fn sidebar_shell(
  state : @state.SidebarShellState,
  content : () -> @view.ViewNode,
  theme~ : @theme.ThemeController? = None,
  mode~ : @state.SidebarMode? = None,
  drawer_open~ : @view.Signal[Bool]? = None,
  safe_area_left~ : Bool = false,
  safe_area_right~ : Bool? = None,
  item_id_prefix~ : String = "",
  on_select~ : ((String) -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let _ = theme
  let eff_right = safe_area_right.unwrap_or(safe_area_left)
  let is_native_split = match mode {
    Some(@state.NativeSplit) => true
    Some(_) => false
    None => state.mode == @state.NativeSplit
  }
  @view.scoped_slot(
    content(),
    fn(content_slot, rev) {
      let is_rtl = fn() -> Bool {
        @view.app_locale_signal().get().direction == @view.TextDirection::Rtl
      }
      let resolve_is_drawer = fn() -> Bool {
        let eff = match mode {
          Some(explicit) =>
            match explicit {
              @state.Auto => @view.viewport_size().0 < state.breakpoint
              @state.Drawer => true
              @state.Split | @state.NativeSplit => false
            }
          None => state.is_drawer(@view.viewport_size().0)
        }
        eff
      }
      let is_drawer_open = fn() -> Bool {
        match drawer_open {
          Some(sig) => sig.get()
          None => {
            let _ = rev.get()
            state.drawer_open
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
          Some(sig) => sig.set(open)
          None => ()
        }
        rev.update(fn(x) { x + 1 })
      }
      let build_rail = fn(is_drawer : Bool) -> @view.ViewNode {
        let sec_nodes : Array[@view.ViewNode] = []
        for sec in state.sections {
          let s_id = sec.id
          let item_nodes : Array[@view.ViewNode] = []
          for it in sec.items {
            let item_id = it.id
            let item_badge = it.badge
            let item_test_id = if item_id_prefix != "" {
              "\{item_id_prefix}\{item_id}"
            } else if id != "" {
              "\{id}-item-\{item_id}"
            } else {
              ""
            }
            item_nodes.push(
              @view.pressable(
                id=item_test_id,
                class="w-full h-8 px-2.5 rounded-md flex-row items-center justify-between shrink-0",
                on_click=if it.disabled {
                  None
                } else {
                  Some(fn() {
                    ignore(state.select(item_id))
                    if is_drawer {
                      set_drawer_open(false)
                    } else {
                      rev.update(fn(x) { x + 1 })
                    }
                    match on_select {
                      Some(cb) => cb(item_id)
                      None => ()
                    }
                  })
                },
                children=[
                  @view.text(it.label, class="text-[12] font-semibold truncate").dyn_class(fn() {
                      let _ = rev.get()
                      if it.disabled {
                        "text-muted"
                      } else if state.selected_id == item_id {
                        "text-on-accent"
                      } else {
                        "text-label"
                      }
                    },
                  ),
                  if item_badge != "" {
                    @view.text(
                      item_badge,
                      class="text-[12] font-semibold shrink-0",
                    ).dyn_class(fn() {
                      let _ = rev.get()
                      if state.selected_id == item_id {
                        "text-on-accent"
                      } else {
                        "text-muted"
                      }
                    })
                  } else {
                    @view.view()
                  },
                ],
              ).dyn_class(fn() {
                let _ = rev.get()
                if state.selected_id == item_id {
                  "bg-accent"
                } else {
                  "bg-transparent hover:bg-hover"
                }
              }),
            )
          }
          let sec_children : Array[@view.ViewNode] = []
          if sec.title != "" {
            let header = @view.pressable(
              class="w-full px-2 py-1 flex-row items-center justify-between shrink-0",
              on_click=if sec.collapsible {
                Some(fn() {
                  ignore(state.toggle_section(s_id))
                  rev.update(fn(x) { x + 1 })
                })
              } else {
                None
              },
              children=[
                @view.text(sec.title, class="text-[12] font-bold text-muted"),
                if sec.collapsible {
                  @view.text_dyn(
                    fn() {
                      let _ = rev.get()
                      if sec.open {
                        "−"
                      } else {
                        "+"
                      }
                    },
                    class="text-[12] text-muted",
                  )
                } else {
                  @view.view()
                },
              ],
            )
            sec_children.push(header)
          }
          sec_children.push(
            @view.show(
              fn() {
                let _ = rev.get()
                sec.open || !sec.collapsible
              },
              fn() { @view.column(class="w-full gap-0.5", children=item_nodes) },
            ),
          )
          sec_nodes.push(
            @view.column(class="w-full gap-1", children=sec_children),
          )
        }
        let pad_cls = if is_drawer {
          "p-2 border-line shadow-lg"
        } else {
          match state.style {
            @state.Inset => "p-2 m-2 rounded-xl border border-line"
            @state.Plain => "p-2 border-line"
          }
        }
        let needs_edge_border = is_drawer || state.style == @state.Plain
        let base_w = if is_drawer {
          state.width.min(280.0)
        } else {
          state.width
        }
        let rail_id = if id != "" {
          if is_drawer {
            id + "-drawer-rail"
          } else {
            id + "-rail"
          }
        } else {
          ""
        }
        let rail_base = @view.scroll(
          id=rail_id,
          class="h-full shrink-0 gap-3 bg-surface \{pad_cls}",
          children=sec_nodes,
        )
        let rail = if needs_edge_border {
          rail_base.dyn_class(fn() {
            if is_rtl() {
              "border-l"
            } else {
              "border-r"
            }
          })
        } else {
          rail_base
        }
        if is_drawer && (safe_area_left || eff_right) {
          rail
          .dyn_prop(@core.PROP_WIDTH, fn() {
            let sa = @view.safe_area_insets()
            let rtl = is_rtl()
            let start_ins = if rtl {
              if eff_right {
                sa.right
              } else {
                0.0
              }
            } else if safe_area_left {
              sa.left
            } else {
              0.0
            }
            let end_ins = if rtl {
              if safe_area_left {
                sa.left
              } else {
                0.0
              }
            } else if eff_right {
              sa.right
            } else {
              0.0
            }
            let desired = base_w + start_ins
            let vw = @view.viewport_size().0
            let max_avail = (vw - end_ins - 48.0).max(160.0)
            desired.min(max_avail)
          })
          .dyn_prop(@core.PROP_PADDING_L, fn() {
            let rtl = is_rtl()
            8.0 +
            (if !rtl && safe_area_left {
              @view.safe_area_insets().left
            } else {
              0.0
            })
          })
          .dyn_prop(@core.PROP_PADDING_R, fn() {
            let rtl = is_rtl()
            8.0 +
            (if rtl && eff_right {
              @view.safe_area_insets().right
            } else {
              0.0
            })
          })
        } else if safe_area_left {
          rail
          .dyn_prop(@core.PROP_WIDTH, fn() {
            let sa = @view.safe_area_insets()
            base_w + (if is_rtl() { sa.right } else { sa.left })
          })
          .dyn_prop(@core.PROP_PADDING_L, fn() {
            8.0 + (if is_rtl() { 0.0 } else { @view.safe_area_insets().left })
          })
          .dyn_prop(@core.PROP_PADDING_R, fn() {
            8.0 + (if is_rtl() { @view.safe_area_insets().right } else { 0.0 })
          })
        } else {
          rail.w(base_w)
        }
      }

      let split_sidebar = @view.show(
        fn() {
          let _ = rev.get()
          !resolve_is_drawer() && !state.collapsed
        },
        fn() { build_rail(false) },
      )
      let drawer_overlay = @view.show(
        fn() { resolve_is_drawer() && is_drawer_open() },
        fn() {
          let lid = @view.on_key_press_scoped(fn(k) {
            if k == "Escape" {
              set_drawer_open(false)
            }
          })
          @view.on_cleanup(fn() { @view.remove_key_listener(lid) })
          let backdrop_base = @view.pressable(
            id=if id != "" { id + "-backdrop" } else { "" },
            class="flex-1 h-full bg-black/40",
            on_click=Some(fn() { set_drawer_open(false) }),
            children=[],
          )
          let backdrop = if eff_right {
            backdrop_base.dyn_prop(@core.PROP_PADDING_R, fn() {
              @view.safe_area_insets().right
            })
          } else {
            backdrop_base
          }
          @view.row(
            id=if id != "" { id + "-drawer-overlay" } else { "" },
            class="absolute inset-0 z-50",
            children=[build_rail(true), backdrop],
          )
          .dyn_prop(@core.PROP_DIRECTION, fn() {
            if is_rtl() {
              1.0
            } else {
              0.0
            }
          })
          .with_prop(@core.PROP_POS_TYPE, 1.0)
          .with_prop(@core.PROP_INSET_T, 0.0)
          .with_prop(@core.PROP_INSET_R, 0.0)
          .with_prop(@core.PROP_INSET_B, 0.0)
          .with_prop(@core.PROP_INSET_L, 0.0)
          .with_prop(@core.PROP_Z_INDEX, 50.0)
          .presence_enter(dur_ms=180.0, easing=5, scale_from=1.0)
          .presence_exit(dur_ms=140.0, easing=2, pop_layout=false, scale_to=1.0)
        },
      )
      let main_pad = match state.style {
        @state.Inset =>
          "flex-1 min-w-0 h-full m-2 rounded-xl overflow-hidden bg-canvas"
        @state.Plain => "flex-1 min-w-0 h-full overflow-hidden bg-canvas"
      }
      let mut content_view = @view.view(
        id=if id != "" { id + "-content" } else { "" },
        class=main_pad,
        children=[content_slot],
      )
      if safe_area_left {
        content_view = content_view.dyn_prop(@core.PROP_PADDING_L, fn() {
          let _ = rev.get()
          if is_rtl() || resolve_is_drawer() || state.collapsed {
            @view.safe_area_insets().left
          } else {
            0.0
          }
        })
      }
      if eff_right {
        content_view = content_view.dyn_prop(@core.PROP_PADDING_R, fn() {
          let _ = rev.get()
          if !is_rtl() || resolve_is_drawer() || state.collapsed {
            @view.safe_area_insets().right
          } else {
            0.0
          }
        })
      }
      let root = @view.view(
        id~,
        class="relative w-full h-full flex-row overflow-hidden bg-surface",
        children=[split_sidebar, content_view, drawer_overlay],
      ).dyn_prop(@core.PROP_DIRECTION, fn() { if is_rtl() { 1.0 } else { 0.0 } })
      if is_native_split {
        // Activate native split container (`@spec.NATIVE_WIDGET_SIDEBAR` ->
        // `NSSplitViewController` on macOS, `UISplitViewController` on iOS).
        // Non-Apple platforms and headless mode ignore this native kind and
        // gracefully render the flex-row `Split` layout above.
        root
        .with_prop(
          @core.PROP_NATIVE_KIND,
          @spec.NATIVE_WIDGET_SIDEBAR.to_double(),
        )
        .with_prop(@core.PROP_NATIVE_MIN, state.min_width)
        .with_prop(@core.PROP_NATIVE_MAX, state.max_width)
        .dyn_prop(@core.PROP_NATIVE_DATE_MODE, fn() {
          if is_rtl() {
            1.0
          } else {
            0.0
          }
        })
        .dyn_prop(@core.PROP_NATIVE_VALUE, fn() {
          let _ = rev.get()
          if state.collapsed {
            0.0
          } else {
            state.width
          }
        })
      } else {
        root
      }
    },
    tag=if id != "" { "sidebar_shell:" + id } else { "sidebar_shell" },
  )
}
