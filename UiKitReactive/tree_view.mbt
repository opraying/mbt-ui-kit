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
      let nodes : Array[@Ui.ViewNode[Msg, R]] = []
      for row in flat_rows {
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
        let rid = row.id
        let mut b = comp_with_identity(
            @Ui.ViewBuilder::make("ui:row_button"),
            if id != "" {
              "\{id}-node-\{rid}"
            } else {
              ""
            },
            None,
            Some(rid),
          )
          .attr("role", "treeitem")
          .dyn_attr("ui_prop:class", fn() {
            let base = "w-full h-7 flex-row items-center rounded-(--radius-control) px-2 gap-1 "
            if selected_id.get() == Some(rid) {
              base + "bg-selection"
            } else {
              base + "bg-transparent hover:bg-hover"
            }
          })
        if row.disabled {
          b = b.prop_bool("disabled", true).attr("aria-disabled", "true")
        } else {
          b = b.on_ex("click", fn(_) {
            ignore(selected_id.set(Some(rid)))
            if row.expandable {
              toggle_expand(rid)
            }
            match on_select {
              Some(cb) => cb(row)
              None => ()
            }
            None
          })
        }
        nodes.push(
          b.children([
            comp_box(width=Some(indent)),
            comp_text(
              chevron,
              class="text-[12px] font-mono text-muted-foreground",
            ),
            comp_text(
              row.label,
              class=if row.disabled {
                "text-[12px] text-muted-foreground truncate"
              } else {
                "text-[12px] text-foreground truncate"
              },
            ),
          ]),
        )
      }
      comp_col(class="w-full gap-0.5", children=nodes)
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
