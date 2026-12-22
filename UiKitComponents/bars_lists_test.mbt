///|
/// E4c: platform-neutral bars and lists that replace the self-drawn
/// platform-module compositions (window toolbar, navigation rows, grouped
/// sections, ...).
fn bars_lists_app(
  log : Ref[Array[String]],
) -> @Ui.UiComp[Unit, Unit, Bool, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "BarsListsApp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(h, _m) {
      h
      .el("ui:vstack")
      .children([
        @UiKitComponents.toolbar(
          title="Inbox",
          leading=[
            @Ui.ViewBuilder::make("ui:label")
            .attr("data-testid", "tb-back")
            .prop_str("testid", "tb-back")
            .text_child("Back"),
          ],
          trailing=[
            @Ui.ViewBuilder::make("ui:label").text_child("Edit"),
            @Ui.ViewBuilder::make("ui:label").text_child("Share"),
          ],
          testid="tb",
        ),
        @UiKitComponents.list_section(
          title="Network",
          footer="Footer note",
          children=[
            @UiKitComponents.list_row(
              "Wi-Fi",
              detail="Connected",
              chevron=true,
              on_press=fn() { log.val.push("press:wifi") },
              testid="row-wifi",
            ),
            @UiKitComponents.list_row(
              "Bluetooth",
              subtitle="Off",
              disabled=true,
              on_press=fn() { log.val.push("press:bt") },
              testid="row-bt",
            ),
            @UiKitComponents.list_row(
              "Address",
              detail="1.2.3",
              testid="row-ip",
            ),
          ],
          testid="sec",
        ),
        @UiKitComponents.toolbar(
          placement=Bottom,
          leading=[@Ui.ViewBuilder::make("ui:label").text_child("3 items")],
          testid="status",
        ),
      ])
    },
  )
}

///|
async test "E4c Toolbar / ListSection / ListRow: slots, text, press, disabled" {
  let log : Ref[Array[String]] = Ref([])
  let root = @UiTesting.mount_test_root(bars_lists_app(log), ())
  root.settle()
  let text = root.text()
  for
    s in [
      "Inbox", "Back", "Edit", "Share", "Network", "Wi-Fi", "Connected", "Bluetooth",
      "Off", "Footer note", "3 items",
    ] {
    assert_true(text.contains(s), msg="missing \{s}")
  }
  assert_true(root.html().contains("listrow-chevron"))
  assert_true(root.exists(@UiTesting.Locator::test_id("tb-back")))
  root.fire(@UiTesting.Locator::test_id("row-wifi"), "click")
  root.fire(@UiTesting.Locator::test_id("row-bt"), "click")
  root.settle()
  assert_eq(log.val, ["press:wifi"])
  let html = root.html()
  assert_true(html.contains("toolbar-root"))
  assert_true(html.contains("listsection-body"))
  // Nothing hears the last row: it is no button and does not light up.
  let still = html[html.find("row-ip").unwrap() - 200:].to_owned()
  let still = still[:still.find("Address").unwrap()].to_owned()
  let still = still[still.rev_find("<").unwrap():].to_owned()
  assert_false(still.contains("hover:"))
  assert_true(html.contains("listrow-chevron"))
  root.dispose()
}

///|
test "E4c specs: Toolbar / ListRow / ListSection are catalog components" {
  let spec = @spec.find_component_spec("Toolbar").unwrap()
  assert_eq(spec.meta.role, "toolbar")
  let row = @spec.find_component_spec("ListRow").unwrap()
  assert_true(row.action_spec("press") is Some(_))
  assert_true(@spec.find_component_spec("ListSection") is Some(_))
}

///|
/// Links that carry a real href render as `ui:link` (`<a>` on web);
/// client routes and disabled links stay link-role row buttons.
fn links_app() -> @Ui.UiComp[Unit, Unit, Bool, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "LinksApp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(h, _m) {
      h
      .el("ui:vstack")
      .children([
        @UiKitComponents.link_view("Docs", href="/docs", testid="lk-doc"),
        @UiKitComponents.link_view(
          "Site",
          href="https://example.com",
          kind="external",
          testid="lk-ext",
        ),
        @UiKitComponents.link_view(
          "Route",
          href="/settings",
          kind="route",
          testid="lk-route",
        ),
        @UiKitComponents.link_view("Anchor", href="#guide", testid="lk-hash"),
        @UiKitComponents.link_view(
          "Off",
          href="/off",
          disabled=true,
          testid="lk-off",
        ),
        @UiKitComponents.breadcrumb(
          items=[
            @UiKitComponents.Item::new("home", label="Home", href="/"),
            @UiKitComponents.Item::new("docs", label="Docs"),
            @UiKitComponents.Item::new("page", label="Page", href="/docs/page"),
          ],
          testid="crumbs",
        ),
      ])
    },
  )
}

///|
async test "E4c links: LinkView / Breadcrumb hrefs are semantic links" {
  let root = @UiTesting.mount_test_root(links_app(), ())
  root.settle()
  let html = root.html()
  assert_true(html.contains("<ui:link href=\"/docs\""))
  assert_true(
    html.contains(
      "href=\"https://example.com\" target=\"_blank\" rel=\"noopener noreferrer\"",
    ),
  )
  // Client routes and disabled links stay link-role buttons.
  assert_false(html.contains("<ui:link href=\"/settings\""))
  assert_false(html.contains("<ui:link href=\"/off\""))
  // In-page anchors / hash routes are app targets, not navigable URLs.
  assert_false(html.contains("<ui:link href=\"#guide\""))
  // Breadcrumb: "Home" has an href, "Docs" has none, the current page is text.
  assert_true(html.contains("<ui:link data-slot=\"breadcrumb-item\""))
  assert_true(html.contains("href=\"/\">"))
  assert_false(html.contains("/docs/page"))
  assert_true(html.contains("aria-current=\"page\""))
  root.dispose()
}

///|
async test "disabled items stay disabled; an unknown tone is still seen" {
  let got : Ref[Array[String]] = Ref([])
  let items = [
    @UiKitComponents.Item::new("a", label="First"),
    @UiKitComponents.Item::new("b", label="Second", disabled=true),
  ]
  let say = fn(who : String) { fn(id : String) { got.val.push(who + id) } }
  let root = @UiTesting.mount_test_root(
    (
      @Ui.UiComp::make(
        "ItemsApp",
        init=fn(ctx) { ctx.set(()) },
        update=fn(ctx, _msg) { ctx.set(()) },
        view=fn(h, _m) {
          h
          .el("ui:vstack")
          .children([
            @UiKitComponents.radio_group(
              items~,
              on_change=say("radio "),
              testid="r",
            ),
            @UiKitComponents.segmented_control(
              segments=items,
              on_change=say("segment "),
              testid="s",
            ),
            @UiKitComponents.tabs(items~, on_change=say("tab ")),
            @UiKitComponents.accordion(
              items~,
              on_toggle=say("fold "),
              testid="f",
            ),
            @UiKitComponents.avatar(
              initials="MB",
              tone="nobody-knows",
              testid="av",
            ),
          ])
        },
      ) : @Ui.UiComp[Unit, Unit, Bool, @Ui.NoEnv]),
    (),
  )
  root.settle()
  for id in ["r-b", "s-b", "tabs-b", "f-b"] {
    root.fire(@UiTesting.Locator::test_id(id), "click")
  }
  root.settle()
  assert_eq(got.val, [])
  root.fire(@UiTesting.Locator::test_id("r-a"), "click")
  root.settle()
  assert_eq(got.val, ["radio a"])
  assert_true(root.html().contains("bg-primary"))
}
