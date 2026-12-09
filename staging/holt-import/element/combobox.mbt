///|
/// `Combobox`: one value or several chosen from a list of items, typed
/// into an input that filters them, with no look of its own.
/// It is `Select`'s sibling: the same list (`listbox.mbt`: the rows a query
/// shows, sections, the highlight's moves, its rows) and the same open
/// state (`OpenState`, `open_change` with its reason). What differs:
/// - **The trigger is an input**: a text field in the root's row between
/// the app's `prefix` and `suffix` slots, with the clear button and the
/// app's `trigger_button` (a chevron) after it. Typing opens the list
/// filters it (`open_change(true, "inputChange")`), Down and Up open it, a
/// press on the trigger button opens and closes it. With one value the
/// input shows the chosen item's title, selected when it takes the
/// focus, so typing replaces it. The list is a popup as wide as the root.
/// - **The value is a list** (`value: string[]`). With `multiple` a choice
/// toggles the item in it and the list stays open; without, it replaces
/// it and the list closes. `change(value)` reports each change
/// `confirm(value)` the value as it is when the list closes (every
/// close, once per opening).
/// - **The query is the app's** when it sets `query`, reported with
/// `query_change(query)`; each opening starts from `default_query`, else
/// empty.
/// - **The keys** are the input's while the list is open: Up and Down move
/// the highlight past disabled items and around the ends, Page Up
/// Down by a page, Return chooses the highlighted item, Escape closes it
/// (`cancel`, `dismiss`). A press outside closes it too.
/// - **Parts**: the list (`list_class`, a `listbox`), each item's row
/// (`item_class`: `focus:` while highlighted, `selected:`, `disabled:`)
/// each section's header (`group_class`), the app's `empty` while no row
/// shows and its `footer` below the rows.

///|
/// The items a `Combobox` or a `Select` takes (`ListboxItem`s keyed
/// `value` / `title`).
const SELECT_ITEMS_TS : String = "{ value: string; title: string; disabled?: boolean; group?: string | null }[]"

///|
fn select_items_of_json(j : Json) -> Result[Array[ListboxItem], String] {
  ListboxItem::list_of_json(j)
}

///|
const COMBOBOX_VALUE_TS : String = "string[]"

///|
/// A value the guest passes: the chosen items' values.
fn combobox_values_of_json(j : Json) -> Result[Array[String], String] {
  guard j is Array(list) else { return Err("expected an array of values") }
  let out = []
  for v in list {
    guard v is String(s) else { return Err("expected string values") }
    out.push(s)
  }
  Ok(out)
}

///|
fn combobox_values_json(values : Array[String]) -> Json {
  Json::array(values.map(v => Json::string(v)))
}

///|
/// The label of the item of `id`, if there is one.
fn listbox_label_of(items : Array[ListboxItem], id : String) -> String? {
  for it in items {
    if it.id == id {
      return Some(it.label)
    }
  }
  None
}

///|
/// What asked for the list to open, which says what it highlights when no
/// item is selected.
priv enum ComboboxOpening {
  /// A press, typing (or the app): nothing.
  Press
  /// Down: the first enabled item.
  Down
  /// Up: the last.
  Up
}

///|
pub(all) struct Combobox {
  mark : Unit
}

///|
pub fn Combobox::new() -> Combobox {
  { mark: (), }
}

///|
pub fn Combobox::component_spec() -> ComponentSpec {
  let values = Structured(ts=COMBOBOX_VALUE_TS)
  {
    name: "element::Combobox",
    js_name: "Combobox",
    props: [
      PropSpec::value("items", optional=true, ty=Structured(ts=SELECT_ITEMS_TS)),
      PropSpec::value("multiple", optional=true, ty=Bool),
      PropSpec::value("value", optional=true, ty=values),
      PropSpec::value("default_value", optional=true, ty=values),
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("placeholder", optional=true, ty=Text),
      PropSpec::value("query", optional=true, ty=Text),
      PropSpec::value("default_query", optional=true, ty=Text),
      PropSpec::value("cleanable", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      ..overlay_place_props("bottom"),
      PropSpec::value("popup_class", optional=true, ty=StyleClass),
      PropSpec::value("backdrop_class", optional=true, ty=StyleClass),
      PropSpec::value("list_class", optional=true, ty=StyleClass),
      PropSpec::value("item_class", optional=true, ty=StyleClass),
      PropSpec::value("group_class", optional=true, ty=StyleClass),
      PropSpec::value("input_class", optional=true, ty=StyleClass),
      PropSpec::value("footer_class", optional=true, ty=StyleClass),
      PropSpec::value("clear_button_class", optional=true, ty=StyleClass),
      PropSpec::value(
        "clear_button_accessibility_label",
        optional=true,
        ty=Text,
      ),
      PropSpec::renderer("render_item", ts="SelectEntry"),
      PropSpec::renderer("render_group", ts="ListboxGroup"),
      PropSpec::slot("clear_button"),
      PropSpec::slot("trigger_button"),
      PropSpec::slot("prefix"),
      PropSpec::slot("suffix"),
      PropSpec::slot("empty"),
      PropSpec::slot("footer"),
    ],
    events: [
      EventSpec::new("change", payload=values),
      EventSpec::new("confirm", payload=values),
      EventSpec::new("query_change", payload=Text),
      // `open` / `close` come from `overlay_events`; the combobox emits
      // them itself as the list opens / closes (`lifecycle=false`).
      ..overlay_events(),
      EventSpec::new("cancel", payload=Void),
    ],
  }
}

///|
/// Runs once: the value, the query, the open state and the listbox; the
/// input, the clear and trigger buttons, and the popup with its rows.
pub fn Combobox::view(props : Props, cx : Scope) -> Element {
  let g = cx.graph
  let items_prop = calendar_json_prop(props, "items", select_items_of_json).map(v => {
      v.unwrap_or([])
    },
  )
  let value_prop = calendar_json_prop(props, "value", combobox_values_of_json)
  let query_prop = props.text_prop("query")
  let default_query = props.text_prop("default_query")
  let multiple = props.bool("multiple")
  let disabled = props.bool("disabled")
  let cleanable = props.bool("cleanable")
  let label = props.string_prop("accessibilityLabel")
  let open = OpenState::new(
    cx,
    props.bool_opt("open"),
    props.bool("default_open"),
  )

  // The value: the app's when it sets one, else the combobox's own.
  let own_value = g.signal(
    calendar_json_prop(props, "default_value", combobox_values_of_json)
    .peek()
    .unwrap_or([]),
  )
  let current = g.memo(() => {
    match value_prop.get() {
      Some(v) => v
      None => own_value.get()
    }
  })
  // The value as the user last left it: what toggles start from and what
  // closing confirms. The app's value reaches the props after its `change`
  // handler set it; until then this is ahead of it, and a value the app
  // sets is taken as it comes.
  let latest : Ref[Array[String]] = Ref(g.untrack(() => current.get()))
  ignore(
    g.render_effect(() => {
      let now = current.get()
      latest.val = now
    }),
  )

  // The query: the app's when it sets one, else the input's, which each
  // opening and close puts back to `default_query`. The input is the
  // search field: the keys work while it edits.
  let query = ListboxQuery::new(cx, controlled=() => query_prop.get(), default=() => {
    default_query.peek().unwrap_or("")
  })
  let lb = Listbox::new(cx, () => items_prop.get(), query=() => query.get(), searchable=() => {
    true
  })
  lb.follow_items()
  // The user typed `text`: while the app sets no query it is the input's,
  // and the highlight goes to the first enabled item it shows (an app's
  // query does the same once it follows).
  let edited = (text : String) => if query.edited(text) { lb.highlight_first() }

  // Opening and closing.
  let opening : Ref[ComboboxOpening] = Ref(Press)
  // Why it closed last: a press outside leaves the focus where it went.
  let closed_by : Ref[OpenChangeReason?] = Ref(None)
  let change = (next : Bool, reason : OpenChangeReason) => {
    if next && disabled.peek() {
      return
    }
    if open.peek() == next {
      return
    }
    if !next {
      closed_by.val = Some(reason)
    }
    ignore(open.request_with(next, reason, ev => cx.emit_event(ev)))
  }
  let report = (next : Array[String]) => {
    if latest.val == next {
      return
    }
    latest.val = next
    if value_prop.peek() is None {
      ignore(own_value.set(next))
    }
    cx.emit_event(
      EmittedEvent::named_json("change", combobox_values_json(next)),
    )
  }
  // Item `i` chosen: toggled with `multiple` (the list stays open), else
  // the value, and the list closes.
  let choose = (i : Int32) => {
    guard open.peek() && lb.item_now(i) is Some(item) && !item.disabled else {
      return
    }
    if multiple.peek() {
      let next = latest.val.copy()
      match next.search(item.id) {
        Some(at) => ignore(next.remove(at))
        None => next.push(item.id)
      }
      report(next)
    } else {
      report([item.id])
      change(false, Select)
    }
  }
  // Closed without a choice that closes it (Escape, a press outside).
  let dismiss = (reason : OpenChangeReason) => {
    cx.emit_event(EmittedEvent::named("cancel"))
    change(false, reason)
  }

  // The input: the chosen item's title (one value) until the user types,
  // then the query, which filters the items.
  let typed = g.signal(false)
  // What was typed while the list was closed, for it once it opens.
  let pending : Ref[String?] = Ref(None)
  // The chosen title the first typed characters followed: while the input
  // still holds it (its text not written back yet), it is not part of the
  // query.
  let replaced : Ref[String?] = Ref(None)
  let chosen_title = () => {
    match current.get() {
      [v, ..] => listbox_label_of(lb.items.get(), v).unwrap_or("")
      [] => ""
    }
  }
  let input = Element::input(cx)
    .flex_1()
    .role(@core.AX_ROLE_COMBOBOX)
    .style(() => props.style_id("input_class").get())
    .optional_accessibility_label(label)
    .placeholder(() => props.string_prop("placeholder").get().unwrap_or(""))
    .input_option(AutoCorrect(false))
    // The chosen title, selected as it takes the focus: typing replaces it.
    .input_option(SelectTextOnFocus(true))
    .input_option(NavigationKeys(true))
    .disabled(() => disabled.get())
    .expanded(() => open.get())
    .value(() => {
      ListboxItem::selected_titles(lb.items.get(), current.get()).map(s => {
        String(s)
      })
    })
    .text(() => {
      if typed.get() || multiple.get() {
        query.get()
      } else {
        chosen_title()
      }
    })
    .on_change_text(raw => {
      // Typed after the chosen title (the caret at its end): the characters
      // typed replace it, as they would the selection.
      let title = if multiple.peek() {
        ""
      } else if typed.peek() {
        replaced.val.unwrap_or("")
      } else {
        g.untrack(chosen_title)
      }
      let text = if title.length() > 0 &&
        raw.length() > title.length() &&
        raw.has_prefix(title) {
        replaced.val = Some(title)
        raw.clamped_view(start=title.length()).to_owned()
      } else {
        replaced.val = None
        raw
      }
      ignore(typed.set(true))
      if open.peek() {
        edited(text)
      } else {
        pending.val = Some(text)
        opening.val = Press
        change(true, InputChange)
      }
      cx.emit_event(EmittedEvent::named_string("query_change", text))
    })
    .on_submit(_ => {
      match lb.highlight.peek() {
        Some(i) => choose(i)
        None => ()
      }
    })
  // The keys fire while the input edits (`combobox.rs`, `listbox.rs`
  // `bind_keys` with a search field). Closed, the arrows open it once per
  // press (Return is the input's); open, the moves repeat, Return and
  // Escape do not.
  let closed = () => !open.peek()
  let opened = () => open.peek()
  let open_by = (how : ComboboxOpening) => {
    opening.val = how
    change(true, TriggerPress)
  }
  ignore(
    input
    .on_key(
      "down",
      () => open_by(Down),
      when_=Always,
      repeat=false,
      active=closed,
    )
    .on_key("up", () => open_by(Up), when_=Always, repeat=false, active=closed),
  )
  ignore(
    lb
    .bind_keys(input, choose~, active=opened, home_end=false)
    .on_key(
      "escape",
      () => dismiss(Cancel),
      when_=Always,
      repeat=false,
      active=opened,
    ),
  )
  ignore(input.focusable(() => !disabled.get()))

  // Not stops of Tab: the input
  // keeps the keyboard.
  let clear_button = Element::new(cx)
    .role(@core.AX_ROLE_BUTTON)
    .optional_accessibility_label(
      props.string_prop("clear_button_accessibility_label"),
    )
    .style(() => props.style_id("clear_button_class").get())
    .disabled(() => disabled.get())
    .hidden(() => !cleanable.get() || current.get().is_empty())
    .on_press(() => {
      report([])
      input.take_focus()
    })
    .focusable(() => false)
    .slot("clear_button")
  // The input says whether the list is open: the trigger button is no
  // button of its own for screen readers.
  let trigger_button = Element::new(cx)
    .disabled(() => disabled.get())
    .on_press(() => {
      opening.val = Press
      change(!open.peek(), TriggerPress)
      input.take_focus()
    })
    .focusable(() => false)
    .slot("trigger_button")

  // The popup: the rows in a scroll view, the app's `empty` while none
  // shows, its `footer` below them.
  let item_class = props.style_id("item_class")
  let group_class = props.style_id("group_class")
  let list = Element::scroll(cx)
    .role(@core.AX_ROLE_LISTBOX)
    .optional_accessibility_label(label)
    .style(() => props.style_id("list_class").get())
    .focusable(() => false)
  lb.present(
    list,
    item_class=() => item_class.get(),
    group_class=() => group_class.get(),
    selected=id => current.get().contains(id),
    choose~,
    render_item=() => props.bool("render_item").get(),
    render_group=() => props.bool("render_group").get(),
  )
  let empty = Element::new(cx)
    .focusable(() => false)
    .hidden(() => lb.shown.get().rows.length() > 0)
    .slot("empty")
  let footer = Element::new(cx)
    .focusable(() => false)
    .style(() => props.style_id("footer_class").get())
    .slot("footer")
  let popup = Element::new(cx)
    .flex_col()
    .style(() => props.style_id("popup_class").get())
    .focusable(() => false)
    .press_boundary()
    .child(list)
    .child(empty)
    .child(footer)
  let layer = Element::new(cx).focusable(() => false).child(popup)
  let backdrop = Element::new(cx)
    .style(() => props.style_id("backdrop_class").get())
    .focusable(() => false)

  // Each opening starts on the first selected item shown, else as it was
  // asked for, from the default query (or what was typed); each close
  // confirms the value and gives the keyboard back to the input.
  let was_open = Ref(false)
  ignore(
    g.render_effect(() => {
      let now = open.get()
      if now == was_open.val {
        return
      }
      was_open.val = now
      g.untrack(() => {
        if !now {
          lb.closed()
          query.reset()
          ignore(typed.set(false))
          replaced.val = None
          cx.emit_event(
            EmittedEvent::named_json(
              "confirm",
              combobox_values_json(latest.val),
            ),
          )
          cx.emit_event(EmittedEvent::named("close"))
          let by = closed_by.val
          closed_by.val = None
          if by != Some(PressOutside) {
            input.take_focus()
          }
          return
        }
        let how = opening.val
        opening.val = Press
        query.reset()
        let selected = current.get()
        lb.opened((s, items) => {
          let mut start : Int32? = None
          for i, it in items {
            if !it.disabled &&
              selected.contains(it.id) &&
              s.row_of(i) is Some(_) {
              start = Some(i)
              break
            }
          }
          match (start, how) {
            (Some(i), _) => Some(i)
            (None, Press) => None
            (None, Down) => s.step(None, First)
            (None, Up) => s.step(None, Last)
          }
        })
        // Typing opened it: the query is what was typed.
        ignore(typed.set(false))
        match pending.val {
          Some(text) => {
            pending.val = None
            ignore(typed.set(true))
            edited(text)
          }
          None => ()
        }
        cx.emit_event(EmittedEvent::named("open"))
      })
    }),
  )
  // The app's query changed while the list is open (it followed the input,
  // or set its own): as a typed one, the first match.
  let last_query : Ref[String?] = Ref(None)
  ignore(
    g.render_effect(() => {
      let now = query_prop.get()
      let same = last_query.val == now
      last_query.val = now
      if same || now is None || !open.peek() {
        return
      }
      g.untrack(() => lb.highlight_first())
    }),
  )

  let root = Element::new(cx)
    .flex_row()
    .items_center()
    .slot("prefix")
    .child(input)
    .child(clear_button)
    .child(trigger_button)
    .slot("suffix")
    .child(backdrop)
    .child(layer)
  ignore(
    cx.overlay(
      Popup,
      layer~,
      popup~,
      backdrop~,
      anchor=root,
      open=() => open.get(),
      placement=text_or(props.text_prop("placement"), "bottom"),
      align=text_or(props.text_prop("align"), "start"),
      offset=number_or(props.number_prop("offset"), 4.0),
      margin=number_or(props.number_prop("margin"), 4.0),
      match_width=true,
      on_dismiss=reason => dismiss(reason),
      lifecycle=false,
    ),
  )
  cx.register_method("focus", _ => {
    input.take_focus()
    None
  })
  root
}

///|
pub fn Combobox::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Combobox::new())
}

///|
pub impl Component for Combobox with fn spec() -> ComponentSpec {
  Combobox::component_spec()
}

///|
pub impl Component for Combobox with fn view(props : Props, cx : Scope) -> Element {
  Combobox::view(props, cx)
}
