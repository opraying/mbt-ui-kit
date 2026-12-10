///|
/// Portable interactive controls (`holt/ui/components`):
/// checkbox, switch, slider, tabs, accordion, form-bound inputs, and radio group.

///|
pub fn[Msg, R] checkbox(
  label : String,
  checked : @Reactive.Signal[Bool],
  on_change~ : ((Bool) -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  @headless.checkbox(
    fn() { checked.get() },
    indicator_class=part_class("checkbox.indicator"),
    indicator=[
      reactive_show(
        fn() { checked.get() },
        fn() { comp_text("✓", class=part_class("checkbox.mark")) },
        key="cb-mark-" + id,
      ),
    ],
    children=[comp_text(label, class="text-sm text-foreground")],
    accessibility_label=Some(label),
    on_change=Some(fn(next) {
      ignore(checked.set(next))
      match on_change {
        Some(cb) => cb(next)
        None => ()
      }
    }),
    class=part_class(
      "checkbox.root",
      extra="py-1 px-1 rounded-(--radius-control) hover:bg-hover self-start",
    ),
    id~,
  )
}

///|
pub fn[Msg, R] switch_control(
  label : String,
  on : @Reactive.Signal[Bool],
  on_change~ : ((Bool) -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  @headless.switch_toggle(
    fn() { on.get() },
    track_class=part_class("switch.track"),
    thumb_class=part_class("switch.thumb"),
    children=[comp_text(label, class="text-sm text-foreground")],
    accessibility_label=Some(label),
    on_change=Some(fn(next) {
      ignore(on.set(next))
      match on_change {
        Some(cb) => cb(next)
        None => ()
      }
    }),
    class=part_class(
      "switch.root",
      extra="px-2 py-1 rounded-(--radius-control) hover:bg-hover self-start",
    ),
    id~,
  )
}

///|
pub fn[Msg, R] slider_bar(
  label : String,
  value : @Reactive.Signal[Double],
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 10.0,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_change~ : ((Double) -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let slider_node = @headless.slider(
    fn() { value.get() },
    min~,
    max~,
    step~,
    track_class=part_class("slider.track"),
    indicator_class=part_class("slider.indicator"),
    range_class=part_class("slider.range"),
    thumb_class=part_class("slider.thumb"),
    accessibility_label=Some(label),
    on_change=Some(fn(next) {
      ignore(value.set(next))
      match on_change {
        Some(cb) => cb(next)
        None => ()
      }
    }),
    class="flex-1",
    id=if id != "" { id + "-track" } else { "" },
  )
  comp_row(
    id~,
    class="w-[300px] max-w-full items-center gap-3 px-2.5 py-2 rounded-(--radius-control) border border-input bg-field self-start",
    children=[
      comp_text(label, class="text-[13px] font-medium text-foreground shrink-0"),
      slider_node,
      comp_dyn_text(
        fn() { "\{value.get().round().to_int()}" },
        class="text-[13px] font-mono font-semibold tabular-nums text-foreground min-w-[2rem] text-right shrink-0",
      ),
    ],
  )
}

///|
pub fn[Msg, R] tabs_bar(
  tabs : Array[(String, String)],
  active_index : @Reactive.Signal[Int32],
  id~ : String = "",
  on_change~ : ((Int32) -> Unit)? = None,
) -> @Ui.ViewNode[Msg, R] {
  fn apply_tab(idx : Int32) -> Unit {
    ignore(active_index.set(idx))
    match on_change {
      Some(cb) => cb(idx)
      None => ()
    }
  }

  let tab_nodes : Array[@Ui.ViewNode[Msg, R]] = []
  for i in 0..<tabs.length() {
    let idx = i
    let (tab_key, label) = tabs[i]
    let tab_lbl = @Ui.ViewBuilder::make("ui:label")
      .prop_str("text", label)
      .dyn_attr("ui_prop:class", fn() {
        if active_index.get() == idx {
          part_class("tab.label", extra="font-bold text-primary-foreground")
        } else {
          part_class("tab.label")
        }
      })
      .text_child(label)
    tab_nodes.push(
      @headless.tab(
        tab_key,
        selected=None,
        class=part_class("tab.root"),
        id="tabs-\{tab_key}",
        on_press=Some(fn() { apply_tab(idx) }),
        children=[tab_lbl],
      ),
    )
  }
  @headless.tabs(
    fn() {
      let idx = active_index.get()
      if idx >= 0 && idx < tabs.length() {
        tabs[idx].0
      } else {
        ""
      }
    },
    on_change=Some(fn(key) {
      for i in 0..<tabs.length() {
        if tabs[i].0 == key {
          apply_tab(i)
          break
        }
      }
    }),
    class=part_class("tabs.track", extra="self-start"),
    id~,
    children=tab_nodes,
  )
}

///|
pub fn[Msg, R] accordion_item(
  title : String,
  open : @Reactive.Signal[Bool],
  content : () -> @Ui.ViewNode[Msg, R],
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  reactive_dyn(key="acc-" + id, fn() {
    let is_open = open.get()
    @headless.collapsible(
      fn() { is_open },
      trigger_class=part_class("accordion.trigger"),
      trigger=[
        comp_text(title, class=part_class("accordion.title")),
        comp_text(
          if is_open {
            "−"
          } else {
            "+"
          },
          class=part_class("accordion.mark"),
        ),
      ],
      children=if is_open { [content()] } else { [] },
      on_change=Some(fn(next) { ignore(open.set(next)) }),
      class="w-full gap-2",
      id~,
    )
  })
}

///|
pub fn[Msg, R] radio_group(
  options : Array[(String, String)],
  selected : @Reactive.Signal[String],
  direction~ : String = "vertical",
  on_change~ : ((String) -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let item_nodes : Array[@Ui.ViewNode[Msg, R]] = []
  for i in 0..<options.length() {
    let (val, label) = options[i]
    let item_id = if id != "" { "\{id}-\{val}" } else { "radio-\{i}-\{val}" }
    let dot = @Ui.ViewBuilder::make("ui:vstack")
      .dyn_attr("ui_prop:class", fn() {
        if selected.get() == val {
          "w-[8px] h-[8px] rounded-full bg-primary"
        } else {
          "w-[8px] h-[8px] rounded-full bg-primary hidden"
        }
      })
      .to_node()
    let circle = @Ui.ViewBuilder::make("ui:vstack")
      .dyn_attr("ui_prop:class", fn() {
        if selected.get() == val {
          part_class("radio.control", extra="border-primary")
        } else {
          part_class("radio.control")
        }
      })
      .children([dot])
    item_nodes.push(
      @headless.radio_item(
        val,
        id=item_id,
        class=part_class(
          "radio.option",
          extra="px-2 py-1 rounded-(--radius-control) hover:bg-hover",
        ),
        children=[circle, comp_text(label, class="text-sm text-foreground")],
      ),
    )
  }
  let layout_cls = part_class(
    "radio.root",
    extra=if direction == "horizontal" || direction == "row" {
      "flex-row flex-wrap"
    } else {
      ""
    },
  )
  @headless.radio_group(
    fn() { selected.get() },
    on_change=Some(fn(val) {
      ignore(selected.set(val))
      match on_change {
        Some(cb) => cb(val)
        None => ()
      }
    }),
    class=layout_cls,
    id~,
    children=item_nodes,
  )
}
