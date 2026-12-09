///|
/// Spreads the children along the main axis (`justify-between`).
pub fn Element::justify_between(self : Element) -> Element {
  self.layout(@core.PROP_JUSTIFY, @spec.ENUMS_JUSTIFY_BETWEEN.to_double())
}

///|
/// The node is hidden and takes no room while `f` holds: a part the component keeps made but
/// does not show now, as a month's sixth week.
pub fn Element::hidden(self : Element, f : () -> Bool) -> Element {
  self.bind(() => {
    let on = f()
    if on != self.hidden {
      self.hidden = on
      self.send(SetHidden(id=self.id, hidden=on))
    }
    self.writes += 1
  })
  self
}

///|
/// How the node takes the pointer follows `f`: `NONE` lets presses, hovers and wheels go
/// to what is under it and its subtree, `BOX_NONE` to its children only.
pub fn Element::pointer_events(self : Element, f : () -> Int32) -> Element {
  self.bind(() => {
    let mode = f()
    if mode != self.pointer_events {
      self.pointer_events = mode
      self.send(SetPointerEvents(id=self.id, mode~))
    }
    self.writes += 1
  })
  self
}

///|
/// `selected:` styles follow `f`.
pub fn Element::selected(self : Element, f : () -> Bool) -> Element {
  self.bind_state(STATE_SELECTED, f)
  self
}

///|
/// `focus:` styles follow `f`.
pub fn Element::focused(self : Element, f : () -> Bool) -> Element {
  self.bind_state(STATE_FOCUSED, f)
  self
}

///|
/// `focus-within:` styles follow `f`.
pub fn Element::focus_within(self : Element, f : () -> Bool) -> Element {
  self.bind_state(STATE_FOCUS_WITHIN, f)
  self
}

///|
/// Whether this element can take keyboard focus (`core` `.focusable(...)`).
pub fn Element::focusable(self : Element, f : () -> Bool) -> Element {
  self.bind(() => {
    let next = f()
    if next != self.focusable {
      self.focusable = next
      self.send(SetFocusable(id=self.id, focusable=next))
    }
    self.writes += 1
  })
  self
}

///|
/// Moves the keyboard focus to this part (a roving grid's arrow key). Does
/// nothing before it is mounted.
pub fn Element::take_focus(self : Element) -> Unit {
  if self.id <= 0 {
    // Once mounted (a palette's search field that opens to be typed in).
    self.wants_focus = true
  }
  if self.id > 0 {
    self.send(Focus(id=self.id))
  }
}

///|
/// Attach an `ElementRef` handle that receives the host node id on mount.
pub fn Element::bind_ref(self : Element, r : ElementRef) -> Element {
  self.ref_slot = Some(r)
  if self.id > 0 {
    r.id = self.id
  }
  self
}

///|
/// The style record follows `f`: the app's class
/// resolved at runtime to a host style id, `NO_STYLE` for none. When `f`
/// reads a `<part>_class` prop (`Props::style_id`), the part's
/// `<part>_style` inline style follows too and applies over the class, unless `inline_style`
/// set one.
pub fn Element::style(self : Element, f : () -> Int32) -> Element {
  self.bind(() => {
    let (next, inline) = read_part_style(f)
    let inline = if self.inline_bound { self.inline } else { inline }
    if next != self.style || inline != self.inline {
      self.style = next
      self.inline = inline
      self.send_style()
    }
    self.writes += 1
  })
  self
}

///|
/// The app's inline style follows `f`: a style id applied over the part's class
/// every state, `NO_STYLE` for none.
pub fn Element::inline_style(self : Element, f : () -> Int32) -> Element {
  self.inline_bound = true
  self.bind(() => {
    let next = f()
    if next != self.inline {
      self.inline = next
      self.send_style()
    }
    self.writes += 1
  })
  self
}

///|
/// The part's style layers as one op: the class alone, or the class, the
/// inline style and the gated styles that are set (`StyleLayer`).
fn Element::send_style(self : Element) -> Unit {
  if self.inline == NO_STYLE && self.gated.is_empty() {
    self.send(SetStyle(id=self.id, style=self.style))
    return
  }
  let gated = self.gated.filter(l => l.style != NO_STYLE)
  if self.inline == NO_STYLE && gated.length() == 0 {
    self.send(SetStyle(id=self.id, style=self.style))
  } else {
    let styles = [StyleLayer::always(self.style)]
    if self.inline != NO_STYLE {
      styles.push(StyleLayer::always(self.inline))
    }
    styles.append(gated)
    self.send(SetStyles(id=self.id, styles~))
  }
}

///|
pub fn Element::role(self : Element, role : Int32) -> Element {
  self.role = role
  self
}

///|
/// The accessibility role follows `f` (a menu item becomes
/// `menuitemcheckbox` once the app sets `checked`).
pub fn Element::role_follows(self : Element, f : () -> Int32) -> Element {
  self.bind(() => {
    let next = f()
    if next != self.role {
      self.role = next
      if self.id > 0 {
        self.send(SetRole(id=self.id, role=next))
        self.note_ax()
      }
    }
    self.writes += 1
  })
  self
}

///|
/// Accessibility label.
/// Empty string clears.
pub fn Element::accessibility_label(
  self : Element,
  f : () -> String,
) -> Element {
  self.bind(() => {
    let next = f()
    if next != self.ax_label {
      self.ax_label = next
      if self.id > 0 {
        self.send(SetAccessibilityLabel(id=self.id, label=next))
      }
    }
    self.writes += 1
  })
  self
}

///|
/// Fixed accessibility label (non-reactive).
pub fn Element::accessibility_label_value(
  self : Element,
  label : String,
) -> Element {
  self.ax_label = label
  self
}

///|
/// -style optional label from a `Prop[String?]` (empty / None clears).
pub fn Element::optional_accessibility_label(
  self : Element,
  label : Prop[String?],
) -> Element {
  self.accessibility_label(() => {
    match label.get() {
      Some(s) => s
      None => ""
    }
  })
}

///|
/// The text of a text node follows `f`.
pub fn Element::text(self : Element, f : () -> String) -> Element {
  self.bind(() => {
    let next = f()
    if next != self.text {
      self.text = next
      self.send(SetText(id=self.id, text=next))
    }
    self.writes += 1
  })
  self
}

///|
/// The shown value follows `f`.
pub fn Element::value(self : Element, f : () -> PropValue?) -> Element {
  self.bind(() => {
    let next = f()
    let changed = next != self.value
    self.value = next
    self.writes += 1
    if changed {
      self.note_ax()
    }
  })
  self
}

///|
/// The press listener.
pub fn Element::on_press(self : Element, f : () -> Unit) -> Element {
  self.on_press = Some(f)
  self.listens_press = true
  self.focusable = true
  self
}

///|
/// Press-down listener: a press went down on it.
pub fn Element::on_press_down(self : Element, f : () -> Unit) -> Element {
  self.on_press_down = Some(f)
  self
}

///|
/// Press-up listener: the press ended (released, moved
/// away or cancelled).
pub fn Element::on_press_up(self : Element, f : () -> Unit) -> Element {
  self.on_press_up = Some(f)
  self
}

///|
/// Secondary-click listener.
pub fn Element::on_context_menu(
  self : Element,
  f : (Double, Double) -> Unit,
) -> Element {
  self.on_context_menu = Some(f)
  self
}

///|
/// Pointer entered this node. Disabled nodes swallow it.
pub fn Element::on_hover_in(self : Element, f : () -> Unit) -> Element {
  self.on_hover_in = Some(f)
  self
}

///|
/// Pointer left this node. Disabled nodes swallow it.
pub fn Element::on_hover_out(self : Element, f : () -> Unit) -> Element {
  self.on_hover_out = Some(f)
  self
}

///|
/// Pointer moved over this node at content Y-down `(x, y)`. Disabled nodes swallow it.
pub fn Element::on_pointer_move(
  self : Element,
  f : (Double, Double) -> Unit,
) -> Element {
  self.on_pointer_move = Some(f)
  self
}

///|
/// Pan listener: phase is `"down"` | `"move"` | `"up"`, with sample `dx` / `dy`.
/// Disabled nodes swallow it.
pub fn Element::on_pan(
  self : Element,
  f : (String, Double, Double) -> Unit,
) -> Element {
  self.on_pan = Some(f)
  self
}

///|
/// Pan listener with translation from down, velocity in points per second,
/// and the node's laid-out `width` / `height` (0 before layout).
pub fn Element::on_pan_sample(
  self : Element,
  f : (PanSample) -> Unit,
) -> Element {
  self.on_pan_sample = Some(f)
  self
}

///|
/// UI spring shared by component translates (stiffness, damping, mass).
pub const MOTION_STIFFNESS : Double = 220.0

///|
pub const MOTION_DAMPING : Double = 28.0

///|
pub const MOTION_MASS : Double = 1.0

///|
/// Layer translate in points. Cancels a running spring.
pub fn Element::set_translate(self : Element, x : Double, y : Double) -> Unit {
  let changed = self.motion_x != x || self.motion_y != y || self.motion_spring
  self.motion_x = x
  self.motion_y = y
  self.motion_vx = 0.0
  self.motion_vy = 0.0
  self.motion_to_x = x
  self.motion_to_y = y
  self.motion_spring = false
  if changed {
    self.send(SetTranslate(id=self.id, x~, y~))
  }
}

///|
/// Spring the current translate to `(to_x, to_y)` with velocity in points
/// per second. The host ticks it; tests call `step_motion`.
pub fn Element::spring_translate(
  self : Element,
  to_x : Double,
  to_y : Double,
  vx : Double,
  vy : Double,
) -> Unit {
  self.motion_to_x = to_x
  self.motion_to_y = to_y
  self.motion_vx = vx
  self.motion_vy = vy
  self.motion_spring = true
}

///|
/// Current layer translate.
pub fn Element::translation(self : Element) -> (Double, Double) {
  (self.motion_x, self.motion_y)
}

///|
pub fn Element::motion_springing(self : Element) -> Bool {
  self.motion_spring
}

///|
/// Advance this node's spring by `dt` seconds. Emits `SetTranslate` when
/// the position moves. Returns whether it is still springing.
pub fn Element::step_motion(self : Element, dt : Double) -> Bool {
  if !self.motion_spring || dt <= 0.0 {
    return self.motion_spring
  }
  let (dx, vx) = @core.spring_step(
    self.motion_x - self.motion_to_x,
    self.motion_vx,
    MOTION_STIFFNESS,
    MOTION_DAMPING,
    MOTION_MASS,
    dt,
  )
  let (dy, vy) = @core.spring_step(
    self.motion_y - self.motion_to_y,
    self.motion_vy,
    MOTION_STIFFNESS,
    MOTION_DAMPING,
    MOTION_MASS,
    dt,
  )
  let x = self.motion_to_x + dx
  let y = self.motion_to_y + dy
  let rested = dx.abs() < 0.05 &&
    dy.abs() < 0.05 &&
    vx.abs() < 5.0 &&
    vy.abs() < 5.0
  if rested {
    self.motion_x = self.motion_to_x
    self.motion_y = self.motion_to_y
    self.motion_vx = 0.0
    self.motion_vy = 0.0
    self.motion_spring = false
  } else {
    self.motion_x = x
    self.motion_y = y
    self.motion_vx = vx
    self.motion_vy = vy
  }
  self.send(SetTranslate(id=self.id, x=self.motion_x, y=self.motion_y))
  self.motion_spring
}

///|
/// `step_motion` for this node and the parts it created.
fn Element::step_motion_tree(self : Element, dt : Double) -> Bool {
  let mut live = self.step_motion(dt)
  for child in self.children {
    match child {
      Node(el) => if el.step_motion_tree(dt) { live = true }
      Region(r) =>
        for el in r.rows {
          if el.step_motion_tree(dt) {
            live = true
          }
        }
      Slot(_) => ()
    }
  }
  live
}

///|
fn Element::any_spring(self : Element) -> Bool {
  if self.motion_spring {
    return true
  }
  for child in self.children {
    match child {
      Node(el) => if el.any_spring() { return true }
      Region(r) =>
        for el in r.rows {
          if el.any_spring() {
            return true
          }
        }
      Slot(_) => ()
    }
  }
  false
}

///|
/// Focus listener.
pub fn Element::on_focus(self : Element, f : () -> Unit) -> Element {
  self.on_focus = Some(f)
  self.focusable = true
  self
}

///|
/// Blur listener.
pub fn Element::on_blur(self : Element, f : () -> Unit) -> Element {
  self.on_blur = Some(f)
  self
}

///|
/// Focus-within listener: `f(true)` when the keyboard focus comes into the part's
/// host subtree (a guest node in one of its slots, another component inside
/// it), `f(false)` when it leaves. Does not make the part focusable. The
/// host tells it from its focus-within pass (`ComponentSurface::focus_within`).
pub fn Element::on_focus_within(self : Element, f : (Bool) -> Unit) -> Element {
  self.on_focus_within = Some(f)
  self
}

///|
/// Runs node `id`'s `on_focus_within` listener with `inside`. Returns whether
/// one ran.
pub fn Element::deliver_focus_within_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  inside : Bool,
) -> Bool {
  match self.find(id) {
    Some(node) =>
      match node.on_focus_within {
        Some(f) => {
          graph.batch(() => graph.untrack(() => f(inside)))
          true
        }
        None => false
      }
    None => false
  }
}

///|
/// Key-down listener. Returns `true` when the key was handled.
pub fn Element::on_key_down(self : Element, f : (String) -> Bool) -> Element {
  self.on_key_down = Some(f)
  self.focusable = true
  self
}

///|
/// The user edited an input part's text: `f` gets the text it holds now.
pub fn Element::on_change_text(self : Element, f : (String) -> Unit) -> Element {
  self.on_change_text = Some(f)
  self
}

///|
/// Return in an input part: `f` gets its text.
pub fn Element::on_submit(self : Element, f : (String) -> Unit) -> Element {
  self.on_submit = Some(f)
  self
}

///|
/// An input part's placeholder follows `f`.
pub fn Element::placeholder(self : Element, f : () -> String) -> Element {
  self.bind(() => {
    let next = f()
    if next != self.placeholder {
      self.placeholder = next
      self.send(SetPlaceholder(id=self.id, text=next))
    }
  })
  self
}

///|
/// An editor option of an input part, set once (at mount, or now when it
/// is mounted).
pub fn Element::input_option(
  self : Element,
  option : @core.InputOption,
) -> Element {
  self.input_options.push(option)
  self.send(SetInputOption(id=self.id, option~))
  self
}

///|
/// An editor option of an input part that follows `f` (a secure field
/// while masked): sent at mount and each time it changes.
pub fn Element::input_option_with(
  self : Element,
  f : () -> @core.InputOption,
) -> Element {
  let at = Ref(-1)
  self.bind(() => {
    let next = f()
    if at.val < 0 {
      at.val = self.input_options.length()
      self.input_options.push(next)
      self.send(SetInputOption(id=self.id, option=next))
    } else if self.input_options[at.val] != next {
      self.input_options[at.val] = next
      self.send(SetInputOption(id=self.id, option=next))
    }
  })
  self
}

///|
/// An input part is a secure field (bullets, unread by screen readers)
/// while `f` holds.
pub fn Element::secure(self : Element, f : () -> Bool) -> Element {
  self.input_option_with(() => Secure(f()))
}

///|
/// An input part takes at most `f()` UTF-16 units (`< 0` unlimited).
pub fn Element::max_length(self : Element, f : () -> Int32) -> Element {
  self.input_option_with(() => MaxLength(f()))
}

///|
/// An input part's software keyboard (`@core.INPUT_KEYBOARD_*`; touch
/// platforms).
pub fn Element::keyboard_type(self : Element, f : () -> Int32) -> Element {
  self.input_option_with(() => KeyboardType(f()))
}

///|
/// What the system may fill into an input part (`@core.INPUT_FILL_*`: a
/// one-time code, an account).
pub fn Element::auto_fill(self : Element, kind : Int32) -> Element {
  self.input_option(AutoFill(kind))
}

///|
/// An input part's automatic capitals (`@core.INPUT_CAPS_*`).
pub fn Element::auto_capitalize(self : Element, kind : Int32) -> Element {
  self.input_option(AutoCapitalize(kind))
}

///|
/// The input part's selection moved (the user's caret or selection, or one
/// set): `f` gets `(start, end)` in UTF-16 units.
pub fn Element::on_selection_change(
  self : Element,
  f : (Int32, Int32) -> Unit,
) -> Element {
  self.on_selection_change = Some(f)
  self
}

///|
/// Selects `start..end` (UTF-16 units; equal: the caret there) in a mounted
/// input part (`ElementRef::set_selection`). A field that does not edit
/// takes it when it gets the focus.
pub fn Element::select_range(
  self : Element,
  start : Int32,
  end : Int32,
) -> Unit {
  if self.id > 0 {
    self.send(SetSelection(id=self.id, start~, end~))
  }
}

///|
/// Scrolls the scroll view around this node until it shows wholly.
pub fn Element::reveal(self : Element) -> Unit {
  if self.id > 0 {
    self.send(Reveal(id=self.id))
  }
}

///|
pub fn Element::child(self : Element, child : Element) -> Element {
  self.children.push(Node(child))
  self
}

///|
/// Where the app's content for slot `name` goes (`"children"` is the
/// default slot: what the guest inserts into the component).
pub fn Element::slot(self : Element, name : String) -> Element {
  self.children.push(Slot(name))
  self
}

///|
/// Adds a dynamic region (last child) and returns it for `Region::set`.
pub fn Element::region(self : Element) -> Region {
  let r = Region::new()
  self.children.push(Region(r))
  r
}

///|
/// Sets native widget kind (`@spec.NATIVE_WIDGET_*`) on this element.
pub fn Element::native_kind(self : Element, kind : Int32) -> Element {
  if self.id > 0 && self.sink is Some(_) {
    self.send(
      SetAnimProp(
        id=self.id,
        prop=@core.PROP_NATIVE_KIND,
        value=kind.to_double(),
      ),
    )
  } else {
    self.anim_ext().pending.set(@core.PROP_NATIVE_KIND, kind.to_double())
  }
  self
}

///|
/// Reactively binds `PROP_NATIVE_KIND` from `f` (e.g. `native` component prop).
pub fn Element::native_widget(self : Element, f : () -> Int32) -> Element {
  let prev : Ref[Int32] = Ref(0)
  self.bind(() => {
    let kind = f()
    if kind != prev.val || (kind != 0 && self.id <= 0) {
      prev.val = kind
      ignore(self.native_kind(kind))
    }
    self.writes += 1
  })
  self
}

///|
/// Child nodes (slots left out).
pub fn Element::parts(self : Element) -> Array[Element] {
  let out = []
  for c in self.children {
    match c {
      Node(el) => out.push(el)
      Region(r) => out.push_iter(r.rows.iter())
      Slot(_) => ()
    }
  }
  out
}
