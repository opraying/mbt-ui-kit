///|
/// Controlled pagination bar (`holt/components`):
/// Prev / numbered pages / ellipsis gaps / Next with disabled boundary states,
/// composed over `@headless.button` + `@view.text` and `DesignSystemSpec`
/// `pagination.*` recipe parts (`Default`, `@holt/shadcn`, `@holt/8bit`).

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
pub fn pagination(
  page : @view.Signal[Int32],
  total_pages : Int32,
  visible_pages~ : Int32 = 5,
  disabled~ : Bool = false,
  prev_label~ : String = "Prev",
  next_label~ : String = "Next",
  palette~ : @theme.SemanticPalette? = None,
  on_change~ : ((Int32) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "kit-pagination",
) -> @view.ViewNode {
  let _ = palette
  let go = fn(next_p : Int32) {
    let total = total_pages.max(1)
    if disabled || next_p < 1 || next_p > total || next_p == page.peek() {
      return
    }
    page.set(next_p)
    match on_change {
      Some(cb) => cb(next_p)
      None => ()
    }
  }
  let make_page_btn = fn(
    btn_id : String,
    lbl : String,
    is_sel : Bool,
    is_dis : Bool,
    target_p : Int32,
  ) -> @view.ViewNode {
    let root_extra = if is_sel {
      "bg-accent"
    } else if is_dis {
      "opacity-40"
    } else {
      ""
    }
    let lbl_extra = if is_sel {
      "font-bold text-on-accent"
    } else if is_dis {
      "text-muted"
    } else {
      ""
    }
    @headless.button(
      id=btn_id,
      selected=is_sel,
      disabled=is_dis,
      accessibility_label=Some(lbl),
      class=part_class("pagination.root", extra=root_extra),
      on_press=if is_dis { None } else { Some(fn() { go(target_p) }) },
      children=[
        @view.text(lbl, class=part_class("pagination.label", extra=lbl_extra)),
      ],
    )
  }
  @view.dyn_view(fn() {
    let total = total_pages.max(1)
    let cur = page.get().max(1).min(total)
    let prev_dis = disabled || cur <= 1
    let next_dis = disabled || cur >= total
    let prev_id = if id != "" { id + "-prev" } else { "pagination-prev" }
    let next_id = if id != "" { id + "-next" } else { "pagination-next" }
    let nodes : Array[@view.ViewNode] = [
      make_page_btn(prev_id, prev_label, false, prev_dis, cur - 1),
    ]
    let tokens = pagination_tokens(cur, total_pages, visible_pages~)
    for tok in tokens {
      match tok {
        Page(p) => {
          let pid = if id != "" {
            "\{id}-page-\{p}"
          } else {
            "pagination-page-\{p}"
          }
          nodes.push(make_page_btn(pid, "\{p}", p == cur, disabled, p))
        }
        Ellipsis =>
          nodes.push(
            @view.view(
              class=part_class(
                "pagination.gap",
                extra="min-w-[20] h-(--control-h-sm)",
              ),
              children=[
                @view.text("…", class=part_class("pagination.gapLabel")),
              ],
            ),
          )
      }
    }
    nodes.push(make_page_btn(next_id, next_label, false, next_dis, cur + 1))
    @view.row(
      id~,
      class=part_class("pagination.row", extra=class),
      children=nodes,
    ).str_prop("accessibilityRole", @a11y.normalize_role("navigation"))
  }).stable_dyn("pagination")
}
