///|
/// Controlled single- and multi-select toggle toolbar group (`holt/ui/components`)
/// backed by `@headless.toggle_group` / `@headless.toggle` and `DesignSystemSpec`
/// `toggle.row` + `chip.*` recipe parts (`Default`, `@holt/shadcn`, `@holt/8bit`).

///|
#derive(Eq, Debug)
pub(all) struct ToggleItem {
  id : String
  label : String
  disabled : Bool
}

///|
pub fn ToggleItem::new(
  id : String,
  label : String,
  disabled~ : Bool = false,
) -> ToggleItem {
  { id, label, disabled, }
}

///|
fn same_str_array(a : Array[String], b : Array[String]) -> Bool {
  if a.length() != b.length() {
    return false
  }
  for i in 0..<a.length() {
    if a[i] != b[i] {
      return false
    }
  }
  true
}

///|
fn toggle_item_next(
  cur : Array[String],
  item_id : String,
  multiple : Bool,
) -> Array[String] {
  if cur.contains(item_id) {
    if multiple {
      cur.filter(fn(v) { v != item_id })
    } else {
      cur.copy()
    }
  } else if multiple {
    let next = cur.copy()
    next.push(item_id)
    next
  } else {
    [item_id]
  }
}

///|
pub fn[Msg, R] toggle_group(
  items : Array[ToggleItem],
  selected : @Reactive.Signal[Array[String]],
  multiple~ : Bool = false,
  disabled~ : Bool = false,
  palette~ : @UiKitRecipes.SemanticPalette? = None,
  on_change~ : ((Array[String]) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "kit-toggle-group",
) -> @Ui.ViewNode[Msg, R] {
  let _ = palette
  let apply_next = fn(next : Array[String]) {
    if same_str_array(selected.peek(), next) {
      return
    }
    ignore(selected.set(next))
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let pairs : Array[(String, String)] = []
  let disabled_ids : Array[String] = []
  for item in items {
    pairs.push((item.id, item.label))
    if item.disabled {
      disabled_ids.push(item.id)
    }
  }
  let tid = if id.is_empty() { None } else { Some(id) }
  let prefix = if id.is_empty() { None } else { Some(id) }
  reactive_dyn(key="tg-" + id, fn() {
    let cur = selected.get()
    @UiKit.toggle_group(
      pairs[:],
      active="",
      selected_ids=cur[:],
      disabled_ids=disabled_ids[:],
      design=@UiKitRecipes.active_design_system(),
      disabled~,
      on_toggle_cb=fn(item_id) {
        if !disabled && !disabled_ids.contains(item_id) {
          apply_next(toggle_item_next(selected.peek(), item_id, multiple))
        }
      },
      item_testid_prefix?=prefix,
      extra_class=class,
      testid?=tid,
    )
  })
}
