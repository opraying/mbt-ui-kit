///|
/// Hand-written element components: `Component` / `Props` / `Prop` / `Event`
/// `ComponentSpec` without `#[component]`. `view` runs once under the
/// instance's owner; props are Held signals on the native graph
/// (`reactive`), and element attributes follow them through render
/// effects. Slots, items, methods/`Api`, and TS declarations are out.

///|
/// What a prop is to the glue: a value the guest sets
/// the default slot (what the guest inserts into the component), or a
/// named slot (content the adapter places with `slot`).
#derive(Eq, Debug)
pub(all) enum PropKind {
  Value
  Children
  Slot
}

///|
/// One prop, for the Registry and tests.
#derive(Eq, Debug)
pub(all) struct PropSpec {
  name : String
  optional : Bool
  kind : PropKind
  ty : ValueType
}

///|
/// What a prop holds or an event carries, as the guest sees it (for the
/// generated TypeScript declarations). `StyleClass` is a class string the
/// guest resolves to a style id before `setProp`. `InlineStyle` is a style
/// object the guest defines as one style record
/// sends as its id; a part applies it over its class. `Structured(ts~)` is
/// a structured value the
/// guest sends as JSON text and the boundary parses; `ts` is its TypeScript
/// type. `Render(ts~)` is the app's render function `(value: ts) =>
/// JSX.Element`: the guest
/// keeps the function and sends whether one is set, so the instance holds a
/// flag (`Props::bool`).
#derive(Eq, Debug)
pub(all) enum ValueType {
  Bool
  Number
  Text
  StyleClass
  InlineStyle
  Structured(ts~ : String)
  Render(ts~ : String)
  Void
  Any
}

///|
/// The wire name of `ty` in the guest's spec JSON (`"types"`), which the
/// adapter encodes a value by.
pub fn ValueType::wire(self : ValueType) -> String {
  match self {
    Bool => "bool"
    Number => "number"
    Text => "text"
    StyleClass => "class"
    InlineStyle => "style"
    Structured(..) => "json"
    Render(..) => "render"
    Void => "void"
    Any => "any"
  }
}

///|
pub fn PropSpec::value(
  name : String,
  optional~ : Bool,
  ty~ : ValueType = Any,
) -> PropSpec {
  { name, optional, kind: Value, ty, }
}

///|
/// The app's render function `name` (always optional), taking a value of
/// TypeScript type `ts`: `PropSpec::renderer("render_item", ts="SelectEntry")`
/// is `renderItem?: (value: SelectEntry) => JSX.Element`. The instance
/// holds whether one is set (`props.bool(name)`); `Element::render` places
/// what it renders.
pub fn PropSpec::renderer(name : String, ts~ : String) -> PropSpec {
  { name, optional: true, kind: Value, ty: Render(ts~), }
}

///|
/// Slot `name` (always optional): `"children"` is the default slot.
pub fn PropSpec::slot(name : String) -> PropSpec {
  {
    name,
    optional: true,
    kind: if name == "children" {
      Children
    } else {
      Slot
    },
    ty: Any,
  }
}

///|
/// One event. Handler JS name is `on` + Name.
#derive(Eq, Debug)
pub(all) struct EventSpec {
  name : String
  payload : ValueType
}

///|
pub fn EventSpec::new(name : String, payload~ : ValueType = Any) -> EventSpec {
  { name, payload, }
}

///|
/// What a component is to the Registry.
#derive(Eq, Debug)
pub(all) struct ComponentSpec {
  /// Registered name. Unique in one Registry.
  name : String
  /// JS name: last path segment (`Button`). field is `export` (reserved here).
  js_name : String
  props : Array[PropSpec]
  events : Array[EventSpec]
}

///|
/// Styleable part names of `self`: `"root"` plus every `<part>_class`
/// (`StyleClass`) prop's `<part>` prefix (`track_class` → `"track"`), but
/// a presence look's (`popup_starting_class` styles the popup).
pub fn ComponentSpec::parts(self : ComponentSpec) -> Array[String] {
  let out : Array[String] = ["root"]
  for p in self.props {
    if p.ty == StyleClass && p.name.has_suffix("_class") {
      let part = p.name.clamped_view(end=p.name.length() - 6).to_owned()
      if part.length() > 0 && !is_presence_look(part) && !out.contains(part) {
        out.push(part)
      }
    }
  }
  out
}

///|
/// `self` with an optional `<part>_style` (`InlineStyle`) prop right after
/// each `<part>_class` prop that has none, and the root state styles gives the control
/// (`selected_style`, `checked_style`, …: `state_style_props`). The registry
/// registers specs through it, so a component declares only the class
/// `Props::style_id` of the class brings the inline style along to the part
/// (`Element::style`), and the registry gives the root its state styles
/// (`Element::root_state_styles`).
pub fn ComponentSpec::with_part_styles(self : ComponentSpec) -> ComponentSpec {
  let props : Array[PropSpec] = []
  for p in self.props {
    props.push(p)
    match part_style_name(p) {
      Some(name) if !self.has_prop(name) =>
        props.push(PropSpec::value(name, optional=true, ty=InlineStyle))
      _ => ()
    }
  }
  for name in state_style_props(self.js_name) {
    if !self.has_prop(name) {
      props.push(PropSpec::value(name, optional=true, ty=InlineStyle))
    }
  }
  { ..self, props, }
}

///|
/// `<part>_style` for a `<part>_class` (`StyleClass`) prop.
fn part_style_name(p : PropSpec) -> String? {
  if p.kind == Value && p.ty == StyleClass && p.name.has_suffix("_class") {
    Some(p.name.clamped_view(end=p.name.length() - 6).to_owned() + "_style")
  } else {
    None
  }
}

///|
/// The spec as the guest's adapter reads it (`componentSpecs()`):
/// `{"props":{"checked":"value","children":"children",…},"types":{"checked":"bool",…},"events":[…],"parts":["root",…]}`.
pub fn ComponentSpec::to_json(self : ComponentSpec) -> Json {
  let props : Map[String, Json] = Map([])
  let types : Map[String, Json] = Map([])
  for p in self.props {
    if p.kind == Value {
      types[p.name] = Json::string(p.ty.wire())
    }
    props[p.name] = Json::string(
      match p.kind {
        Value => "value"
        Children => "children"
        Slot => "slot"
      },
    )
  }
  {
    "name": Json::string(self.name),
    "jsName": Json::string(self.js_name),
    "parts": Json::array(self.parts().map(p => Json::string(p))),
    "props": Json::object(props),
    "types": Json::object(types),
    "events": Json::array(self.events.map(e => Json::string(e.name))),
  }
}

///|
pub fn ComponentSpec::has_prop(self : ComponentSpec, name : String) -> Bool {
  self.props.iter().any(p => p.name == name)
}

///|
pub fn ComponentSpec::has_event(self : ComponentSpec, name : String) -> Bool {
  self.events.iter().any(e => e.name == name)
}

///|
/// A decoded value prop as it crosses the guest boundary. `None` at the boundary resets to the default.
#derive(Eq, Debug)
pub(all) enum PropValue {
  Bool(Bool)
  Number(Double)
  String(String)
  /// A structured value (`ValueType::Json`).
  Json(Json)
}

///|
/// `value` as prop type `ty` takes it at the guest boundary: a `Json` prop parses JSON text, a `Bool` prop reads
/// a number as non-zero, a `Number` prop parses numeric text, a `Text` prop
/// prints a number or a flag. `Err` when the value cannot be one.
pub fn PropValue::coerce(
  value : PropValue,
  ty : ValueType,
) -> Result[PropValue, String] {
  match ty {
    Structured(..) =>
      match value {
        String(s) => {
          let parsed : Json? = try @json.parse(s) catch {
            _ => None
          } noraise {
            j => Some(j)
          }
          match parsed {
            Some(j) => Ok(PropValue::Json(j))
            None => Err("expected JSON text")
          }
        }
        Bool(b) => Ok(PropValue::Json(Json::boolean(b)))
        Number(n) => Ok(PropValue::Json(Json::number(n)))
        Json(_) => Ok(value)
      }
    Bool =>
      match value {
        Number(n) => Ok(PropValue::Bool(n != 0.0))
        Json(True) => Ok(PropValue::Bool(true))
        Json(False) => Ok(PropValue::Bool(false))
        Json(_) => Err("expected a flag")
        _ => Ok(value)
      }
    Number =>
      match value {
        String(s) => {
          let n : Double? = try @string.parse_double(s) catch {
            _ => None
          } noraise {
            n => Some(n)
          }
          match n {
            Some(n) => Ok(PropValue::Number(n))
            None => Err("expected a number")
          }
        }
        Json(Number(n, ..)) => Ok(PropValue::Number(n))
        Json(_) => Err("expected a number")
        _ => Ok(value)
      }
    Text =>
      match value {
        Number(n) => Ok(PropValue::String(number_text(n)))
        Bool(b) => Ok(PropValue::String(if b { "true" } else { "false" }))
        Json(String(s)) => Ok(PropValue::String(s))
        Json(_) => Err("expected text")
        _ => Ok(value)
      }
    // Whether the app set a render function: any value the guest sends for
    // one but `false` / `0` / JSON `false` / `null` is.
    Render(..) =>
      match value {
        Bool(_) => Ok(value)
        Number(n) => Ok(PropValue::Bool(n != 0.0))
        Json(False) | Json(Null) => Ok(PropValue::Bool(false))
        Json(_) | String(_) => Ok(PropValue::Bool(true))
      }
    _ => Ok(value)
  }
}

///|
/// A typed prop a view reads: a static `Value`, `Bound`
/// to the app's signal or memo, or `Held` by the instance (written by
/// `Instance::set_prop` from the guest). `get` tracks in the running
/// computation; `peek` does not.
pub struct Prop[T] {
  priv read : () -> T
  priv untracked : () -> T
}

///|
/// A static prop.
pub fn[T] Prop::value(v : T) -> Prop[T] {
  { read: () => v, untracked: () => v, }
}

///|
/// A prop bound to the app's reactive read `f` (a signal or memo getter):
/// the view follows it.
pub fn[T] Prop::bound(graph : @reactive.Graph, f : () -> T) -> Prop[T] {
  { read: f, untracked: () => graph.untrack(f), }
}

///|
/// The value, tracked.
pub fn[T] Prop::get(self : Prop[T]) -> T {
  (self.read)()
}

///|
/// The prop seen through `f` (a decoded or derived value).
pub fn[T, U] Prop::map(self : Prop[T], f : (T) -> U) -> Prop[U] {
  let read = self.read
  let untracked = self.untracked
  { read: () => f(read()), untracked: () => f(untracked()), }
}

///|
/// The value, untracked (press handlers read this).
pub fn[T] Prop::peek(self : Prop[T]) -> T {
  (self.untracked)()
}

///|
/// An instance's held props: one
/// instance-owned signal per spec prop. Writes from the guest go here
/// (`Instance::set_prop`); bindings that read them follow.
pub struct Props {
  priv spec : ComponentSpec
  priv held : Map[String, @reactive.Signal[PropValue?]]
}

///|
/// Held props for `spec`, owned by the current owner (the instance root).
pub fn Props::new(graph : @reactive.Graph, spec : ComponentSpec) -> Props {
  let held = Map([])
  for p in spec.props {
    if p.kind == Value {
      held[p.name] = graph.signal(None)
    }
  }
  { spec, held, }
}

///|
/// Prop `name`, tracked (`None` when unset).
pub fn Props::get(self : Props, name : String) -> PropValue? {
  match self.held.get(name) {
    Some(s) => s.get()
    None => None
  }
}

///|
/// Prop `name`, untracked.
pub fn Props::peek(self : Props, name : String) -> PropValue? {
  match self.held.get(name) {
    Some(s) => s.peek()
    None => None
  }
}

///|
/// Set prop `name` from the guest (`Some`) or restore its default
/// (`None`). The value is decoded to the prop's type first
/// (`PropValue::coerce`); one that cannot be is refused and leaves the prop.
/// Writes the Held signal; returns whether it changed.
pub fn Props::set(
  self : Props,
  name : String,
  value : PropValue?,
) -> Result[Bool, String] {
  match self.held.get(name) {
    None => Err("unknown prop `\{name}`")
    Some(s) => {
      let ty = match self.spec.props.search_by(p => p.name == name) {
        Some(i) => self.spec.props[i].ty
        None => Any
      }
      match value {
        None => Ok(s.set(None))
        Some(v) =>
          match v.coerce(ty) {
            Ok(v) => Ok(s.set(Some(v)))
            Err(e) => Err("prop `\{name}`: \{e}")
          }
      }
    }
  }
}

///|
/// Typed Held prop: a structured value (`ValueType::Structured`), `None`
/// when unset.
pub fn Props::json(self : Props, name : String) -> Prop[Json?] {
  let decode = (v : PropValue?) => {
    match v {
      Some(Json(j)) => Some(j)
      Some(String(s)) => Some(Json::string(s))
      Some(Number(n)) => Some(Json::number(n))
      Some(Bool(b)) => Some(Json::boolean(b))
      None => None
    }
  }
  {
    read: () => decode(self.get(name)),
    untracked: () => decode(self.peek(name)),
  }
}

///|
/// Typed Held prop: `Bool` value or `default`.
pub fn Props::bool(
  self : Props,
  name : String,
  default~ : Bool = false,
) -> Prop[Bool] {
  let decode = (v : PropValue?) => {
    match v {
      Some(Bool(b)) => b
      _ => default
    }
  }
  {
    read: () => decode(self.get(name)),
    untracked: () => decode(self.peek(name)),
  }
}

///|
/// Typed Held prop: `Number` value when set (`None` ⇒ unset / controlled
/// off).
pub fn Props::number_prop(self : Props, name : String) -> Prop[Double?] {
  let decode = (v : PropValue?) => {
    match v {
      Some(Number(n)) => Some(n)
      _ => None
    }
  }
  {
    read: () => decode(self.get(name)),
    untracked: () => decode(self.peek(name)),
  }
}

///|
/// Typed Held prop: `Number` value or `default`.
pub fn Props::number_or_prop(
  self : Props,
  name : String,
  default : Double,
) -> Prop[Double] {
  let decode = (v : PropValue?) => {
    match v {
      Some(Number(n)) => n
      _ => default
    }
  }
  {
    read: () => decode(self.get(name)),
    untracked: () => decode(self.peek(name)),
  }
}

///|
/// Typed Held prop: `String` value when set.
pub fn Props::string_prop(self : Props, name : String) -> Prop[String?] {
  let decode = (v : PropValue?) => {
    match v {
      Some(String(s)) => Some(s)
      _ => None
    }
  }
  {
    read: () => decode(self.get(name)),
    untracked: () => decode(self.peek(name)),
  }
}

///|
/// Typed Held prop: a part's style id (the app's `*Class`, compiled to a
/// runtime style id (defineStyle / ClassBook) sent as a `Number`), `NO_STYLE` when unset.
///
/// For a `<part>_class` prop whose spec has `<part>_style` (an
/// `InlineStyle`, see `ComponentSpec::with_part_styles`), a tracked read
/// inside an `Element::style` binding also reads the inline style and hands
/// it to that binding, which applies it over the class. So every part
/// styled from its class takes the app's inline style too.
pub fn Props::style_id(self : Props, name : String) -> Prop[Int32] {
  let inline = if name.has_suffix("_class") {
    let n = name.clamped_view(end=name.length() - 6).to_owned() + "_style"
    if self.held.contains(n) {
      Some(n)
    } else {
      None
    }
  } else {
    None
  }
  {
    read: () => {
      let class = style_id_of(self.get(name))
      match (inline, style_reads.val) {
        (Some(n), Some(reads)) => reads.push((class, style_id_of(self.get(n))))
        _ => ()
      }
      class
    },
    untracked: () => style_id_of(self.peek(name)),
  }
}

///|
/// A style id prop's value: the id sent as a `Number`, else `NO_STYLE`.
fn style_id_of(v : PropValue?) -> Int32 {
  match v {
    Some(Number(n)) if n >= 0.0 => n.to_int()
    _ => NO_STYLE
  }
}

///|
/// The `(class, inline)` style pairs `Props::style_id` reads while an
/// `Element::style` binding runs, in read order (`None` outside one).
let style_reads : Ref[Array[(Int32, Int32)]?] = Ref(None)

///|
/// Runs `f` (an `Element::style` binding's read) and returns its class and
/// the inline style that came with it: the one paired with the class `f`
/// returned, else the last one read.
fn read_part_style(f : () -> Int32) -> (Int32, Int32) {
  let saved = style_reads.val
  let reads : Array[(Int32, Int32)] = []
  style_reads.val = Some(reads)
  let class = f()
  style_reads.val = saved
  let mut inline = NO_STYLE
  let mut matched = false
  for r in reads {
    if r.0 == class {
      inline = r.1
      matched = true
    } else if !matched {
      inline = r.1
    }
  }
  (class, inline)
}

///|
/// Typed Held prop: text, also from a `Number` (the guest adapter sends
/// `"1"` as `1`) or a `Bool`. `None` when unset.
pub fn Props::text_prop(self : Props, name : String) -> Prop[String?] {
  let decode = (v : PropValue?) => {
    match v {
      Some(String(s)) => Some(s)
      Some(Number(n)) => Some(number_text(n))
      Some(Bool(b)) => Some(if b { "true" } else { "false" })
      Some(Json(j)) => Some(json_text(j))
      None => None
    }
  }
  {
    read: () => decode(self.get(name)),
    untracked: () => decode(self.peek(name)),
  }
}

///|
/// Typed Held prop: `Bool` when set (`None` ⇒ unset: uncontrolled).
pub fn Props::bool_opt(self : Props, name : String) -> Prop[Bool?] {
  let decode = (v : PropValue?) => {
    match v {
      Some(Bool(b)) => Some(b)
      Some(Number(n)) => Some(n != 0.0)
      _ => None
    }
  }
  {
    read: () => decode(self.get(name)),
    untracked: () => decode(self.peek(name)),
  }
}

///|
/// A JSON value as text: a string as is, anything else as JSON.
pub fn json_text(j : Json) -> String {
  match j {
    String(s) => s
    _ => j.stringify()
  }
}

///|
/// `1.0` → `"1"`, `1.5` → `"1.5"`.
pub fn number_text(n : Double) -> String {
  if n == n.floor() && n.abs() < 1.0e15 {
    n.to_int64().to_string()
  } else {
    n.to_string()
  }
}

///|
/// `disabled`, untracked (default `false`).
pub fn Props::disabled(self : Props) -> Bool {
  self.bool("disabled").peek()
}

///|
/// `checked`, untracked (default `false`).
pub fn Props::checked(self : Props) -> Bool {
  self.bool("checked").peek()
}

///|
/// Number prop `name`, untracked.
pub fn Props::number(self : Props, name : String) -> Double? {
  self.number_prop(name).peek()
}

///|
/// Number prop `name` or `fallback`, untracked.
pub fn Props::number_or(
  self : Props,
  name : String,
  fallback : Double,
) -> Double {
  self.number_or_prop(name, fallback).peek()
}

///|
/// String prop `name`, untracked.
pub fn Props::string(self : Props, name : String) -> String? {
  self.string_prop(name).peek()
}

///|
/// Whether prop `name` is set (a controlled `value`), untracked.
pub fn Props::has(self : Props, name : String) -> Bool {
  self.peek(name) is Some(_)
}

///|
/// Delivered event with typed Change payload (not name-only).
/// Checkbox/Switch → `checked`; Slider → `number`; text-like → `string`.
/// Press leaves all payload fields `None`.
#derive(Eq, Debug)
pub(all) struct EmittedEvent {
  name : String
  checked : Bool?
  number : Double?
  string : String?
  /// A structured payload (`ValueType::Json`), sent to the guest as is.
  json : Json?
}

///|
/// Event `name` carrying structured `value` (Calendar `change`).
pub fn EmittedEvent::named_json(name : String, value : Json) -> EmittedEvent {
  { name, checked: None, number: None, string: None, json: Some(value), }
}

///|
pub fn EmittedEvent::press() -> EmittedEvent {
  { name: "press", checked: None, number: None, string: None, json: None, }
}

///|
pub fn EmittedEvent::focus() -> EmittedEvent {
  { name: "focus", checked: None, number: None, string: None, json: None, }
}

///|
pub fn EmittedEvent::blur() -> EmittedEvent {
  { name: "blur", checked: None, number: None, string: None, json: None, }
}

///|
pub fn EmittedEvent::change(next : Bool) -> EmittedEvent {
  {
    name: "change",
    checked: Some(next),
    number: None,
    string: None,
    json: None,
  }
}

///|
pub fn EmittedEvent::change_number(next : Double) -> EmittedEvent {
  {
    name: "change",
    checked: None,
    number: Some(next),
    string: None,
    json: None,
  }
}

///|
pub fn EmittedEvent::change_string(next : String) -> EmittedEvent {
  {
    name: "change",
    checked: None,
    number: None,
    string: Some(next),
    json: None,
  }
}

///|
pub fn EmittedEvent::submit_string(next : String) -> EmittedEvent {
  {
    name: "submit",
    checked: None,
    number: None,
    string: Some(next),
    json: None,
  }
}

///|
/// A payload-less event named `name` (`press_down`, `open`…).
pub fn EmittedEvent::named(name : String) -> EmittedEvent {
  { name, checked: None, number: None, string: None, json: None, }
}

///|
/// Event `name` carrying text `value` (Link `open(href)`, Tabs `change`).
pub fn EmittedEvent::named_string(
  name : String,
  value : String,
) -> EmittedEvent {
  { name, checked: None, number: None, string: Some(value), json: None, }
}

///|
/// A view's context: the graph it runs on, the event
/// sink its listeners write (`emit`), the registry's groups (the
/// context a `Tab` finds its `Tabs` through), and its host book (the
/// overlays a view registers).
pub struct Scope {
  graph : @reactive.Graph
  priv mut events : Array[EmittedEvent]
  groups : GroupBook
  host : HostBook
  /// The owner current when the scope was made (the instance root): what
  /// a timer started outside the view (in a listener) belongs to.
  priv owner : @reactive.Owner?
  /// Methods the view registered (`Scope::method`), by name.
  priv methods : Map[String, (Array[PropValue?]) -> PropValue?]
  /// Host id of the instance's root once mounted (`0` before): where its
  /// tree-scoped context is provided and looked up from (`context.mbt`).
  priv mut root : Int32
  /// Slots whose guest children the view wraps one by one
  /// (`Element::children_each`), by slot name.
  priv child_lists : Map[String, ChildList]
  /// The instance's props when the registry made the scope (`None` in typed
  /// view tests): what `Scope::overlay` reads a popup's presence looks from.
  priv mut props : Props?
}

///|
/// A scope on `graph` (a fresh graph when omitted: typed view tests),
/// `groups` and `host` (fresh books when omitted).
pub fn Scope::new(
  graph? : @reactive.Graph,
  groups? : GroupBook,
  host? : HostBook,
) -> Scope {
  let graph = match graph {
    Some(g) => g
    None => @reactive.Graph::new()
  }
  let groups = match groups {
    Some(b) => b
    None => GroupBook::new()
  }
  let host = match host {
    Some(h) => h
    None => HostBook::new()
  }
  {
    graph,
    events: [],
    groups,
    host,
    owner: graph.current_owner(),
    methods: {},
    root: 0,
    child_lists: {},
    props: None,
  }
}

///|
pub fn Scope::emit(
  self : Scope,
  name : String,
  checked? : Bool,
  number? : Double,
  string? : String,
) -> Unit {
  self.events.push({ name, checked, number, string, json: None, })
}

///|
pub fn Scope::emit_event(self : Scope, ev : EmittedEvent) -> Unit {
  self.events.push(ev)
}

///|
pub fn Scope::events(self : Scope) -> Array[EmittedEvent] {
  self.events
}

///|
pub fn Scope::take(self : Scope) -> Array[EmittedEvent] {
  let out = self.events
  self.events = []
  out
}

///|
/// A component: `view` runs once under the instance's owner and makes an
/// element; its bindings follow the Held props. `spec` stands in for
/// `ComponentSpec::of::<C>`.
pub(open) trait Component {
  fn spec() -> ComponentSpec
  fn view(Props, Scope) -> Element
}
