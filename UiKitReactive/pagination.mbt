///|
/// Controlled pagination bar (`holt/ui/components`):
/// Prev / numbered pages / ellipsis gaps / Next with disabled boundary states,
/// composed over `@headless.button` and `DesignSystemSpec` `pagination.*` recipes.

///|
#derive(Eq, Debug)
pub(all) enum PaginationToken {
  Page(Int32)
  Ellipsis
}

///|
/// Compute visible page numbers and ellipsis gaps for 1-based `page` of `total_pages`.
pub fn pagination_tokens(
  page : Int32,
  total_pages : Int32,
  visible_pages~ : Int32 = 5,
) -> Array[PaginationToken] {
  if total_pages <= 0 {
    return []
  }
  let total = total_pages
  let vis = if visible_pages < 5 { 5 } else { visible_pages }
  let current = if page < 1 { 1 } else if page > total { total } else { page }
  if total <= vis {
    let out : Array[PaginationToken] = []
    for p in 1..<=total {
      out.push(Page(p))
    }
    return out
  }
  let side = (vis - 3) / 2
  let start = if current <= side + 1 {
    2
  } else if current > total - side - 1 {
    total - side - 1
  } else {
    current - side
  }
  let end = if current >= total - side {
    total - 1
  } else if current <= side + 1 {
    side + 2
  } else {
    current + side
  }
  let items : Array[PaginationToken] = [Page(1)]
  if start > 2 {
    items.push(Ellipsis)
  }
  for p in start..<=end {
    items.push(Page(p))
  }
  if end < total - 1 {
    items.push(Ellipsis)
  }
  items.push(Page(total))
  items
}

///|
pub fn[Msg, R] pagination(
  page : @Reactive.Signal[Int32],
  total_pages : Int32,
  visible_pages~ : Int32 = 5,
  disabled~ : Bool = false,
  prev_label~ : String = "Prev",
  next_label~ : String = "Next",
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_change~ : ((Int32) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "kit-pagination",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let go = fn(next_p : Int32) {
    let total = total_pages.max(1)
    if disabled || next_p < 1 || next_p > total || next_p == page.peek() {
      return
    }
    ignore(page.set(next_p))
    match on_change {
      Some(cb) => cb(next_p)
      None => ()
    }
  }
  let tid = if id.is_empty() { None } else { Some(id) }
  reactive_dyn(key="pagination-" + id, fn() {
    let total = total_pages.max(1)
    let cur = page.get().max(1).min(total)
    @UiKit.pagination(
      page=cur,
      total_pages=total,
      visible_pages~,
      disabled~,
      prev_label~,
      next_label~,
      design=@UiKitRecipes.active_design_system(),
      on_page_cb=go,
      extra_class=class,
      testid?=tid,
    )
  })
}
