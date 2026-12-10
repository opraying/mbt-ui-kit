///|
/// Semantic styled input & picker components (`holt/ui/components`):
/// `otp_input`, `stepper_control`, `select_dropdown`, `combobox`, `token_field`,
/// `segmented_control`, `calendar_grid`, `date_picker`, `time_field`, `text_area`.

///|
pub fn[Msg, R] otp_input(
  state : @UiKitBehaviors.OtpState,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_complete~ : ((String) -> Unit)? = None,
  id~ : String = "kit-otp",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  reactive_scoped(key="otp:" + id, fn() {
    let rev = owned_signal(0)
    let slots : Array[@Ui.ViewNode[Msg, R]] = []
    for i in 0..<state.length {
      let idx = i
      slots.push(
        comp_with_identity(
          @Ui.ViewBuilder::make("ui:text_field"),
          "\{id}-slot-\{idx}",
          None,
          None,
        )
        .attr("role", "textbox")
        .prop_str("value", state.digits[idx])
        .prop_str("placeholder", "•")
        .attr("placeholder", "•")
        .on_ex("input", fn(ev) {
          let v = ev.value()
          if v == "" {
            ignore(state.backspace_at(idx))
          } else {
            ignore(state.input_at(idx, v))
          }
          ignore(rev.set(rev.peek() + 1))
          if state.is_complete() {
            match on_complete {
              Some(cb) => cb(state.value())
              None => ()
            }
          }
          None
        })
        .dyn_attr("ui_prop:value", fn() {
          let _ = rev.get()
          state.digits[idx]
        })
        .dyn_attr("ui_prop:class", fn() {
          let _ = rev.get()
          let extra = if state.focused_idx == idx {
            "border-primary bg-card"
          } else {
            "border-border bg-background"
          }
          part_class("otp.slot", extra~)
        })
        .to_node(),
      )
    }
    comp_row(id~, class="items-center gap-2 self-start", children=slots)
  })
}

///|
pub fn[Msg, R] stepper_control(
  value : @Reactive.Signal[Int32],
  min~ : Int32 = 0,
  max~ : Int32 = 100,
  step~ : Int32 = 1,
  label~ : String = "",
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_change~ : ((Int32) -> Unit)? = None,
  id~ : String = "kit-stepper",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let dec = fn() {
    let next = (value.peek() - step).max(min)
    ignore(value.set(next))
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let inc = fn() {
    let next = (value.peek() + step).min(max)
    ignore(value.set(next))
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let segmented = comp_row(
    class=part_class("stepper.control", extra="items-center self-start"),
    children=[
      comp_pressable(
        id=id + "-dec",
        class=part_class("stepper.button"),
        on_click=Some(dec),
        children=[comp_text("-", class="text-[12px] font-bold text-foreground")],
      ),
      comp_box(class="w-[1px] h-[28px] bg-border"),
      comp_box(
        class=part_class("stepper.valueBox", extra="min-w-[36px] shrink-0"),
        children=[
          comp_dyn_text(
            fn() { "\{value.get()}" },
            class=part_class("stepper.valueText"),
          ),
        ],
      ),
      comp_box(class="w-[1px] h-[28px] bg-border"),
      comp_pressable(
        id=id + "-inc",
        class=part_class("stepper.button"),
        on_click=Some(inc),
        children=[comp_text("+", class="text-[12px] font-bold text-foreground")],
      ),
    ],
  )
  if label == "" {
    comp_row(id~, class="items-center self-start", children=[segmented])
  } else {
    comp_row(id~, class="items-center gap-3 self-start", children=[
      comp_text(label, class="text-[12px] font-semibold text-foreground"),
      segmented,
    ])
  }
}

///|
pub fn[Msg, R] select_dropdown(
  options : Array[@UiKitBehaviors.SelectOption],
  selected : @Reactive.Signal[String],
  placeholder~ : String = "Select...",
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  open~ : @Reactive.Signal[Bool]? = None,
  on_change~ : ((String) -> Unit)? = None,
  id~ : String = "kit-select",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let build_select = fn(
    open_sig : @Reactive.Signal[Bool],
  ) -> @Ui.ViewNode[Msg, R] {
    let display_label = fn() {
      let cur = selected.get()
      for opt in options {
        if opt.value == cur {
          return opt.label
        }
      }
      placeholder
    }
    let trigger = comp_pressable(
      id=id + "-trigger",
      class=part_class(
        "select.trigger",
        extra="h-[32px] px-3 justify-between self-start",
      ),
      role="combobox",
      on_click=Some(fn() { ignore(open_sig.set(!open_sig.peek())) }),
      children=[
        comp_dyn_text(
          display_label,
          class="text-[12px] font-medium text-foreground",
        ),
        comp_text("▾", class="text-[12px] text-muted-foreground"),
      ],
    )
    comp_col(children=[
      trigger,
      reactive_show(
        fn() { open_sig.get() },
        fn() {
          let rows : Array[@Ui.ViewNode[Msg, R]] = []
          for opt in options {
            let val = opt.value
            let opt_lbl = comp_text(
              opt.label,
              class=if opt.disabled {
                "text-[12px] text-muted-foreground"
              } else {
                "text-[12px] text-foreground"
              },
            )
            let check_lbl = comp_dyn_text(
              fn() { if selected.get() == val { "✓" } else { "" } },
              class="text-[12px] font-bold text-primary",
            )
            let mut b = comp_with_identity(
                @Ui.ViewBuilder::make("ui:row_button"),
                "\{id}-opt-\{val}",
                None,
                None,
              )
              .attr("role", "option")
              .dyn_attr("ui_prop:class", fn() {
                let extra = if selected.get() == val {
                  "justify-between px-2.5 bg-selection"
                } else {
                  "justify-between px-2.5 bg-transparent hover:bg-hover"
                }
                part_class("select.option", extra~)
              })
            if opt.disabled {
              b = b.prop_bool("disabled", true).attr("aria-disabled", "true")
            } else {
              b = b.on_ex("click", fn(_) {
                ignore(selected.set(val))
                ignore(open_sig.set(false))
                match on_change {
                  Some(cb) => cb(val)
                  None => ()
                }
                None
              })
            }
            rows.push(b.children([opt_lbl, check_lbl]))
          }
          let panel = comp_col(
            id=id + "-menu",
            class=part_class("select.panel", extra="w-full min-w-[160px]"),
            role="listbox",
            children=rows,
          )
          build_overlay_box(
            None,
            panel,
            Bottom,
            Start,
            4.0,
            fn() { ignore(open_sig.set(false)) },
            id,
          )
        },
        key="select-" + id,
      ),
    ])
  }
  match open {
    Some(s) => build_select(s)
    None =>
      reactive_scoped(key="select:" + id, fn() {
        build_select(owned_signal(false))
      })
  }
}

///|
pub fn[Msg, R] combobox(
  state : @UiKitBehaviors.ComboboxState,
  placeholder~ : String = "Search...",
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_select~ : ((String) -> Unit)? = None,
  id~ : String = "kit-combobox",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  reactive_scoped(key="combobox:" + id, fn() {
    let rev = owned_signal(0)
    let open_sig = owned_signal(state.open)
    let trigger = comp_row(
      id=id + "-box",
      class=part_class(
        "combobox.field",
        extra="h-[32px] min-w-[200px] px-2.5 gap-2 self-start",
      ),
      children=[
        comp_input(
          value=state.query,
          placeholder~,
          class="flex-1 h-[24px] text-[12px] text-foreground",
          on_input=Some(fn(v) {
            state.set_query(v)
            ignore(open_sig.set(true))
            ignore(rev.set(rev.peek() + 1))
          }),
          on_submit=Some(fn(_) {
            match state.commit_highlighted() {
              Some(v) => {
                ignore(open_sig.set(state.open))
                ignore(rev.set(rev.peek() + 1))
                match on_select {
                  Some(cb) => cb(v)
                  None => ()
                }
              }
              None => ()
            }
          }),
          value_fn=Some(fn() {
            let _ = rev.get()
            state.query
          }),
          id=id + "-input",
        ),
        comp_pressable(
          id=id + "-toggle",
          class="px-1.5 py-0.5 rounded-[4px] hover:bg-hover",
          on_click=Some(fn() {
            let next = !open_sig.peek()
            state.set_open(next)
            ignore(open_sig.set(next))
          }),
          children=[comp_text("▾", class="text-[12px] text-muted-foreground")],
        ),
      ],
    )
    comp_col(children=[
      trigger,
      reactive_show(
        fn() { open_sig.get() },
        fn() {
          reactive_dyn(key="combo-list-" + id, fn() {
            let _ = rev.get()
            let filtered = state.filtered_options()
            if filtered.is_empty() {
              return comp_col(
                id=id + "-popup",
                class=part_class("combobox.panel", extra="max-h-56"),
                children=[
                  comp_text(
                    "No matches.",
                    class="text-[12px] p-2 text-muted-foreground",
                  ),
                ],
              )
            }
            let rows : Array[@Ui.ViewNode[Msg, R]] = []
            for pair in filtered {
              let opt = pair.0
              let sel = state.selected.contains(opt.value)
              rows.push(
                comp_pressable(
                  id="\{id}-opt-\{opt.value}",
                  class=part_class(
                    "select.option",
                    extra=if sel {
                      "justify-between px-2.5 bg-selection"
                    } else {
                      "justify-between px-2.5 bg-transparent hover:bg-hover"
                    },
                  ),
                  disabled=opt.disabled,
                  on_click=Some(fn() {
                    ignore(state.toggle_value(opt.value))
                    ignore(open_sig.set(state.open))
                    ignore(rev.set(rev.peek() + 1))
                    match on_select {
                      Some(cb) => cb(opt.value)
                      None => ()
                    }
                  }),
                  children=[
                    comp_text(opt.label, class="text-[12px] text-foreground"),
                    comp_text(
                      if sel {
                        "✓"
                      } else {
                        ""
                      },
                      class="text-[12px] font-bold text-primary",
                    ),
                  ],
                ),
              )
            }
            let panel = comp_scroll(
              id=id + "-popup",
              class=part_class("combobox.panel", extra="max-h-56"),
              children=rows,
            )
            build_overlay_box(
              None,
              panel,
              Bottom,
              Start,
              4.0,
              fn() {
                state.set_open(false)
                ignore(open_sig.set(false))
              },
              id,
            )
          })
        },
        key="combo-" + id,
      ),
    ])
  })
}

///|
pub fn[Msg, R] token_field(
  state : @UiKitBehaviors.ComboboxState,
  placeholder~ : String = "Add token...",
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_change~ : ((Array[String]) -> Unit)? = None,
  id~ : String = "kit-token-field",
) -> @Ui.ViewNode[Msg, R] {
  let pal = resolve_kit_palette(palette)
  reactive_scoped(key="token_field:" + id, fn() {
    let rev = owned_signal(0)
    let fire = fn() {
      ignore(rev.set(rev.peek() + 1))
      match on_change {
        Some(cb) => cb(state.selected.copy())
        None => ()
      }
    }
    let chips_row = reactive_dyn(key="tokens-" + id, fn() {
      let _ = rev.get()
      let nodes : Array[@Ui.ViewNode[Msg, R]] = []
      for tok in state.selected {
        nodes.push(
          chip(
            "\{tok} ×",
            selected=true,
            on_click=Some(fn() {
              ignore(state.toggle_value(tok))
              fire()
            }),
            id="\{id}-tok-\{tok}",
          ),
        )
      }
      comp_row(class="w-full flex-wrap gap-1", children=nodes)
    })
    comp_col(
      id~,
      class="w-full p-2 rounded-[8px] border border-border bg-card gap-2",
      children=[
        chips_row,
        combobox(
          state,
          placeholder~,
          palette=Some(pal),
          on_select=Some(fn(_) { fire() }),
          id=id + "-combo",
        ),
      ],
    )
  })
}

///|
pub fn[Msg, R] segmented_control(
  segments : Array[(String, String)],
  selected : @Reactive.Signal[String],
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_change~ : ((String) -> Unit)? = None,
  id~ : String = "kit-segmented",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let nodes : Array[@Ui.ViewNode[Msg, R]] = []
  for seg in segments {
    let (key, label) = seg
    let lbl = @Ui.ViewBuilder::make("ui:label")
      .prop_str("text", label)
      .dyn_attr("ui_prop:class", fn() {
        let on = selected.get() == key
        part_class(
          "segment.label",
          extra=if on {
            "font-bold text-primary-foreground"
          } else {
            "text-foreground"
          },
        )
      })
      .text_child(label)
    nodes.push(
      comp_with_identity(
        @Ui.ViewBuilder::make("ui:row_button"),
        "\{id}-\{key}",
        None,
        None,
      )
      .attr("role", "tab")
      .dyn_attr("ui_prop:class", fn() {
        let on = selected.get() == key
        part_class(
          "segment.root",
          extra=if on { "bg-primary shadow-sm" } else { "" },
        )
      })
      .on_ex("click", fn(_) {
        ignore(selected.set(key))
        match on_change {
          Some(cb) => cb(key)
          None => ()
        }
        None
      })
      .children([lbl]),
    )
  }
  comp_row(id~, class=part_class("segment.track"), children=nodes)
}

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
pub fn[Msg, R] calendar_grid(
  selected : @Reactive.Signal[@UiKitBehaviors.CalDate],
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_select~ : ((@UiKitBehaviors.CalDate) -> Unit)? = None,
  id~ : String = "kit-calendar",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  reactive_scoped(key="calendar:" + id, fn() {
    let view_month = owned_signal(
      @UiKitBehaviors.CalDate::new(
        selected.peek().year,
        selected.peek().month,
        1,
      ),
    )
    let weekdays = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
    let header_days : Array[@Ui.ViewNode[Msg, R]] = []
    for wd in weekdays {
      header_days.push(
        comp_box(
          class="flex-1 min-w-[40px] h-[28px] items-center justify-center shrink-0",
          children=[
            comp_text(
              wd,
              class="w-[40px] text-[11px] font-semibold text-muted-foreground text-center",
            ),
          ],
        ),
      )
    }
    let month_body = reactive_dyn(key="cal-grid-" + id, fn() {
      let vm = view_month.get()
      let cells = @UiKitBehaviors.month_grid(vm.year, vm.month)
      let rows : Array[@Ui.ViewNode[Msg, R]] = []
      for r in 0..<6 {
        let row_cells : Array[@Ui.ViewNode[Msg, R]] = []
        for c in 0..<7 {
          let cell = cells[r * 7 + c]
          match cell {
            Some(d) => {
              let lbl = @Ui.ViewBuilder::make("ui:label")
                .prop_str("text", "\{d.day}")
                .dyn_attr("ui_prop:class", fn() {
                  if selected.get() == d {
                    "w-[40px] text-[12px] text-center font-bold text-primary-foreground"
                  } else {
                    "w-[40px] text-[12px] text-center font-medium text-foreground"
                  }
                })
                .text_child("\{d.day}")
              row_cells.push(
                comp_with_identity(
                  @Ui.ViewBuilder::make("ui:row_button"),
                  "\{id}-day-\{d.day}",
                  None,
                  None,
                )
                .attr("role", "gridcell")
                .dyn_attr("ui_prop:class", fn() {
                  let base = "flex-1 min-w-[40px] h-[32px] shrink-0 rounded-[6px] items-center justify-center "
                  if selected.get() == d {
                    base + "bg-primary"
                  } else {
                    base + "bg-transparent hover:bg-hover"
                  }
                })
                .on_ex("click", fn(_) {
                  ignore(selected.set(d))
                  match on_select {
                    Some(cb) => cb(d)
                    None => ()
                  }
                  None
                })
                .children([lbl]),
              )
            }
            None =>
              row_cells.push(
                comp_box(class="flex-1 min-w-[40px] h-[32px] shrink-0"),
              )
          }
        }
        rows.push(comp_row(class="w-full gap-1", children=row_cells))
      }
      comp_col(class="w-full gap-1", children=rows)
    })
    comp_col(
      id~,
      class=part_class(
        "calendar.root",
        extra="w-[328px] min-w-[328px] shrink-0 self-start",
      ),
      children=[
        comp_row(class="w-full items-center justify-between", children=[
          kit_button(
            "‹",
            size=Sm,
            variant=Ghost,
            on_click=Some(fn() {
              ignore(view_month.set(view_month.peek().add_months(-1)))
            }),
            id=id + "-prev",
          ),
          comp_dyn_text(
            fn() {
              let vm = view_month.get()
              "\{month_name(vm.month)} \{vm.year}"
            },
            class="text-[13px] font-semibold tracking-tight text-foreground",
          ),
          kit_button(
            "›",
            size=Sm,
            variant=Ghost,
            on_click=Some(fn() {
              ignore(view_month.set(view_month.peek().add_months(1)))
            }),
            id=id + "-next",
          ),
        ]),
        comp_row(class="w-full gap-1", children=header_days),
        month_body,
      ],
    )
  })
}

///|
pub fn[Msg, R] date_picker(
  selected : @Reactive.Signal[@UiKitBehaviors.CalDate],
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_change~ : ((@UiKitBehaviors.CalDate) -> Unit)? = None,
  id~ : String = "kit-date-picker",
) -> @Ui.ViewNode[Msg, R] {
  let pal = resolve_kit_palette(palette)
  reactive_scoped(key="date_picker:" + id, fn() {
    let open_sig = owned_signal(false)
    let trigger = comp_pressable(
      id=id + "-trigger",
      class=part_class(
        "select.trigger",
        extra="h-(--control-h-md) min-w-0 px-3 self-start",
      ),
      on_click=Some(fn() { ignore(open_sig.set(!open_sig.peek())) }),
      children=[
        comp_dyn_text(
          fn() { selected.get().format_iso() },
          class="text-[12px] font-mono font-semibold text-foreground",
        ),
        comp_text("📅", class="text-[12px]"),
      ],
    )
    comp_col(children=[
      trigger,
      reactive_show(
        fn() { open_sig.get() },
        fn() {
          build_overlay_box(
            None,
            calendar_grid(
              selected,
              palette=Some(pal),
              on_select=Some(fn(d) {
                ignore(open_sig.set(false))
                match on_change {
                  Some(cb) => cb(d)
                  None => ()
                }
              }),
              id=id + "-cal",
            ),
            Bottom,
            Start,
            4.0,
            fn() { ignore(open_sig.set(false)) },
            id,
          )
        },
        key="date-picker-" + id,
      ),
    ])
  })
}

///|
pub fn[Msg, R] time_field(
  time : @Reactive.Signal[@UiKitBehaviors.TimeOfDay],
  use_24h~ : Bool = true,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_change~ : ((@UiKitBehaviors.TimeOfDay) -> Unit)? = None,
  id~ : String = "kit-time-field",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let step_h = fn(delta : Int32) {
    let next = time.peek().step_hour(delta)
    ignore(time.set(next))
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let step_m = fn(delta : Int32) {
    let next = time.peek().step_minute(delta)
    ignore(time.set(next))
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  comp_row(
    id~,
    class="px-2 py-1.5 rounded-(--radius-control) border border-input bg-field items-center gap-2 self-start",
    children=[
      comp_row(class="items-center gap-1", children=[
        kit_button(
          "-",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() { step_h(-1) }),
          id=id + "-h-dec",
        ),
        comp_dyn_text(
          fn() {
            let t = time.get()
            if use_24h {
              "\{t.hour}"
            } else {
              let h12 = if t.hour % 12 == 0 { 12 } else { t.hour % 12 }
              "\{h12}"
            }
          },
          class="text-[13px] font-mono font-semibold tabular-nums min-w-[1.75rem] text-center text-foreground",
        ),
        kit_button(
          "+",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() { step_h(1) }),
          id=id + "-h-inc",
        ),
      ]),
      comp_text(":", class="text-[13px] font-semibold text-muted-foreground"),
      comp_row(class="items-center gap-1", children=[
        kit_button(
          "-",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() { step_m(-5) }),
          id=id + "-m-dec",
        ),
        comp_dyn_text(
          fn() {
            let m = time.get().minute
            if m < 10 {
              "0\{m}"
            } else {
              "\{m}"
            }
          },
          class="text-[13px] font-mono font-semibold tabular-nums min-w-[1.75rem] text-center text-foreground",
        ),
        kit_button(
          "+",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() { step_m(5) }),
          id=id + "-m-inc",
        ),
      ]),
      if use_24h {
        @Ui.ViewNode::empty()
      } else {
        comp_dyn_text(
          fn() { if time.get().hour < 12 { "AM" } else { "PM" } },
          class="text-[11px] font-semibold text-muted-foreground pl-1",
        )
      },
    ],
  )
}

///|
pub fn[Msg, R] text_area(
  value : @Reactive.Signal[String],
  label~ : String = "",
  placeholder~ : String = "",
  rows~ : Int32 = 4,
  max_length~ : Int32? = None,
  error_text~ : () -> String? = fn() { None },
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_input~ : ((String) -> Unit)? = None,
  id~ : String = "kit-textarea",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let min_h = (rows.max(2) * 20 + 16).to_double()
  let header_nodes : Array[@Ui.ViewNode[Msg, R]] = []
  if label != "" {
    header_nodes.push(
      comp_text(label, class="text-[12px] font-semibold text-foreground"),
    )
  }
  match max_length {
    Some(max_len) =>
      header_nodes.push(
        comp_dyn_text(
          fn() { "\{value.get().length()}/\{max_len}" },
          class="text-[12px] font-mono text-muted-foreground",
        ),
      )
    None => ()
  }
  let children : Array[@Ui.ViewNode[Msg, R]] = []
  if !header_nodes.is_empty() {
    children.push(
      comp_row(
        class="w-full items-center justify-between",
        children=header_nodes,
      ),
    )
  }
  let mut raw_inp = comp_with_identity(
      @Ui.ViewBuilder::make("ui:text_field"),
      id + "-input",
      None,
      None,
    )
    .attr("role", "textbox")
    .prop_str("value", value.peek())
    .prop_str("class", part_class("field.multi", extra="h-auto"))
    .prop_bool("multiline", true)
    .prop_num("min_height", min_h)
    .dyn_attr("ui_prop:value", fn() { value.get() })
    .on_ex("input", fn(ev) {
      let raw = ev.value()
      let next = match max_length {
        Some(limit) if raw.length() > limit => raw[:limit].to_owned()
        _ => raw
      }
      ignore(value.set(next))
      match on_input {
        Some(cb) => cb(next)
        None => ()
      }
      None
    })
  if !placeholder.is_empty() {
    raw_inp = raw_inp
      .attr("placeholder", placeholder)
      .prop_str("placeholder", placeholder)
  }
  children.push(raw_inp.to_node())
  children.push(
    reactive_show(
      fn() { error_text() is Some(_) },
      fn() {
        comp_dyn_text(
          fn() { error_text().unwrap_or("") },
          class=part_class("label.regular.danger.xs"),
        )
      },
      key="ta-err-" + id,
    ),
  )
  comp_col(id~, class=part_class("field.column"), children~)
}
