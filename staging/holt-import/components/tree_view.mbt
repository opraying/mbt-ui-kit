///|
/// Styled TreeView built over `@state.TreeFlat` with `filter_keep_ancestors`,
/// indentation, disclosure arrows, and selection state.

///|
pub fn[T] tree_view(
  roots : () -> Array[@state.TreeItem[T]],
  selected_id : @view.Signal[String?],
  expanded_ids~ : @view.Signal[Array[String]]? = None,
  query~ : () -> String = fn() { "" },
  palette~ : @theme.SemanticPalette? = None,
  on_select~ : ((@state.TreeFlatRow[T]) -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let _ = palette
  let build_tree = fn(
    own_expanded : @view.Signal[Array[String]],
  ) -> @view.ViewNode {
    let flat_rows = fn() {
      let exp_map : Map[String, Bool] = Map([])
      for eid in own_expanded.get() {
        exp_map.set(eid, true)
      }
      let q = query().trim().to_owned().to_lower()
      let pred : ((@state.TreeItem[T]) -> Bool)? = if q == "" {
        None
      } else {
        Some(fn(it) { it.label.to_lower().contains(q) })
      }
      @state.TreeFlat::flatten(roots(), exp_map, filter_pred=pred).rows
    }
    let toggle_expand = fn(nid : String) {
      own_expanded.update(fn(prev) {
        let next = prev.copy()
        if next.contains(nid) {
          next.retain(fn(x) { x != nid })
        } else {
          next.push(nid)
        }
        next
      })
    }
    @view.scroll(
      id~,
      class="w-full gap-0.5 p-1 rounded-(--radius-card) border border-line bg-surface",
      children=[
        @view.for_each(flat_rows, key=fn(row) { row.id }, render=fn(row, _idx) {
          let indent = (row.depth * 16).to_double()
          let chevron = if row.expandable {
            if row.expanded {
              "▾ "
            } else {
              "▸ "
            }
          } else {
            "  "
          }
          let is_sel = fn() { selected_id.get() == Some(row.id) }
          @view.pressable(
            id=if id != "" { "\{id}-node-\{row.id}" } else { "" },
            class="w-full h-7 flex-row items-center rounded-(--radius-control) px-2 gap-1",
            on_click=if row.disabled {
              None
            } else {
              Some(fn() {
                selected_id.set(Some(row.id))
                if row.expandable {
                  toggle_expand(row.id)
                }
                match on_select {
                  Some(cb) => cb(row)
                  None => ()
                }
              })
            },
            children=[
              @view.view().w(indent),
              @view.text(chevron, class="text-[12] font-mono text-muted"),
              @view.text(
                row.label,
                class=if row.disabled {
                  "text-[12] text-muted truncate"
                } else {
                  "text-[12] text-label truncate"
                },
              ),
            ],
          ).dyn_class(fn() {
            if is_sel() {
              "bg-selection"
            } else {
              "bg-transparent hover:bg-hover"
            }
          })
        }),
      ],
    )
  }
  match expanded_ids {
    Some(s) => build_tree(s)
    None =>
      @view.scoped(tag=if id != "" { "tree_view:" + id } else { "tree_view" }, fn() {
        build_tree(@view.create_signal([]))
      })
  }
}
