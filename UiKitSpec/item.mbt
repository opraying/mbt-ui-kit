///|
/// One entry of a component's list-shaped prop (`items`, `options`,
/// `segments`, `entries`, `menus`): tabs, menu rows, select options,
/// radio/toggle choices, breadcrumb crumbs, menubar menus.
///
/// The single item convention of the facade (spec v11 P4, task D): build
/// items with `Item::new` / `Item::separator`; selection is reported by
/// `id` through the component's `on_select` / `on_change` callback, never
/// through per-item closures. Items cross the registry path as JSON
/// (`Item::to_json` / `items_from_json`), so agents and the inspector
/// keep reading and writing plain objects.
#derive(Eq, Debug)
pub struct Item {
  /// Stable id reported on selection.
  id : String
  /// Visible text (defaults to `id`).
  label : String
  /// Secondary text (menu subtitle, option description).
  detail : String
  /// Keyboard shortcut hint (menus, shortcut sheets).
  shortcut : String
  /// Icon name (`@UiKitIcons` / SF Symbol name), or an avatar colour.
  icon : String
  /// Link target (breadcrumb crumbs, nav links).
  href : String
  disabled : Bool
  /// Check mark (menus, menubar).
  checked : Bool
  /// A divider row, or with a `label` the heading of the rows below it; every
  /// other field is ignored.
  separator : Bool
  /// Nested items (menubar menus, submenus).
  children : Array[Item]
}

///|
/// An item. `label` defaults to `id`.
pub fn Item::new(
  id : String,
  label? : String,
  detail~ : String = "",
  shortcut~ : String = "",
  icon~ : String = "",
  href~ : String = "",
  disabled~ : Bool = false,
  checked~ : Bool = false,
  children~ : Array[Item] = [],
) -> Item {
  {
    id,
    label: label.unwrap_or(id),
    detail,
    shortcut,
    icon,
    href,
    disabled,
    checked,
    separator: false,
    children,
  }
}

///|
/// A divider row (menus, menubar menus, select options). With a `label` it is
/// the heading of the rows below it.
pub fn Item::separator(label~ : String = "") -> Item {
  {
    id: "",
    label,
    detail: "",
    shortcut: "",
    icon: "",
    href: "",
    disabled: false,
    checked: false,
    separator: true,
    children: [],
  }
}

///|
/// Wire form: `{"separator": true}` for a divider, otherwise an object with
/// `id`, `label` and only the non-default optional fields.
pub fn Item::to_json(self : Item) -> Json {
  if self.separator {
    let obj : Map[String, Json] = Map([("separator", Json::boolean(true))])
    if self.label != "" {
      obj["label"] = Json::string(self.label)
    }
    return Json::object(obj)
  }
  let obj : Map[String, Json] = Map([
    ("id", Json::string(self.id)),
    ("label", Json::string(self.label)),
  ])
  if self.detail != "" {
    obj["detail"] = Json::string(self.detail)
  }
  if self.shortcut != "" {
    obj["shortcut"] = Json::string(self.shortcut)
  }
  if self.icon != "" {
    obj["icon"] = Json::string(self.icon)
  }
  if self.href != "" {
    obj["href"] = Json::string(self.href)
  }
  if self.disabled {
    obj["disabled"] = Json::boolean(true)
  }
  if self.checked {
    obj["checked"] = Json::boolean(true)
  }
  if !self.children.is_empty() {
    obj["children"] = items_to_json(self.children)
  }
  Json::object(obj)
}

///|
pub impl ToJson for Item with fn to_json(self) {
  Item::to_json(self)
}

///|
/// Parse one wire item. Accepts the canonical object, the legacy
/// `[id, label]` pair, a bare string (`id` = `label`), and `"-"` for a
/// separator. Object aliases: `value` for `id`, `title` for `label`,
/// `subtitle`/`description` for `detail` (`description` is the label of an
/// entry with neither `id` nor `label`), `keys` for `shortcut`, `items` for
/// `children`. Anything else is `None`.
pub fn Item::from_json(json : Json) -> Item? {
  match json {
    String("-") => Some(Item::separator())
    String(s) => Some(Item::new(s))
    Array([String(id), String(label), ..]) => Some(Item::new(id, label~))
    Object(obj) => {
      if obj.get("separator") is Some(True) {
        return Some(
          Item::separator(
            label=if obj.get("label") is Some(String(s)) { s } else { "" },
          ),
        )
      }
      fn text(keys : Array[String]) -> String {
        for k in keys {
          if obj.get(k) is Some(String(s)) {
            return s
          }
        }
        ""
      }

      let id = text(["id", "value"])
      // A label-less legacy entry (`{keys, description}`) is labelled by its
      // description.
      let label = match text(["label", "title"]) {
        "" if id == "" => text(["description"])
        l => l
      }
      if id == "" && label == "" {
        return None
      }
      let children = match obj.get("children") {
        Some(arr) => items_from_json(arr)
        None =>
          match obj.get("items") {
            Some(arr) => items_from_json(arr)
            None => []
          }
      }
      Some(
        Item::new(
          if id == "" {
            label
          } else {
            id
          },
          label=if label == "" { id } else { label },
          detail=text(["detail", "subtitle", "description"]),
          shortcut=text(["shortcut", "keys"]),
          icon=text(["icon"]),
          href=text(["href"]),
          disabled=obj.get("disabled") is Some(True),
          checked=obj.get("checked") is Some(True),
          children~,
        ),
      )
    }
    _ => None
  }
}

///|
/// Wire form of a list of items (a JSON array).
pub fn items_to_json(items : Array[Item]) -> Json {
  Json::array(items.map(Item::to_json))
}

///|
/// Parse a wire item list; entries `Item::from_json` rejects are skipped,
/// and a non-array is the empty list.
pub fn items_from_json(json : Json) -> Array[Item] {
  guard json is Array(arr) else { return [] }
  let out : Array[Item] = []
  for j in arr {
    if Item::from_json(j) is Some(it) {
      out.push(it)
    }
  }
  out
}

///|
/// A `Json` prop value carrying `items` (thin facade bags).
pub fn items_value(items : Array[Item]) -> PropValue {
  Json(items_to_json(items))
}

///|
/// The item list stored under `key` in `bag` (a JSON array, or a
/// JSON-encoded string as guests send it); empty when absent.
pub fn PropBag::items(self : PropBag, key : String) -> Array[Item] {
  match self.get(key) {
    Some(Json(j)) => items_from_json(j)
    Some(Str(s)) =>
      try @json.parse(s) catch {
        _ => []
      } noraise {
        j => items_from_json(j)
      }
    _ => []
  }
}
