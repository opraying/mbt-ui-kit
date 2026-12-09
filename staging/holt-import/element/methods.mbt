///|
/// Guest-callable instance methods: what an app
/// asks a mounted component to do imperatively (`carousel.next`
/// `command.highlight(id)`, `tree.focus`). A view registers each method
/// it handles with `Scope::method`; `component_methods` declares them per
/// JS name for the guest adapter and the declaration generator, beside the
/// spec like `component_meta`. Every focusable root also takes `focus`
/// handled here: the host moves the keyboard focus to the root.

///|
#derive(Eq, Debug)
pub(all) struct MethodArg {
  name : String
  ty : ValueType
  optional : Bool
}

///|
#derive(Eq, Debug)
pub(all) struct MethodSpec {
  name : String
  args : Array[MethodArg]
  /// `Void`: returns nothing.
  ret : ValueType
}

///|
fn method0(name : String) -> MethodSpec {
  { name, args: [], ret: Void, }
}

///|
fn method_arg(name : String, ty : ValueType) -> MethodArg {
  { name, ty, optional: false, }
}

///|
/// The methods a component declares, by JS name: `focus` on every focusable
/// root, then its own.
pub fn component_methods(js_name : String) -> Array[MethodSpec] {
  let out : Array[MethodSpec] = []
  if component_meta(js_name).focusable {
    out.push(method0("focus"))
  }
  match js_name {
    "Carousel" => {
      out.push(method0("next"))
      out.push(method0("previous"))
      out.push({
        name: "scroll_to",
        args: [method_arg("index", Number)],
        ret: Void,
      })
    }
    "Command" => {
      out.push(method0("focus"))
      out.push({ name: "highlight", args: [method_arg("id", Text)], ret: Bool, })
      out.push({ name: "matched_count", args: [], ret: Number, })
    }
    "OtpInput" => out.push(method0("focus"))
    // The input part is the stop of the focus.
    "Combobox" => out.push(method0("focus"))
    "Tree" =>
      out.push({
        name: "reveal_item",
        args: [method_arg("id", Text)],
        ret: Void,
      })
    _ => ()
  }
  out
}

///|
/// Registers method `name` of the instance whose view is running: `f`
/// takes the guest's arguments (missing ones are `None`) and returns the
/// result (`None`: nothing). It runs batched and untracked, like a
/// listener; what it emits reaches the app as the root's events.
pub fn Scope::register_method(
  self : Scope,
  name : String,
  f : (Array[PropValue?]) -> PropValue?,
) -> Unit {
  self.methods[name] = f
}

///|
/// Calls method `name` with `args`. `focus` without a handler of its own
/// asks the host to focus the root. Returns the result and what the call
/// emitted; `Err` for a method the component does not have or a destroyed
/// instance.
pub fn Instance::call_method(
  self : Instance,
  name : String,
  args : Array[PropValue?],
) -> Result[(PropValue?, Array[EmittedEvent]), String] {
  if !self.is_live() {
    return Err("component is destroyed")
  }
  let before = self.scope.events().length()
  match self.scope.methods.get(name) {
    Some(f) => {
      let g = self.scope.graph
      let ret = g.batch(() => g.untrack(() => f(args)))
      Ok((ret, self.scope.events()[before:].to_owned()))
    }
    None =>
      if name == "focus" && component_meta(self.spec.js_name).focusable {
        self.element.send(Focus(id=self.element.id))
        Ok((None, []))
      } else {
        Err("`\{self.spec.js_name}` has no method `\{name}`")
      }
  }
}

///|
/// Calls method `name` on component root `id`. What it emits is queued as
/// routed events of the root (`take_routed_events`): the guest's call
/// returns before the host's next event drain delivers them.
pub fn ComponentSurface::call_method(
  self : ComponentSurface,
  id : Int32,
  name : String,
  args : Array[PropValue?],
) -> Result[PropValue?, String] {
  match self.nodes.get(id) {
    None => Err("node `\{id}` is not a component")
    Some(inst) =>
      match inst.call_method(name, args) {
        Err(e) => Err(e)
        Ok((ret, events)) => {
          for ev in events {
            self.registry.groups.outbox.push((id, ev))
          }
          Ok(ret)
        }
      }
  }
}

///|
/// `args[i]` as a number (`None` when missing or not a number).
pub fn method_number(args : Array[PropValue?], i : Int32) -> Double? {
  match args.get(i) {
    Some(Some(Number(n))) => Some(n)
    _ => None
  }
}

///|
/// `args[i]` as a string (`None` when missing or not a string).
pub fn method_string(args : Array[PropValue?], i : Int32) -> String? {
  match args.get(i) {
    Some(Some(String(s))) => Some(s)
    _ => None
  }
}

///|
fn method_spec_json(m : MethodSpec) -> Json {
  {
    "name": Json::string(m.name),
    "args": Json::array(
      m.args.map(a => {
        "name": Json::string(a.name),
        "type": Json::string(value_type_name(a.ty)),
        "optional": Json::boolean(a.optional),
      }),
    ),
    "returns": Json::string(value_type_name(m.ret)),
  }
}

///|
fn value_type_name(ty : ValueType) -> String {
  match ty {
    Bool => "boolean"
    Number => "number"
    Text | StyleClass => "string"
    InlineStyle => "StyleObject"
    Structured(ts=t) => t
    Render(ts=t) => "(value: \{t}) => JSX.Element"
    Void => "void"
    Any => "unknown"
  }
}

///|
/// The guest's view of `name`'s methods (`componentSpecs()` `methods`).
pub fn component_methods_json(js_name : String) -> Json {
  Json::array(component_methods(js_name).map(method_spec_json))
}
