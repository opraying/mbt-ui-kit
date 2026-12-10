///|
/// Styled DataTable built over `@UiKitBehaviors.TableColumns`, `@UiKitBehaviors.TableSelectionState`,
/// and windowed scroll rows (`holt/ui/components`).

///|
pub(all) struct DataTableRow {
  id : String
  cells : Array[String]
}

///|
pub fn DataTableRow::new(id : String, cells : Array[String]) -> DataTableRow {
  { id, cells, }
}

///|
pub fn[Msg, R] data_table(
  columns : @UiKitBehaviors.TableColumns,
  rows : () -> Array[DataTableRow],
  selection~ : @UiKitBehaviors.TableSelectionState? = None,
  row_height~ : Double = 36.0,
  viewport_height~ : Double = 320.0,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_sort~ : ((String?, @UiKitBehaviors.SortDir?) -> Unit)? = None,
  on_row_click~ : ((Int32, DataTableRow) -> Unit)? = None,
  id~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  reactive_scoped(
    key=if id != "" { "data_table:" + id } else { "data_table" },
    fn() {
      let rev = owned_signal(0)
      let sel_state = match selection {
        Some(s) => s
        None =>
          @UiKitBehaviors.TableSelectionState::new(mode=@UiKitBehaviors.Row)
      }
      let order = columns.display_order()
      let header = reactive_dyn(key="table-header-" + id, fn() {
        let _ = rev.get()
        let header_cells : Array[@Ui.ViewNode[Msg, R]] = []
        for def in order {
          let spec = columns.specs[def]
          let key = spec.key
          let label = spec.label
          let cell_children : Array[@Ui.ViewNode[Msg, R]] = [
            comp_text(label, class="text-[12px] font-bold text-foreground"),
          ]
          match (columns.sort_key, columns.sort_dir) {
            (Some(sk), Some(@UiKitBehaviors.Asc)) if sk == key =>
              cell_children.push(
                comp_text("▲", class="text-[12px] text-muted-foreground"),
              )
            (Some(sk), Some(@UiKitBehaviors.Desc)) if sk == key =>
              cell_children.push(
                comp_text("▼", class="text-[12px] text-muted-foreground"),
              )
            _ => ()
          }
          header_cells.push(
            comp_pressable(
              id=if id != "" { "\{id}-col-\{key}" } else { "" },
              key~,
              class="flex-1 min-w-[70px] px-3 py-2 flex-row items-center justify-between bg-elevated hover:bg-hover",
              height=Some(row_height),
              on_click=if spec.sortable {
                Some(fn() {
                  let (sk, sd) = columns.toggle_sort(key)
                  ignore(rev.set(rev.peek() + 1))
                  match on_sort {
                    Some(cb) => cb(sk, sd)
                    None => ()
                  }
                })
              } else {
                None
              },
              children=cell_children,
            ),
          )
        }
        comp_row(class="w-full bg-elevated", children=header_cells)
      })
      let body = reactive_dyn(key="table-body-" + id, fn() {
        let _ = rev.get()
        let all = rows().copy()
        match (columns.sort_key, columns.sort_dir) {
          (Some(sk), Some(sd)) => {
            let mut sort_col = -1
            for i in 0..<columns.specs.length() {
              if columns.specs[i].key == sk {
                sort_col = i
                break
              }
            }
            if sort_col >= 0 {
              all.sort_by(fn(a, b) {
                let sa = if sort_col < a.cells.length() {
                  a.cells[sort_col]
                } else {
                  ""
                }
                let sb = if sort_col < b.cells.length() {
                  b.cells[sort_col]
                } else {
                  ""
                }
                let cmp = sa.compare(sb)
                match sd {
                  @UiKitBehaviors.Asc => cmp
                  @UiKitBehaviors.Desc => -cmp
                }
              })
            }
          }
          _ => ()
        }
        sel_state.set_dimensions(all.length(), columns.len())
        let row_nodes : Array[@Ui.ViewNode[Msg, R]] = []
        for r_idx in 0..<all.length() {
          let row_data = all[r_idx]
          let cell_views : Array[@Ui.ViewNode[Msg, R]] = []
          for disp in 0..<order.length() {
            let def = order[disp]
            let txt = if def < row_data.cells.length() {
              row_data.cells[def]
            } else {
              ""
            }
            cell_views.push(
              comp_box(
                class="flex-1 min-w-[70px] px-3 justify-center",
                height=Some(row_height),
                children=[
                  comp_text(txt, class="text-[12px] text-foreground truncate"),
                ],
              ),
            )
          }
          row_nodes.push(
            comp_with_identity(
              @Ui.ViewBuilder::make("ui:row_button"),
              if id != "" {
                "\{id}-row-\{row_data.id}"
              } else {
                ""
              },
              None,
              Some(row_data.id),
            )
            .attr("role", "row")
            .prop_num("height", row_height)
            .dyn_attr("ui_prop:class", fn() {
              let _ = rev.get()
              let base = "w-full flex-row items-center "
              if sel_state.is_row_selected(r_idx) {
                base + "bg-selection"
              } else if r_idx % 2 == 1 {
                base + "bg-elevated hover:bg-hover"
              } else {
                base + "bg-card hover:bg-hover"
              }
            })
            .on_ex("click", fn(_) {
              ignore(sel_state.select_row(r_idx))
              ignore(rev.set(rev.peek() + 1))
              match on_row_click {
                Some(cb) => cb(r_idx, row_data)
                None => ()
              }
              None
            })
            .children(cell_views),
          )
        }
        comp_scroll(
          class="w-full",
          height=Some(viewport_height),
          children=row_nodes,
        )
      })
      comp_col(
        id~,
        class="w-full rounded-(--radius-card) border border-border bg-card overflow-hidden",
        children=[header, divider(), body],
      )
    },
  )
}
