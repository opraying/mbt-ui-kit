///|
fn split_app(
  build : () -> @Ui.ViewNode[Unit, @Ui.NoEnv],
) -> @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "SplitApp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) { build() },
  )
}

///|
async test "split_view: drag, keys, double click and the room there is" {
  let size = @Reactive.Signal::new(200.0)
  let root = @UiTesting.mount_test_root(
    split_app(fn() {
      @UiKitComponents.split_view(
        fn() { note("a") },
        fn() { note("b") },
        size_px=@Ui.Bind::signal(size),
        min_second_size=100.0,
        testid="sp",
      )
    }),
    (),
  )
  let grip = @UiTesting.Locator::test_id("sp-divider")
  root.settle()
  root.fire_value(@UiTesting.Locator::test_id("sp"), "layout", "0,0,500,200")
  root.fire_value(grip, "pan_start", "0,0,0,0,0,0")
  root.fire_value(grip, "pan_move", "0,0,0,0,60,5")
  assert_eq(size.peek(), 260.0)
  // Never into the second pane's own room.
  root.fire_value(grip, "pan_move", "0,0,0,0,900,5")
  root.fire_value(grip, "pan_end", "0,0,0,0,900,5")
  assert_eq(size.peek(), 400.0)
  root.press_key(grip, "ArrowLeft")
  assert_eq(size.peek(), 390.0)
  root.press_key(grip, "Home")
  assert_eq(size.peek(), 120.0)
  root.fire(grip, "dblclick")
  assert_eq(size.peek(), 200.0)
  // Taken away on the way: as before.
  root.fire_value(grip, "pan_start", "0,0,0,0,0,0")
  root.fire_value(grip, "pan_move", "0,0,0,0,60,5")
  assert_eq(size.peek(), 260.0)
  root.fire_value(grip, "pan_cancel", "0,0,0,0,60,5")
  assert_eq(size.peek(), 200.0)
  // A press alone changes nothing.
  root.fire(grip, "click")
  assert_eq(size.peek(), 200.0)
  root.dispose()
}

///|
async test "dock_area: a docked panel is resized, the state learns of it at the end" {
  let edge = fn(placement : @behaviors.DockPlacement, id : String) {
    Some(
      (
        {
          panel: @behaviors.DockPanelState::leaf(id),
          placement,
          size: 200.0,
          open: true,
        } : @behaviors.DockEdgeState),
    )
  }
  let state = @Reactive.Signal::new(
    @behaviors.DockAreaState::new(
      @behaviors.DockPanelState::leaf("main"),
      left_dock=edge(Left, "files"),
      bottom_dock=edge(Bottom, "log"),
    ),
  )
  let built = Ref(0)
  let root = @UiTesting.mount_test_root(
    split_app(fn() {
      @UiKitComponents.dock_area(
        @Ui.Bind::signal(state),
        render_panel=fn(id) {
          built.val += 1
          note(id)
        },
        testid="dk",
      )
    }),
    (),
  )
  root.settle()
  root.fire_value(@UiTesting.Locator::test_id("dk"), "layout", "0,0,800,600")
  let before = built.val
  let drag = async fn(id : String, by : String) {
    let grip = @UiTesting.Locator::test_id(id)
    root.fire_value(grip, "pan_start", "0,0,0,0,0,0")
    root.fire_value(grip, "pan_move", "0,0,0,0," + by)
    root.settle()
  }
  drag("dk-left-divider", "40,0")
  assert_eq(built.val, before)
  assert_eq(state.peek().left_dock.unwrap().size, 200.0)
  root.fire_value(
    @UiTesting.Locator::test_id("dk-left-divider"),
    "pan_end",
    "0,0,0,0,40,0",
  )
  assert_eq(state.peek().left_dock.unwrap().size, 240.0)
  root.settle()
  // The line of a bottom panel is above it: up makes it bigger.
  drag("dk-bottom-divider", "0,-30")
  root.fire_value(
    @UiTesting.Locator::test_id("dk-bottom-divider"),
    "pan_end",
    "0,0,0,0,0,-30",
  )
  assert_eq(state.peek().bottom_dock.unwrap().size, 230.0)
  root.dispose()
}

///|
async test "dock_area: the state says which tab shows, and learns of a press" {
  let state = @Reactive.Signal::new(
    @behaviors.DockAreaState::new(
      @behaviors.DockPanelState::tabs(["one", "two", "three"], active_index=1),
    ),
  )
  let root = @UiTesting.mount_test_root(
    split_app(fn() {
      @UiKitComponents.dock_area(
        @Ui.Bind::signal(state),
        render_panel=fn(id) { note("body of " + id) },
        testid="dk",
      )
    }),
    (),
  )
  root.settle()
  assert_true(root.html().contains("body of two"))
  root.fire(@UiTesting.Locator::test_id("dk-tab-three"), "click")
  root.settle()
  assert_true(root.html().contains("body of three"))
  assert_true(state.peek().center.info is @behaviors.Tabs(active_index=2))
  // A saved layout comes back as it was left.
  ignore(
    state.set(
      @behaviors.DockAreaState::new(
        @behaviors.DockPanelState::tabs(["one", "two", "three"]),
      ),
    ),
  )
  root.settle()
  assert_true(root.html().contains("body of one"))
  root.dispose()
}

///|
fn note(text : String) -> @Ui.ViewNode[Unit, @Ui.NoEnv] {
  @Ui.ViewBuilder::make("ui:label").prop_str("text", text).text_child(text)
}

///|
async test "accordion: shows the content of the open item, one at a time" {
  let root = @UiTesting.mount_test_root(
    split_app(fn() {
      @UiKitComponents.accordion(
        items=[
          @spec.Item::new("a", label="First"),
          @spec.Item::new("b", label="Second"),
        ],
        content=fn(id) { note("body of " + id) },
        initial="a",
        testid="acc",
      )
    }),
    (),
  )
  root.settle()
  assert_true(root.html().contains("body of a"))
  assert_false(root.html().contains("body of b"))
  root.fire(@UiTesting.Locator::test_id("acc-b"), "click")
  root.settle()
  assert_true(root.html().contains("body of b"))
  assert_false(root.html().contains("body of a"))
  root.dispose()
}
