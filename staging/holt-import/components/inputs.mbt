///|
/// Semantic styled input & picker components (`holt/components`):
/// `otp_input`, `stepper_control`, `select_dropdown`, `combobox`, `token_field`,
/// `segmented_control`, `calendar_grid`, `date_picker`, `time_field`, `text_area`.

///|
pub fn otp_input(
  state : @state.OtpState,
  palette~ : @theme.SemanticPalette? = None,
  on_complete~ : ((String) -> Unit)? = None,
  id~ : String = "kit-otp",
) -> @view.ViewNode {
  let _ = palette
  @view.scoped(tag="otp:" + id, fn() {
    let rev = @view.create_signal(0)
    let slots : Array[@view.ViewNode] = []
    for i in 0..<state.length {
      let idx = i
      slots.push(
        @view.input(
          value=state.digits[idx],
          placeholder="•",
          class=part_class("otp.slot"),
          on_input=Some(fn(v) {
            if v == "" {
              ignore(state.backspace_at(idx))
            } else {
              ignore(state.input_at(idx, v))
            }
            rev.update(fn(x) { x + 1 })
            if state.is_complete() {
              match on_complete {
                Some(cb) => cb(state.value())
                None => ()
              }
            }
          }),
          id="\{id}-slot-\{idx}",
        )
        .dyn_str_prop("value", fn() {
          let _ = rev.get()
          state.digits[idx]
        })
        .dyn_class(fn() {
          let _ = rev.get()
          if state.focused_idx == idx {
            "border-accent bg-surface"
          } else {
            "border-line bg-canvas"
          }
        }),
      )
    }
    @view.row(id~, class="items-center gap-2 self-start", children=slots)
  })
}

///|
pub fn stepper_control(
  value : @view.Signal[Int32],
  min~ : Int32 = 0,
  max~ : Int32 = 100,
  step~ : Int32 = 1,
  label~ : String = "",
  palette~ : @theme.SemanticPalette? = None,
  on_change~ : ((Int32) -> Unit)? = None,
  id~ : String = "kit-stepper",
) -> @view.ViewNode {
  let _ = palette
  let dec = fn() {
    let next = (value.peek() - step).max(min)
    value.set(next)
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let inc = fn() {
    let next = (value.peek() + step).min(max)
    value.set(next)
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let segmented = @view.row(
    class=part_class("stepper.control", extra="items-center self-start"),
    children=[
      @view.pressable(
        id=id + "-dec",
        class=part_class("stepper.button"),
        on_click=Some(dec),
        children=[@view.text("-", class="text-[12] font-bold text-label")],
      ),
      @view.view(class="w-[1] h-[28] bg-line"),
      @view.view(
        class=part_class("stepper.valueBox", extra="min-w-[36] shrink-0"),
        children=[
          @view.text_dyn(
            fn() { "\{value.get()}" },
            class=part_class("stepper.valueText"),
          ),
        ],
      ),
      @view.view(class="w-[1] h-[28] bg-line"),
      @view.pressable(
        id=id + "-inc",
        class=part_class("stepper.button"),
        on_click=Some(inc),
        children=[@view.text("+", class="text-[12] font-bold text-label")],
      ),
    ],
  )
  if label == "" {
    @view.row(id~, class="items-center self-start", children=[segmented])
  } else {
    @view.row(id~, class="items-center gap-3 self-start", children=[
      @view.text(label, class="text-[12] font-semibold text-label"),
      segmented,
    ])
  }
}

///|
pub fn select_dropdown(
  options : Array[@state.SelectOption],
  selected : @view.Signal[String],
  placeholder~ : String = "Select...",
  palette~ : @theme.SemanticPalette? = None,
  open~ : @view.Signal[Bool]? = None,
  on_change~ : ((String) -> Unit)? = None,
  id~ : String = "kit-select",
) -> @view.ViewNode {
  let _ = palette
  let build_select = fn(open_sig : @view.Signal[Bool]) -> @view.ViewNode {
    let display_label = fn() {
      let cur = selected.get()
      for opt in options {
        if opt.value == cur {
          return opt.label
        }
      }
      placeholder
    }
    let trigger = @view.pressable(
      id=id + "-trigger",
      class=part_class(
        "select.trigger",
        extra="h-[32] px-3 justify-between self-start",
      ),
      on_click=Some(fn() { open_sig.update(fn(b) { !b }) }),
      children=[
        @view.text_dyn(display_label, class="text-[12] font-medium text-label"),
        @view.text("▾", class="text-[12] text-muted"),
      ],
    ).str_prop("accessibilityRole", @a11y.normalize_role("combobox"))
    @view.overlay_node(
      fn() { open_sig.get() },
      fn() {
        let rows : Array[@view.ViewNode] = []
        for opt in options {
          let val = opt.value
          rows.push(
            @view.pressable(
              id="\{id}-opt-\{val}",
              class=part_class("select.option", extra="justify-between px-2.5"),
              on_click=if opt.disabled {
                None
              } else {
                Some(fn() {
                  selected.set(val)
                  open_sig.set(false)
                  match on_change {
                    Some(cb) => cb(val)
                    None => ()
                  }
                })
              },
              children=[
                @view.text(
                  opt.label,
                  class=if opt.disabled {
                    "text-[12] text-muted"
                  } else {
                    "text-[12] text-label"
                  },
                ),
                @view.text_dyn(
                  fn() { if selected.get() == val { "✓" } else { "" } },
                  class="text-[12] font-bold text-accent",
                ),
              ],
            ).dyn_class(fn() {
              if selected.get() == val {
                "bg-selection"
              } else {
                "bg-transparent hover:bg-hover"
              }
            }),
          )
        }
        @view.column(
          id=id + "-menu",
          class=part_class("select.panel", extra="w-full min-w-[160]"),
          children=rows,
        )
      },
      trigger=Some(trigger),
      match_anchor_width=true,
      outside_press=true,
      escape_close=true,
      on_close=Some(fn() { open_sig.set(false) }),
      id=id + "-overlay",
    )
  }
  match open {
    Some(s) => build_select(s)
    None =>
      @view.scoped(tag="select:" + id, fn() {
        build_select(@view.create_signal(false))
      })
  }
}

///|
pub fn combobox(
  state : @state.ComboboxState,
  placeholder~ : String = "Search...",
  palette~ : @theme.SemanticPalette? = None,
  on_select~ : ((String) -> Unit)? = None,
  id~ : String = "kit-combobox",
) -> @view.ViewNode {
  let _ = palette
  @view.scoped(tag="combobox:" + id, fn() {
    let rev = @view.create_signal(0)
    let open_sig = @view.create_signal(state.open)
    let trigger = @view.row(
      id=id + "-box",
      class=part_class(
        "combobox.field",
        extra="h-[32] min-w-[200] px-2.5 gap-2 self-start",
      ),
      children=[
        @view.input(
          value=state.query,
          placeholder~,
          class="flex-1 h-[24] text-[12] text-label",
          on_input=Some(fn(v) {
            state.set_query(v)
            open_sig.set(true)
            rev.update(fn(x) { x + 1 })
          }),
          on_submit=Some(fn(_) {
            match state.commit_highlighted() {
              Some(v) => {
                open_sig.set(state.open)
                rev.update(fn(x) { x + 1 })
                match on_select {
                  Some(cb) => cb(v)
                  None => ()
                }
              }
              None => ()
            }
          }),
          id=id + "-input",
        ).dyn_str_prop("value", fn() {
          let _ = rev.get()
          state.query
        }),
        @view.pressable(
          id=id + "-toggle",
          class="px-1.5 py-0.5 rounded-[4] hover:bg-hover",
          on_click=Some(fn() {
            let next = !open_sig.peek()
            state.set_open(next)
            open_sig.set(next)
          }),
          children=[@view.text("▾", class="text-[12] text-muted")],
        ),
      ],
    )
    @view.overlay_node(
      fn() { open_sig.get() },
      fn() {
        let filtered = @view.create_computed(fn() {
          let _ = rev.get()
          state.filtered_options()
        })
        @view.scroll(
          id=id + "-popup",
          class=part_class("combobox.panel", extra="max-h-56"),
          children=[
            @view.for_each(
              fn() { filtered.get() },
              key=fn(pair) { pair.0.value },
              render=fn(pair, _idx) {
                let opt = pair.0
                @view.pressable(
                  id="\{id}-opt-\{opt.value}",
                  class=part_class(
                    "select.option",
                    extra="justify-between px-2.5",
                  ),
                  on_click=if opt.disabled {
                    None
                  } else {
                    Some(fn() {
                      ignore(state.toggle_value(opt.value))
                      open_sig.set(state.open)
                      rev.update(fn(x) { x + 1 })
                      match on_select {
                        Some(cb) => cb(opt.value)
                        None => ()
                      }
                    })
                  },
                  children=[
                    @view.text(opt.label, class="text-[12] text-label"),
                    @view.text_dyn(
                      fn() {
                        let _ = rev.get()
                        if state.selected.contains(opt.value) {
                          "✓"
                        } else {
                          ""
                        }
                      },
                      class="text-[12] font-bold text-accent",
                    ),
                  ],
                ).dyn_class(fn() {
                  let _ = rev.get()
                  if state.selected.contains(opt.value) {
                    "bg-selection"
                  } else {
                    "bg-transparent hover:bg-hover"
                  }
                })
              },
              fallback=Some(fn() {
                @view.text("No matches.", class="text-[12] p-2 text-muted")
              }),
            ),
          ],
        )
      },
      trigger=Some(trigger),
      match_anchor_width=true,
      outside_press=true,
      escape_close=true,
      on_close=Some(fn() {
        state.set_open(false)
        open_sig.set(false)
      }),
      id=id + "-overlay",
    )
  })
}

///|
pub fn token_field(
  state : @state.ComboboxState,
  placeholder~ : String = "Add token...",
  palette~ : @theme.SemanticPalette? = None,
  on_change~ : ((Array[String]) -> Unit)? = None,
  id~ : String = "kit-token-field",
) -> @view.ViewNode {
  let pal = resolve_kit_palette(palette)
  @view.scoped(tag="token_field:" + id, fn() {
    let rev = @view.create_signal(0)
    let fire = fn() {
      rev.update(fn(x) { x + 1 })
      match on_change {
        Some(cb) => cb(state.selected.copy())
        None => ()
      }
    }
    @view.column(
      id~,
      class="w-full p-2 rounded-[8] border border-line bg-surface gap-2",
      children=[
        @view.row(class="w-full flex-wrap gap-1", children=[
          @view.for_each(
            fn() {
              let _ = rev.get()
              state.selected.copy()
            },
            key=fn(tok) { tok },
            render=fn(tok, _idx) {
              chip(
                "\{tok} ×",
                selected=true,
                on_click=Some(fn() {
                  ignore(state.toggle_value(tok))
                  fire()
                }),
                id="\{id}-tok-\{tok}",
              )
            },
          ),
        ]),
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
pub fn segmented_control(
  segments : Array[(String, String)],
  selected : @view.Signal[String],
  palette~ : @theme.SemanticPalette? = None,
  on_change~ : ((String) -> Unit)? = None,
  id~ : String = "kit-segmented",
) -> @view.ViewNode {
  let _ = palette
  let nodes : Array[@view.ViewNode] = []
  for seg in segments {
    let (key, label) = seg
    nodes.push(
      @view.dyn_view(fn() {
        let on = selected.get() == key
        let cls = part_class(
          "segment.root",
          extra=if on { "bg-accent shadow-sm" } else { "" },
        )
        let txt_cls = part_class(
          "segment.label",
          extra=if on { "font-bold text-on-accent" } else { "text-label" },
        )
        @view.pressable(
          id="\{id}-\{key}",
          class=cls,
          on_click=Some(fn() {
            selected.set(key)
            match on_change {
              Some(cb) => cb(key)
              None => ()
            }
          }),
          children=[@view.text(label, class=txt_cls)],
        )
      }),
    )
  }
  @view.row(id~, class=part_class("segment.track"), children=nodes).stable_dyn(
    "segmented",
  )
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
pub fn calendar_grid(
  selected : @view.Signal[@state.CalDate],
  palette~ : @theme.SemanticPalette? = None,
  on_select~ : ((@state.CalDate) -> Unit)? = None,
  id~ : String = "kit-calendar",
) -> @view.ViewNode {
  let _ = palette
  @view.scoped(tag="calendar:" + id, fn() {
    let view_month = @view.create_signal(
      @state.CalDate::new(selected.peek().year, selected.peek().month, 1),
    )
    // Equal columns via flex-1 + min width; text owns max_lines(1) + explicit
    // width so CoreText cannot letter-wrap inside a zero-content box.
    let cell_w = 40.0
    let weekdays = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
    let header_days : Array[@view.ViewNode] = []
    for wd in weekdays {
      header_days.push(
        @view.view(
          class="flex-1 min-w-[40px] h-[28px] items-center justify-center shrink-0",
          children=[
            @view.text(
              wd,
              class="text-[11] font-semibold text-muted text-center",
            )
            .w(cell_w)
            .max_lines(1)
            .text_align(2),
          ],
        ),
      )
    }
    @view.column(
      id~,
      class=part_class(
        "calendar.root",
        extra="w-[328px] min-w-[328px] shrink-0 self-start",
      ),
      children=[
        @view.row(class="w-full items-center justify-between", children=[
          kit_button(
            "‹",
            size=Sm,
            variant=Ghost,
            on_click=Some(fn() { view_month.update(fn(d) { d.add_months(-1) }) }),
            id=id + "-prev",
          ),
          @view.text_dyn(
            fn() {
              let vm = view_month.get()
              "\{month_name(vm.month)} \{vm.year}"
            },
            class="text-[13] font-semibold tracking-tight text-label",
          ),
          kit_button(
            "›",
            size=Sm,
            variant=Ghost,
            on_click=Some(fn() { view_month.update(fn(d) { d.add_months(1) }) }),
            id=id + "-next",
          ),
        ]),
        @view.row(class="w-full gap-1", children=header_days),
        @view.dyn_view(fn() {
          let vm = view_month.get()
          let cells = @state.month_grid(vm.year, vm.month)
          let rows : Array[@view.ViewNode] = []
          for r in 0..<6 {
            let row_cells : Array[@view.ViewNode] = []
            for c in 0..<7 {
              let cell = cells[r * 7 + c]
              match cell {
                Some(d) => {
                  let is_sel = fn() { selected.get() == d }
                  let label = @view.text(
                      "\{d.day}",
                      class="text-[12] font-medium text-center",
                    )
                    .w(cell_w)
                    .max_lines(1)
                    .text_align(2)
                    .dyn_class(fn() {
                      if is_sel() {
                        "font-bold text-on-accent"
                      } else {
                        "text-label"
                      }
                    })
                  row_cells.push(
                    @view.pressable(
                      id="\{id}-day-\{d.day}",
                      class="flex-1 min-w-[40px] h-[32px] shrink-0 rounded-[6] items-center justify-center",
                      on_click=Some(fn() {
                        selected.set(d)
                        match on_select {
                          Some(cb) => cb(d)
                          None => ()
                        }
                      }),
                      children=[label],
                    ).dyn_class(fn() {
                      if is_sel() {
                        "bg-accent"
                      } else {
                        "bg-transparent hover:bg-hover"
                      }
                    }),
                  )
                }
                None =>
                  row_cells.push(
                    @view.view(class="flex-1 min-w-[40px] h-[32px] shrink-0"),
                  )
              }
            }
            rows.push(@view.row(class="w-full gap-1", children=row_cells))
          }
          @view.column(class="w-full gap-1", children=rows)
        }),
      ],
    )
  })
}

///|
pub fn date_picker(
  selected : @view.Signal[@state.CalDate],
  palette~ : @theme.SemanticPalette? = None,
  on_change~ : ((@state.CalDate) -> Unit)? = None,
  id~ : String = "kit-date-picker",
) -> @view.ViewNode {
  let pal = resolve_kit_palette(palette)
  @view.scoped(tag="date_picker:" + id, fn() {
    let open_sig = @view.create_signal(false)
    let trigger = @view.pressable(
      id=id + "-trigger",
      class=part_class(
        "select.trigger",
        extra="h-(--control-h-md) min-w-0 px-3 self-start",
      ),
      on_click=Some(fn() { open_sig.update(fn(b) { !b }) }),
      children=[
        @view.text_dyn(
          fn() { selected.get().format_iso() },
          class="text-[12] font-mono font-semibold text-label",
        ),
        @view.text("📅", class="text-[12]"),
      ],
    )
    @view.overlay_node(
      fn() { open_sig.get() },
      fn() {
        calendar_grid(
          selected,
          palette=Some(pal),
          on_select=Some(fn(d) {
            open_sig.set(false)
            match on_change {
              Some(cb) => cb(d)
              None => ()
            }
          }),
          id=id + "-cal",
        )
      },
      trigger=Some(trigger),
      match_anchor_width=false,
      outside_press=true,
      escape_close=true,
      on_close=Some(fn() { open_sig.set(false) }),
      id=id + "-overlay",
    )
  })
}

///|
pub fn time_field(
  time : @view.Signal[@state.TimeOfDay],
  use_24h~ : Bool = true,
  palette~ : @theme.SemanticPalette? = None,
  on_change~ : ((@state.TimeOfDay) -> Unit)? = None,
  id~ : String = "kit-time-field",
) -> @view.ViewNode {
  let _ = palette
  let step_h = fn(delta : Int32) {
    let next = time.peek().step_hour(delta)
    time.set(next)
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let step_m = fn(delta : Int32) {
    let next = time.peek().step_minute(delta)
    time.set(next)
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  // Hour and minute as two compact stepper clusters — not a sparse strip of
  // "-h +h time -m +m" floating in a wide card.
  @view.row(
    id~,
    class="px-2 py-1.5 rounded-(--radius-control) border border-input bg-field items-center gap-2 self-start",
    children=[
      @view.row(class="items-center gap-1", children=[
        kit_button(
          "-",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() { step_h(-1) }),
          id=id + "-h-dec",
        ),
        @view.text_dyn(
          fn() {
            let t = time.get()
            if use_24h {
              "\{t.hour}"
            } else {
              let h12 = if t.hour % 12 == 0 { 12 } else { t.hour % 12 }
              "\{h12}"
            }
          },
          class="text-[13] font-mono font-semibold tabular-nums min-w-[1.75rem] text-center text-label",
        ),
        kit_button(
          "+",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() { step_h(1) }),
          id=id + "-h-inc",
        ),
      ]),
      @view.text(":", class="text-[13] font-semibold text-muted"),
      @view.row(class="items-center gap-1", children=[
        kit_button(
          "-",
          size=Sm,
          variant=Ghost,
          on_click=Some(fn() { step_m(-5) }),
          id=id + "-m-dec",
        ),
        @view.text_dyn(
          fn() {
            let m = time.get().minute
            if m < 10 {
              "0\{m}"
            } else {
              "\{m}"
            }
          },
          class="text-[13] font-mono font-semibold tabular-nums min-w-[1.75rem] text-center text-label",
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
        @view.view()
      } else {
        @view.text_dyn(
          fn() { if time.get().hour < 12 { "AM" } else { "PM" } },
          class="text-[11] font-semibold text-muted pl-1",
        )
      },
    ],
  )
}

///|
pub fn text_area(
  value : @view.Signal[String],
  label~ : String = "",
  placeholder~ : String = "",
  rows~ : Int32 = 4,
  max_length~ : Int32? = None,
  error_text~ : () -> String? = fn() { None },
  palette~ : @theme.SemanticPalette? = None,
  on_input~ : ((String) -> Unit)? = None,
  id~ : String = "kit-textarea",
) -> @view.ViewNode {
  let _ = palette
  let min_h = (rows.max(2) * 20 + 16).to_double()
  let header_nodes : Array[@view.ViewNode] = []
  if label != "" {
    header_nodes.push(
      @view.text(label, class="text-[12] font-semibold text-label"),
    )
  }
  match max_length {
    Some(max_len) =>
      header_nodes.push(
        @view.text_dyn(
          fn() { "\{value.get().length()}/\{max_len}" },
          class="text-[12] font-mono text-muted",
        ),
      )
    None => ()
  }
  let children : Array[@view.ViewNode] = []
  if header_nodes.length() > 0 {
    children.push(
      @view.row(
        class="w-full items-center justify-between",
        children=header_nodes,
      ),
    )
  }
  let raw_input = @view.input(
      value=value.peek(),
      placeholder~,
      class=part_class("field.multi", extra="h-auto"),
      on_input=Some(fn(raw) {
        let next = match max_length {
          Some(limit) if raw.length() > limit => raw[:limit].to_owned()
          _ => raw
        }
        value.set(next)
        match on_input {
          Some(cb) => cb(next)
          None => ()
        }
      }),
      id=id + "-input",
    )
    .str_prop("multiline", "1")
    .with_prop(@core.PROP_MIN_H, min_h)
    .dyn_str_prop("value", fn() { value.get() })
  children.push(raw_input)
  children.push(
    @view.show(fn() { error_text() is Some(_) }, fn() {
      @view.text_dyn(
        fn() { error_text().unwrap_or("") },
        class=part_class("label.regular.danger.xs"),
      )
    }),
  )
  @view.column(id~, class=part_class("field.column"), children~)
}
