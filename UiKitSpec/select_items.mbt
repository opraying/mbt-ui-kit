///|
/// Serializable select/combobox option (`value`, `title`, `disabled`, `group`)
/// for JSON-driven hosts and the Agent Bridge.
pub(all) struct SelectItemSpec {
  value : String
  title : String
  disabled : Bool
  group : String?
}

///|
pub fn SelectItemSpec::new(
  value : String,
  title : String,
  disabled~ : Bool = false,
  group~ : String? = None,
) -> SelectItemSpec {
  { value, title, disabled, group, }
}

///|
pub fn SelectItemSpec::to_json(self : SelectItemSpec) -> Json {
  let obj : Map[String, Json] = Map([
    ("value", Json::string(self.value)),
    ("title", Json::string(self.title)),
    ("disabled", Json::boolean(self.disabled)),
  ])
  match self.group {
    Some(g) => obj.set("group", Json::string(g))
    None => ()
  }
  Json::object(obj)
}

///|
pub fn select_items_json(items : Array[SelectItemSpec]) -> Json {
  Json::array(items.map(fn(it) { it.to_json() }))
}
