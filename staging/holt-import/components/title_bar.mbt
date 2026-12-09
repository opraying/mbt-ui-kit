///|
/// Window TitleBar with drag region (`PROP_APP_REGION`), leading/trailing
/// slots, subtitle, and `window_active` dimming via `@theme.ThemeController`.

///|
pub fn title_bar(
  title : String,
  subtitle~ : String = "",
  leading~ : Array[@view.ViewNode] = [],
  trailing~ : Array[@view.ViewNode] = [],
  height~ : Double = 40.0,
  draggable~ : Bool = true,
  theme~ : @theme.ThemeController? = None,
  id~ : String = "kit-title-bar",
) -> @view.ViewNode {
  let (center_children, bar) = match theme {
    Some(tc) => {
      let cc : Array[@view.ViewNode] = [
        @view.text(title, class="text-[12] font-bold truncate").dyn_text_color(fn() {
          let pal = tc.palette()
          if tc.is_window_active() {
            pal.label
          } else {
            pal.muted
          }
        }),
      ]
      if subtitle != "" {
        cc.push(
          @view.text(subtitle, class="text-[12] truncate").dyn_text_color(fn() {
            tc.palette().muted
          }),
        )
      }
      let row = @view.row(
          id~,
          class="w-full px-3 items-center justify-between gap-3",
          children=[
            @view.row(class="items-center gap-2", children=leading),
            @view.row(class="items-center gap-2", children=cc),
            @view.row(class="items-center gap-2", children=trailing),
          ],
        )
        .h(height)
        .dyn_bg(fn() { tc.palette().surface })
      (cc, row)
    }
    None => {
      let title_cls = if @view.app_window_active() {
        "text-[12] font-bold truncate text-label"
      } else {
        "text-[12] font-bold truncate text-muted"
      }
      let cc : Array[@view.ViewNode] = [@view.text(title, class=title_cls)]
      if subtitle != "" {
        cc.push(@view.text(subtitle, class="text-[12] truncate text-muted"))
      }
      let row = @view.row(
        id~,
        class="w-full px-3 items-center justify-between gap-3 bg-surface",
        children=[
          @view.row(class="items-center gap-2", children=leading),
          @view.row(class="items-center gap-2", children=cc),
          @view.row(class="items-center gap-2", children=trailing),
        ],
      ).h(height)
      (cc, row)
    }
  }
  let _ = center_children
  if draggable {
    bar.with_prop(@core.PROP_APP_REGION, 1.0)
  } else {
    bar
  }
}
