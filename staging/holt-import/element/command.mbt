///|
/// `Command`: a command palette, a search field over a filtered list
/// commands, with no look of its own.
/// - **The model** is the shared listbox's (`listbox.mbt`): the items
/// whose label or a keyword holds the trimmed query, ignoring case
/// their order; adjacent items of one `group` form a section under a
/// header, a section with no match goes, and a separator goes between two
/// sections shown (`separator`). With `filterable` off every item shows.
/// - **The view**: the app's `header` slot, the search bar (`search_prefix`
/// the search field, `search_suffix`), the rows in a scroll view, the
/// app's `empty` while no item shows (and no search is `loading`), the
/// app's `footer`. A row's look is the app's `item_class`: `focus:` while
/// highlighted, `checked:`, `disabled:`; a header takes `group_class`, a
/// separator `separator_class`.
/// - **The keys** are the search field's (or, without one, the command's
/// then one stop of the keyboard focus whose letters highlight by
/// typeahead): Up and Down move the highlight past disabled items
/// around the ends, Page Up and Down by a page, Return chooses
/// (`select`), Escape clears the query and, once it is empty, is
/// `cancel`. The keyboard's focus stays in the search field; the
/// highlighted row is revealed in the list.

///|
/// The items a `Command` takes (`ListboxItem`s keyed `id` / `label`).
const COMMAND_ITEMS_TS : String = "{ id: string; label: string; keywords?: string[]; group?: string | null; shortcut?: string | null; disabled?: boolean; checked?: boolean }[]"

///|
/// The white space a query is trimmed of: Unicode's `White_Space` (Rust's
/// `str::trim`).
const COMMAND_WHITE_SPACE : String = "\t\n\u{0b}\u{0c}\r \u{85}\u{a0}\u{1680}\u{2000}\u{2001}\u{2002}\u{2003}\u{2004}\u{2005}\u{2006}\u{2007}\u{2008}\u{2009}\u{200a}\u{2028}\u{2029}\u{202f}\u{205f}\u{3000}"

///|
fn command_items_of_json(j : Json) -> Result[Array[ListboxItem], String] {
  ListboxItem::list_of_json(j, id="id", label="label")
}

///|
pub(all) struct Command {
  mark : Unit
}

///|
pub fn Command::new() -> Command {
  { mark: (), }
}

///|
pub fn Command::component_spec() -> ComponentSpec {
  {
    name: "element::Command",
    js_name: "Command",
    props: [
      PropSpec::value(
        "items",
        optional=true,
        ty=Structured(ts=COMMAND_ITEMS_TS),
      ),
      PropSpec::value("query", optional=true, ty=Text),
      PropSpec::value("default_query", optional=true, ty=Text),
      PropSpec::value("searchable", optional=true, ty=Bool),
      PropSpec::value("filterable", optional=true, ty=Bool),
      PropSpec::value("placeholder", optional=true, ty=Text),
      PropSpec::value("auto_focus", optional=true, ty=Bool),
      PropSpec::value("loading", optional=true, ty=Bool),
      PropSpec::value("separator", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      PropSpec::value("search_accessibility_label", optional=true, ty=Text),
      PropSpec::value("search_bar_class", optional=true, ty=StyleClass),
      PropSpec::value("search_class", optional=true, ty=StyleClass),
      PropSpec::value("list_class", optional=true, ty=StyleClass),
      PropSpec::value("item_class", optional=true, ty=StyleClass),
      PropSpec::value("group_class", optional=true, ty=StyleClass),
      PropSpec::value("separator_class", optional=true, ty=StyleClass),
      PropSpec::renderer("render_item", ts="CommandEntry"),
      PropSpec::renderer("render_group", ts="ListboxGroup"),
      PropSpec::slot("header"),
      PropSpec::slot("footer"),
      PropSpec::slot("empty"),
      PropSpec::slot("search_prefix"),
      PropSpec::slot("search_suffix"),
    ],
    events: [
      EventSpec::new("select", payload=Text),
      EventSpec::new("highlight_change", payload=Structured(ts="string | null")),
      EventSpec::new("query_change", payload=Text),
      EventSpec::new("cancel", payload=Void),
    ],
  }
}

///|
/// A Bool prop that defaults to `true`.
fn command_bool_on(props : Props, name : String) -> Prop[Bool] {
  props.bool_opt(name).map(b => b.unwrap_or(true))
}

///|
/// Runs once: the query, the listbox, the search bar, the rows and the
/// slots.
pub fn Command::view(props : Props, cx : Scope) -> Element {
  let g = cx.graph
  let items_prop = calendar_json_prop(props, "items", command_items_of_json).map(v => {
      v.unwrap_or([])
    },
  )
  let query_prop = props.text_prop("query")
  let searchable = command_bool_on(props, "searchable")
  let filterable = command_bool_on(props, "filterable")
  let separator = command_bool_on(props, "separator")
  let loading = props.bool("loading")
  let label = props.string_prop("accessibilityLabel")
  let search_label = props.string_prop("search_accessibility_label")
  let first_query = props.text_prop("default_query").peek().unwrap_or("")
  let default_query = () => first_query
  let query = ListboxQuery::new(
    cx,
    controlled=() => query_prop.get(),
    default=default_query,
  )
  // Trimmed of any white space (tabs, a no-break space), as.
  let trimmed = g.memo(() => {
    query.get().trim(chars=COMMAND_WHITE_SPACE).to_owned()
  })
  let lb = Listbox::new(
    cx,
    () => items_prop.get(),
    query=() => trimmed.get(),
    searchable=() => searchable.peek(),
    separators=() => separator.get(),
    filter=() => searchable.get() && filterable.get(),
  )
  lb.on_highlight_change(id => {
    cx.emit_event(
      EmittedEvent::named_json(
        "highlight_change",
        match id {
          Some(id) => Json::string(id)
          None => Json::null()
        },
      ),
    )
  })
  // Each change of the rows: a new query (as typed: a space or a capital
  // is one) highlights its first enabled item, new items keep the
  // highlighted one while they can.
  lb.follow_query(() => query.get())
  let request_query = (next : String) => {
    if g.untrack(() => query.get()) == next {
      return
    }
    ignore(query.edited(next))
    cx.emit_event(EmittedEvent::named_string("query_change", next))
  }
  let choose = (i : Int32) => {
    match lb.item_now(i) {
      Some(item) if !item.disabled =>
        cx.emit_event(EmittedEvent::named_string("select", item.id))
      _ => ()
    }
  }
  // Escape clears a query, and with none it is `cancel`: the app closes
  // what holds the command.
  let escape = () => {
    if searchable.peek() && g.untrack(() => query.get()).length() > 0 {
      request_query("")
    } else {
      cx.emit_event(EmittedEvent::named("cancel"))
    }
  }
  // The list's keys, from the search field or the command (`command.rs`
  // bindings): they fire while the search field edits, the steps repeat,
  // Enter and Escape fire once per press.
  let list_keys = (el : Element, home_end : Bool) => {
    lb
    .bind_keys(el, choose~, home_end~)
    .on_key("escape", escape, when_=Always, repeat=false)
  }

  let search = list_keys(Element::input(cx), false)
    .flex_1()
    .style(() => props.style_id("search_class").get())
    .placeholder(() => props.string_prop("placeholder").get().unwrap_or(""))
    .accessibility_label(() => {
      match search_label.get() {
        Some(l) => l
        None => label.get().unwrap_or("")
      }
    })
    .input_option(NavigationKeys(true))
    // Return on a touch keyboard chooses and keeps the field for the next
    // query.
    .input_option(SubmitBehavior(@core.INPUT_SUBMIT_SUBMIT))
    // Out of the focus order while the search bar is hidden.
    .focusable(() => searchable.get())
    .text(() => query.get())
    .on_change_text(request_query)
    .on_submit(_ => {
      match lb.highlight.peek() {
        Some(i) => choose(i)
        None => ()
      }
    })
  let search_bar = Element::new(cx)
    .flex_row()
    .items_center()
    .style(() => props.style_id("search_bar_class").get())
    .hidden(() => !searchable.get())
    .child(Element::new(cx).focusable(() => false).slot("search_prefix"))
    .child(search)
    .child(Element::new(cx).focusable(() => false).slot("search_suffix"))

  let item_class = props.style_id("item_class")
  let group_class = props.style_id("group_class")
  let separator_class = props.style_id("separator_class")
  // Without a search field the list is the stop of the keyboard focus:
  // its letters and digits highlight by typeahead.
  let list = list_keys(Element::scroll(cx), true)
    .role(@core.AX_ROLE_LISTBOX)
    .optional_accessibility_label(label)
    .style(() => props.style_id("list_class").get())
    .on_key_down(key => !searchable.peek() && lb.type_ahead(key))
    // Without a search field Space chooses too.
    .on_key(
      "space",
      () => {
        match lb.highlight.peek() {
          Some(i) => choose(i)
          None => ()
        }
      },
      repeat=false,
      active=() => !searchable.peek(),
    )
    .focusable(() => !searchable.get())
    // Screen readers hear it busy while a search is loading.
    .accessibility_busy(() => loading.get())
    // It shrinks and scrolls in a command whose height is held.
    .layout(@core.PROP_SHRINK, 1.0)
    .layout(@core.PROP_MIN_H, 0.0)
  lb.present(
    list,
    item_class=() => item_class.get(),
    group_class=() => group_class.get(),
    separator_class=() => separator_class.get(),
    choose~,
    render_item=() => props.bool("render_item").get(),
    render_group=() => props.bool("render_group").get(),
    id_key="id",
    label_key="label",
  )
  let empty = Element::new(cx)
    .focusable(() => false)
    .hidden(() => lb.shown.get().items.length() > 0 || loading.get())
    .slot("empty")

  let root = Element::new(cx)
    .flex_col()
    .child(Element::new(cx).focusable(() => false).slot("header"))
    .child(search_bar)
    .child(list)
    .child(empty)
    .child(Element::new(cx).focusable(() => false).slot("footer"))
  let focus = () => {
    if searchable.peek() {
      search.take_focus()
    } else {
      list.take_focus()
    }
  }
  // The search field takes the focus when it shows.
  if props.bool("auto_focus").peek() && searchable.peek() {
    search.take_focus()
  }
  cx.register_method("focus", _ => {
    focus()
    None
  })
  cx.register_method("highlight", args => {
    match method_string(args, 0) {
      Some(id) => Some(Bool(lb.highlight_id(id)))
      None => Some(Bool(false))
    }
  })
  cx.register_method("matched_count", _ => {
    Some(Number(lb.shown_now().items.length().to_double()))
  })
  root
}

///|
pub fn Command::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Command::new())
}

///|
pub impl Component for Command with fn spec() -> ComponentSpec {
  Command::component_spec()
}

///|
pub impl Component for Command with fn view(props : Props, cx : Scope) -> Element {
  Command::view(props, cx)
}
