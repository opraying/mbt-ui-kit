///|
/// `Select`: one value chosen from a list of items, with no look of its
/// own.
/// The items are `items` (`{ value, title, disabled?, group? }`, the shared
/// listbox's: sections, search, the highlight, typeahead, its rows). The
/// select's root is the trigger: a `combobox` for screen readers (expanded
/// while open, its value the chosen item's title) and a stop of the
/// keyboard focus unless `disabled`. Its `trigger` slot is what it shows
/// the list is a popup the host places against the trigger (`Popup`
/// overlay, as wide) on a desktop, and a sheet at the bottom of the window
/// over its backdrop on a touch screen (`Scope::overlay(touch_sheet=true)`
/// sliding in and out with `SheetMotion`; `popup_class` styles either)
/// with a search field above the rows while `searchable`, the app's
/// `empty` while no row shows.
/// - A press, Return or Space toggles the list; Down / Up open it on the
/// chosen item (else the first / last enabled one), a press on the chosen
/// one (else nothing). While closed, letters and digits choose by
/// typeahead without opening it, as a native select does.
/// - While open the keys move the highlight (Up, Down, Home, End, Page Up
/// Down, past disabled items and around the ends; letters and digits
/// by typeahead without a search field), Return or Space choose it, Escape
/// a press outside close it (`cancel`, `open_change(false, …)`).
/// With `searchable` the search field takes the keyboard and filters the
/// rows; the keys work while it edits.
/// - Choosing closes it (`open_change(false, "select")`) and reports
/// `change(value)` when the value changes. With `cleanable` a clear
/// button after the trigger slot clears it (`change(null)`). `value`
/// (`null`: nothing chosen) controls the value, else it keeps its own
/// `default_value`; `open` likewise. Once closed (but by a press
/// outside) the keyboard focus returns to the trigger.

///|
pub(all) struct Select {
  mark : Unit
}

///|
pub fn Select::new() -> Select {
  { mark: (), }
}

///|
pub fn Select::component_spec() -> ComponentSpec {
  let value = Structured(ts="string | null")
  {
    name: "element::Select",
    js_name: "Select",
    props: [
      PropSpec::value("items", optional=true, ty=Structured(ts=SELECT_ITEMS_TS)),
      PropSpec::value("value", optional=true, ty=value),
      PropSpec::value("default_value", optional=true, ty=Text),
      PropSpec::value("open", optional=true, ty=Bool),
      PropSpec::value("default_open", optional=true, ty=Bool),
      PropSpec::value("searchable", optional=true, ty=Bool),
      PropSpec::value("search_placeholder", optional=true, ty=Text),
      PropSpec::value("search_accessibility_label", optional=true, ty=Text),
      PropSpec::value("cleanable", optional=true, ty=Bool),
      PropSpec::value("disabled", optional=true, ty=Bool),
      PropSpec::value("accessibilityLabel", optional=true, ty=Text),
      ..overlay_place_props("bottom"),
      PropSpec::value("popup_class", optional=true, ty=StyleClass),
      PropSpec::value("backdrop_class", optional=true, ty=StyleClass),
      PropSpec::value("list_class", optional=true, ty=StyleClass),
      PropSpec::value("item_class", optional=true, ty=StyleClass),
      PropSpec::value("group_class", optional=true, ty=StyleClass),
      PropSpec::value("search_class", optional=true, ty=StyleClass),
      PropSpec::value("clear_button_class", optional=true, ty=StyleClass),
      PropSpec::value(
        "clear_button_accessibility_label",
        optional=true,
        ty=Text,
      ),
      PropSpec::renderer("render_item", ts="SelectEntry"),
      PropSpec::renderer("render_group", ts="ListboxGroup"),
      PropSpec::slot("trigger"),
      PropSpec::slot("clear_button"),
      PropSpec::slot("empty"),
    ],
    events: [
      EventSpec::new("change", payload=value),
      ..overlay_events(),
      EventSpec::new("cancel", payload=Void),
    ],
  }
}

///|
/// What asked for the list to open, which says what it highlights when no
/// item is chosen.
priv enum SelectOpening {
  /// A press (or the app): nothing.
  Press
  /// Down: the first enabled item.
  Down
  /// Up: the last.
  Up
}

///|
fn select_value_json(value : String?) -> Json {
  match value {
    Some(v) => Json::string(v)
    None => Json::null()
  }
}

///|
/// Runs once: the value, the open state and the listbox; the trigger, the
/// clear button and the popup with its search field and rows.
pub fn Select::view(props : Props, cx : Scope) -> Element {
  let g = cx.graph
  let open = OpenState::new(
    cx,
    props.bool_opt("open"),
    props.bool("default_open"),
  )
  let items_prop = calendar_json_prop(props, "items", select_items_of_json).map(v => {
      v.unwrap_or([])
    },
  )
  // `null` chooses nothing (controlled); unset leaves the select its own.
  let value_prop : Prop[String??] = props
    .json("value")
    .map(j => {
      match j {
        Some(Null) => Some(None)
        Some(String(s)) => Some(Some(s))
        _ => None
      }
    })
  let default_value = props.text_prop("default_value")
  let disabled = props.bool("disabled")
  let searchable = props.bool("searchable")
  let cleanable = props.bool("cleanable")
  // The select's own value, `None` until the user changes it: the default
  // until then (the guest sets it after the view is made).
  let own_value : @reactive.Signal[String??] = g.signal(None)
  let current = g.memo(() => {
    match (value_prop.get(), own_value.get()) {
      (Some(v), _) | (None, Some(v)) => v
      (None, None) => default_value.get()
    }
  })
  let chosen = () => g.untrack(() => current.get())
  // The user chose `next` (`None`: cleared it): its own value follows when
  // the app does not control it, and a change is reported.
  let choose_value = (next : String?) => {
    if chosen() == next {
      return
    }
    if value_prop.peek() is None {
      ignore(own_value.set(Some(next)))
    }
    cx.emit_event(EmittedEvent::named_json("change", select_value_json(next)))
  }
  // Its query is the search field's own, starting empty at each opening.
  let query = ListboxQuery::new(cx)
  let lb = Listbox::new(cx, () => items_prop.get(), query=() => query.get(), searchable=() => {
    searchable.peek()
  })
  lb.follow_items()

  let opening : Ref[SelectOpening] = Ref(Press)
  // Why it closed last: a press outside leaves the focus where it went.
  let closed_by : Ref[OpenChangeReason?] = Ref(None)
  let set_open = (next : Bool, reason : OpenChangeReason) => {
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
  let choose = (i : Int32) => {
    guard lb.item_now(i) is Some(item) && !item.disabled else { return }
    choose_value(Some(item.id))
    set_open(false, Select)
  }
  // Closed without choosing (Escape, a press outside).
  let dismiss = (reason : OpenChangeReason) => {
    cx.emit_event(EmittedEvent::named("cancel"))
    set_open(false, reason)
  }
  let accept = () => {
    match lb.highlight.peek() {
      Some(i) => choose(i)
      None => set_open(false, TriggerPress)
    }
  }

  // The popup: the search field (while `searchable`), the rows, the app's
  // `empty` while none shows.
  let search = Element::input(cx)
    .style(() => props.style_id("search_class").get())
    .placeholder(() => {
      props.string_prop("search_placeholder").get().unwrap_or("")
    })
    .optional_accessibility_label(
      props.string_prop("search_accessibility_label"),
    )
    .input_option(NavigationKeys(true))
    .hidden(() => !searchable.get())
    .focusable(() => searchable.get())
    .text(() => query.get())
    .on_change_text(text => if query.edited(text) { lb.highlight_first() })
    .on_submit(_ => accept())
  ignore(
    lb
    .bind_keys(search, choose~, home_end=false)
    .on_key("escape", () => dismiss(Cancel), when_=Always, repeat=false),
  )
  let item_class = props.style_id("item_class")
  let group_class = props.style_id("group_class")
  let list = Element::scroll(cx)
    .flex_col()
    .role(@core.AX_ROLE_LISTBOX)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .style(() => props.style_id("list_class").get())
    .focusable(() => false)
  lb.present(
    list,
    item_class=() => item_class.get(),
    group_class=() => group_class.get(),
    selected=id => current.get() == Some(id),
    choose=i => if open.peek() { choose(i) },
    render_item=() => props.bool("render_item").get(),
    render_group=() => props.bool("render_group").get(),
  )
  let empty = Element::new(cx)
    .focusable(() => false)
    .hidden(() => lb.shown.get().rows.length() > 0)
    .slot("empty")
  let popup = Element::new(cx)
    .flex_col()
    .style(() => props.style_id("popup_class").get())
    .focusable(() => false)
    .press_boundary()
    .child(search)
    .child(list)
    .child(empty)
  let layer = Element::new(cx).focusable(() => false).child(popup)
  let backdrop = Element::new(cx)
    .style(() => props.style_id("backdrop_class").get())
    .focusable(() => false)

  // A sibling of the trigger slot, so a press on it never opens the list;
  // not a stop of Tab.
  let clear_button = Element::new(cx)
    .role(@core.AX_ROLE_BUTTON)
    .optional_accessibility_label(
      props.string_prop("clear_button_accessibility_label"),
    )
    .style(() => props.style_id("clear_button_class").get())
    .disabled(() => disabled.get())
    .hidden(() => !cleanable.get() || current.get() is None)
    .on_press(() => choose_value(None))
    .focusable(() => false)
    .slot("clear_button")
  let root = Element::new(cx)
    .role(@core.AX_ROLE_COMBOBOX)
    .optional_accessibility_label(props.string_prop("accessibilityLabel"))
    .disabled(() => disabled.get())
    .expanded(() => open.get())
    .focusable(() => !disabled.get())
    .value(() => {
      match current.get() {
        Some(v) =>
          ListboxItem::selected_titles(lb.items.get(), [v]).map(s => String(s))
        None => None
      }
    })
    // Return and Space arrive as a press on the trigger: while open they
    // choose the highlighted item.
    .on_press(() => {
      if open.peek() {
        accept()
      } else {
        opening.val = Press
        set_open(true, TriggerPress)
      }
    })
    // Typeahead: on the closed trigger it chooses, in the open list
    // without a search field it highlights.
    .on_key_down(key => {
      if disabled.peek() {
        return false
      }
      if open.peek() {
        return !searchable.peek() && lb.type_ahead(key)
      }
      let from = match chosen() {
        Some(v) => lb.find_now(v)
        None => None
      }
      match lb.typed(key, from) {
        Some(i) => {
          match lb.item_now(i) {
            Some(item) if !item.disabled => choose_value(Some(item.id))
            _ => ()
          }
          true
        }
        None => false
      }
    })
    .slot("trigger")
    .child(clear_button)
    .child(backdrop)
    .child(layer)
  // The trigger's keys: closed, Down and Up open it (once per press); open,
  // the list's keys, and Escape closes it.
  let is_open = () => open.peek()
  let open_by = (how : SelectOpening) => {
    opening.val = how
    set_open(true, TriggerPress)
  }
  ignore(
    root
    .on_key("down", () => open_by(Down), repeat=false, active=() => !is_open())
    .on_key("up", () => open_by(Up), repeat=false, active=() => !is_open()),
  )
  ignore(
    lb
    .bind_keys(root, choose~, active=is_open, when_=Auto)
    .on_key("escape", () => dismiss(Cancel), repeat=false, active=is_open),
  )

  // Each opening starts on the chosen item, else as it was asked for;
  // closing gives the keyboard back to the trigger.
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
          let by = closed_by.val
          closed_by.val = None
          if searchable.peek() &&
            by != Some(PressOutside) &&
            cx.host.is_desktop() {
            root.take_focus()
          }
          return
        }
        let how = opening.val
        opening.val = Press
        query.reset()
        let value = current.get()
        lb.opened((s, items) => {
          let start = match value {
            Some(v) => {
              let mut at : Int32? = None
              for i, it in items {
                if it.id == v && !it.disabled && s.row_of(i) is Some(_) {
                  at = Some(i)
                  break
                }
              }
              at
            }
            None => None
          }
          match (start, how) {
            (Some(i), _) => Some(i)
            (None, Press) => None
            (None, Down) => s.step(None, First)
            (None, Up) => s.step(None, Last)
          }
        })
        if searchable.peek() {
          search.take_focus()
        }
      })
    }),
  )
  // a touch screen the list is a sheet at the bottom over a backdrop: it slides in and out (`SheetMotion`), and a
  // press on the backdrop closes it (`backdropPress`).
  let motion = SheetMotion::new(cx, popup, backdrop~, side=() => "bottom", open=() => {
    open.get() && !cx.is_desktop()
  })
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
      touch_sheet=true,
      motion_ms=() => if cx.host.is_desktop() { 0.0 } else { motion.exit_ms() },
    ),
  )
  root
}

///|
pub fn Select::register(reg : Registry) -> Result[Unit, String] {
  reg.register(Select::new())
}

///|
pub impl Component for Select with fn spec() -> ComponentSpec {
  Select::component_spec()
}

///|
pub impl Component for Select with fn view(props : Props, cx : Scope) -> Element {
  Select::view(props, cx)
}
