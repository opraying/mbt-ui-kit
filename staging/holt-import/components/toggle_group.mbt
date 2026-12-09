///|
/// Controlled single- and multi-select toggle toolbar group (`holt/components`)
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
fn split_toggle_csv(csv : String) -> Array[String] {
  let out : Array[String] = []
  if csv == "" {
    return out
  }
  for part in csv.split(",") {
    let trimmed = part.trim().to_owned()
    if trimmed != "" {
      out.push(trimmed)
    }
  }
  out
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
pub fn toggle_group(
  items : Array[ToggleItem],
  selected : @view.Signal[Array[String]],
  multiple~ : Bool = false,
  disabled~ : Bool = false,
  palette~ : @theme.SemanticPalette? = None,
  on_change~ : ((Array[String]) -> Unit)? = None,
  class~ : String = "",
  id~ : String = "kit-toggle-group",
) -> @view.ViewNode {
  let _ = palette
  let apply_next = fn(next : Array[String]) {
    if same_str_array(selected.peek(), next) {
      return
    }
    selected.set(next)
    match on_change {
      Some(cb) => cb(next)
      None => ()
    }
  }
  let children : Array[@view.ViewNode] = []
  for item in items {
    let item_id = item.id
    let item_label = item.label
    let item_dis = disabled || item.disabled
    let tid = if id != "" { "\{id}-\{item_id}" } else { "toggle-\{item_id}" }
    children.push(
      @headless.toggle(
        fn() { selected.get().contains(item_id) },
        value=item_id,
        disabled=item_dis,
        accessibility_label=Some(item_label),
        class=part_class("chip.root"),
        id=tid,
        on_change=Some(fn(_) {
          if !item_dis {
            apply_next(toggle_item_next(selected.peek(), item_id, multiple))
          }
        }),
        children=[
          @view.dyn_view(fn() {
            let on = selected.get().contains(item_id)
            let txt_cls = if on {
              part_class("chip.labelOn")
            } else {
              part_class("chip.label")
            }
            @view.text(item_label, class=txt_cls)
          }),
        ],
      ),
    )
  }
  @headless.toggle_group(
    fn() { selected.get().join(",") },
    multiple~,
    disabled~,
    class=part_class("toggle.row", extra=class),
    id~,
    on_change=Some(fn(csv) { apply_next(split_toggle_csv(csv)) }),
    children~,
  )
}
