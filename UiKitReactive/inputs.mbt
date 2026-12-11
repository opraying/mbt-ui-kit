///|
/// Semantic styled input & picker components (`holt/ui/components`):
/// `select_dropdown`, `combobox`, `token_field`, `text_area`.

///|
pub fn[Msg, R] select_dropdown(
  options : Array[@UiKitBehaviors.SelectOption],
  selected : @Reactive.Signal[String],
  placeholder~ : String = "Select...",
  palette~ : @UiKitSkinCore.SemanticPalette? = None,
  open~ : @Reactive.Signal[Bool]? = None,
  on_change~ : ((String) -> Unit)? = None,
  id~ : String = "kit-select",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let pairs : Array[(String, String)] = []
  let disabled_values : Array[String] = []
  for opt in options {
    pairs.push((opt.value, opt.label))
    if opt.disabled {
      disabled_values.push(opt.value)
    }
  }
  let build_select = fn(
    open_sig : @Reactive.Signal[Bool],
  ) -> @Ui.ViewNode[Msg, R] {
    reactive_dyn(key="select-dyn-" + id, fn() {
      let cur = selected.get()
      let is_open = open_sig.get()
      let ds = @UiKitSkinCore.default_design()
      let mut sel_label = ""
      for opt in options {
        if opt.value == cur {
          sel_label = opt.label
          break
        }
      }
      let has_val = !sel_label.is_empty()
      let trigger = @UiKit.select_trigger(
        label=if has_val { sel_label } else { placeholder },
        has_value=has_val,
        open=is_open,
        design=ds,
        on_toggle_cb=fn() { ignore(open_sig.set(!open_sig.peek())) },
        extra_class="h-[32px] px-3 justify-between self-start",
        testid=id + "-trigger",
      )
      let children : Array[@Ui.ViewNode[Msg, R]] = [trigger]
      if is_open {
        let panel = @UiKit.select_panel(
          pairs[:],
          value=cur,
          disabled_values~,
          show_check=true,
          design=ds,
          on_select_cb=fn(val) {
            ignore(selected.set(val))
            ignore(open_sig.set(false))
            match on_change {
              Some(cb) => cb(val)
              None => ()
            }
          },
          extra_class="w-full min-w-[160px]",
          option_extra_class="justify-between px-2.5",
          option_testid_prefix="\{id}-opt-",
          testid=id + "-menu",
        )
        children.push(
          build_overlay_box(
            None,
            panel,
            Bottom,
            Start,
            4.0,
            fn() { ignore(open_sig.set(false)) },
            id,
          ),
        )
      }
      comp_col(children~)
    })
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
  palette~ : @UiKitSkinCore.SemanticPalette? = None,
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
            let pairs : Array[(String, String)] = []
            let disabled_values : Array[String] = []
            for pair in filtered {
              let opt = pair.0
              pairs.push((opt.value, opt.label))
              if opt.disabled {
                disabled_values.push(opt.value)
              }
            }
            let panel = @UiKit.select_panel(
              pairs[:],
              selected_values=state.selected,
              disabled_values~,
              show_check=true,
              panel_part_key="combobox.panel",
              design=@UiKitSkinCore.default_design(),
              on_select_cb=fn(val) {
                ignore(state.toggle_value(val))
                ignore(open_sig.set(state.open))
                ignore(rev.set(rev.peek() + 1))
                match on_select {
                  Some(cb) => cb(val)
                  None => ()
                }
              },
              extra_class="max-h-56",
              option_extra_class="justify-between px-2.5",
              option_testid_prefix="\{id}-opt-",
              testid=id + "-popup",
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
  palette~ : @UiKitSkinCore.SemanticPalette? = None,
  on_change~ : ((Array[String]) -> Unit)? = None,
  id~ : String = "kit-token-field",
) -> @Ui.ViewNode[Msg, R] {
  let pal = resolve_palette(palette)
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
          @headless.toggle(
            fn() { true },
            value="\{tok} ×",
            on_change=Some(fn(_) {
              ignore(state.toggle_value(tok))
              fire()
            }),
            accessibility_label=Some("\{tok} ×"),
            class=part_class(
              "chip.root",
              extra="self-start bg-primary border-primary",
            ),
            id="\{id}-tok-\{tok}",
            children=[comp_text("\{tok} ×", class=part_class("chip.labelOn"))],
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
pub fn[Msg, R] text_area(
  value : @Reactive.Signal[String],
  label~ : String = "",
  placeholder~ : String = "",
  rows~ : Int32 = 4,
  max_length~ : Int32? = None,
  error_text~ : () -> String? = fn() { None },
  palette~ : @UiKitSkinCore.SemanticPalette? = None,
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
