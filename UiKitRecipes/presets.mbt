///|
/// Unified `DesignSystemSpec` presets combining `opraying/tailwind@0.5.0`
/// (5 Signature Styles + 4 HOLT Families + Default/Shadcn/8bit) with the
/// 236-key `UiKitRecipes` part SSOT.

///|
#derive(Eq, Debug)
pub(all) enum KitPreset {
  Default
  Shadcn
  EightBit
  Cartridge
  Tokyo90s
  Material3
  AppleHig
  WinUI3
}

///|
pub fn KitPreset::name(self : KitPreset) -> String {
  match self {
    Default => "default"
    Shadcn => "shadcn"
    EightBit => "8bit"
    Cartridge => "cartridge"
    Tokyo90s => "tokyo90s"
    Material3 => "material3"
    AppleHig => "apple-hig"
    WinUI3 => "winui3"
  }
}

///|
pub fn kit_all_presets() -> Array[KitPreset] {
  [Default, Shadcn, EightBit, Cartridge, Tokyo90s, Material3, AppleHig, WinUI3]
}

///|
/// Return the 236-key default component part recipes map.
pub fn kit_default_parts() -> Map[String, String] {
  holt_kit_default_parts()
}

///|
/// Return the Shadcn part recipe overrides.
pub fn kit_shadcn_parts() -> Map[String, String] {
  holt_kit_shadcn_parts()
}

///|
/// Return the 8-bit part recipe overrides.
pub fn kit_eightbit_parts() -> Map[String, String] {
  holt_kit_eightbit_parts()
}

///|
/// Build a complete `DesignSystemSpec` for `preset` with all 236 kit part recipes attached.
pub fn kit_design_system(preset : KitPreset) -> @tw.DesignSystemSpec {
  match preset {
    Default =>
      @tw.default_design_system().extend_spec(
        name="@ui-kit/default",
        parts_patch=holt_kit_default_parts(),
      )
    Shadcn => {
      let merged = holt_kit_default_parts()
      holt_kit_shadcn_parts().each(fn(k, v) { merged[k] = v })
      @tw.shadcn_design_system().extend_spec(
        name="@ui-kit/shadcn",
        parts_patch=merged,
      )
    }
    EightBit => {
      let merged = holt_kit_default_parts()
      holt_kit_eightbit_parts().each(fn(k, v) { merged[k] = v })
      @tw.eightbit_design_system().extend_spec(
        name="@ui-kit/8bit",
        parts_patch=merged,
      )
    }
    Cartridge =>
      @tw.joyful_tactile_recipe()
      .semantic_design_system()
      .extend_spec(
        name="@ui-kit/cartridge",
        parts_patch=holt_kit_default_parts(),
      )
    Tokyo90s =>
      @tw.vaporwave_pixel_recipe()
      .semantic_design_system()
      .extend_spec(
        name="@ui-kit/tokyo90s",
        parts_patch=holt_kit_default_parts(),
      )
    Material3 =>
      @tw.material_tonal_recipe()
      .semantic_design_system()
      .extend_spec(
        name="@ui-kit/material3",
        parts_patch=holt_kit_default_parts(),
      )
    AppleHig =>
      @tw.cupertino_glass_recipe()
      .semantic_design_system()
      .extend_spec(
        name="@ui-kit/apple-hig",
        parts_patch=holt_kit_default_parts(),
      )
    WinUI3 =>
      @tw.fluent_mica_recipe()
      .semantic_design_system()
      .extend_spec(name="@ui-kit/winui3", parts_patch=holt_kit_default_parts())
  }
}

///|
/// Resolve a preset by user-facing name (case-insensitive).
pub fn kit_design_system_by_name(name : String) -> @tw.DesignSystemSpec {
  match name.trim().to_owned().to_lower() {
    "shadcn" | "@holt/shadcn" | "@ui-kit/shadcn" => kit_design_system(Shadcn)
    "8bit" | "eightbit" | "@holt/8bit" | "@ui-kit/8bit" =>
      kit_design_system(EightBit)
    "cartridge" | "tactile" | "joyful-tactile" => kit_design_system(Cartridge)
    "tokyo90s" | "pixel" | "vaporwave-pixel" => kit_design_system(Tokyo90s)
    "material" | "material3" | "tonal" | "material-tonal" =>
      kit_design_system(Material3)
    "cupertino" | "glass" | "apple-hig" | "cupertino-glass" =>
      kit_design_system(AppleHig)
    "fluent" | "mica" | "winui3" | "fluent-mica" => kit_design_system(WinUI3)
    _ => kit_design_system(Default)
  }
}

///|
/// Resolve a component part's Tailwind class list from `design`, conflict-merging
/// any optional `extra` utility overrides via `TailwindMerge::cn_merge`.
pub fn part_class(
  design : @tw.DesignSystemSpec,
  part : String,
  extra~ : String = "",
) -> String {
  let base = design.part_class(part)
  if extra.is_empty() {
    base
  } else if base.is_empty() {
    extra
  } else {
    @tw_merge.cn_merge(base + " " + extra)
  }
}

///|
/// Compile a resolved part class against `design` (helper for verification & Studio).
pub fn compile_part(
  design : @tw.DesignSystemSpec,
  part : String,
  extra~ : String = "",
) -> @tw_compiler.CompiledClassList {
  @tw_compiler.compile_tw_classes(part_class(design, part, extra~), design~)
}
