///|
/// While a submenu is open the pointer crosses its neighbours on the way over;
/// only resting on one of them switches to it.
const SUBMENU_SWITCH_MS : Double = 180.0

///|
fn menu_entry_id(e : @behaviors.MenuEntry) -> String? {
  match e {
    Action(id~, disabled=false, ..) | Submenu(id~, disabled=false, ..) =>
      Some(id)
    _ => None
  }
}

///|
fn same_menu_entries(
  a : Array[@behaviors.MenuEntry],
  b : Array[@behaviors.MenuEntry],
) -> Bool {
  if a.length() != b.length() {
    return false
  }
  for i, x in a {
    let same = match (x, b[i]) {
      (Separator, Separator) => true
      (Heading(label~), Heading(label=l2)) => label == l2
      (
        Submenu(id~, label~, icon~, items~, disabled~),
        Submenu(id=i2, label=l2, icon=p2, items=n2, disabled=d2),
      ) =>
        id == i2 &&
        label == l2 &&
        icon == p2 &&
        disabled == d2 &&
        same_menu_entries(items, n2)
      (
        Action(id~, label~, detail~, shortcut~, icon~, checked~, disabled~, ..),
        Action(
          id=i2,
          label=l2,
          detail=t2,
          shortcut=s2,
          icon=p2,
          checked=c2,
          disabled=d2,
          ..
        ),
      ) =>
        id == i2 &&
        label == l2 &&
        detail == t2 &&
        shortcut == s2 &&
        icon == p2 &&
        checked == c2 &&
        disabled == d2
      _ => false
    }
    if !same {
      return false
    }
  }
  true
}

///|
/// The open menu of a menu bar or a context menu. `path` holds the lit row of each open level
/// (-1 = none yet): `[2, 0]` is the first row of the submenu of row 2, and
/// `[2, -1]` that submenu opened by the pointer, the keyboard still on row 2.
/// Rows count what can be chosen, without separators and disabled ones.
priv struct OpenMenu {
  design : @tw.DesignSystemSpec?
  palette : @skin.SemanticPalette
  items : Array[@behaviors.MenuEntry]
  prefix : String
  path : @Reactive.Signal[Array[Int32]]
  /// The row last under the pointer. A host reports `hover` again when a
  /// window opens there; that must not undo what a key did.
  under : Ref[String]
  typed : TypeSelect
  close : () -> Unit
  on_item : (String) -> Unit
  on_side : (Int32) -> Unit
}

///|
fn OpenMenu::set_path(
  self : OpenMenu,
  depth : Int32,
  tail : Array[Int32],
) -> Unit {
  let next = self.path.peek().iter().take(depth).collect()
  next.append(tail)
  if next != self.path.peek() {
    ignore(self.path.set(next))
  }
}

///|
/// The keyboard acts on the deepest level with a lit row, whichever panel the
/// host hands the key to. `typed`: the key is a letter to find a row with.
/// Returns whether the key was used.
fn OpenMenu::key(self : OpenMenu, key : String, typed~ : Bool) -> Bool {
  let path = self.path.peek()
  let mut entries = self.items
  let mut depth = 0
  while depth + 1 < path.length() && path[depth + 1] >= 0 {
    guard entries.filter(fn(e) { menu_entry_id(e) is Some(_) }).get(path[depth])
      is Some(Submenu(items~, ..)) else {
      break
    }
    entries = items
    depth += 1
  }
  let rows = entries.filter(fn(e) { menu_entry_id(e) is Some(_) })
  let at = path.get(depth).unwrap_or(-1)
  if typed {
    let found = self.typed.find(key, at, rows.length(), fn(i) {
      match rows[i] {
        Action(label~, ..) | Submenu(label~, ..) => label
        Separator | Heading(..) => ""
      }
    })
    if found is Some(next) {
      self.set_path(depth, [next])
    }
    return true
  }
  self.typed.reset()
  match (key, rows.get(at)) {
    ("ArrowRight" | "Enter" | " ", Some(Submenu(items~, ..))) => {
      let first = if items.any(fn(e) { menu_entry_id(e) is Some(_) }) {
        0
      } else {
        -1
      }
      self.set_path(depth, [at, first])
      true
    }
    ("ArrowRight", _) => {
      (self.on_side)(1)
      true
    }
    ("ArrowLeft", _) => {
      if depth == 0 {
        (self.on_side)(-1)
      } else {
        self.set_path(depth, [])
      }
      true
    }
    ("Enter" | " ", Some(Action(id~, ..))) => {
      (self.close)()
      (self.on_item)(id)
      true
    }
    _ =>
      match menu_step(key, at, rows.length()) {
        Some(next) => {
          self.set_path(depth, [next])
          true
        }
        None => false
      }
  }
}

///|
/// `testid` names the panel (`{prefix}-list` unless given).
fn[Msg, R] OpenMenu::render(
  self : OpenMenu,
  entries : Array[@behaviors.MenuEntry],
  depth : Int32,
  prefix : String,
  testid? : String,
  class~ : String = "",
) -> @Ui.ViewNode[Msg, R] {
  let part = fn(key : String, extra : String) {
    part_class(key, extra~, design=self.design)
  }
  let path = self.path.get()
  let ids = entries.filter_map(menu_entry_id)
  let lit = ids.get(path.get(depth).unwrap_or(-1)).unwrap_or("")
  let sub_open = path.length() > depth + 1
  // With a check mark in a level, all its labels line up behind the marks.
  let marks = entries.iter().any(fn(e) { e is Action(checked=true, ..) })
  // The same for icons.
  let icons = entries
    .iter()
    .any(fn(e) {
      match e {
        Action(icon~, ..) | Submenu(icon~, ..) => !icon.is_empty()
        Separator | Heading(..) => false
      }
    })
  let lead = fn(
    label : String,
    detail : String,
    icon : String,
    checked : Bool,
  ) -> @Ui.ViewNode[Msg, R] {
    let kids : Array[@Ui.ViewNode[Msg, R]] = []
    if marks {
      kids.push(
        comp_row(
          class="w-3 h-3 shrink-0 items-center justify-center",
          children=if checked {
            [glyph_view(Check, color=self.palette.label, size=12, stroke=2.5)]
          } else {
            []
          },
        ),
      )
    }
    if icons {
      kids.push(
        comp_row(
          class="w-3.5 h-3.5 shrink-0 items-center justify-center",
          children=match item_icon(icon) {
            Some(node) => [node]
            None => []
          },
        ),
      )
    }
    let title = slot_el(
        "ui:label",
        "menu-item-label",
        part("menu.itemLabel", ""),
      )
      .prop_str("text", label)
      .text_child(label)
    kids.push(
      if detail.is_empty() {
        title
      } else {
        comp_col(class="gap-0.5", children=[
          title,
          slot_el(
            "ui:label", "menu-item-subtitle", "text-[11px] text-muted-foreground",
          )
          .prop_str("text", detail)
          .text_child(detail),
        ])
      },
    )
    comp_row(class="items-center gap-2", children=kids)
  }
  let row_button = fn(
    id : String,
    enabled : Bool,
    tall : Bool,
    tail : Array[Int32],
  ) -> @Ui.ViewBuilder[Msg, R] {
    let mut btn : @Ui.ViewBuilder[Msg, R] = slot_el(
      "ui:row_button",
      "menu-item",
      part(
        "menu.item",
        "px-2.5" +
        (if tall { " h-auto py-1.5" } else { "" }) +
        menu_row_class(id == lit, lit != ""),
      ),
      role="menuitem",
      disabled=!enabled,
      testid="\{prefix}-\{id}",
      key=id,
    )
    if id == lit {
      btn = btn.attr("data-highlighted", "true")
    }
    if !enabled {
      return btn
    }
    let at = ids.search(id).unwrap_or(-1)
    btn
    .prop_bool("hover_enabled", true)
    .prop_num(
      "hover_delay",
      if sub_open && id != lit {
        SUBMENU_SWITCH_MS
      } else {
        0.0
      },
    )
    .on_ex("hover", fn(ev) {
      let here = "\{prefix}-\{id}"
      if ev.checked() {
        if self.under.val != here {
          self.under.val = here
          self.set_path(depth, [at, ..tail])
        }
      } else {
        let cur = self.path.peek()
        if cur.get(depth) == Some(at) {
          self.under.val = ""
          if cur.length() == depth + 1 {
            self.set_path(depth, [-1])
          }
        }
      }
      None
    })
  }
  let rows : Array[@Ui.ViewNode[Msg, R]] = []
  for entry in entries {
    match entry {
      Heading(label~) => rows.push(list_heading(label, design?=self.design))
      Separator =>
        rows.push(
          slot_el(
            "ui:vstack",
            "separator-root",
            "w-full h-px bg-border my-0.5 shrink-0",
            role="separator",
          ).to_node(),
        )
      Action(id~, label~, detail~, shortcut~, icon~, checked~, disabled~, ..) => {
        let mut btn = row_button(id, !disabled, !detail.is_empty(), [])
        if checked {
          btn = btn.attr("aria-checked", "true")
        }
        if !disabled {
          btn = btn.on_ex("click", fn(_) {
            (self.close)()
            (self.on_item)(id)
            None
          })
        }
        let row_children = [lead(label, detail, icon, checked)]
        if !shortcut.is_empty() {
          row_children.push(
            text_el(
              @behaviors.display_shortcut(shortcut),
              class=part("menu.itemShortcut", ""),
            ),
          )
        }
        rows.push(btn.children(row_children))
      }
      Submenu(id~, label~, icon~, items~, disabled~) => {
        let at = ids.search(id).unwrap_or(-1)
        let is_open = sub_open && id == lit
        let trigger = row_button(id, !disabled, false, [-1])
          .attr("aria-haspopup", "menu")
          .attr("aria-expanded", if is_open { "true" } else { "false" })
          .on_ex("click", fn(_) {
            if !disabled &&
              !(self.path.peek().length() > depth + 1 &&
              self.path.peek()[depth] == at) {
              self.set_path(depth, [at, -1])
            }
            None
          })
          .children([
            lead(label, "", icon, false),
            glyph_view(ChevronRight, color=self.palette.muted, size=12),
          ])
        let kids = [trigger]
        if is_open {
          let sub = "\{prefix}-\{id}"
          kids.push(
            overlay_popover(
              self.render(items, depth + 1, sub),
              sub + "-overlay",
              fn() {
                let cur = self.path.peek()
                if cur.length() > depth + 1 && cur[depth] == at {
                  self.set_path(depth, [at])
                }
              },
              placement=Right,
            ),
          )
        }
        rows.push(comp_col(class="w-full", children=kids))
      }
    }
  }
  slot_el(
    "ui:vstack",
    "menu-panel",
    part("menu.panel", ("min-w-44 " + class).trim().to_owned()),
    role="menu",
    state="open",
    testid=testid.unwrap_or(prefix + "-list"),
  )
  .prop_bool("type_select", true)
  .on_ex("keydown", fn(ev) {
    if self.key(ev.key(), typed=TypeSelect::takes(ev)) {
      ev.mark_default_prevented()
      ev.stop_propagation()
    }
    None
  })
  .children(rows)
}
