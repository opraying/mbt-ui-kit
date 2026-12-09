///|
/// Framework-agnostic Primitive Spec & Slot contracts, unifying `holt/core/element`
/// (`ComponentSpec` / `ComponentMeta`) with `ui-sdk.dev`'s `definePrimitive` slot model.

///|
#derive(Eq, Debug)
pub(all) enum ValueType {
  Bool
  Int
  Float
  Text
  Void
  Json
}

///|
pub fn ValueType::name(self : ValueType) -> String {
  match self {
    Bool => "bool"
    Int => "int"
    Float => "float"
    Text => "string"
    Void => "void"
    Json => "json"
  }
}

///|
#derive(Eq, Debug)
pub(all) struct PropSpec {
  name : String
  ty : ValueType
  optional : Bool
  is_slot : Bool
}

///|
pub fn PropSpec::value(
  name : String,
  ty~ : ValueType = Text,
  optional~ : Bool = true,
) -> PropSpec {
  { name, ty, optional, is_slot: false, }
}

///|
pub fn PropSpec::slot(name : String) -> PropSpec {
  { name, ty: Void, optional: true, is_slot: true, }
}

///|
#derive(Eq, Debug)
pub(all) struct EventSpec {
  name : String
  payload : ValueType
}

///|
pub fn EventSpec::new(name : String, payload~ : ValueType = Void) -> EventSpec {
  { name, payload, }
}

///|
#derive(Eq, Debug)
pub(all) struct SlotSpec {
  /// Logical slot name (e.g. `"root"`, `"label"`, `"thumb"`), emitted as `data-slot`.
  name : String
  /// Default `DesignSystemSpec` part key (e.g. `"button.root.primary.md"`).
  part_key : String
  /// Optional ARIA role for this slot.
  role : String
}

///|
pub fn SlotSpec::new(
  name : String,
  part_key~ : String = "",
  role~ : String = "",
) -> SlotSpec {
  { name, part_key, role, }
}

///|
#derive(Eq, Debug)
pub(all) struct ComponentMeta {
  /// ARIA role of the root element (e.g. `"button"`, `"switch"`, `"tablist"`).
  role : String
  /// State variants the component's parts respond to (`"checked"`, `"disabled"`, ...).
  states : Array[String]
  /// Whether the root is a keyboard focus stop.
  focusable : Bool
  /// Optional native OS widget kind ordinal (0 = self-styled / custom).
  native_widget : Int32
}

///|
pub fn ComponentMeta::new(
  role~ : String = "",
  states~ : Array[String] = [],
  focusable~ : Bool = false,
  native_widget~ : Int32 = 0,
) -> ComponentMeta {
  { role, states, focusable, native_widget, }
}

///|
#derive(Eq, Debug)
pub(all) struct ComponentSpec {
  name : String
  js_name : String
  meta : ComponentMeta
  slots : Array[SlotSpec]
  props : Array[PropSpec]
  events : Array[EventSpec]
  actions : Array[String]
}

///|
pub fn ComponentSpec::to_json(self : ComponentSpec) -> Json {
  let slots = self.slots.map(fn(s) {
    Json::object(
      Map([
        ("name", Json::string(s.name)),
        ("partKey", Json::string(s.part_key)),
        ("role", Json::string(s.role)),
      ]),
    )
  })
  let props = self.props.map(fn(p) {
    Json::object(
      Map([
        ("name", Json::string(p.name)),
        ("type", Json::string(p.ty.name())),
        ("optional", Json::boolean(p.optional)),
        ("slot", Json::boolean(p.is_slot)),
      ]),
    )
  })
  let events = self.events.map(fn(e) {
    Json::object(
      Map([
        ("name", Json::string(e.name)),
        ("payload", Json::string(e.payload.name())),
      ]),
    )
  })
  let states = self.meta.states.map(Json::string)
  let actions = self.actions.map(Json::string)
  Json::object(
    Map([
      ("name", Json::string(self.name)),
      ("jsName", Json::string(self.js_name)),
      (
        "meta",
        Json::object(
          Map([
            ("role", Json::string(self.meta.role)),
            ("states", Json::array(states)),
            ("focusable", Json::boolean(self.meta.focusable)),
            ("nativeWidget", Json::number(self.meta.native_widget.to_double())),
          ]),
        ),
      ),
      ("slots", Json::array(slots)),
      ("props", Json::array(props)),
      ("events", Json::array(events)),
      ("actions", Json::array(actions)),
    ]),
  )
}

///|
pub fn button_spec() -> ComponentSpec {
  {
    name: "ui-kit::Button",
    js_name: "Button",
    meta: ComponentMeta::new(
      role="button",
      states=["hover", "active", "focus-visible", "disabled", "selected"],
      focusable=true,
    ),
    slots: [
      SlotSpec::new(
        "button-root",
        part_key="button.root.primary.md",
        role="button",
      ),
      SlotSpec::new("button-label", part_key="button.label.primary"),
    ],
    props: [
      PropSpec::value("variant", ty=Text),
      PropSpec::value("size", ty=Text),
      PropSpec::value("disabled", ty=Bool),
      PropSpec::value("selected", ty=Bool),
      PropSpec::slot("children"),
    ],
    events: [EventSpec::new("press")],
    actions: ["press"],
  }
}

///|
pub fn badge_spec() -> ComponentSpec {
  {
    name: "ui-kit::Badge",
    js_name: "Badge",
    meta: ComponentMeta::new(role="status"),
    slots: [
      SlotSpec::new("badge-root", part_key="badge.root.neutral"),
      SlotSpec::new("badge-label", part_key="badge.label.neutral"),
    ],
    props: [PropSpec::value("tone", ty=Text), PropSpec::slot("children")],
    events: [],
    actions: [],
  }
}

///|
pub fn card_spec() -> ComponentSpec {
  {
    name: "ui-kit::Card",
    js_name: "Card",
    meta: ComponentMeta::new(role="region"),
    slots: [
      SlotSpec::new("card-root", part_key="card.root", role="region"),
      SlotSpec::new("card-title", part_key="card.title"),
      SlotSpec::new("card-description", part_key="card.description"),
    ],
    props: [
      PropSpec::value("title", ty=Text),
      PropSpec::value("detail", ty=Text),
      PropSpec::slot("children"),
    ],
    events: [],
    actions: [],
  }
}

///|
pub fn switch_spec() -> ComponentSpec {
  {
    name: "ui-kit::Switch",
    js_name: "Switch",
    meta: ComponentMeta::new(
      role="switch",
      states=["checked", "disabled", "focus-visible"],
      focusable=true,
    ),
    slots: [
      SlotSpec::new("switch-track", part_key="switch.track", role="switch"),
      SlotSpec::new("switch-thumb", part_key="switch.thumb"),
    ],
    props: [
      PropSpec::value("checked", ty=Bool),
      PropSpec::value("disabled", ty=Bool),
      PropSpec::value("label", ty=Text),
    ],
    events: [EventSpec::new("change", payload=Bool)],
    actions: ["toggle", "setChecked"],
  }
}

///|
pub fn checkbox_spec() -> ComponentSpec {
  {
    name: "ui-kit::Checkbox",
    js_name: "Checkbox",
    meta: ComponentMeta::new(
      role="checkbox",
      states=["checked", "disabled", "focus-visible"],
      focusable=true,
    ),
    slots: [
      SlotSpec::new(
        "checkbox-indicator",
        part_key="checkbox.indicator",
        role="checkbox",
      ),
      SlotSpec::new("checkbox-label", part_key="label.regular.label.sm"),
    ],
    props: [
      PropSpec::value("checked", ty=Bool),
      PropSpec::value("disabled", ty=Bool),
      PropSpec::value("label", ty=Text),
    ],
    events: [EventSpec::new("change", payload=Bool)],
    actions: ["toggle", "setChecked"],
  }
}

///|
pub fn tabs_spec() -> ComponentSpec {
  {
    name: "ui-kit::Tabs",
    js_name: "Tabs",
    meta: ComponentMeta::new(
      role="tablist",
      states=["selected", "disabled", "focus-visible"],
      focusable=true,
    ),
    slots: [
      SlotSpec::new("tabs-track", part_key="tabs.track", role="tablist"),
      SlotSpec::new("tab-trigger", part_key="tab.root", role="tab"),
      SlotSpec::new("tab-label", part_key="tab.label"),
    ],
    props: [PropSpec::value("active", ty=Text), PropSpec::slot("items")],
    events: [EventSpec::new("change", payload=Text)],
    actions: ["select"],
  }
}

///|
pub fn core_component_specs() -> Array[ComponentSpec] {
  [
    button_spec(),
    badge_spec(),
    card_spec(),
    switch_spec(),
    checkbox_spec(),
    tabs_spec(),
  ]
}
