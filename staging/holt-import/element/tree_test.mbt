///|
/// src/{main.mbt, lib/{a.mbt}}, docs/{Guide (disabled), API}, README
/// (disabled), zeta. Nodes: 0 src, 1 main, 2 lib, 3 a, 4 docs, 5 guide,
/// 6 api, 7 readme, 8 zeta.
fn tree_items() -> Json {
  [
    {
      "id": "src",
      "label": "src",
      "children": [
        { "id": "main", "label": "main.mbt" },
        {
          "id": "lib",
          "label": "lib",
          "children": [{ "id": "a", "label": "a.mbt" }],
        },
      ],
    },
    {
      "id": "docs",
      "label": "docs",
      "children": [
        { "id": "guide", "label": "Guide", "disabled": true },
        { "id": "api", "label": "API" },
      ],
    },
    { "id": "readme", "label": "README", "disabled": true },
    { "id": "zeta", "label": "zeta" },
  ]
}

///|
fn tree_flat() -> @element.TreeFlat {
  @element.TreeFlat::new(@element.TreeItem::list_of_json(tree_items()).unwrap())
}

///|
/// A surface with a Tree at node 70, its items set, then `props`.
fn tree_surface(
  props : Array[(String, @element.PropValue)],
) -> @element.ComponentSurface raise {
  let s = @element.ComponentSurface::empty()
  match @element.Tree::register(s.registry) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  match s.create(70, "Tree") {
    Err(e) => fail(e)
    Ok(_) => ()
  }
  tree_set(s, "items", @element.Json(tree_items()))
  for p in props {
    tree_set(s, p.0, p.1)
  }
  s
}

///|
fn tree_set(
  s : @element.ComponentSurface,
  name : String,
  v : @element.PropValue,
) -> Unit raise {
  match s.set_prop(70, name, Some(v)) {
    Err(e) => fail(e)
    Ok(_) => ()
  }
}

///|
fn tree_list(s : @element.ComponentSurface) -> @element.Element raise {
  match cal_find(s.nodes.get(70).unwrap().element, p => p.kind == Scroll) {
    Some(p) => p
    None => fail("no list")
  }
}

///|
fn tree_row(s : @element.ComponentSurface, label : String) -> Int32 raise {
  for r in tree_list(s).parts().filter(p => p.role != 0) {
    if r.parts().last().unwrap().text == label {
      return r.id
    }
  }
  fail("no row \{label}")
}

///|
/// What the rows show: the label after `*` selected, `+` expanded, `^` the
/// keys' row with the focus, `!` disabled.
fn tree_rows(s : @element.ComponentSurface) -> Array[String] raise {
  tree_list(s)
  .parts()
  .filter(p => p.role != 0)
  .map(r => {
    let mark = (bit : Int32, m : String) => {
      if (r.states & bit) != 0 {
        m
      } else {
        ""
      }
    }
    mark(@element.STATE_SELECTED, "*") +
    mark(@element.STATE_EXPANDED, "+") +
    mark(@element.STATE_HIGHLIGHTED, "^") +
    mark(@element.STATE_DISABLED, "!") +
    r.parts().last().unwrap().text
  })
}

///|
fn tree_key(
  s : @element.ComponentSurface,
  key : String,
) -> Array[@element.EmittedEvent] {
  s.key(70, key).1
}

///|
fn selected_change(id : String) -> @element.EmittedEvent {
  @element.EmittedEvent::named_string("selected_change", id)
}

///|
fn expanded_change(ids : Array[String]) -> @element.EmittedEvent {
  @element.EmittedEvent::named_json(
    "expanded_change",
    Json::array(ids.map(id => Json::string(id))),
  )
}

///|
test "tree model: flattened depth first, collapsed subtrees skipped" {
  let flat = tree_flat()
  assert_eq(flat.nodes.length(), 9)
  assert_eq(flat.nodes[2].depth, 1)
  assert_eq(flat.nodes[3].depth, 2)
  assert_eq(flat.nodes[0].end, 4)
  assert_eq(flat.find("docs"), Some(4))
  assert_eq(flat.ancestors(3), [2, 0])
  assert_eq(flat.children(0), [1, 2])
  assert_true(flat.folder(2))
  assert_true(!flat.folder(1))
  // Leaves and unknown ids never expand; the order is the items'.
  assert_eq(flat.open(["lib", "main", "nope", "src"]).nodes, [0, 2])
  let shown = (ids : Array[String]) => {
    @element.TreeShown::new(flat, flat.open(ids)).rows
  }
  assert_eq(shown([]), [0, 4, 7, 8])
  assert_eq(shown(["src"]), [0, 1, 2, 4, 7, 8])
  assert_eq(shown(["src", "lib"]), [0, 1, 2, 3, 4, 7, 8])
  // Under a collapsed item an expanded one shows nothing.
  assert_eq(shown(["lib"]), [0, 4, 7, 8])
  assert_true(@element.TreeItem::list_of_json([{ "label": "x" }]) is Err(_))
  assert_eq(
    @element.TreeItem::new("a", "A").child(@element.TreeItem::new("b", "B")).children.length(),
    1,
  )
}

///|
test "tree model: steps pass disabled rows and go around; typeahead; cursor" {
  let flat = tree_flat()
  let all = @element.TreeShown::new(flat, flat.open([]))
  assert_eq(all.step(flat, None, Next), Some(0))
  assert_eq(all.step(flat, None, Previous), Some(8))
  assert_eq(all.step(flat, Some(8), Next), Some(0))
  assert_eq(all.step(flat, Some(4), Next), Some(8))
  assert_eq(all.step(flat, Some(0), Previous), Some(8))
  assert_eq(all.step(flat, Some(4), Last), Some(8))
  // From a hidden node: from the row of the collapsed item above it.
  let src = @element.TreeShown::new(flat, flat.open(["src"]))
  assert_eq(src.step(flat, Some(3), Next), Some(4))
  assert_eq(all.cursor(flat, Some(3)), Some(0))
  assert_eq(all.cursor(flat, None), Some(0))
  assert_eq(all.find_typed(flat, None, "d"), Some(4))
  assert_eq(all.find_typed(flat, Some(4), "z"), Some(8))
  // README is disabled; a.mbt is hidden.
  assert_eq(all.find_typed(flat, None, "r"), None)
  assert_eq(all.find_typed(flat, None, "a"), None)
  let docs = @element.TreeShown::new(flat, flat.open(["docs"]))
  assert_eq(docs.find_typed(flat, None, "a"), Some(6))
  assert_eq(docs.find_typed(flat, None, "g"), None)
  // The same letter again moves on, around the end.
  let both = @element.TreeShown::new(flat, flat.open(["src", "lib", "docs"]))
  assert_eq(both.find_typed(flat, Some(3), "a"), Some(6))
  assert_eq(both.find_typed(flat, Some(3), "aa"), Some(6))
  assert_eq(both.find_typed(flat, Some(6), "aa"), Some(3))
  // More letters keep the node while it matches.
  assert_eq(both.find_typed(flat, Some(3), "a."), Some(3))
}

///|
test "tree: Down and Up select rows shown, past disabled ones and around" {
  let s = tree_surface([])
  assert_eq(tree_rows(s), ["src", "docs", "!README", "zeta"])
  assert_eq(tree_key(s, "ArrowDown"), [selected_change("src")])
  assert_eq(tree_key(s, "ArrowDown"), [selected_change("docs")])
  assert_eq(tree_key(s, "ArrowDown"), [selected_change("zeta")])
  assert_eq(tree_key(s, "ArrowDown"), [selected_change("src")])
  assert_eq(tree_key(s, "ArrowUp"), [selected_change("zeta")])
  assert_eq(tree_key(s, "Home"), [selected_change("src")])
  assert_eq(tree_key(s, "End"), [selected_change("zeta")])
  assert_eq(tree_rows(s), ["src", "docs", "!README", "*zeta"])
  assert_eq(s.key(70, "Tab"), (false, []))
}

///|
test "tree: Right expands, then goes to the first enabled child; Left back" {
  let s = tree_surface([])
  // Nothing selected: Right selects the first row, as Down does.
  assert_eq(tree_key(s, "ArrowRight"), [selected_change("src")])
  assert_eq(tree_key(s, "ArrowRight"), [
    expanded_change(["src"]),
    @element.EmittedEvent::named_string("expand", "src"),
  ])
  assert_eq(tree_rows(s), [
    "*+src", "main.mbt", "lib", "docs", "!README", "zeta",
  ])
  assert_eq(tree_key(s, "ArrowRight"), [selected_change("main")])
  // A leaf: Right does nothing; Left goes to the parent, then collapses it.
  assert_eq(tree_key(s, "ArrowRight"), [])
  assert_eq(tree_key(s, "ArrowLeft"), [selected_change("src")])
  assert_eq(tree_key(s, "ArrowLeft"), [
    expanded_change([]),
    @element.EmittedEvent::named_string("collapse", "src"),
  ])
  assert_eq(tree_rows(s), ["*src", "docs", "!README", "zeta"])
  // The first enabled child: Guide is disabled.
  ignore(tree_key(s, "ArrowDown"))
  ignore(tree_key(s, "ArrowRight"))
  assert_eq(tree_key(s, "ArrowRight"), [selected_change("api")])
}

///|
test "tree: Return toggles a folder and acts on a leaf; Space toggles" {
  let s = tree_surface([("default_selected", @element.String("docs"))])
  assert_eq(tree_rows(s), ["src", "*docs", "!README", "zeta"])
  assert_eq(tree_key(s, " "), [
    expanded_change(["docs"]),
    @element.EmittedEvent::named_string("expand", "docs"),
  ])
  assert_eq(tree_key(s, "Enter"), [
    expanded_change([]),
    @element.EmittedEvent::named_string("collapse", "docs"),
  ])
  ignore(tree_key(s, "End"))
  assert_eq(tree_key(s, "Enter"), [
    @element.EmittedEvent::named_string("action", "zeta"),
  ])
  assert_eq(tree_key(s, " "), [])
}

///|
test "tree: a hidden selection is acted on from the row it is under" {
  let s = tree_surface([
    ("expanded", @element.Json(["src", "lib"])),
    ("default_selected", @element.String("a")),
  ])
  assert_eq(tree_rows(s), [
    "+src", "main.mbt", "+lib", "*a.mbt", "docs", "!README", "zeta",
  ])
  assert_eq(tree_key(s, "ArrowLeft"), [selected_change("lib")])
  tree_set(s, "expanded", @element.Json(["lib"]))
  ignore(s.focus(70, true))
  assert_eq(tree_rows(s), ["^src", "docs", "!README", "zeta"])
  assert_eq(tree_key(s, "ArrowRight"), [
    expanded_change(["lib", "src"]),
    @element.EmittedEvent::named_string("expand", "src"),
  ])
  // Down goes on from the row it was under.
  assert_eq(tree_key(s, "ArrowDown"), [selected_change("docs")])
}

///|
test "tree: letters select by typeahead, starting again after a pause" {
  let now = Ref(0.0)
  let s = tree_surface([])
  s.set_clock(() => now.val)
  assert_eq(tree_key(s, "z"), [selected_change("zeta")])
  now.val = 100.0
  assert_eq(tree_key(s, "D"), [])
  now.val = 2000.0
  assert_eq(tree_key(s, "d"), [selected_change("docs")])
  assert_eq(tree_key(s, "?"), [])
}

///|
test "tree: a press selects and toggles; a double press acts" {
  let now = Ref(0.0)
  let s = tree_surface([])
  s.set_clock(() => now.val)
  ignore(s.take_ops())
  let src = tree_row(s, "src")
  assert_eq(s.press(src), [
    selected_change("src"),
    expanded_change(["src"]),
    @element.EmittedEvent::named_string("expand", "src"),
  ])
  // The keys go on from the row pressed.
  assert_true(s.take_ops().contains(@element.TreeOp::Focus(id=70)))
  let zeta = tree_row(s, "zeta")
  now.val = 1000.0
  assert_eq(s.press(zeta), [selected_change("zeta")])
  now.val = 1200.0
  assert_eq(s.press(zeta), [
    @element.EmittedEvent::named_string("action", "zeta"),
  ])
  now.val = 1300.0
  assert_eq(s.press(zeta), [])
  assert_eq(s.press(tree_row(s, "README")), [])
}

///|
test "tree: the keys' row takes focus: styles while the tree has the focus" {
  let s = tree_surface([])
  ignore(s.focus(70, true))
  assert_eq(tree_rows(s), ["^src", "docs", "!README", "zeta"])
  ignore(tree_key(s, "ArrowDown"))
  ignore(tree_key(s, "ArrowDown"))
  assert_eq(tree_rows(s), ["src", "*^docs", "!README", "zeta"])
  ignore(s.focus(70, false))
  assert_eq(tree_rows(s), ["src", "*docs", "!README", "zeta"])
}

///|
test "tree: controlled selected and expanded stay on the props" {
  let s = tree_surface([
    ("selected", @element.Json("docs")),
    ("expanded", @element.Json([])),
  ])
  assert_eq(tree_key(s, "ArrowDown"), [selected_change("zeta")])
  assert_eq(tree_key(s, "ArrowRight"), [
    expanded_change(["docs"]),
    @element.EmittedEvent::named_string("expand", "docs"),
  ])
  assert_eq(tree_rows(s), ["src", "*docs", "!README", "zeta"])
  tree_set(s, "expanded", @element.Json(["docs"]))
  tree_set(s, "selected", @element.Json(Json::null()))
  assert_eq(tree_rows(s), ["src", "+docs", "!Guide", "API", "!README", "zeta"])
}

///|
test "tree: disabled takes no keys nor presses" {
  let s = tree_surface([("disabled", @element.Bool(true))])
  assert_eq(s.key(70, "ArrowDown"), (false, []))
  assert_eq(s.press(tree_row(s, "src")), [])
  assert_eq(tree_rows(s), ["!src", "!docs", "!README", "!zeta"])
}

///|
test "tree: reveal_item expands the items above and scrolls to the row" {
  let s = tree_surface([])
  ignore(s.take_ops())
  assert_eq(s.call_method(70, "reveal_item", [Some(String("a"))]), Ok(None))
  assert_eq(s.take_routed_events(), [
    (70, expanded_change(["src", "lib"])),
    (70, @element.EmittedEvent::named_string("expand", "src")),
    (70, @element.EmittedEvent::named_string("expand", "lib")),
  ])
  let a = tree_row(s, "a.mbt")
  assert_true(s.take_ops().contains(@element.TreeOp::Reveal(id=a)))
  // Controlled: the row is scrolled to once the app expands the items.
  let s = tree_surface([("expanded", @element.Json([]))])
  ignore(s.call_method(70, "reveal_item", [Some(String("api"))]))
  ignore(s.take_ops())
  tree_set(s, "expanded", @element.Json(["docs"]))
  let api = tree_row(s, "API")
  assert_true(s.take_ops().contains(@element.TreeOp::Reveal(id=api)))
  assert_eq(s.call_method(70, "reveal_item", [Some(String("nope"))]), Ok(None))
}
