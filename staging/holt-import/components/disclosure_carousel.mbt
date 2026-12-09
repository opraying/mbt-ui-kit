///|
/// Styled disclosure (`collapsible`) and stepped slide switcher (`carousel`)
/// components (`holt/components`).

///|
/// Expand/collapse disclosure section with trigger header and reactive body.
pub fn collapsible(
  title : String,
  open : @view.Signal[Bool],
  content : () -> @view.ViewNode,
  subtitle~ : String = "",
  disabled~ : Bool = false,
  on_change~ : ((Bool) -> Unit)? = None,
  id~ : String = "kit-collapsible",
) -> @view.ViewNode {
  let toggle = fn() {
    if disabled {
      return
    }
    let next = !open.peek()
    open.set(next)
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let title_nodes : Array[@view.ViewNode] = [
    @view.text(title, class=part_class("accordion.title")),
  ]
  if subtitle != "" {
    title_nodes.push(@view.text(subtitle, class="text-[12] text-muted"))
  }
  // accordion.trigger is fixed h-9 for single-line accordion headers.
  // A subtitle needs the trigger to grow; cn_merge lets later h-auto
  // replace h-9 without changing the design token for other users.
  let mut trigger_extra = if disabled {
    "w-full items-center justify-between px-3 py-2 rounded-(--radius-control) opacity-40"
  } else {
    "w-full items-center justify-between px-3 py-2 rounded-(--radius-control) hover:bg-hover"
  }
  if subtitle != "" {
    trigger_extra = trigger_extra + " h-auto min-h-9"
  }
  let trigger_cls = part_class("accordion.trigger", extra=trigger_extra)
  let trigger = @view.pressable(
    id=id + "-trigger",
    class=trigger_cls,
    on_click=if disabled { None } else { Some(toggle) },
    children=[
      @view.column(class="gap-0.5 flex-1 min-w-0", children=title_nodes),
      @view.text_dyn(
        fn() { if open.get() { "▾" } else { "▸" } },
        class=part_class("accordion.mark"),
      ),
    ],
  )
  @view.column(
    id~,
    class="w-full rounded-(--radius-control) border border-line bg-surface overflow-hidden",
    children=[
      trigger,
      @view.show(fn() { open.get() }, fn() {
        @view.view(
          id=id + "-content",
          class="w-full px-3 py-2.5 border-t border-line bg-canvas",
          children=[content()],
        )
      }).stable_dyn("collapsible"),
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
pub fn carousel(
  slides : Array[() -> @view.ViewNode],
  active_index : @view.Signal[Int32],
  looping~ : Bool = true,
  show_dots~ : Bool = true,
  on_change~ : ((Int32) -> Unit)? = None,
  id~ : String = "kit-carousel",
) -> @view.ViewNode {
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
    active_index.set(clamped)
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
  let viewport = @view.dyn_view(fn() {
    if count == 0 {
      @view.text("No slides", class="text-[12] text-muted")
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
  }).stable_dyn("carousel-slide")
  let footer_children : Array[@view.ViewNode] = [
    kit_button(
      "‹ Prev",
      size=Sm,
      variant=Secondary,
      on_click=Some(fn() { step_by(-1) }),
      id=id + "-prev",
    ),
  ]
  if show_dots && count > 0 {
    let dots : Array[@view.ViewNode] = []
    for i in 0..<count {
      let idx = i
      dots.push(
        @view.pressable(
          id="\{id}-dot-\{idx}",
          class="w-[10] h-[10] rounded-full",
          on_click=Some(fn() { go_to(idx) }),
          children=[],
        )
        .dyn_class(fn() {
          if active_index.get() == idx {
            "bg-accent"
          } else {
            "bg-line hover:bg-muted"
          }
        })
        .str_prop("accessibilityLabel", "Slide \{idx + 1}"),
      )
    }
    footer_children.push(@view.row(class="items-center gap-1.5", children=dots))
  } else {
    footer_children.push(
      @view.text_dyn(
        fn() {
          if count == 0 {
            "0 / 0"
          } else {
            "\{active_index.get() + 1} / \{count}"
          }
        },
        class="text-[12] font-mono text-muted",
      ),
    )
  }
  footer_children.push(
    kit_button(
      "Next ›",
      size=Sm,
      variant=Secondary,
      on_click=Some(fn() { step_by(1) }),
      id=id + "-next",
    ),
  )
  @view.column(
    id~,
    class="w-full rounded-(--radius-control) border border-line bg-surface p-3 gap-3",
    children=[
      @view.view(
        id=id + "-viewport",
        class="w-full min-h-[96] rounded-(--radius-control) bg-canvas border border-line p-3 justify-center",
        children=[viewport],
      ),
      @view.row(
        class="w-full items-center justify-between gap-2",
        children=footer_children,
      ),
    ],
  )
}
