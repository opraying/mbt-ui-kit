///|
/// Interactive true-layer drag-reorderable list component backed by
/// `@behaviors.ReorderController`.

///|
pub using @behaviors {
  type ReorderCommit,
  type ReorderController,
  type ReorderPhase,
  reorder_array,
}

///|
/// The six dots of a drag handle.
fn[Msg, R] grip_dots() -> @Ui.ViewNode[Msg, R] {
  let rows : Array[@Ui.ViewNode[Msg, R]] = []
  for _ in 0..<3 {
    rows.push(
      @UiKitAuthoring.comp_row(class="gap-[3px]", children=[
        @UiKitAuthoring.comp_box(
          class="w-[3px] h-[3px] rounded-full bg-muted-foreground",
        ),
        @UiKitAuthoring.comp_box(
          class="w-[3px] h-[3px] rounded-full bg-muted-foreground",
        ),
      ]),
    )
  }
  @UiKitAuthoring.comp_col(class="gap-[3px]", children=rows)
}

///|
/// A list whose rows can be dragged into another order by their handle. The
/// row follows the pointer, the others make room, and the row glides into its
/// slot on release. With the keyboard on a handle, Up and Down move the row.
/// Rows in `disabled_indices` stay where they are and are not passed.
pub fn[T, Msg, R] reorderable_list(
  items : () -> Array[T],
  render~ : (T, Int32, Bool) -> @Ui.ViewNode[Msg, R],
  on_reorder~ : (Int32, Int32) -> Unit,
  controller~ : @behaviors.ReorderController? = None,
  item_height~ : Double = 44.0,
  spacing~ : Double = 6.0,
  disabled_indices~ : Array[Int32] = [],
  class~ : String = "",
  testid~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-reorder" } else { testid }
  let ctrl = match controller {
    Some(c) => c
    None =>
      @behaviors.ReorderController::new(
        item_extent=item_height,
        spacing~,
        drag_threshold=0.0,
        disabled_indices~,
      )
  }
  let stride = item_height + spacing
  @Ui.reactive_scoped(key="reorder:" + id, fn() {
    // `rev`: a drag started, ended or reached another slot. `tick`: the dragged
    // row moved.
    let rev = @Ui.owned_signal(0)
    let tick = @Ui.owned_signal(0)
    // Where the last dropped row lands and how far from its slot it was let go.
    let drop : Ref[(Int32, Int32)?] = Ref(None)
    let drops = Ref(0)
    // The handle the keyboard goes to after a key moved its row.
    let follow = Ref(-1)
    let bump = fn(s : @Ui.Signal[Int32]) { ignore(s.set(s.peek() + 1)) }
    // The dragged row stays between the slots it may land in.
    let offset_of = fn(from : Int32) -> Double {
      let (lo, hi) = ctrl.legal_bounds()
      ctrl
      .visual_offset_for(from)
      .clamp(
        min=(lo - from).to_double() * stride,
        max=(hi - from).to_double() * stride,
      )
    }
    let settle = fn() {
      guard ctrl.dragged_from() is Some(from) else {
        ignore(ctrl.cancel())
        return
      }
      let to = ctrl.dragged_current().unwrap_or(from)
      let rest = offset_of(from) - (to - from).to_double() * stride
      drop.val = Some((to, rest.round().to_int()))
      drops.val += 1
      ignore(ctrl.commit())
      if to != from {
        on_reorder(from, to)
      }
      bump(rev)
    }
    let step = fn(idx : Int32, to : Int32, by_key : Bool) {
      ignore(ctrl.cancel())
      drop.val = None
      follow.val = if by_key { to } else { -1 }
      on_reorder(idx, to)
      bump(rev)
    }
    let root_cls = if class == "" { "w-full" } else { "w-full \{class}" }
    @Ui.reactive_dyn(key="reorder-" + id, fn() {
      let _ = rev.get()
      let data = items()
      ctrl.set_item_count(data.length())
      ctrl.set_disabled_indices(disabled_indices)
      let dragging = ctrl.is_dragging()
      let rows : Array[@Ui.ViewNode[Msg, R]] = []
      for i in 0..<data.length() {
        let idx = i
        let is_disabled = disabled_indices.contains(idx)
        let is_dragged = ctrl.dragged_from() == Some(idx)
        let can_up = !is_disabled &&
          idx > 0 &&
          !disabled_indices.contains(idx - 1)
        let can_down = !is_disabled &&
          idx + 1 < data.length() &&
          !disabled_indices.contains(idx + 1)
        let mut handle = @UiKitAuthoring.comp_with_identity(
          @Ui.ViewBuilder::make("ui:row_button"),
          "\{id}-handle-\{idx}",
          None,
          None,
        ).attr("aria-label", "Reorder")
        handle = if is_disabled {
          handle
          .prop_str(
            "class", "shrink-0 w-6 h-6 items-center justify-center opacity-30",
          )
          .prop_bool("disabled", true)
          .attr("aria-disabled", "true")
        } else {
          handle
          .prop_str(
            "class",
            if is_dragged {
              "shrink-0 w-6 h-6 items-center justify-center rounded-[4px] cursor-grabbing"
            } else {
              "shrink-0 w-6 h-6 items-center justify-center rounded-[4px] hover:bg-hover cursor-grab focus-visible:ring-2 focus-visible:ring-ring"
            },
          )
          .prop_bool("pan_enabled", true)
          .prop_num("pan_threshold", 2.0)
          .prop_str("pan_axis", "vertical")
          .prop_bool("pan_scrolls", true)
          .prop_bool("autofocus", follow.val == idx)
          .on_ex("pan_start", fn(_) {
            drop.val = None
            follow.val = -1
            ignore(ctrl.cancel())
            if ctrl.begin_drag(idx) {
              ignore(ctrl.update_drag(0.0, ctrl.drag_threshold()))
              bump(rev)
            }
            None
          })
          .on_ex("pan_move", fn(ev) {
            if parse_pan_deltas(ev.value()) is Some((dx, dy)) &&
              ctrl.is_dragging() {
              if ctrl.update_drag(dx, dy) {
                bump(rev)
              }
              bump(tick)
            }
            None
          })
          .on_ex("pan_end", fn(_) {
            settle()
            None
          })
          .on_ex("pan_cancel", fn(_) {
            if ctrl.cancel() {
              bump(rev)
            }
            None
          })
          .on_ex("keydown", fn(ev) {
            match ev.key() {
              "ArrowUp" => {
                ev.mark_default_prevented()
                if can_up {
                  step(idx, idx - 1, true)
                }
              }
              "ArrowDown" => {
                ev.mark_default_prevented()
                if can_down {
                  step(idx, idx + 1, true)
                }
              }
              _ => ()
            }
            None
          })
        }
        let arrow = fn(
          name : String,
          text : String,
          enabled : Bool,
          to : Int32,
        ) -> @Ui.ViewNode[Msg, R] {
          @UiKitAuthoring.comp_pressable(
            id="\{id}-\{name}-\{idx}",
            class=if enabled {
              "w-6 h-6 items-center justify-center rounded-[4px] hover:bg-hover focus-visible:outline-2 focus-visible:outline-ring"
            } else {
              "w-6 h-6 items-center justify-center rounded-[4px] opacity-30"
            },
            disabled=!enabled,
            on_click=Some(fn() { step(idx, to, false) }),
            children=[
              @UiKitAuthoring.comp_text(
                text,
                class="text-[12px] text-muted-foreground",
              ),
            ],
          )
        }
        let (row_key, motion) = match drop.val {
          // A new node, so that it starts where the pointer let go.
          Some((to, rest)) if to == idx =>
            (
              "\{idx}:\{drops.val}",
              " transition-transform duration-150 ease-out starting:opacity-100 starting:translate-y-[\{rest}px]",
            )
          _ =>
            (
              "\{idx}",
              if dragging && !is_dragged {
                let y = ctrl.visual_offset_for(idx).round().to_int()
                " transition-transform duration-150 ease-out translate-y-[\{y}px]"
              } else {
                ""
              },
            )
        }
        let base = if is_dragged {
          "w-full shrink-0 flex-row items-center justify-between gap-2 px-2 rounded-[8px] border border-ring bg-card shadow-lg z-50"
        } else {
          "w-full shrink-0 flex-row items-center justify-between gap-2 px-2 rounded-[8px] border border-border bg-card"
        }
        let gap = if idx > 0 && spacing > 0.0 {
          " mt-[\{spacing.round().to_int()}px]"
        } else {
          ""
        }
        let mut row_node = @UiKitAuthoring.comp_with_identity(
            @Ui.ViewBuilder::make("ui:hstack"),
            "\{id}-item-\{idx}",
            None,
            Some(row_key),
          )
          .prop_str("class", base + gap + motion)
          .prop_num("height", item_height)
        if is_dragged {
          row_node = row_node.dyn_attr("ui_prop:translate_y", fn() {
            let _ = tick.get()
            offset_of(idx).to_string()
          })
        }
        rows.push(
          row_node.children([
            handle.children([grip_dots()]),
            @UiKitAuthoring.comp_row(
              class="flex-1 items-center gap-2 min-w-0 overflow-hidden",
              children=[render(data[idx], idx, is_dragged)],
            ),
            @UiKitAuthoring.comp_row(class="shrink-0 items-center gap-0.5", children=[
              arrow("up", "↑", can_up, idx - 1),
              arrow("down", "↓", can_down, idx + 1),
            ]),
          ]),
        )
      }
      @UiKitAuthoring.comp_col(id~, class=root_cls, children=rows)
    })
  })
}
