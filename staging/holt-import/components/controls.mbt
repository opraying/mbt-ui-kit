///|
/// Portable interactive controls (`holt/components`):
/// real 16x16 checkbox with checkmark, 36x20 pill switch with sliding thumb,
/// real slider track + filled range + thumb, tabs, accordion, radio group.

///|
pub fn checkbox(
  label : String,
  checked : @view.Signal[Bool],
  on_change~ : ((Bool) -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
  @headless.checkbox(
    fn() { checked.get() },
    indicator_class=part_class("checkbox.indicator"),
    indicator=[
      @view.show(fn() { checked.get() }, fn() {
        @view.text("✓", class=part_class("checkbox.mark"))
      }),
    ],
    children=[@view.text(label, class="text-sm text-label")],
    accessibility_label=Some(label),
    on_change=Some(fn(next) {
      checked.set(next)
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
pub fn switch_control(
  label : String,
  on : @view.Signal[Bool],
  on_change~ : ((Bool) -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
  @headless.switch_toggle(
    fn() { on.get() },
    track_class=part_class("switch.track"),
    thumb_class=part_class("switch.thumb"),
    children=[@view.text(label, class="text-sm text-label")],
    accessibility_label=Some(label),
    on_change=Some(fn(next) {
      on.set(next)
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
pub fn slider_bar(
  label : String,
  value : @view.Signal[Double],
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step~ : Double = 10.0,
  palette~ : @theme.SemanticPalette? = None,
  on_change~ : ((Double) -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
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
      value.set(next)
      match on_change {
        Some(cb) => cb(next)
        None => ()
      }
    }),
    class="flex-1",
    id=if id != "" { id + "-track" } else { "" },
  )
  @view.row(
    id~,
    class="w-[300] max-w-full items-center gap-3 px-2.5 py-2 rounded-(--radius-control) border border-input bg-field self-start",
    children=[
      @view.text(label, class="text-[13] font-medium text-label shrink-0"),
      slider_node,
      @view.text_dyn(
        fn() { "\{value.get().round().to_int()}" },
        class="text-[13] font-mono font-semibold tabular-nums text-label min-w-[2rem] text-right shrink-0",
      ),
    ],
  )
}

///|
pub fn tabs_bar(
  tabs : Array[(String, String)],
  active_index : @view.Signal[Int32],
  id~ : String = "",
  on_change~ : ((Int32) -> Unit)? = None,
) -> @view.ViewNode {
  fn apply_tab(idx : Int32) -> Unit {
    active_index.set(idx)
    match on_change {
      Some(cb) => cb(idx)
      None => ()
    }
  }

  let tab_nodes : Array[@view.ViewNode] = []
  for i in 0..<tabs.length() {
    let idx = i
    let (tab_key, label) = tabs[i]
    tab_nodes.push(
      @headless.tab(
        tab_key,
        selected=None,
        class=part_class("tab.root"),
        id="tabs-\{tab_key}",
        on_press=Some(fn() { apply_tab(idx) }),
        children=[
          @view.dyn_view(fn() {
            let sel = active_index.get() == idx
            let txt_cls = if sel {
              part_class("tab.label", extra="font-bold text-on-accent")
            } else {
              part_class("tab.label")
            }
            @view.text(label, class=txt_cls)
          }),
        ],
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
pub fn accordion_item(
  title : String,
  open : @view.Signal[Bool],
  content : () -> @view.ViewNode,
  id~ : String = "",
) -> @view.ViewNode {
  @headless.collapsible(
    fn() { open.get() },
    trigger_class=part_class("accordion.trigger"),
    trigger=[
      @view.text(title, class=part_class("accordion.title")),
      @view.text_dyn(
        fn() { if open.get() { "−" } else { "+" } },
        class=part_class("accordion.mark"),
      ),
    ],
    children=[@view.show(fn() { open.get() }, content)],
    on_change=Some(fn(next) { open.set(next) }),
    class="w-full gap-2",
    id~,
  )
}

///|
/// Render a labelled text input field bound to `@form.Field[String]` with validation message.
pub fn text_input_field(
  field : @form.Field[String],
  label~ : String = "",
  placeholder~ : String = "",
  class~ : String = "",
  id~ : String = "",
) -> @view.ViewNode {
  let children : Array[@view.ViewNode] = []
  if label != "" {
    children.push(@view.text(label, class="text-[12] text-label font-semibold"))
  }
  children.push(
    @view.input(
      value=field.peek(),
      placeholder~,
      class=part_class("input.root", extra=class),
      on_input=Some(fn(v) { field.set(v) }),
      on_submit=Some(fn(v) {
        field.set(v)
        field.touch()
      }),
      id~,
    ).dyn_str_prop("value", fn() { field.get() }),
  )
  children.push(
    @view.show(fn() { field.error() is Some(_) }, fn() {
      @view.text_dyn(
        fn() { field.error().unwrap_or("") },
        class=part_class("label.regular.danger.xs"),
      )
    }),
  )
  @view.column(class=part_class("field.column"), children~)
}

///|
/// Render a boolean toggle field bound to `@form.Field[Bool]`.
pub fn toggle_field(
  field : @form.Field[Bool],
  label~ : String,
  id~ : String = "",
) -> @view.ViewNode {
  @view.column(class=part_class("field.column"), children=[
    @view.pressable(
      id~,
      class="flex-row items-center justify-between px-3 py-2 rounded-(--radius-control) border",
      on_click=Some(fn() { field.set(!field.peek()) }),
      children=[
        @view.text(label, class="text-sm text-label"),
        @view.text_dyn(
          fn() { if field.get() { "ON" } else { "OFF" } },
          class="text-[12] font-bold text-accent",
        ),
      ],
    ).dyn_class(fn() {
      if field.get() {
        "bg-selection border-accent"
      } else {
        "bg-surface border-line"
      }
    }),
    @view.show(fn() { field.error() is Some(_) }, fn() {
      @view.text_dyn(
        fn() { field.error().unwrap_or("") },
        class=part_class("label.regular.danger.xs"),
      )
    }),
  ])
}

///|
pub fn form_text_input(
  field : @form.Field[String],
  label~ : String = "",
  placeholder~ : String = "",
  secure~ : Bool = false,
  id~ : String = "",
) -> @view.ViewNode {
  let node = text_input_field(field, label~, placeholder~, id~)
  if secure {
    for child in node.child_nodes() {
      if child.node_kind() is @view.Input {
        ignore(child.str_prop("secure", "1").str_prop("type", "password"))
      }
    }
  }
  node
}

///|
pub fn radio_group(
  options : Array[(String, String)],
  selected : @view.Signal[String],
  direction~ : String = "vertical",
  on_change~ : ((String) -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let item_nodes : Array[@view.ViewNode] = []
  for i in 0..<options.length() {
    let (val, label) = options[i]
    let item_id = if id != "" { "\{id}-\{val}" } else { "radio-\{i}-\{val}" }
    item_nodes.push(
      @headless.radio_item(
        val,
        id=item_id,
        class=part_class(
          "radio.option",
          extra="px-2 py-1 rounded-(--radius-control) hover:bg-hover",
        ),
        children=[
          @view.dyn_view(fn() {
            let on = selected.get() == val
            if on {
              @view.view(
                class=part_class("radio.control", extra="border-accent"),
                children=[
                  @view.view(class="w-[8] h-[8] rounded-full bg-accent"),
                ],
              )
            } else {
              @view.view(class=part_class("radio.control"))
            }
          }),
          @view.text(label, class="text-sm text-label"),
        ],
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
      selected.set(val)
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
