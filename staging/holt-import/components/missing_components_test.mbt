///|
/// Unit tests for the 10 styled `holt/ui/components` wrappers:
/// `sheet_panel`, `alert_dialog`, `secure_field`, `number_input`, `collapsible`,
/// `carousel`, `avatar_group`, `link_view`, `aspect_ratio_box`, `menubar`.

///|
test "pure helpers: clamp_number, parse_number_text, format_number_text, carousel_step_index, AspectRatio" {
  assert_eq(@components.clamp_number(5.0, min=Some(0.0), max=Some(10.0)), 5.0)
  assert_eq(@components.clamp_number(-4.0, min=Some(0.0), max=Some(10.0)), 0.0)
  assert_eq(@components.clamp_number(15.0, min=Some(0.0), max=Some(10.0)), 10.0)

  assert_eq(@components.parse_number_text("42"), Some(42.0))
  assert_eq(@components.parse_number_text(" -3.5 "), Some(-3.5))
  assert_eq(@components.parse_number_text(""), None)
  assert_eq(@components.parse_number_text("abc"), None)
  assert_eq(@components.parse_number_text("1.2.3"), None)

  assert_eq(@components.format_number_text(12.0), "12")
  assert_eq(@components.format_number_text(3.25), "3.25")

  // Looping carousel
  assert_eq(@components.carousel_step_index(0, -1, 3, looping=true), 2)
  assert_eq(@components.carousel_step_index(2, 1, 3, looping=true), 0)
  // Clamping carousel
  assert_eq(@components.carousel_step_index(0, -1, 3, looping=false), 0)
  assert_eq(@components.carousel_step_index(2, 1, 3, looping=false), 2)

  assert_true(
    (@components.AspectRatio::Ratio16x9.value() - 16.0 / 9.0).abs() < 0.001,
  )
  assert_true(
    (@components.AspectRatio::Ratio4x3.value() - 4.0 / 3.0).abs() < 0.001,
  )
  assert_eq(@components.AspectRatio::Ratio1x1.value(), 1.0)
  assert_eq(@components.AspectRatio::Custom(2.0).value(), 2.0)
  assert_eq(@components.AspectRatio::Custom(-1.0).value(), 1.0)
}

///|
test "10 styled core components mount, react, and dispose cleanly on native+js" {
  @view.reset_app_runtime()
  let trace = KitTraceSink::new()
  let sheet_open = @view.create_signal(false)
  let alert_open = @view.create_signal(false)
  let pw = @view.create_signal("hunter2")
  let num = @view.create_signal(10.0)
  let col_open = @view.create_signal(false)
  let slide_idx = @view.create_signal(0)
  let menu_active = @view.create_signal("")
  let stack = @components.OverlayStackController::new()

  let mounted = @view.mount_view_tree(trace.sink(), fn() {
    @view.column(children=[
      @components.sheet_panel(
        sheet_open,
        title="Inspector Sheet",
        side=@components.SheetSide::Right,
        stack=Some(stack),
        body=fn() { @view.text("sheet-body-marker") },
        id="t-sheet",
      ),
      @components.alert_dialog(
        alert_open,
        title="Delete workspace?",
        description="This action cannot be undone.",
        confirm_label="Delete",
        cancel_label="Keep",
        destructive=true,
        stack=Some(stack),
        id="t-alert",
      ),
      @components.secure_field(pw, label="Password", id="t-sec"),
      @components.number_input(
        num,
        min=Some(0.0),
        max=Some(100.0),
        step=5.0,
        label="Concurrency",
        id="t-num",
      ),
      @components.collapsible(
        "Advanced Options",
        col_open,
        fn() { @view.text("collapsible-body-marker") },
        subtitle="3 settings",
        id="t-col",
      ),
      @components.carousel(
        [
          fn() { @view.text("slide-zero-marker") },
          fn() { @view.text("slide-one-marker") },
          fn() { @view.text("slide-two-marker") },
        ],
        slide_idx,
        looping=true,
        show_dots=true,
        id="t-car",
      ),
      @components.avatar_group(
        [
          @components.AvatarItem::new("AL"),
          @components.AvatarItem::new("BK"),
          @components.AvatarItem::new("CM"),
          @components.AvatarItem::new("DN"),
          @components.AvatarItem::new("EV"),
        ],
        max_visible=3,
        id="t-avg",
      ),
      @components.link_view(
        "Documentation",
        href="https://holt.dev",
        kind=@components.LinkKind::External,
        id="t-link-ext",
      ),
      @components.link_view("Disabled Link", disabled=true, id="t-link-dis"),
      @components.aspect_ratio_box(
        ratio=@components.AspectRatio::Ratio16x9,
        width=160.0,
        children=[@view.text("16:9 media")],
        id="t-ar",
      ),
      @components.menubar(
        [
          @components.MenubarMenu::new("file", "File", [
            @components.menu_item("new", "New Window", shortcut="Cmd+N"),
            @components.menu_separator(),
            @components.menu_item("quit", "Quit", shortcut="Cmd+Q"),
          ]),
          @components.MenubarMenu::new("edit", "Edit", [
            @components.menu_item("copy", "Copy", shortcut="Cmd+C"),
          ]),
        ],
        active_menu=Some(menu_active),
        id="t-mb",
      ),
    ])
  })

  let contains_text = fn(s : String) -> Bool {
    let mut hit = false
    trace.texts.each(fn(_k, v) { if v == s { hit = true } })
    hit
  }

  // Initial state checks
  assert_true(contains_text("Password"))
  assert_true(contains_text("Show"))
  assert_true(contains_text("Concurrency"))
  assert_true(contains_text("Advanced Options"))
  assert_false(contains_text("collapsible-body-marker"))
  assert_true(contains_text("slide-zero-marker"))
  assert_false(contains_text("slide-one-marker"))
  assert_true(contains_text("+2"))
  assert_true(contains_text("Documentation ↗"))
  assert_true(contains_text("16:9 media"))
  assert_true(contains_text("File"))
  assert_true(contains_text("Edit"))
  assert_false(contains_text("sheet-body-marker"))
  assert_false(contains_text("Delete workspace?"))

  // Reactive transitions
  col_open.set(true)
  assert_true(contains_text("collapsible-body-marker"))
  col_open.set(false)
  assert_false(contains_text("collapsible-body-marker"))

  slide_idx.set(1)
  assert_true(contains_text("slide-one-marker"))
  assert_false(contains_text("slide-zero-marker"))

  sheet_open.set(true)
  assert_true(contains_text("sheet-body-marker"))
  assert_true(stack.is_top("t-sheet"))
  assert_true(stack.handle_escape())
  assert_false(sheet_open.peek())
  assert_false(contains_text("sheet-body-marker"))

  alert_open.set(true)
  assert_true(contains_text("Delete workspace?"))
  assert_true(stack.is_top("t-alert"))
  assert_true(stack.handle_escape())
  assert_false(alert_open.peek())
  assert_false(contains_text("Delete workspace?"))

  menu_active.set("file")
  assert_true(contains_text("New Window"))
  menu_active.set("")

  mounted.unmount()
  @view.reset_app_runtime()
}
