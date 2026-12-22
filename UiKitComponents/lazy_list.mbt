///|
/// Rows kept above and below what is visible.
const LIST_OVERSCAN : Int32 = 4

///|
/// The payload of a `scroll` ("x,y") or `layout` ("x,y,w,h") event.
fn wire_numbers(raw : String) -> Array[Double] {
  let out : Array[Double] = []
  for part in raw.split(",") {
    out.push(@string.parse_double(part) catch { _ => return [] })
  }
  out
}

///|
/// First and last (exclusive) row to mount.
fn list_window(
  count : Int32,
  row_height : Double,
  offset : Double,
  viewport : Double,
) -> (Int32, Int32) {
  let max = (count.to_double() * row_height - viewport).max(0.0)
  let y = offset.max(0.0).min(max)
  let first = (y / row_height).floor().to_int() - LIST_OVERSCAN
  let last = ((y + viewport) / row_height).ceil().to_int() + LIST_OVERSCAN
  (first.max(0), last.min(count))
}

///|
/// A long list of equal rows with one selected: only what is visible is
/// mounted. It is one stop in the Tab loop; Up, Down, Home and End move the
/// selection and keep it in view, and so does a selection made from outside.
///
/// `render` draws the inside of a row, the row itself (hover, selection,
/// divider) comes from the skin. Without a `height` the list fills what
/// `class` gives it. `row_menu` gives the menu of a row's secondary click, which
/// selects the row too; `on_row_menu` gets the row key and the item picked.
pub fn[T, Msg, R] lazy_list(
  items : () -> Array[T],
  key~ : (T) -> String,
  render~ : (T, Int32) -> @Ui.ViewNode[Msg, R],
  row_height~ : Double = 36.0,
  height? : Double,
  selected? : @Ui.Bind[String],
  initial_selected~ : String = "",
  on_select? : (String) -> Unit,
  row_menu? : (String) -> Array[Item],
  on_row_menu? : (String, String) -> Unit,
  class~ : String = "",
  testid~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let id = if testid.is_empty() { "kit-lazy-list" } else { testid }
  let root_cls = @UiKitAuthoring.part_class("list.root", extra=class)
  let row_cls = @UiKitAuthoring.part_class("list.row")
  // The list's own border closes the last row.
  let last_row_cls = @UiKitAuthoring.part_class("list.row", extra="border-b-0")
  @Ui.reactive_scoped(key="lazy_list:" + id, fn() {
    let offset = @Ui.owned_signal(0.0)
    let viewport = @Ui.owned_signal(height.unwrap_or(480.0))
    let own = @Ui.owned_signal(initial_selected)
    let sel = selected.unwrap_or(@Ui.Bind::signal(own))
    // The row to bring into view, until the list scrolls.
    let moved = @Ui.owned_signal("")
    let seen = Ref(sel.peek())
    let popup = @UiKitAuthoring.MenuPopup::new()
    let pick = fn(k : String) {
      seen.val = k
      sel.set(k)
      if on_select is Some(cb) {
        cb(k)
      }
    }
    let show = fn(i : Int32, k : String) {
      let view = viewport.peek()
      let (first, last) = list_window(
        items().length(),
        row_height,
        offset.peek(),
        view,
      )
      if i < first || i >= last {
        // Not mounted yet: bring the window there, the reveal does the rest.
        let y = i.to_double() * row_height
        ignore(offset.set(if i < first { y } else { y + row_height - view }))
      }
      ignore(moved.set(k))
    }
    // A selection made elsewhere comes into view too.
    let follow = @Reactive.create_effect(fn() {
      let k = sel.get()
      if k != seen.val {
        seen.val = k
        if items().search_by(fn(t) { key(t) == k }) is Some(i) {
          show(i, k)
        }
      }
    })
    @Ui.on_cleanup(fn() { follow.dispose() })
    let content = @Ui.reactive_dyn(key="lazy-list-" + id, fn() {
      let data = items()
      let (first, last) = list_window(
        data.length(),
        row_height,
        offset.get(),
        viewport.get(),
      )
      let target = moved.get()
      let menu_for = popup.target()
      let kids : Array[@Ui.ViewNode[Msg, R]] = []
      if first > 0 {
        kids.push(
          @UiKitAuthoring.comp_box(
            id=id + "-top-spacer",
            class="w-full shrink-0",
            height=Some(first.to_double() * row_height),
          ),
        )
      }
      for i in first..<last {
        let k = key(data[i])
        let mut row = @UiKitAuthoring.slot_el(
            "ui:row_button",
            "list-row",
            if i == data.length() - 1 {
              last_row_cls
            } else {
              row_cls
            },
            role="option",
            testid="\{id}-row-\{k}",
            key=k,
          )
          .prop_num("height", row_height)
          .prop_bool("reveal", k == target)
          .dyn_attr("aria-selected", fn() {
            if sel.get() == k {
              "true"
            } else {
              "false"
            }
          })
          .dyn_attr("ui_prop:selected", fn() {
            if sel.get() == k {
              k
            } else {
              ""
            }
          })
          .on_ex("click", fn(_) {
            ignore(moved.set(""))
            pick(k)
            None
          })
        if row_menu is Some(menu) {
          row = popup.listen(row, k, before=fn() {
            if menu(k).is_empty() {
              return false
            }
            ignore(moved.set(""))
            pick(k)
            true
          })
        }
        kids.push(row.children([render(data[i], i)]))
        if menu_for == Some(k) && row_menu is Some(menu) {
          kids.push(
            popup.view(menu(k), id=id + "-menu", on_select=fn(item) {
              if on_row_menu is Some(cb) {
                cb(k, item)
              }
            }),
          )
        }
      }
      if last < data.length() {
        kids.push(
          @UiKitAuthoring.comp_box(
            id=id + "-bottom-spacer",
            class="w-full shrink-0",
            height=Some((data.length() - last).to_double() * row_height),
          ),
        )
      }
      @UiKitAuthoring.comp_col(
        id=id + "-content",
        class="w-full",
        children=kids,
      )
    })
    let mut body = @UiKitAuthoring.slot_el(
        "ui:scroll",
        "list-body",
        "w-full flex-1 min-h-0",
        testid=id + "-body",
      )
      .prop_bool("vertical", true)
      .on_ex("scroll", fn(ev) {
        if wire_numbers(ev.value()) is [_, y, ..] {
          ignore(moved.set(""))
          ignore(offset.set(y))
        }
        None
      })
      .on_ex("layout", fn(ev) {
        if wire_numbers(ev.value()) is [_, _, _, h, ..] && h > 0.0 {
          ignore(viewport.set(h))
        }
        None
      })
    if height is Some(h) {
      body = body.prop_num("height", h)
    }
    @UiKitAuthoring.slot_el(
      "ui:vstack",
      "list-root",
      root_cls,
      role="listbox",
      testid=id,
    )
    .on_ex("keydown", fn(ev) {
      let data = items()
      let cur = sel.peek()
      let at = data.search_by(fn(t) { key(t) == cur })
      if @UiKitAuthoring.step_list(ev.key(), at, data.length()) is Some(i) {
        ev.mark_default_prevented()
        let k = key(data[i])
        show(i, k)
        pick(k)
      }
      None
    })
    .children([body.children([content])])
  })
}
