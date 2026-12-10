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
      reactive_dyn(key="table-" + id, fn() {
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
        let kit_cols : Array[@UiKit.DataTableColumn] = []
        for def in order {
          let spec = columns.specs[def]
          kit_cols.push(@UiKit.DataTableColumn::{
            id: spec.key,
            label: spec.label,
          })
        }
        let kit_rows : Array[@UiKit.DataTableRow] = []
        let selected_ids : Array[String] = []
        for r_idx in 0..<all.length() {
          let row_data = all[r_idx]
          let reordered : Array[String] = []
          for disp in 0..<order.length() {
            let def = order[disp]
            reordered.push(
              if def < row_data.cells.length() {
                row_data.cells[def]
              } else {
                ""
              },
            )
          }
          kit_rows.push(@UiKit.DataTableRow::{
            id: row_data.id,
            cells: reordered,
          })
          if sel_state.is_row_selected(r_idx) {
            selected_ids.push(row_data.id)
          }
        }
        let sort_column = match columns.sort_key {
          Some(sk) => sk
          None => ""
        }
        let sort_dir = match columns.sort_dir {
          Some(@UiKitBehaviors.Asc) => "asc"
          Some(@UiKitBehaviors.Desc) => "desc"
          None => ""
        }
        @UiKit.data_table(
          kit_cols[:],
          kit_rows[:],
          selected_ids~,
          sort_column~,
          sort_dir~,
          design=@UiKitRecipes.active_design_system(),
          col_testid_prefix=if id != "" { "\{id}-col-" } else { "" },
          row_testid_prefix=if id != "" { "\{id}-row-" } else { "" },
          row_height~,
          viewport_height~,
          testid?=if id != "" { Some(id) } else { None },
          on_sort_cb=fn(col_key) {
            for spec in columns.specs {
              if spec.key == col_key && spec.sortable {
                let (sk, sd) = columns.toggle_sort(col_key)
                ignore(rev.set(rev.peek() + 1))
                match on_sort {
                  Some(cb) => cb(sk, sd)
                  None => ()
                }
                break
              }
            }
          },
          on_select_row_cb=fn(row_id) {
            for r_idx in 0..<all.length() {
              if all[r_idx].id == row_id {
                ignore(sel_state.select_row(r_idx))
                ignore(rev.set(rev.peek() + 1))
                match on_row_click {
                  Some(cb) => cb(r_idx, all[r_idx])
                  None => ()
                }
                break
              }
            }
          },
        )
      })
    },
  )
}
