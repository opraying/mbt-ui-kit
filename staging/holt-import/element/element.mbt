///|
/// The element tree a component's `view` makes. Nodes have no look of their own: a node carries a
/// style id the app picked (`class` resolved at runtime via `defineStyle`
/// ClassBook — not a closed compile-time styles.bin-only table), state
/// bits its style's `disabled:` / `checked:` / … variants follow, an
/// accessibility role, and children, which are nodes or slots where the
/// app's content goes. Attributes follow the graph through render effects.
/// Mounting turns the tree into host tree ops (`TreeOp`): the root is the
/// host node the guest created for the component; every other node is a
/// part the component owns. After mount, a changed attribute is one op.

///|
/// What kind of host node an element is.
#derive(Eq, Debug)
pub(all) enum ElKind {
  View
  Text
  /// A native one-line text field: its text is the
  /// element's `text`, the user's edits reach `on_change_text`.
  Input
  /// A scroll view: its children scroll inside it (`TreeOp::Reveal`).
  Scroll
  /// A native image view: it shows the source its
  /// `source` binding sends (`TreeOp::SetImageSource`), and its load events
  /// reach the part's `on_load_state` instead of the guest (`image.mbt`).
  Image
}

///|
/// State bits a node reports to its style (the host resolves the matching
/// host style-table ext variants: `disabled:`, `checked:`, `selected:`) and to
/// screen readers. Indeterminate has no style variant yet; the host keeps
/// it for accessibility.
pub const STATE_DISABLED : Int32 = 1

///|
pub const STATE_CHECKED : Int32 = 2

///|
pub const STATE_INDETERMINATE : Int32 = 4

///|
pub const STATE_SELECTED : Int32 = 8

///|
/// `focus:` variant state bit.
pub const STATE_FOCUSED : Int32 = 16

///|
/// `focus-within:` variant state bit.
pub const STATE_FOCUS_WITHIN : Int32 = 32

///|
/// `focus-visible:` variant state bit.
pub const STATE_FOCUS_VISIBLE : Int32 = 64

///|
/// `hover:` variant state bit.
pub const STATE_HOVERED : Int32 = 128

///|
/// `active:` variant state bit.
pub const STATE_PRESSED : Int32 = 256

///|
/// Expanded (a Collapsible / AccordionItem / Select / Menu open, ARIA
/// `aria-expanded`): `expanded:` styles, and screen readers say expanded.
/// The element sets this bit only; the host resolves `expanded:` classes
/// from it (`host/element_states.mbt` `ui_style_states`).
pub const STATE_EXPANDED : Int32 = 512

///|
/// Highlighted: the item the keys are on in a listbox or menu whose keyboard
/// focus stays on its trigger (ARIA active descendant). The host styles it
/// with `focus:` / `focus-visible:` (`ui_style_states`) and leaves the real
/// focus where it is.
pub const STATE_HIGHLIGHTED : Int32 = 1024

///|
/// `expanded:` styles follow `f`, and the node reports expanded / collapsed
/// to screen readers.
pub fn Element::expanded(self : Element, f : () -> Bool) -> Element {
  self.expandable = true
  self.bind_state(STATE_EXPANDED, f)
  self
}

///|
/// `focus:` styles follow `f` without moving the keyboard focus (the
/// highlighted option of a listbox, item of a menu).
pub fn Element::highlighted(self : Element, f : () -> Bool) -> Element {
  self.bind_state(STATE_HIGHLIGHTED, f)
  self
}

///|
/// The range screen readers read the shown number against (`(min, max)`,
/// read when the host publishes): a slider, progress bar or stepper.
pub fn Element::range(self : Element, f : () -> (Double, Double)) -> Element {
  self.range = Some(f)
  self
}

///|
/// Presses inside this node never reach a listener above it (a popup's
/// panel: a press on its content does not toggle the trigger around it).
pub fn Element::press_boundary(self : Element) -> Element {
  self.press_boundary = true
  self
}

///|
/// Handle to a mounted `Element` part,
/// allowing a component's state or effects to read its host node `id` once mounted.
#derive(Eq, Debug)
pub(all) struct ElementRef {
  mut id : Int32
}

///|
pub fn ElementRef::new() -> ElementRef {
  { id: -1, }
}

///|
pub fn ElementRef::id(self : ElementRef) -> Int32 {
  self.id
}

///|
pub fn ElementRef::is_mounted(self : ElementRef) -> Bool {
  self.id > 0
}

///|
/// No style: the node keeps whatever the host gives an unstyled node.
pub const NO_STYLE : Int32 = -1

///|
/// One host tree change a mounted component asks for. Ids are host node
/// ids; `before < 0` appends.
#derive(Eq, Debug)
pub(all) enum TreeOp {
  Create(id~ : Int32, kind~ : ElKind)
  Insert(parent~ : Int32, child~ : Int32, before~ : Int32)
  Delete(id~ : Int32)
  /// Style record id in the host style table (`defineStyle`); `NO_STYLE` clears.
  SetStyle(id~ : Int32, style~ : Int32)
  /// Style layers applied in order, a later one over an earlier in every
  /// state (a part's class, the app's inline style for it, then the styles
  /// gated by a state or a data attribute, `StyleLayer`). The host folds
  /// them into one record (`MemoryStyleTable::compose_layers`). Replaces a
  /// `SetStyle`; `NO_STYLE` entries are skipped.
  SetStyles(id~ : Int32, styles~ : Array[StyleLayer])
  /// `STATE_*` bits.
  SetStates(id~ : Int32, states~ : Int32)
  /// Accessibility role (`@core.AX_ROLE_*`).
  SetRole(id~ : Int32, role~ : Int32)
  /// VoiceOver / AX label.
  SetAccessibilityLabel(id~ : Int32, label~ : String)
  SetText(id~ : Int32, text~ : String)
  /// Layer translate in points. Not a style: the host applies it directly.
  SetTranslate(id~ : Int32, x~ : Double, y~ : Double)
  /// Scroll view `id` to `x` / `y`; an axis left out (`None`) keeps its
  /// offset. Eased when `animated` (`Element::scroll_to`).
  ScrollTo(id~ : Int32, x~ : Double?, y~ : Double?, animated~ : Bool)
  /// Node `id` hears what scroll view `target` shows (`ScrollState`): after
  /// every scroll and every layout pass that changed it, the host sends it
  /// back (`ComponentSurface::deliver_scrolls`). `target <= 0` stops;
  /// `Delete` drops the watch too.
  WatchScroll(id~ : Int32, target~ : Int32)
  /// How scroll part `id` scrolls: axis, indicator, bounce, paging, snap
  /// (`Element::scroll_options`).
  SetScrollConfig(id~ : Int32, config~ : ScrollConfig)
  /// Move the keyboard focus to node `id` (a `focus()` method call).
  Focus(id~ : Int32)
  /// The boolean data attributes node `id` shows (`data-<name>:` classes),
  /// sorted; empty clears them.
  SetData(id~ : Int32, names~ : Array[String])
  /// Node `id` is hidden and out of the layout, or shown again with its class's display.
  SetHidden(id~ : Int32, hidden~ : Bool)
  /// Node `id` is a stop of the keyboard focus, or no longer one.
  SetFocusable(id~ : Int32, focusable~ : Bool)
  /// The part's own layout:
  /// `(PROP_*, value)` pairs under the app's class, which overrides them.
  /// Lengths are points, enums their ordinals. Sent at mount, and whole
  /// again when a `layout_follows` value changes.
  SetBaseLayout(id~ : Int32, props~ : Array[(Int32, Double)])
  /// The placeholder of input part `id`.
  SetPlaceholder(id~ : Int32, text~ : String)
  /// One editor option of input part `id` (`@core.InputOption`).
  SetInputOption(id~ : Int32, option~ : @core.InputOption)
  /// The selection of input part `id` (UTF-16, `start == end` a caret;
  /// `ElementRef::set_selection`). Kept until the field edits.
  SetSelection(id~ : Int32, start~ : Int32, end~ : Int32)
  /// Scroll the nearest scroll view around node `id` until it shows
  /// wholly, to the nearer edge.
  Reveal(id~ : Int32)
  /// Node `id` has an `on_layout` listener (`on`), or no longer: after each
  /// layout pass the host sends its changed frame back
  /// (`ComponentSurface::deliver_layouts`); `on` again forgets the frame
  /// sent, so the next pass reports it. `Delete` drops the watch too.
  WatchLayout(id~ : Int32, on~ : Bool)
  /// Node `id` tracks host node `target`'s frame along the main axis of
  /// `id`'s parent (`vertical` picks y), animated when `transition`
  /// (`Element::follow`). `target <= 0` stops.
  Follow(id~ : Int32, target~ : Int32, vertical~ : Bool, transition~ : Bool)
  /// Move the screen reader's cursor to node `id`; the keyboard focus
  /// stays (`Element::accessibility_focus`).
  AccessibilityFocus(id~ : Int32)
  /// Image part `id` shows `uri` (empty: nothing); the host loads it and
  /// sends its load events back (`ComponentSurface::image_load`).
  SetImageSource(id~ : Int32, uri~ : String)
  /// Animate prop `prop` (`@core.PROP_*`: opacity, translate, scale,
  /// rotate, width, height) of node `id` to `to` along `curve` on the
  /// host's animator, from where it is now (`Element::animate`). A running
  /// animation of the same prop ends unfinished. `token > 0` asks for the
  /// end (`ComponentSurface::anim_end`).
  Animate(
    id~ : Int32,
    prop~ : Int32,
    to~ : Double,
    curve~ : AnimCurve,
    token~ : Int32,
  )
  /// Prop `prop` of node `id` is `value` at once; a running animation of it
  /// ends unfinished (`Element::set_anim`).
  SetAnimProp(id~ : Int32, prop~ : Int32, value~ : Double)
  /// The frames the next layout pass moves around node `id` (its own and
  /// its subtree's, its siblings' and its ancestors' and theirs) move to
  /// their new places over `duration_ms`, critically damped when `spring`;
  /// the pass's other frames change at once (`Element::animate_layout`).
  AnimateLayout(id~ : Int32, duration_ms~ : Double, spring~ : Bool)
  /// Node `id` is out of sight, of the keyboard focus and of screen readers
  /// but keeps its place in the layout (`Element::invisible`), or shown.
  SetInvisible(id~ : Int32, invisible~ : Bool)
  /// Node `id` clips its children to its bounds (`Element::clips`), so a
  /// region whose height springs shows only what fits.
  SetClip(id~ : Int32, clip~ : Bool)
  /// How node `id` takes the pointer (`@core.POINTER_EVENTS_*`: a hidden
  /// scroll bar lets presses through to the content under it;
  /// `Element::pointer_events`).
  SetPointerEvents(id~ : Int32, mode~ : Int32)
}

///|
/// Where a mounted tree gets part ids and sends its ops.
pub(all) struct MountSink {
  alloc : () -> Int32
  emit : (TreeOp) -> Unit
}

///|
/// Where the app's content for slot `name` goes: host node `parent`,
/// before part `before` (`-1`: appended).
#derive(Eq, Debug)
pub(all) struct SlotTarget {
  parent : Int32
  before : Int32
}

///|
/// A child of an element: a node, or a slot for the app's content.
pub(all) enum ElChild {
  Node(Element)
  Slot(String)
  Region(Region)
}

///|
/// A dynamic run of child parts: the rows a component builds from its data
/// (combobox options, tree rows, avatar faces), anywhere among its
/// element's children. `set` replaces the rows; once
/// the tree is mounted, the host gets the matching deletes and inserts
/// placed before the node that follows the region.
pub(all) struct Region {
  priv mut rows : Array[Element]
  priv mut sink : MountSink?
  priv mut parent_id : Int32
  priv mut slots : Map[String, SlotTarget]?
  priv mut on_ax : ((Element) -> Unit)?
  /// The node after the region among its element's children, if any: rows
  /// go before it.
  priv mut anchor : Element?
}

///|
pub fn Region::new() -> Region {
  {
    rows: [],
    sink: None,
    parent_id: -1,
    slots: None,
    on_ax: None,
    anchor: None,
  }
}

///|
/// Where rows added at the region's end go: before the node after it, or
/// appended.
fn Region::end_before(self : Region) -> Int32 {
  match self.anchor {
    Some(el) if el.id > 0 => el.id
    _ => -1
  }
}

///|
/// The rows currently in the region.
pub fn Region::rows(self : Region) -> Array[Element] {
  self.rows
}

///|
/// Replaces the region's rows. Mounted rows are unmounted and deleted on the
/// host first, then the new rows are created, mounted and inserted.
pub fn Region::set(self : Region, rows : Array[Element]) -> Unit {
  match self.sink {
    Some(s) => {
      for old in self.rows {
        old.unmount()
        (s.emit)(Delete(id=old.id))
      }
      self.rows = rows
      for row in rows {
        self.mount_row(s, row)
      }
    }
    None => self.rows = rows
  }
}

///|
fn Region::mount_row(self : Region, s : MountSink, row : Element) -> Unit {
  let cid = (s.alloc)()
  (s.emit)(Create(id=cid, kind=row.kind))
  let slots = match self.slots {
    Some(m) => m
    None => abort("region is not mounted")
  }
  let on_ax = self.on_ax
  row.mount(s, id=cid, slots, on_ax?, part=true)
  (s.emit)(Insert(parent=self.parent_id, child=cid, before=self.end_before()))
}

///|
/// Records where the region's rows go when its element mounts.
fn Region::attach(
  self : Region,
  s : MountSink,
  parent : Int32,
  slots : Map[String, SlotTarget],
  on_ax : ((Element) -> Unit)?,
) -> Unit {
  self.sink = Some(s)
  self.parent_id = parent
  self.slots = Some(slots)
  self.on_ax = on_ax
  for row in self.rows {
    self.mount_row(s, row)
  }
}

///|
fn Region::detach(self : Region) -> Unit {
  self.sink = None
  self.slots = None
  self.on_ax = None
}

///|
/// One node of a view. Read the attributes as the host has them;
/// bindings write them, and `writes` counts binding runs.
pub struct Element {
  kind : ElKind
  priv graph : @reactive.Graph?
  /// Host node id once mounted (`-1` before).
  mut id : Int32
  mut disabled : Bool
  mut states : Int32
  mut style : Int32
  /// The app's inline style over `style` (`inline_style`, or what
  /// `Props::style_id` of the part's class brought along), `NO_STYLE` for none.
  mut inline : Int32
  /// `inline_style` set the inline style: a class read does not replace it.
  priv mut inline_bound : Bool
  /// Styles over the inline one, each applied only in its state or while
  /// its data attribute shows (`state_style`, `data_style`), in bind order.
  priv gated : Array[StyleLayer]
  mut role : Int32
  mut text : String
  /// Boolean data attributes shown now (`data`), sorted.
  mut data : Array[String]
  /// Hidden and out of the layout (`hidden`).
  mut hidden : Bool
  /// How it takes the pointer (`@core.POINTER_EVENTS_*`, `pointer_events`);
  /// `-1` the host's default.
  mut pointer_events : Int32
  /// The part's own layout (`layout`), under the app's class.
  priv base_layout : Array[(Int32, Double)]
  /// VoiceOver label.
  mut ax_label : String
  /// The value shown (checked / number), for screen readers.
  mut value : PropValue?
  /// Reports expanded / collapsed to screen readers (`expanded`).
  mut expandable : Bool
  /// `(min, max)` of the shown number for screen readers (`range`).
  mut range : (() -> (Double, Double))?
  /// Presses below stop here (`press_boundary`).
  mut press_boundary : Bool
  mut focusable : Bool
  mut listens_press : Bool
  priv mut on_press : (() -> Unit)?
  /// Press-down / press-up listeners.
  priv mut on_press_down : (() -> Unit)?
  priv mut on_press_up : (() -> Unit)?
  /// Secondary click at content Y-down `(x, y)`.
  priv mut on_context_menu : ((Double, Double) -> Unit)?
  priv mut on_focus : (() -> Unit)?
  priv mut on_blur : (() -> Unit)?
  /// The keyboard focus came into (`true`) or left this node's host
  /// subtree, guest nodes in its slots included (`on_focus_within`).
  priv mut on_focus_within : ((Bool) -> Unit)?
  priv mut on_key_down : ((String) -> Bool)?
  /// Declarative key bindings (`on_key`), oldest first; tried before
  /// `on_key_down`.
  priv key_bindings : Array[KeyBindingEntry]
  /// An input part's text the user edited (`ElKind::Input`).
  priv mut on_change_text : ((String) -> Unit)?
  /// Return in an input part.
  priv mut on_submit : ((String) -> Unit)?
  /// An input part's selection moved: `(start, end)` in UTF-16 units.
  priv mut on_selection_change : ((Int32, Int32) -> Unit)?
  /// An input part's placeholder.
  mut placeholder : String
  /// An input part's editor options, sent at mount.
  priv input_options : Array[@core.InputOption]
  /// Pointer entered / left this node. Not the guest
  /// `onHoverIn` pump: the component handles it itself.
  priv mut on_hover_in : (() -> Unit)?
  priv mut on_hover_out : (() -> Unit)?
  /// Pointer moved over this node at content Y-down `(x, y)`.
  priv mut on_pointer_move : ((Double, Double) -> Unit)?
  /// Pan phases `"down"` | `"move"` | `"up"` with sample `dx` / `dy`.
  priv mut on_pan : ((String, Double, Double) -> Unit)?
  /// Same gesture, plus translation, velocity and laid-out size.
  priv mut on_pan_sample : ((PanSample) -> Unit)?
  /// The node's laid-out frame changed (`on_layout`).
  priv mut on_layout : ((LayoutFrame) -> Unit)?
  /// Host node this one tracks (`follow`): `(target, vertical, transition)`.
  priv mut follow : (Int32, Bool, Bool)?
  /// Current layer translate and, while `motion_spring`, the spring target.
  mut motion_x : Double
  mut motion_y : Double
  mut motion_vx : Double
  mut motion_vy : Double
  mut motion_to_x : Double
  mut motion_to_y : Double
  mut motion_spring : Bool
  /// A root whose stop of the keyboard focus the component decides (a
  /// roving item, `element/roving.mbt`), not the guest.
  mut owns_focus : Bool
  priv mut ref_slot : ElementRef?
  priv children : Array[ElChild]
  priv mut sink : MountSink?
  /// Told when what screen readers read of this node changed after mount
  /// (states, value): the host republishes its accessibility state.
  priv mut ax_note : ((Element) -> Unit)?
  mut writes : Int32
  /// Asked for the keyboard focus before it was mounted.
  priv mut wants_focus : Bool
  /// Hidden / value text / level / actions for screen readers
  /// (`accessibility_hidden`, …), made on first use.
  priv mut ax_extra : AxExtra?
  /// Scroll listener and scroll part options (`on_scroll`, `watch_scroll`,
  /// `scroll_options`), made on first use.
  priv mut scroll_ext : ScrollExt?
  /// A placeholder for the app's render function (`Element::render`).
  priv mut render : RenderPart?
  /// An image part's source and load listener (`Element::image`).
  priv mut image : ImagePart?
  /// Long press, wheel and pan-claim listeners (`element/gesture.mbt`),
  /// made on first use.
  priv mut gesture : GestureExt?
  /// Animated props set before mount and the invisible flag
  /// (`element/motion.mbt`), made on first use.
  priv mut anim : AnimExt?
}

///|
fn Element::make(
  graph : @reactive.Graph?,
  kind : ElKind,
  disabled~ : Bool = false,
  listens_press~ : Bool = false,
) -> Element {
  {
    kind,
    graph,
    id: -1,
    disabled,
    states: if disabled {
      STATE_DISABLED
    } else {
      0
    },
    style: NO_STYLE,
    inline: NO_STYLE,
    inline_bound: false,
    gated: [],
    role: 0,
    text: "",
    data: [],
    hidden: false,
    pointer_events: -1,
    base_layout: [],
    ax_label: "",
    value: None,
    expandable: false,
    range: None,
    press_boundary: false,
    focusable: listens_press,
    listens_press,
    on_press: None,
    on_press_down: None,
    on_press_up: None,
    on_context_menu: None,
    on_focus: None,
    on_blur: None,
    on_focus_within: None,
    on_key_down: None,
    key_bindings: [],
    on_change_text: None,
    on_submit: None,
    on_selection_change: None,
    placeholder: "",
    input_options: [],
    on_hover_in: None,
    on_hover_out: None,
    on_pointer_move: None,
    on_pan: None,
    on_pan_sample: None,
    on_layout: None,
    follow: None,
    motion_x: 0.0,
    motion_y: 0.0,
    motion_vx: 0.0,
    motion_vy: 0.0,
    motion_to_x: 0.0,
    motion_to_y: 0.0,
    motion_spring: false,
    owns_focus: false,
    ref_slot: None,
    children: [],
    sink: None,
    wants_focus: false,
    ax_extra: None,
    scroll_ext: None,
    render: None,
    image: None,
    gesture: None,
    anim: None,
    ax_note: None,
    writes: 0,
  }
}

///|
/// A view node whose bindings run on the scope's graph.
pub fn Element::new(cx : Scope) -> Element {
  Element::make(Some(cx.graph), View)
}

///|
/// A text node.
pub fn Element::text_node(cx : Scope) -> Element {
  Element::make(Some(cx.graph), Text)
}

///|
/// A native text field part: `text` binds its
/// text, `on_change_text` takes the user's edits, `on_submit` Return.
pub fn Element::input(cx : Scope) -> Element {
  let el = Element::make(Some(cx.graph), Input)
  el.focusable = true
  el
}

///|
/// A scroll view part: its children scroll inside it. `scroll_options`
/// sets its axis and behavior, `on_scroll` hears it, `scroll_to` moves it.
pub fn Element::scroll(cx : Scope) -> Element {
  Element::make(Some(cx.graph), Scroll)
}

///|
/// A static element (no bindings, no listener body). For typed tests and
/// views whose attributes never change.
pub fn Element::view(disabled~ : Bool, listens_press~ : Bool) -> Element {
  Element::make(None, View, disabled~, listens_press~)
}

///|
/// A pressable element whose `disabled` (and `value`, the shown checked /
/// number) follow `disabled` / `value`. `on_press` runs untracked when a
/// press is delivered and the element is enabled.
pub fn Element::pressable(
  cx : Scope,
  disabled~ : () -> Bool,
  value? : () -> PropValue?,
  on_press~ : () -> Unit,
) -> Element {
  let el = Element::new(cx).disabled(disabled).on_press(on_press)
  match value {
    Some(f) => el.value(f)
    None => el
  }
}

///|
/// Runs `f` as a render effect (once, for a static element).
fn Element::bind(self : Element, f : () -> Unit) -> Unit {
  match self.graph {
    Some(g) => ignore(g.render_effect(() => f()))
    None => f()
  }
}

///|
fn Element::send(self : Element, op : TreeOp) -> Unit {
  match self.sink {
    Some(s) => (s.emit)(op)
    None => ()
  }
}

///|
fn Element::write_states(self : Element, next : Int32) -> Unit {
  if next != self.states {
    self.states = next
    self.send(SetStates(id=self.id, states=next))
    self.note_ax()
  }
}

///|
fn Element::note_ax(self : Element) -> Unit {
  match self.ax_note {
    Some(f) if self.sink is Some(_) => f(self)
    _ => ()
  }
}

///|
fn Element::bind_state(self : Element, bit : Int32, f : () -> Bool) -> Unit {
  self.bind(() => {
    let on = f()
    if bit == STATE_DISABLED {
      self.disabled = on
    }
    self.write_states(
      if on {
        self.states | bit
      } else {
        self.states & bit.lnot()
      },
    )
    self.writes += 1
  })
}

///|
/// Disabled follows `f`: presses are swallowed, `disabled:` styles apply.
pub fn Element::disabled(self : Element, f : () -> Bool) -> Element {
  self.bind_state(STATE_DISABLED, f)
  self
}

///|
/// `checked:` styles follow `f`.
pub fn Element::checked(self : Element, f : () -> Bool) -> Element {
  self.bind_state(STATE_CHECKED, f)
  self
}

///|
pub fn Element::indeterminate(self : Element, f : () -> Bool) -> Element {
  self.bind_state(STATE_INDETERMINATE, f)
  self
}

///|
/// The boolean data attribute `name` (without `data-`) is shown while `f`
/// holds: the node's `data-<name>:` classes apply
/// `group-data-<name>:` classes inside it when it is a group. Screen
/// readers are not told.
pub fn Element::data(self : Element, name : String, f : () -> Bool) -> Element {
  self.bind(() => {
    let on = f()
    let has = self.data.contains(name)
    if on != has {
      let next = if on {
        let out = self.data.copy()
        out.push(name)
        out.sort()
        out
      } else {
        self.data.filter(n => n != name)
      }
      self.data = next
      self.send(SetData(id=self.id, names=next.copy()))
    }
    self.writes += 1
  })
  self
}

///|
/// Sets layout prop `prop` (`@core.PROP_*`) of the part to `value` (points
/// for lengths, the ordinal for enums): the component's own layout, as
/// `view` builder style. The app's class overrides it.
pub fn Element::layout(self : Element, prop : Int32, value : Double) -> Element {
  self.base_layout.push((prop, value))
  self
}

///|
/// Lays the children out in a row (`flex-row`).
pub fn Element::flex_row(self : Element) -> Element {
  self.layout(@core.PROP_FLEX_DIR, @spec.ENUMS_FLEX_DIR_ROW.to_double())
}

///|
/// Lays the children out in a column (`flex-col`).
pub fn Element::flex_col(self : Element) -> Element {
  self.layout(@core.PROP_FLEX_DIR, @spec.ENUMS_FLEX_DIR_COL.to_double())
}

///|
/// Grows and shrinks from a zero basis, sharing the room equally with its
/// `flex_1` siblings (`flex-1`).
pub fn Element::flex_1(self : Element) -> Element {
  self
  .layout(@core.PROP_GROW, 1.0)
  .layout(@core.PROP_SHRINK, 1.0)
  .layout(@core.PROP_BASIS, 0.0)
}

///|
/// Centers the children across the main axis (`items-center`).
pub fn Element::items_center(self : Element) -> Element {
  self.layout(@core.PROP_ALIGN, @spec.ENUMS_ALIGN_CENTER.to_double())
}
