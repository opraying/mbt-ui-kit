///|
/// What the guest adapter and the declaration generator know of a
/// component besides its props and events (`ComponentSpec`): its root's
/// accessibility role, the state variants its parts take, whether its root
/// is a stop of the keyboard focus, and the generic events the host
/// delivers to its root through the guest's own event path (not the
/// component's `EventSpec`). Kept beside the spec so `macros`'
/// `ComponentSpec` literals stay valid.
pub(all) struct ComponentMeta {
  /// `@core.AX_ROLE_*` of the root (0: none / the platform's).
  role : Int32
  /// State variants the component's parts take (`checked`, `disabled`, …).
  states : Array[String]
  /// The root takes the keyboard focus (focus / blur / key-down reach it).
  focusable : Bool
  /// Optional native OS widget kind (`@spec.NATIVE_WIDGET_*`, 0 if none).
  native_widget : Int32
}

///|
/// Generic root event, by event name (`hover_in` → `onHoverIn`), and its
/// handler argument type. The host delivers these on any node through the
/// guest's event pump (`consumePendingUiEvents`), not `__holtComponentEvent`.
#derive(Eq, Debug)
pub(all) struct HostEvent {
  name : String
  payload : ValueType
  /// Handler argument name in the declarations (`key` for key-down).
  arg : String
}

///|
/// The generic root events the host delivers for a component with `meta`:
/// hover on every root (pointer `mouseEnter` / `mouseLeave`); focus, blur
/// and key-down on a focusable root (the host's `FocusTree` stop; a key
/// the component handles itself does not reach the app). Press-in / out
/// are left out: a press on a component goes to the component.
pub fn ComponentMeta::host_events(self : ComponentMeta) -> Array[HostEvent] {
  let out : Array[HostEvent] = [
    { name: "hover_in", payload: Void, arg: "", },
    { name: "hover_out", payload: Void, arg: "", },
  ]
  if self.focusable {
    out.push({ name: "focus", payload: Void, arg: "", })
    out.push({ name: "blur", payload: Void, arg: "", })
    out.push({ name: "key_down", payload: Text, arg: "key", })
  }
  out
}

///|
/// Screen-reader role name of `@core.AX_ROLE_*` (ARIA spelling).
pub fn ax_role_name(role : Int32) -> String {
  match role {
    1 => "button"
    2 => "link"
    4 => "img"
    8 => "slider"
    12 => "checkbox"
    17 => "progressbar"
    18 => "radio"
    21 => "spinbutton"
    22 => "switch"
    23 => "tab"
    24 => "tablist"
    36 => "group"
    37 => "region"
    3 => "search"
    7 => "text"
    13 => "combobox"
    14 => "menu"
    16 => "menuitem"
    34 => "listbox"
    35 => "option"
    41 => "menuitemcheckbox"
    43 => "separator"
    44 => "dialog"
    45 => "alertdialog"
    46 => "tooltip"
    _ => ""
  }
}

///|
fn meta(
  role : Int32,
  states : Array[String],
  focusable~ : Bool,
  native_widget~ : Int32 = 0,
) -> ComponentMeta {
  { role, states, focusable, native_widget, }
}

///|
/// Metadata of the components `ComponentSurface::with_controls` registers,
/// by JS name. Unknown names (a macro sample) get no role, no states and a
/// root that is not a focus stop. `meta_matches_mounted_roots` checks the
/// roles and focus stops against the mounted views.
pub fn component_meta(js_name : String) -> ComponentMeta {
  let interactive = ["disabled", "focus", "hover", "active"]
  match js_name {
    "Button" =>
      meta(
        @core.AX_ROLE_BUTTON,
        [..interactive, "selected"],
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_BUTTON,
      )
    "Checkbox" =>
      meta(
        @core.AX_ROLE_CHECKBOX,
        [..interactive, "checked", "indeterminate"],
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_CHECK,
      )
    "Switch" =>
      meta(
        @core.AX_ROLE_SWITCH,
        [..interactive, "checked"],
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_SWITCH,
      )
    "Radio" =>
      meta(
        @core.AX_ROLE_RADIO,
        [..interactive, "checked", "selected"],
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_RADIO,
      )
    // Their items are the stops of the focus (roving), not the group.
    "RadioGroup" =>
      meta(@core.AX_ROLE_RADIOGROUP, ["disabled"], focusable=false)
    "ToggleGroup" => meta(@core.AX_ROLE_TOOLBAR, ["disabled"], focusable=false)
    "Slider" =>
      meta(
        @core.AX_ROLE_ADJUSTABLE,
        interactive,
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_SLIDER,
      )
    "Stepper" =>
      meta(
        @core.AX_ROLE_ADJUSTABLE,
        interactive,
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_STEPPER,
      )
    "ColorWell" =>
      meta(
        @core.AX_ROLE_BUTTON,
        interactive,
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_COLOR,
      )
    "Progress" =>
      meta(
        @core.AX_ROLE_PROGRESSBAR,
        [],
        focusable=false,
        native_widget=@spec.NATIVE_WIDGET_PROGRESS,
      )
    "TextField" =>
      meta(
        @core.AX_ROLE_TEXT,
        interactive,
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_FIELD,
      )
    "SecureField" =>
      meta(
        @core.AX_ROLE_TEXT,
        interactive,
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_SECURE,
      )
    "TextArea" =>
      meta(
        @core.AX_ROLE_TEXT,
        interactive,
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_TEXTAREA,
      )
    "SearchField" =>
      meta(
        @core.AX_ROLE_SEARCH,
        interactive,
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_SEARCH,
      )
    "Popover" =>
      meta(
        @core.AX_ROLE_NONE,
        ["disabled", "expanded"],
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_POPOVER,
      )
    "Tooltip" => meta(@core.AX_ROLE_NONE, [], focusable=false)
    "Toast" =>
      meta(
        @core.AX_ROLE_ALERT,
        ["disabled", "focus", "hover", "press"],
        focusable=true,
      )
    "ToastStack" => meta(@core.AX_ROLE_NONE, [], focusable=false)
    "Sheet" => meta(@core.AX_ROLE_NONE, [], focusable=false)
    "Select" =>
      meta(
        @core.AX_ROLE_COMBOBOX,
        [..interactive, "expanded"],
        focusable=true,
        native_widget=@spec.NATIVE_WIDGET_POPUP,
      )
    "Menu" =>
      meta(@core.AX_ROLE_BUTTON, [..interactive, "expanded"], focusable=true)
    "ContextMenu" =>
      meta(@core.AX_ROLE_GROUP, ["disabled", "expanded"], focusable=true)
    "Submenu" =>
      meta(
        @core.AX_ROLE_MENUITEM,
        ["disabled", "expanded", "focus", "hover"],
        focusable=true,
      )
    "MenuItem" =>
      meta(
        @core.AX_ROLE_MENUITEM,
        ["disabled", "checked", "focus", "hover"],
        focusable=false,
      )
    "Dialog" | "AlertDialog" =>
      meta(
        @core.AX_ROLE_NONE,
        [],
        focusable=false,
        native_widget=@spec.NATIVE_WIDGET_DIALOG,
      )
    "Separator" => meta(@core.AX_ROLE_SEPARATOR, [], focusable=false)
    "Toggle" =>
      meta(@core.AX_ROLE_BUTTON, [..interactive, "checked"], focusable=true)
    "Link" =>
      meta(@core.AX_ROLE_LINK, [..interactive, "selected"], focusable=true)
    "Avatar" => meta(@core.AX_ROLE_IMAGE, [], focusable=false)
    "Collapsible" | "AccordionItem" =>
      meta(@core.AX_ROLE_NONE, ["disabled", "expanded"], focusable=false)
    "Accordion" => meta(@core.AX_ROLE_GROUP, ["disabled"], focusable=false)
    "AccordionHeader" =>
      meta(@core.AX_ROLE_HEADER, ["disabled", "expanded"], focusable=false)
    "AccordionTrigger" =>
      meta(@core.AX_ROLE_BUTTON, [..interactive, "expanded"], focusable=true)
    "AccordionPanel" =>
      meta(@core.AX_ROLE_REGION, ["expanded"], focusable=false)
    // The tabs are the stops of the focus (roving), not the list.
    "Tabs" => meta(@core.AX_ROLE_TABLIST, ["disabled"], focusable=false)
    "Tab" =>
      meta(
        @core.AX_ROLE_TAB,
        ["disabled", "selected", "hover", "focus"],
        focusable=true,
      )
    // Its text field part is the stop of the focus.
    "NumberInput" =>
      meta(@core.AX_ROLE_SPINBUTTON, interactive, focusable=false)
    // Its text field part is the stop of the focus and the screen readers'.
    "OtpInput" =>
      meta(@core.AX_ROLE_NONE, ["disabled", "focus"], focusable=false)
    "Calendar" =>
      meta(@core.AX_ROLE_NONE, ["disabled", "selected"], focusable=false)
    // `expanded`: on a touch device the trigger opens it on a press.
    "HoverCard" => meta(@core.AX_ROLE_NONE, ["expanded"], focusable=false)
    // The trigger part is the combobox and the stop of the focus.
    "DatePicker" =>
      meta(
        @core.AX_ROLE_NONE,
        [],
        focusable=false,
        native_widget=@spec.NATIVE_WIDGET_DATE,
      )
    "TimeField" => meta(@core.AX_ROLE_TEXT, interactive, focusable=true)
    // `selected`: the current page; `focus`: the item with the keyboard.
    "Pagination" =>
      meta(
        @core.AX_ROLE_NAVIGATION,
        ["disabled", "selected", "focus"],
        focusable=false,
      )
    // `selected`: the pagination dot of the slide shown.
    "Carousel" =>
      meta(@core.AX_ROLE_REGION, [..interactive, "selected"], focusable=true)
    "Table" => meta(@core.AX_ROLE_TABLE, [], focusable=false)
    "TableHeader" | "TableBody" | "TableFooter" =>
      meta(@core.AX_ROLE_ROW_GROUP, [], focusable=false)
    "TableRow" => meta(@core.AX_ROLE_ROW, [], focusable=false)
    "TableHead" => meta(@core.AX_ROLE_COLUMN_HEADER, [], focusable=false)
    "TableCell" => meta(@core.AX_ROLE_CELL, [], focusable=false)
    "TableCaption" => meta(@core.AX_ROLE_NONE, [], focusable=false)
    // The input part is the combobox and the stop of the focus.
    "Combobox" => meta(@core.AX_ROLE_NONE, [], focusable=false)
    "Tree" => meta(@core.AX_ROLE_TREE, interactive, focusable=true)
    "Toolbar" => meta(@core.AX_ROLE_TOOLBAR, ["disabled"], focusable=false)
    "ToolbarGroup" => meta(@core.AX_ROLE_GROUP, ["disabled"], focusable=false)
    "Resizable" | "AvatarGroup" =>
      meta(@core.AX_ROLE_GROUP, ["disabled"], focusable=false)
    "ColorField" => meta(@core.AX_ROLE_TEXT, interactive, focusable=true)
    "Scrollbar" => meta(@core.AX_ROLE_SCROLLBAR, [], focusable=false)
    // The search field part is the stop of the focus (the root without
    // one, `searchable={false}`); the list part is the listbox.
    "Command" => meta(@core.AX_ROLE_NONE, [], focusable=false)
    "Glass" =>
      meta(
        @core.AX_ROLE_NONE,
        [],
        focusable=false,
        native_widget=@spec.NATIVE_WIDGET_GLASS,
      )
    _ => meta(@core.AX_ROLE_NONE, [], focusable=false)
  }
}

///|
/// Resolve a `@spec.NATIVE_WIDGET_*` constant from a registered component JS name
/// or lowercase wire alias (`"glass"`, `"button"`, `"switch"`, …).
pub fn native_widget_kind_by_name(name : String) -> Int32 {
  let by_comp = component_meta(name).native_widget
  if by_comp > 0 {
    return by_comp
  }
  match name.trim().to_owned().to_lower() {
    "switch" => @spec.NATIVE_WIDGET_SWITCH
    "button" => @spec.NATIVE_WIDGET_BUTTON
    "slider" => @spec.NATIVE_WIDGET_SLIDER
    "check" | "checkbox" => @spec.NATIVE_WIDGET_CHECK
    "field" | "textfield" => @spec.NATIVE_WIDGET_FIELD
    "popup" | "select" => @spec.NATIVE_WIDGET_POPUP
    "radio" => @spec.NATIVE_WIDGET_RADIO
    "search" | "searchfield" => @spec.NATIVE_WIDGET_SEARCH
    "secure" | "securefield" => @spec.NATIVE_WIDGET_SECURE
    "textarea" => @spec.NATIVE_WIDGET_TEXTAREA
    "segmented" => @spec.NATIVE_WIDGET_SEGMENTED
    "stepper" => @spec.NATIVE_WIDGET_STEPPER
    "progress" => @spec.NATIVE_WIDGET_PROGRESS
    "date" | "datepicker" => @spec.NATIVE_WIDGET_DATE
    "color" | "colorwell" => @spec.NATIVE_WIDGET_COLOR
    "glass" => @spec.NATIVE_WIDGET_GLASS
    "popover" => @spec.NATIVE_WIDGET_POPOVER
    "dialog" | "alertdialog" => @spec.NATIVE_WIDGET_DIALOG
    "sidebar" => @spec.NATIVE_WIDGET_SIDEBAR
    "trailing" => @spec.NATIVE_WIDGET_TRAILING
    "settings" => @spec.NATIVE_WIDGET_SETTINGS
    _ => 0
  }
}

///|
/// `spec.to_json()` plus the metadata the guest adapter reads: `role`,
/// `states`, `focusable`, `hostEvents`, and optional `nativeWidget`.
pub fn ComponentSpec::to_json_with_meta(self : ComponentSpec) -> Json {
  let m = component_meta(self.js_name)
  let base = self.to_json()
  guard base is Object(obj) else { return base }
  let out : Map[String, Json] = Map([])
  for k, v in obj {
    out[k] = v
  }
  out["role"] = Json::string(ax_role_name(m.role))
  out["states"] = Json::array(m.states.map(s => Json::string(s)))
  out["focusable"] = Json::boolean(m.focusable)
  if m.native_widget > 0 {
    out["nativeWidget"] = Json::number(m.native_widget.to_double())
  }
  out["hostEvents"] = Json::array(
    m.host_events().map(e => Json::string(e.name)),
  )
  out["methods"] = component_methods_json(self.js_name)
  Json::object(out)
}
