///|
/// What screen readers get of a part beyond its role, label, states
/// value. The element keeps the current
/// values and tells the host through the same accessibility note as its
/// states; the host publishes them with the node's accessibility state.
/// An action the screen reader performs on a part comes back through
/// `ComponentSurface::accessibility_action`; an accessibility focus request
/// is `TreeOp::AccessibilityFocus`.

///|
/// A named accessibility action of a part. `"increment"` / `"decrement"`
/// answer the screen reader's adjust gestures (VoiceOver's up / down
/// swipe on a slider); any other name is a custom action listed as `label`.
pub struct AxAction {
  name : String
  label : String
  priv run : () -> Unit
}

///|
/// The extra accessibility attributes of one element (made on first use).
struct AxExtra {
  mut hidden : Bool
  mut value_text : String?
  mut level : Int32
  /// Its content is loading or changing (`accessibility_busy`).
  mut busy : Bool
  actions : Array[AxAction]
  /// Asked for the accessibility focus before it was mounted.
  mut wants_focus : Bool
}

///|
fn Element::ax_extra_mut(self : Element) -> AxExtra {
  match self.ax_extra {
    Some(x) => x
    None => {
      let x : AxExtra = {
        hidden: false,
        value_text: None,
        level: -1,
        busy: false,
        actions: [],
        wants_focus: false,
      }
      self.ax_extra = Some(x)
      x
    }
  }
}

///|
/// Screen readers skip this node and everything below it while `f` holds: a decorative part
/// parts a sibling already reads out.
pub fn Element::accessibility_hidden(self : Element, f : () -> Bool) -> Element {
  let x = self.ax_extra_mut()
  self.bind(() => {
    let next = f()
    if next != x.hidden {
      x.hidden = next
      self.note_ax()
    }
    self.writes += 1
  })
  self
}

///|
/// The text screen readers read as the value: `"50%"`, `"3 of 10"`. Empty reads the
/// number of `value` / `range` as it is.
pub fn Element::accessibility_value_text(
  self : Element,
  f : () -> String,
) -> Element {
  let x = self.ax_extra_mut()
  self.bind(() => {
    let s = f()
    let next = if s.length() == 0 { None } else { Some(s) }
    if next != x.value_text {
      x.value_text = next
      self.note_ax()
    }
    self.writes += 1
  })
  self
}

///|
/// The level screen readers report: a
/// tree row's depth from 1, a heading's rank. `0` or less clears it.
pub fn Element::accessibility_level(self : Element, f : () -> Int32) -> Element {
  let x = self.ax_extra_mut()
  self.bind(() => {
    let n = f()
    let next = if n > 0 { n } else { -1 }
    if next != x.level {
      x.level = next
      self.note_ax()
    }
    self.writes += 1
  })
  self
}

///|
/// Screen readers hear that the node's content is loading or changing
/// while `f` holds: a list whose results are still coming.
pub fn Element::accessibility_busy(self : Element, f : () -> Bool) -> Element {
  let x = self.ax_extra_mut()
  self.bind(() => {
    let next = f()
    if next != x.busy {
      x.busy = next
      self.note_ax()
    }
    self.writes += 1
  })
  self
}

///|
/// An accessibility action `name` on this node: when the screen
/// reader performs it, `f` runs untracked (not while disabled). Use
/// `"increment"` / `"decrement"` for adjustable parts; `label` names a
/// custom action in the screen reader's actions menu.
pub fn Element::accessibility_action(
  self : Element,
  name : String,
  f : () -> Unit,
  label~ : String = "",
) -> Element {
  let x = self.ax_extra_mut()
  let label = if label.length() == 0 { name } else { label }
  x.actions.push({ name, label, run: f, })
  self.note_ax()
  self
}

///|
/// Moves the screen reader's cursor to this node; the keyboard focus stays where it is. Sent
/// at mount when asked before.
pub fn Element::accessibility_focus(self : Element) -> Unit {
  if self.sink is Some(_) && self.id > 0 {
    self.send(AccessibilityFocus(id=self.id))
  } else {
    self.ax_extra_mut().wants_focus = true
  }
}

///|
/// Moves the screen reader's cursor to this node each time `f` turns true
/// (a listbox's highlighted row as the keys move it).
pub fn Element::accessibility_focus_when(
  self : Element,
  f : () -> Bool,
) -> Element {
  let was = Ref(false)
  self.bind(() => {
    let on = f()
    if on && !was.val {
      match self.graph {
        Some(g) => g.untrack(() => self.accessibility_focus())
        None => self.accessibility_focus()
      }
    }
    was.val = on
    self.writes += 1
  })
  self
}

///|
/// Screen readers skip this node and its subtree (`accessibility_hidden`).
pub fn Element::ax_hidden(self : Element) -> Bool {
  match self.ax_extra {
    Some(x) => x.hidden
    None => false
  }
}

///|
/// The value text screen readers read (`accessibility_value_text`).
pub fn Element::ax_value_text(self : Element) -> String? {
  match self.ax_extra {
    Some(x) => x.value_text
    None => None
  }
}

///|
/// Whether screen readers hear the node busy (`accessibility_busy`).
pub fn Element::ax_busy(self : Element) -> Bool {
  match self.ax_extra {
    Some(x) => x.busy
    None => false
  }
}

///|
/// The reported level, `-1` when none (`accessibility_level`).
pub fn Element::ax_level(self : Element) -> Int32 {
  match self.ax_extra {
    Some(x) => x.level
    None => -1
  }
}

///|
/// The accessibility actions, oldest first (`accessibility_action`).
pub fn Element::ax_actions(self : Element) -> Array[AxAction] {
  match self.ax_extra {
    Some(x) => x.actions
    None => []
  }
}

///|
/// Whether any extra accessibility attribute was set on this node.
pub fn Element::has_ax_extra(self : Element) -> Bool {
  self.ax_extra is Some(_)
}

///|
/// Mount-time half of the extras: a pending accessibility focus request.
fn Element::mount_ax_extra(self : Element) -> Unit {
  match self.ax_extra {
    Some(x) if x.wants_focus => {
      x.wants_focus = false
      self.send(AccessibilityFocus(id=self.id))
    }
    _ => ()
  }
}

///|
/// The screen reader performed action `name` on host node `id` (this node
/// or a part): the nearest node on the way up with that action runs it.
/// Returns whether one ran.
pub fn Element::deliver_ax_action_at(
  self : Element,
  graph : @reactive.Graph,
  id : Int32,
  name : String,
) -> Bool {
  let path = []
  if !self.path_to(id, path) {
    return false
  }
  for i = path.length() - 1; i >= 0; i = i - 1 {
    for a in path[i].ax_actions() {
      if a.name == name {
        if path[i].disabled {
          return false
        }
        let run = a.run
        graph.batch(() => graph.untrack(run))
        return true
      }
    }
  }
  false
}

///|
/// Deliver accessibility action `name` on host node `id`; the events the
/// component emitted meanwhile.
fn Instance::ax_action_at(
  self : Instance,
  id : Int32,
  name : String,
) -> (Bool, Array[EmittedEvent]) {
  if !self.owner.is_live() {
    return (false, [])
  }
  let before = self.scope.events().length()
  if !self.element.deliver_ax_action_at(self.graph, id, name) {
    return (false, [])
  }
  (true, self.scope.events()[before:].to_owned())
}

///|
/// The screen reader performed action `name` (`"increment"`, `"decrement"`,
/// a custom name) on host node `id` (a component root or part). Returns
/// whether a part took it and the events its component emitted.
pub fn ComponentSurface::accessibility_action(
  self : ComponentSurface,
  id : Int32,
  name : String,
) -> (Bool, Array[EmittedEvent]) {
  match self.owner_of(id) {
    None => (false, [])
    Some(root) =>
      match self.nodes.get(root) {
        None => (false, [])
        Some(inst) => inst.ax_action_at(id, name)
      }
  }
}
