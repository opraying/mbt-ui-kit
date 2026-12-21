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
/// Interactive true-layer drag-reorderable list component.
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
        disabled_indices~,
      )
  }
  @Ui.reactive_scoped(key="reorder:" + id, fn() {
    let rev = @Ui.owned_signal(0)
    let root_cls = if class == "" {
      "w-full gap-1.5"
    } else {
      "w-full \{class}"
    }
    @Ui.reactive_dyn(key="reorder-" + id, fn() {
      let _ = rev.get()
      let data = items()
      ctrl.set_item_count(data.length())
      ctrl.set_disabled_indices(disabled_indices)
      let rows : Array[@Ui.ViewNode[Msg, R]] = []
      for i in 0..<data.length() {
        let idx = i
        let is_disabled = disabled_indices.contains(idx)
        let is_dragged = ctrl.dragged_from() == Some(idx)
        let offset_y = ctrl.visual_offset_for(idx)
        let can_up = !is_disabled &&
          idx > 0 &&
          !disabled_indices.contains(idx - 1)
        let can_down = !is_disabled &&
          idx + 1 < data.length() &&
          !disabled_indices.contains(idx + 1)
        let handle = @UiKitAuthoring.comp_pressable(
          id="\{id}-handle-\{idx}",
          class=if is_disabled {
            "shrink-0 px-2 py-1 rounded-[4px] bg-elevated text-muted-foreground"
          } else if is_dragged {
            "shrink-0 px-2 py-1 rounded-[4px] bg-primary text-primary-foreground"
          } else {
            "shrink-0 px-2 py-1 rounded-[4px] bg-elevated hover:bg-hover text-muted-foreground"
          },
          disabled=is_disabled,
          on_click=Some(fn() {
            if ctrl.dragged_from() == Some(idx) {
              match ctrl.commit() {
                Some(c) => on_reorder(c.from_index, c.to_index)
                None => ()
              }
            } else {
              ignore(ctrl.cancel())
              ignore(ctrl.begin_drag(idx, start_x=0.0, start_y=0.0))
              ignore(ctrl.update_drag(0.0, ctrl.drag_threshold() + 1.0))
            }
            ignore(rev.set(rev.peek() + 1))
          }),
          children=[
            @UiKitAuthoring.comp_text(
              if is_disabled {
                "PIN"
              } else if is_dragged {
                "DROP"
              } else {
                "::"
              },
              class="text-[12px] font-mono font-semibold",
            ),
          ],
        )
        let move_up_btn = @UiKitAuthoring.comp_pressable(
          id="\{id}-up-\{idx}",
          class=if can_up {
            "px-2 py-1 rounded-[4px] border border-border bg-card hover:bg-hover"
          } else {
            "px-2 py-1 rounded-[4px] border border-border bg-elevated opacity-50"
          },
          disabled=!can_up,
          on_click=Some(fn() {
            ignore(ctrl.cancel())
            on_reorder(idx, idx - 1)
            ignore(rev.set(rev.peek() + 1))
          }),
          children=[
            @UiKitAuthoring.comp_text(
              "↑",
              class="text-[12px] text-foreground",
            ),
          ],
        )
        let move_down_btn = @UiKitAuthoring.comp_pressable(
          id="\{id}-down-\{idx}",
          class=if can_down {
            "px-2 py-1 rounded-[4px] border border-border bg-card hover:bg-hover"
          } else {
            "px-2 py-1 rounded-[4px] border border-border bg-elevated opacity-50"
          },
          disabled=!can_down,
          on_click=Some(fn() {
            ignore(ctrl.cancel())
            on_reorder(idx, idx + 1)
            ignore(rev.set(rev.peek() + 1))
          }),
          children=[
            @UiKitAuthoring.comp_text(
              "↓",
              class="text-[12px] text-foreground",
            ),
          ],
        )
        let row_cls = if is_dragged {
          "w-full flex-row items-center justify-between gap-2 px-3 rounded-[8px] border border-primary bg-elevated shadow-md z-50"
        } else {
          "w-full flex-row items-center justify-between gap-2 px-3 rounded-[8px] border border-border bg-card"
        }
        let row_node = @UiKitAuthoring.comp_with_identity(
            @Ui.ViewBuilder::make("ui:hstack"),
            "\{id}-item-\{idx}",
            None,
            Some("\{idx}"),
          )
          .prop_str("class", row_cls)
          .prop_num("height", item_height)
          .prop_num("translate_y", offset_y)
          .children([
            @UiKitAuthoring.comp_row(
              class="flex-1 items-center gap-2 min-w-0 overflow-hidden",
              children=[handle, render(data[idx], idx, is_dragged)],
            ),
            @UiKitAuthoring.comp_row(class="shrink-0 items-center gap-1", children=[
              move_up_btn, move_down_btn,
            ]),
          ])
        rows.push(row_node)
      }
      @UiKitAuthoring.comp_col(id~, class=root_cls, children=rows)
    })
  })
}
