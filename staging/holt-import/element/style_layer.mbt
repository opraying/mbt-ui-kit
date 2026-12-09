///|
/// Style layers of a part: the
/// part's class, the app's inline style over it, then styles that apply only
/// while the part is in a state (`Element::state_style`, a Button's
/// `selected_style`) or shows a data attribute (`Element::data_style`, a
/// popup's `popup_starting_style` while it shows `starting`). The part sends
/// them as one `TreeOp::SetStyles`; the host folds them in order, each layer
/// resolving as it would alone (`MemoryStyleTable::compose_layers`), so a
/// later layer wins over every variant of an earlier one and a gated layer
/// shows only in its state.

///|
/// One style of a part's fold: style record `style`, applied while the node
/// is in all of `states` (`STATE_*`, `0`: always) and shows data attribute
/// `data` (`""`: always).
#derive(Eq, Debug)
pub(all) struct StyleLayer {
  style : Int32
  states : Int32
  data : String
}

///|
/// `style` in every state.
pub fn StyleLayer::always(style : Int32) -> StyleLayer {
  { style, states: 0, data: "", }
}

///|
/// The style id `f` gives applies over the part's class and inline style
/// only while the part is in all of `states`, `NO_STYLE`
/// for none. Later gated styles apply over earlier ones.
pub fn Element::state_style(
  self : Element,
  states : Int32,
  f : () -> Int32,
) -> Element {
  self.gated_style(states, "", f)
}

///|
/// The style id `f` gives applies over the part's class and inline style
/// only while the part shows data attribute `name` (`Element::data`; a
/// popup's `starting` / `ending` look), `NO_STYLE` for none.
pub fn Element::data_style(
  self : Element,
  name : String,
  f : () -> Int32,
) -> Element {
  self.gated_style(0, name, f)
}

///|
fn Element::gated_style(
  self : Element,
  states : Int32,
  data : String,
  f : () -> Int32,
) -> Element {
  let at = self.gated.length()
  self.gated.push({ style: NO_STYLE, states, data, })
  self.bind(() => {
    let next = f()
    if next != self.gated[at].style {
      self.gated[at] = { ..self.gated[at], style: next, }
      self.send_style()
    }
    self.writes += 1
  })
  self
}

///|
/// The root state styles the registry gives a component: a spec prop of that name typed
/// `InlineStyle` applies over the root's class while the root is in the
/// state. A toggle's pressed state is its `checked` bit.
let root_state_styles : Array[(String, Int32)] = [
  ("selected_style", STATE_SELECTED),
  ("checked_style", STATE_CHECKED),
  ("indeterminate_style", STATE_INDETERMINATE),
  ("pressed_style", STATE_CHECKED),
  ("expanded_style", STATE_EXPANDED),
]

///|
/// The root state styles of the controls gives them to, by JS
/// name (`ComponentSpec::with_part_styles` adds the props).
fn state_style_props(js_name : String) -> Array[String] {
  match js_name {
    "Button" | "Tab" => ["selected_style"]
    "Checkbox" => ["checked_style", "indeterminate_style"]
    "Switch" | "Radio" | "MenuItem" => ["checked_style"]
    "Toggle" => ["pressed_style"]
    "AccordionItem" | "AccordionTrigger" => ["expanded_style"]
    _ => []
  }
}

///|
/// The root of an instance takes the root state styles its spec declares
/// (`root_state_styles`), from `props`.
fn Element::root_state_styles(self : Element, props : Props) -> Element {
  for s in root_state_styles {
    let (name, state) = s
    if props.held.contains(name) {
      let p = props.style_id(name)
      ignore(self.state_style(state, () => p.get()))
    }
  }
  self
}

///|
/// The props of a popup's presence looks:
/// `popup_starting_class` / `popup_starting_style` over its own look while
/// it enters (`data-starting`), `popup_ending_class` / `popup_ending_style`
/// while it leaves (`data-ending`). `Scope::overlay` applies them to its
/// popup when the component declares them (`overlay_place_props`).
fn overlay_presence_props() -> Array[PropSpec] {
  [
    PropSpec::value("popup_starting_class", optional=true, ty=StyleClass),
    PropSpec::value("popup_starting_style", optional=true, ty=InlineStyle),
    PropSpec::value("popup_ending_class", optional=true, ty=StyleClass),
    PropSpec::value("popup_ending_style", optional=true, ty=InlineStyle),
  ]
}

///|
/// Whether `<part>_class` names a presence look, not a part.
fn is_presence_look(part : String) -> Bool {
  part.has_suffix("_starting") || part.has_suffix("_ending")
}

///|
/// `popup` takes the presence looks `props` declares (`overlay_presence_props`):
/// each class then its inline style while it shows `starting`, then while
/// it shows `ending`, over its own class and inline style.
fn Element::presence_looks(self : Element, props : Props) -> Unit {
  for phase in ["starting", "ending"] {
    for kind in ["class", "style"] {
      let name = "popup_\{phase}_\{kind}"
      if props.held.contains(name) {
        let p = props.style_id(name)
        ignore(self.data_style(phase, () => p.get()))
      }
    }
  }
}
