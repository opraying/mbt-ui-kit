///|
/// Cross-watch compact components shared by watchOS and Wear OS (`opraying/ui-kit/UiKitWatch`).

///|
/// Whether this platform module applies to the running platform (watch form factors).
/// Every function here can be imported and called on every platform; off
/// this platform its native controls render nothing (an empty node).
pub fn is_available() -> Bool {
  @UiPlatform.idiom() == Watch
}

///|
pub fn is_watch_form_factor(
  platform_id : String,
  form_factor_wire : String,
) -> Bool {
  platform_id == "watchos" || form_factor_wire == "watch"
}

///|
fn[Msg, R] watch_vstack(
  spacing : Double,
  class : String,
  key : String?,
  testid : String?,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make("ui:vstack")
    .prop_num("spacing", spacing)
    .prop_str("align", "center")
    .prop_str("class", class)
  match key {
    Some(k) if !k.is_empty() => b = b.key(k)
    _ => ()
  }
  match testid {
    Some(t) if !t.is_empty() =>
      b = b.attr("data-testid", t).prop_str("testid", t)
    _ => ()
  }
  b.children(children)
}

///|
fn[Msg, R] watch_label(text : String, class : String) -> @Ui.ViewNode[Msg, R] {
  @Ui.ViewBuilder::make("ui:label")
    .prop_str("text", text)
    .prop_str("class", class)
    .text_child(text)
}

///|
/// Compact circular-safe vertical watch stack.
pub fn[Msg, R] watch_face_stack(
  title : String,
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let body : Array[@Ui.ViewNode[Msg, R]] = [
    watch_label(title, "text-xs font-bold text-accent"),
  ]
  for c in children {
    body.push(c)
  }
  watch_vstack(
    6.0,
    "w-full p-2.5 rounded-[16px] bg-surface border border-line gap-1.5 items-center",
    key,
    testid,
    body,
  )
}

///|
/// Cross-watch rotary / Digital Crown value focus box.
pub fn[Msg, R] rotary_crown_picker(
  label : String,
  value_text : String,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  watch_vstack(
    2.0,
    "w-full px-3 py-2 rounded-[14px] bg-elevated border border-accent items-center gap-0.5",
    key,
    testid,
    [
      watch_label(label, "text-xs text-muted"),
      watch_label(value_text, "text-base font-mono font-bold text-accent"),
    ],
  )
}

///|
/// watchOS-compatible alias of `rotary_crown_picker`.
pub fn[Msg, R] digital_crown_picker(
  label : String,
  value_text : String,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  rotary_crown_picker(label, value_text, key?, testid?)
}
