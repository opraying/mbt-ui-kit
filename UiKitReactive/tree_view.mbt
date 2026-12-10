///|
/// Styled TreeView built over `@UiKitBehaviors.TreeFlat` with `filter_keep_ancestors`,
/// indentation, disclosure arrows, and selection state (`holt/ui/components`).

///|
pub fn[T, Msg, R] tree_view(
  roots : () -> Array[@UiKitBehaviors.TreeItem[T]],
  selected_id : @Reactive.Signal[String?],
  expanded_ids~ : @Reactive.Signal[Array[String]]? = None,
  query~ : () -> String = fn() { "" },
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_select~ : ((@UiKitBehaviors.TreeFlatRow[T]) -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let build_tree = fn(
    own_expanded : @Reactive.Signal[Array[String]],
  ) -> @Ui.ViewNode[Msg, R] {
    let toggle_expand = fn(nid : String) {
      let next = own_expanded.peek().copy()
      if next.contains(nid) {
        next.retain(fn(x) { x != nid })
      } else {
        next.push(nid)
      }
      ignore(own_expanded.set(next))
    }
    let list_node = reactive_dyn(key="tree-" + id, fn() {
      let exp_map : Map[String, Bool] = Map([])
      for eid in own_expanded.get() {
        exp_map.set(eid, true)
      }
      let q = query().trim().to_owned().to_lower()
      let pred : ((@UiKitBehaviors.TreeItem[T]) -> Bool)? = if q == "" {
        None
      } else {
        Some(fn(it) { it.label.to_lower().contains(q) })
      }
      let flat_rows = @UiKitBehaviors.TreeFlat::flatten(
          roots(),
          exp_map,
          filter_pred=pred,
        ).rows
      let rows : Array[@UiKit.TreeViewRow] = []
      let disabled_ids : Array[String] = []
      for row in flat_rows {
        rows.push(@UiKit.TreeViewRow::{
          id: row.id,
          label: row.label,
          depth: row.depth,
          has_children: row.expandable,
          expanded: row.expanded,
        })
        if row.disabled {
          disabled_ids.push(row.id)
        }
      }
      @UiKit.tree_view(
        rows[:],
        selected_id=selected_id.get().unwrap_or(""),
        disabled_ids~,
        design=@UiKitRecipes.active_design_system(),
        row_testid_prefix=if id != "" { "\{id}-node-" } else { "" },
        on_toggle_cb=fn(rid) { toggle_expand(rid) },
        on_select_cb=fn(rid) {
          ignore(selected_id.set(Some(rid)))
          for r in flat_rows {
            if r.id == rid {
              if r.expandable {
                toggle_expand(rid)
              }
              match on_select {
                Some(cb) => cb(r)
                None => ()
              }
              break
            }
          }
        },
      )
    })
    comp_scroll(
      id~,
      class="w-full gap-0.5 p-1 rounded-(--radius-card) border border-border bg-card",
      children=[list_node],
    )
  }
  match expanded_ids {
    Some(s) => build_tree(s)
    None =>
      reactive_scoped(
        key=if id != "" { "tree_view:" + id } else { "tree_view" },
        fn() { build_tree(owned_signal([])) },
      )
  }
}
