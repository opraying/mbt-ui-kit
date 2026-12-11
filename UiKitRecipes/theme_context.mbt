///|
/// Ambient theme context & semantic palette resolver (`native+js`).
/// Shared single source of truth for `@UiKitRecipes`, `@UiKit`, `@UiKitReactive`,
/// and `holt/core/style/theme`.

///|
#derive(Eq, Debug)
pub(all) struct SemanticPalette {
  canvas : UInt32
  surface : UInt32
  panel : UInt32
  raised : UInt32
  label : UInt32
  muted : UInt32
  accent : UInt32
  inactive_accent : UInt32
  on_accent : UInt32
  border : UInt32
  danger : UInt32
  success : UInt32
}

///|
let active_design_system_sig : @Reactive.Signal[@tw.DesignSystemSpec] = @Reactive.Signal::new(
  kit_design_system(KitPreset::Default),
)

///|
let active_dark_sig : @Reactive.Signal[Bool] = @Reactive.Signal::new(false)

///|
let active_window_active_sig : @Reactive.Signal[Bool] = @Reactive.Signal::new(
  true,
)

///|
/// Subscribe to the currently active `DesignSystemSpec`.
pub fn active_design_system() -> @tw.DesignSystemSpec {
  active_design_system_sig.get()
}

///|
/// Read the currently active `DesignSystemSpec` without tracking reactive dependencies.
pub fn active_design_system_peek() -> @tw.DesignSystemSpec {
  active_design_system_sig.peek()
}

///|
/// Update the active `DesignSystemSpec`.
pub fn set_active_design_system(spec : @tw.DesignSystemSpec) -> Unit {
  ignore(active_design_system_sig.set(spec))
}

///|
/// Subscribe to dark appearance mode.
pub fn active_dark() -> Bool {
  active_dark_sig.get()
}

///|
/// Read dark appearance mode without tracking reactive dependencies.
pub fn active_dark_peek() -> Bool {
  active_dark_sig.peek()
}

///|
/// Update dark appearance mode.
pub fn set_active_dark(dark : Bool) -> Unit {
  ignore(active_dark_sig.set(dark))
}

///|
/// Subscribe to window active state.
pub fn active_window_active() -> Bool {
  active_window_active_sig.get()
}

///|
/// Read window active state without tracking reactive dependencies.
pub fn active_window_active_peek() -> Bool {
  active_window_active_sig.peek()
}

///|
/// Update window active state.
pub fn set_active_window_active(active : Bool) -> Unit {
  ignore(active_window_active_sig.set(active))
}

///|
/// Reset ambient theme state to defaults (`light`, `window_active=true`, `Default` preset).
pub fn reset_active_theme() -> Unit {
  @Reactive.batch(fn() {
    ignore(active_dark_sig.set(false))
    ignore(active_window_active_sig.set(true))
    ignore(active_design_system_sig.set(kit_design_system(KitPreset::Default)))
  })
}

///|
/// Resolve a part class string from `design` (or `active_design_system()` when `None`),
/// conflict-merging any optional `extra` overrides via `part_class`.
pub fn active_part_class(
  part : String,
  extra~ : String = "",
  design~ : @tw.DesignSystemSpec? = None,
) -> String {
  let spec = match design {
    Some(s) => s
    None => active_design_system()
  }
  part_class(spec, part, extra~)
}

///|
fn rgba_to_rgb24(rgba : UInt32) -> UInt32 {
  (rgba >> 8) & 0xFFFFFFU
}

///|
let semantic_palette_cache : Ref[(String, Bool, SemanticPalette)?] = Ref(None)

///|
/// Resolve a `SemanticPalette` (RGB24) for `spec` and `dark`.
pub fn resolve_semantic_palette_for_spec(
  spec : @tw.DesignSystemSpec,
  dark : Bool,
) -> SemanticPalette {
  match semantic_palette_cache.val {
    Some((cached_name, cached_dark, pal)) if cached_name == spec.name &&
      cached_dark == dark => return pal
    _ => ()
  }
  let lower = spec.name.trim().to_owned().to_lower()
  let family : @tw.SemanticFamily = if lower.contains("shadcn") ||
    lower.contains("neutral") {
    @tw.SemanticFamily::Neutral
  } else if lower.contains("8bit") ||
    lower.contains("tokyo90s") ||
    lower.contains("synth") {
    @tw.SemanticFamily::Synth
  } else if lower.contains("terminal") {
    @tw.SemanticFamily::Terminal
  } else {
    @tw.SemanticFamily::Apple
  }
  let p = @tw.semantic_family_palette(family, dark~)
  let out = {
    canvas: rgba_to_rgb24(p.canvas),
    surface: rgba_to_rgb24(p.surface),
    panel: rgba_to_rgb24(p.panel),
    raised: rgba_to_rgb24(p.raised),
    label: rgba_to_rgb24(p.label),
    muted: rgba_to_rgb24(p.muted),
    accent: rgba_to_rgb24(p.accent),
    inactive_accent: rgba_to_rgb24(p.inactive_accent),
    on_accent: rgba_to_rgb24(p.on_accent),
    border: rgba_to_rgb24(p.border),
    danger: rgba_to_rgb24(p.danger),
    success: rgba_to_rgb24(p.success),
  }
  semantic_palette_cache.val = Some((spec.name, dark, out))
  out
}

///|
/// Resolve the active `SemanticPalette` from `active_design_system()` and `active_dark()`.
pub fn kit_default_palette() -> SemanticPalette {
  resolve_semantic_palette_for_spec(active_design_system(), active_dark())
}

///|
/// Return `palette` if `Some`, otherwise `kit_default_palette()`.
pub fn resolve_kit_palette(palette : SemanticPalette?) -> SemanticPalette {
  match palette {
    Some(p) => p
    None => kit_default_palette()
  }
}
