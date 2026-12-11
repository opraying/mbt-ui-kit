///|
/// Styled disclosure (`collapsible`) and stepped slide switcher (`carousel`)
/// components (`holt/ui/components`).

///|
/// Expand/collapse disclosure section with trigger header and reactive body.
pub fn[Msg, R] collapsible(
  title : String,
  open : @Reactive.Signal[Bool],
  content : () -> @Ui.ViewNode[Msg, R],
  subtitle~ : String = "",
  disabled~ : Bool = false,
  on_change~ : ((Bool) -> Unit)? = None,
  id~ : String = "kit-collapsible",
) -> @Ui.ViewNode[Msg, R] {
  let toggle = fn() {
    if disabled {
      return
    }
    let next = !open.peek()
    ignore(open.set(next))
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let title_nodes : Array[@Ui.ViewNode[Msg, R]] = [
    comp_text(title, class=part_class("accordion.title")),
  ]
  if subtitle != "" {
    title_nodes.push(
      comp_text(subtitle, class="text-[12px] text-muted-foreground"),
    )
  }
  let mut trigger_extra = if disabled {
    "w-full items-center justify-between px-3 py-2 rounded-(--radius-control) opacity-40"
  } else {
    "w-full items-center justify-between px-3 py-2 rounded-(--radius-control) hover:bg-hover"
  }
  if subtitle != "" {
    trigger_extra = trigger_extra + " h-auto min-h-9"
  }
  let trigger_cls = part_class("accordion.trigger", extra=trigger_extra)
  let trigger = comp_pressable(
    id=id + "-trigger",
    class=trigger_cls,
    disabled~,
    on_click=Some(toggle),
    children=[
      comp_col(class="gap-0.5 flex-1 min-w-0", children=title_nodes),
      comp_dyn_text(
        fn() { if open.get() { "▾" } else { "▸" } },
        class=part_class("accordion.mark"),
      ),
    ],
  )
  comp_col(
    id~,
    class="w-full rounded-(--radius-control) border border-border bg-card overflow-hidden",
    children=[
      trigger,
      reactive_show(
        fn() { open.get() },
        fn() {
          comp_box(
            id=id + "-content",
            class="w-full px-3 py-2.5 border-t border-border bg-background",
            children=[content()],
          )
        },
        key="collapsible-" + id,
      ),
    ],
  )
}

///|
/// Compute the next slide index for a carousel given `current`, `delta`, `count`,
/// and whether `looping` wraps around.
pub fn carousel_step_index(
  current : Int32,
  delta : Int32,
  count : Int32,
  looping~ : Bool = true,
) -> Int32 {
  if count <= 0 {
    return 0
  }
  let raw = current + delta
  if looping {
    let m = raw % count
    if m < 0 {
      m + count
    } else {
      m
    }
  } else if raw < 0 {
    0
  } else if raw >= count {
    count - 1
  } else {
    raw
  }
}

///|
/// Stepped slide switcher with Previous/Next controls and indicator dots.
pub fn[Msg, R] carousel(
  slides : Array[() -> @Ui.ViewNode[Msg, R]],
  active_index : @Reactive.Signal[Int32],
  looping~ : Bool = true,
  show_dots~ : Bool = true,
  on_change~ : ((Int32) -> Unit)? = None,
  id~ : String = "kit-carousel",
) -> @Ui.ViewNode[Msg, R] {
  let count = slides.length()
  let go_to = fn(next : Int32) {
    if count <= 0 {
      return
    }
    let clamped = if next < 0 {
      0
    } else if next >= count {
      count - 1
    } else {
      next
    }
    ignore(active_index.set(clamped))
    match on_change {
      Some(cb) => cb(clamped)
      None => ()
    }
  }
  let step_by = fn(delta : Int32) {
    if count <= 0 {
      return
    }
    let next = carousel_step_index(active_index.peek(), delta, count, looping~)
    go_to(next)
  }
  let viewport = reactive_dyn(key="carousel-slide-" + id, fn() {
    if count == 0 {
      comp_text("No slides", class="text-[12px] text-muted-foreground")
    } else {
      let idx = active_index.get()
      let safe = if idx < 0 {
        0
      } else if idx >= count {
        count - 1
      } else {
        idx
      }
      slides[safe]()
    }
  })
  let footer_children : Array[@Ui.ViewNode[Msg, R]] = [
    styled_button(
      "‹ Prev",
      size=Sm,
      variant=Secondary,
      on_click=Some(fn() { step_by(-1) }),
      id=id + "-prev",
    ),
  ]
  if show_dots && count > 0 {
    let dots : Array[@Ui.ViewNode[Msg, R]] = []
    for i in 0..<count {
      let idx = i
      dots.push(
        comp_with_identity(
          @Ui.ViewBuilder::make("ui:row_button"),
          "\{id}-dot-\{idx}",
          None,
          None,
        )
        .attr("role", "button")
        .attr("aria-label", "Slide \{idx + 1}")
        .dyn_attr("ui_prop:class", fn() {
          if active_index.get() == idx {
            "w-[10px] h-[10px] rounded-full bg-primary"
          } else {
            "w-[10px] h-[10px] rounded-full bg-border hover:bg-muted"
          }
        })
        .on_ex("click", fn(_) {
          go_to(idx)
          None
        })
        .to_node(),
      )
    }
    footer_children.push(comp_row(class="items-center gap-1.5", children=dots))
  } else {
    footer_children.push(
      comp_dyn_text(
        fn() {
          if count == 0 {
            "0 / 0"
          } else {
            "\{active_index.get() + 1} / \{count}"
          }
        },
        class="text-[12px] font-mono text-muted-foreground",
      ),
    )
  }
  footer_children.push(
    styled_button(
      "Next ›",
      size=Sm,
      variant=Secondary,
      on_click=Some(fn() { step_by(1) }),
      id=id + "-next",
    ),
  )
  comp_col(
    id~,
    class="w-full rounded-(--radius-control) border border-border bg-card p-3 gap-3",
    children=[
      comp_box(
        id=id + "-viewport",
        class="w-full min-h-[96px] rounded-(--radius-control) bg-background border border-border p-3 justify-center",
        children=[viewport],
      ),
      comp_row(
        class="w-full items-center justify-between gap-2",
        children=footer_children,
      ),
    ],
  )
}
