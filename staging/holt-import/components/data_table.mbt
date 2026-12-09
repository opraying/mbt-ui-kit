///|
/// Styled DataTable built over `@state.TableColumns`, `@state.TableSelectionState`,
/// `@state.TableAxis`, and `@view.virtual_list`.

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
pub fn data_table(
  columns : @state.TableColumns,
  rows : () -> Array[DataTableRow],
  selection~ : @state.TableSelectionState? = None,
  row_height~ : Double = 36.0,
  viewport_height~ : Double = 320.0,
  palette~ : @theme.SemanticPalette? = None,
  on_sort~ : ((String?, @state.SortDir?) -> Unit)? = None,
  on_row_click~ : ((Int32, DataTableRow) -> Unit)? = None,
  id~ : String = "",
) -> @view.ViewNode {
  let _ = palette
  @view.scoped(tag=if id != "" { "data_table:" + id } else { "data_table" }, fn() {
    let rev = @view.create_signal(0)
    let scroll_off = @view.create_signal(0.0)
    let sel_state = match selection {
      Some(s) => s
      None => @state.TableSelectionState::new(mode=@state.Row)
    }
    let header_cells : Array[@view.ViewNode] = []
    let order = columns.display_order()
    for def in order {
      let spec = columns.specs[def]
      let key = spec.key
      let label = spec.label
      header_cells.push(
        @view.pressable(
          id=if id != "" { "\{id}-col-\{key}" } else { "" },
          class="flex-1 min-w-[70] px-3 py-2 flex-row items-center justify-between bg-elevated hover:bg-hover",
          on_click=if spec.sortable {
            Some(fn() {
              let (sk, sd) = columns.toggle_sort(key)
              rev.update(fn(x) { x + 1 })
              match on_sort {
                Some(cb) => cb(sk, sd)
                None => ()
              }
            })
          } else {
            None
          },
          children=[
            @view.text(label, class="text-[12] font-bold text-label"),
            @view.text_dyn(
              fn() {
                let _ = rev.get()
                match (columns.sort_key, columns.sort_dir) {
                  (Some(sk), Some(@state.Asc)) if sk == key => "▲"
                  (Some(sk), Some(@state.Desc)) if sk == key => "▼"
                  _ => ""
                }
              },
              class="text-[12] text-muted",
            ),
          ],
        ).h(row_height),
      )
    }
    let body = @view.virtual_list(
        fn() {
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
                    @state.Asc => cmp
                    @state.Desc => -cmp
                  }
                })
              }
            }
            _ => ()
          }
          sel_state.set_dimensions(all.length(), columns.len())
          all
        },
        key=fn(r) { r.id },
        estimated_row_height=row_height,
        viewport_height=fn() { viewport_height },
        scroll_offset=fn() { scroll_off.get() },
        render=fn(row_data, idx_fn) {
          let r_idx = idx_fn()
          let cell_views : Array[@view.ViewNode] = []
          for disp in 0..<order.length() {
            let def = order[disp]
            let txt = if def < row_data.cells.length() {
              row_data.cells[def]
            } else {
              ""
            }
            cell_views.push(
              @view.view(class="flex-1 min-w-[70] px-3 justify-center", children=[
                @view.text(txt, class="text-[12] text-label truncate"),
              ]).h(row_height),
            )
          }
          @view.pressable(
            id=if id != "" { "\{id}-row-\{row_data.id}" } else { "" },
            class="w-full flex-row items-center",
            on_click=Some(fn() {
              ignore(sel_state.select_row(r_idx))
              rev.update(fn(x) { x + 1 })
              match on_row_click {
                Some(cb) => cb(r_idx, row_data)
                None => ()
              }
            }),
            children=cell_views,
          )
          .h(row_height)
          .dyn_class(fn() {
            let _ = rev.get()
            if sel_state.is_row_selected(r_idx) {
              "bg-selection"
            } else if r_idx % 2 == 1 {
              "bg-elevated hover:bg-hover"
            } else {
              "bg-surface hover:bg-hover"
            }
          })
        },
      )
      .h(viewport_height)
      .on_scroll(fn(_x, y) { scroll_off.set(y) })
    @view.column(
      id~,
      class="w-full rounded-(--radius-card) border border-line bg-surface overflow-hidden",
      children=[
        @view.row(class="w-full bg-elevated", children=header_cells),
        divider(),
        body,
      ],
    )
  })
}
