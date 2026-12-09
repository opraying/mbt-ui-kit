///|
/// Unstyled `ColorField`: optional controlled `value`, `default_value` → `own`,
/// `disabled`. Canonical committed form is `#RRGGBB` (uppercase). Draft lives
/// on an instance signal while typing; Enter / blur commit; a full six-hex
/// draft commits as soon as it is complete.

///|
pub(all) struct ColorFieldProps {
  /// App-controlled color when set (`Some`). `None` ⇒ uncontrolled `own`.
  value : Prop[String?]
  /// Seed for `own` (read once, when the view runs).
  default_value : Prop[String]
  disabled : Prop[Bool]
}

///|
pub fn ColorFieldProps::default() -> ColorFieldProps {
  {
    value: Prop::value(None),
    default_value: Prop::value("#000000"),
    disabled: Prop::value(false),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum ColorFieldEvent {
  Change(String)
}

///|
pub fn ColorFieldEvent::name(self : ColorFieldEvent) -> String {
  match self {
    Change(_) => "change"
  }
}

///|
pub fn ColorFieldEvent::text(self : ColorFieldEvent) -> String {
  match self {
    Change(s) => s
  }
}

///|
pub(all) struct ColorField {
  mark : Unit
}

///|
pub fn ColorField::new() -> ColorField {
  { mark: (), }
}

///|
pub fn ColorField::component_spec() -> ComponentSpec {
  {
    name: "element::ColorField",
    js_name: "ColorField",
    props: [
      PropSpec::value("value", optional=true, ty=Text),
      PropSpec::value("default_value", optional=true, ty=Text),
      PropSpec::value("disabled", optional=true, ty=Bool),
    ],
    events: [EventSpec::new("change", payload=Text)],
  }
}

///|
fn color_hex_digit(c : Char) -> Char? {
  if c >= '0' && c <= '9' {
    Some(c)
  } else if c >= 'A' && c <= 'F' {
    Some(c)
  } else if c >= 'a' && c <= 'f' {
    (c.to_int() - ('a'.to_int() - 'A'.to_int())).to_char()
  } else {
    None
  }
}

///|
fn color_drop_last(text : String) -> String {
  if text.length() == 0 {
    return ""
  }
  let out = StringBuilder()
  let n = text.length() - 1
  let mut i = 0
  for c in text {
    if i < n {
      out.write_char(c)
    }
    i = i + 1
  }
  out.to_string()
}

///|
fn color_is_hex_key(key : String) -> Bool {
  if key.length() != 1 {
    return false
  }
  for c in key {
    return color_hex_digit(c) is Some(_)
  }
  false
}

///|
/// Parse `#RGB` / `#RRGGBB` / `RGB` / `RRGGBB` (any hex case) into canonical
/// `#RRGGBB`. `None` when empty or otherwise invalid.
pub fn ColorField::parse(text : String) -> String? {
  let chars : Array[Char] = []
  let mut i = 0
  for c in text {
    if i == 0 && c == '#' {
      ()
    } else {
      match color_hex_digit(c) {
        None => return None
        Some(h) => chars.push(h)
      }
    }
    i = i + 1
  }
  let n = chars.length()
  if n == 3 {
    let out = StringBuilder()
    out.write_char('#')
    for c in chars {
      out.write_char(c)
      out.write_char(c)
    }
    Some(out.to_string())
  } else if n == 6 {
    let out = StringBuilder()
    out.write_char('#')
    for c in chars {
      out.write_char(c)
    }
    Some(out.to_string())
  } else {
    None
  }
}

///|
/// Committed display value: canonical `#RRGGBB`, else `#000000`.
pub fn ColorField::canonical_or_black(text : String) -> String {
  match ColorField::parse(text) {
    Some(s) => s
    None => "#000000"
  }
}

///|
/// True when `text` is a complete six-hex draft (`RRGGBB` or `#RRGGBB`).
pub fn ColorField::is_full_rrggbb(text : String) -> Bool {
  let mut hex = 0
  let mut i = 0
  for c in text {
    if i == 0 && c == '#' {
      ()
    } else {
      match color_hex_digit(c) {
        None => return false
        Some(_) => hex = hex + 1
      }
    }
    i = i + 1
  }
  hex == 6
}

///|
/// `Ctl`: controlled prop, own value, and in-progress draft signal.
pub struct ColorFieldCtl {
  props : ColorFieldProps
  own : @reactive.Signal[String]
  draft : @reactive.Signal[String?]
}

///|
/// Committed shown color (tracked): controlled when set, else `own`.
pub fn ColorFieldCtl::committed(self : ColorFieldCtl) -> String {
  let raw = match self.props.value.get() {
    Some(s) => s
    None => self.own.get()
  }
  ColorField::canonical_or_black(raw)
}

///|
/// Text / accessibility value: draft when present, else committed.
pub fn ColorFieldCtl::shown(self : ColorFieldCtl) -> String {
  match self.draft.get() {
    Some(s) => s
    None => self.committed()
  }
}

///|
/// `None` when disabled; else `Change(canonical)` and `own.set` only when
/// uncontrolled.
pub fn ColorFieldCtl::request(
  self : ColorFieldCtl,
  next : String,
) -> ColorFieldEvent? {
  if self.props.disabled.peek() {
    return None
  }
  if self.props.value.peek() is None {
    ignore(self.own.set(next))
  }
  Some(Change(next))
}

///|
fn ColorField::emit_change(
  ctl : ColorFieldCtl,
  cx : Scope,
  next : String,
) -> Unit {
  match ctl.request(next) {
    Some(Change(s)) => cx.emit_event(EmittedEvent::change_string(s))
    None => ()
  }
}

///|
fn ColorField::clear_draft(ctl : ColorFieldCtl) -> Unit {
  ignore(ctl.draft.set(None))
}

///|
fn ColorField::commit_canonical(
  ctl : ColorFieldCtl,
  cx : Scope,
  canonical : String,
) -> Unit {
  ColorField::clear_draft(ctl)
  ColorField::emit_change(ctl, cx, canonical)
}

///|
/// Commit the draft on Enter / blur. Valid `#RGB` / `#RRGGBB` (and bare
/// 3/6 hex) emit canonical; invalid / empty reverts the draft.
fn ColorField::commit_draft(ctl : ColorFieldCtl, cx : Scope) -> Unit {
  match ctl.draft.peek() {
    None => ()
    Some(text) =>
      match ColorField::parse(text) {
        Some(canonical) => ColorField::commit_canonical(ctl, cx, canonical)
        None => ColorField::clear_draft(ctl)
      }
  }
}

///|
fn ColorField::edit_draft(
  ctl : ColorFieldCtl,
  cx : Scope,
  next : String,
) -> Bool {
  if next.length() == 0 {
    ColorField::clear_draft(ctl)
    return true
  }
  ignore(ctl.draft.set(Some(next)))
  if ColorField::is_full_rrggbb(next) {
    match ColorField::parse(next) {
      Some(canonical) => ColorField::commit_canonical(ctl, cx, canonical)
      None => ()
    }
  }
  true
}

///|
/// Runs once: seeds `own` from `default_value`, binds value / text / keys.
pub fn ColorField::view(props : ColorFieldProps, cx : Scope) -> Element {
  let seed = ColorField::canonical_or_black(props.default_value.peek())
  let ctl : ColorFieldCtl = {
    props,
    own: cx.graph.signal(seed),
    draft: cx.graph.signal(None),
  }
  let disabled = () => props.disabled.get()
  let shown = () => ctl.shown()
  Element::new(cx)
  .role(@core.AX_ROLE_TEXT)
  .disabled(disabled)
  .focusable(() => !disabled())
  .value(() => Some(String(shown())))
  .text(shown)
  .on_blur(() => ColorField::commit_draft(ctl, cx))
  .on_key_down(key => {
    if props.disabled.peek() {
      return false
    }
    if key == "Enter" {
      ColorField::commit_draft(ctl, cx)
      true
    } else if key == "Backspace" {
      match ctl.draft.peek() {
        None => false
        Some(s) => ColorField::edit_draft(ctl, cx, color_drop_last(s))
      }
    } else if key == "#" || color_is_hex_key(key) {
      let base = match ctl.draft.peek() {
        Some(s) => s
        None => ""
      }
      ColorField::edit_draft(ctl, cx, base + key)
    } else {
      false
    }
  })
}

///|
pub fn ColorField::register(reg : Registry) -> Result[Unit, String] {
  reg.register(ColorField::new())
}

///|
pub impl Component for ColorField with fn spec() -> ComponentSpec {
  ColorField::component_spec()
}

///|
pub impl Component for ColorField with fn view(props : Props, cx : Scope) -> Element {
  let default_value = match props.string_prop("default_value").peek() {
    Some(s) => s
    None => "#000000"
  }
  ColorField::view(
    {
      value: props.string_prop("value"),
      default_value: Prop::value(default_value),
      disabled: props.bool("disabled"),
    },
    cx,
  )
}
