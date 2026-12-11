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
/// Return workbench & data component part recipes (`table.*`, `tree.*`, `sidebar.*`,
/// `split.*`, `empty.*`, `command.*`) using 100% semantic Tailwind tokens.
pub fn kit_workbench_parts() -> Map[String, String] {
  Map([
    (
      "table.root", "w-full flex-col rounded-(--radius-card) border-(length:--border-w-card) border-border bg-card overflow-hidden",
    ),
    (
      "table.header", "w-full flex-row items-center bg-panel border-b border-border px-3 h-(--control-h-sm)",
    ),
    (
      "table.headCell", "flex-1 text-xs font-semibold text-muted-foreground text-left",
    ),
    (
      "table.row", "w-full flex-row items-center px-3 h-(--control-h-md) border-b border-border-soft bg-card hover:bg-hover selected:bg-selection",
    ),
    ("table.cell", "flex-1 text-xs text-foreground"),
    ("tree.root", "w-full flex-col gap-0.5"),
    (
      "tree.row", "w-full h-(--control-h-sm) px-2 flex-row items-center gap-1.5 rounded-(--radius-control) bg-transparent hover:bg-hover selected:bg-selection",
    ),
    ("tree.label", "text-xs text-foreground"),
    ("tree.chevron", "w-4 text-xs font-mono text-muted-foreground"),
    (
      "sidebar.shell", "w-full flex-row rounded-(--radius-card) border-(length:--border-w-card) border-border bg-background overflow-hidden",
    ),
    (
      "sidebar.rail", "w-[220px] shrink-0 flex-col gap-2 p-2 bg-sidebar border-r border-border",
    ),
    (
      "sidebar.sectionTitle", "px-2 pt-1 text-xs font-semibold text-muted-foreground",
    ),
    (
      "sidebar.item", "w-full h-(--control-h-sm) px-2.5 flex-row items-center justify-between rounded-(--radius-control) bg-transparent text-xs text-foreground hover:bg-hover selected:bg-selection selected:font-semibold",
    ),
    ("sidebar.main", "flex-1 flex-col p-4 bg-background"),
    ("split.root", "w-full flex-row items-stretch"),
    ("split.pane", "flex-1 min-w-0"),
    (
      "split.divider", "w-1 shrink-0 bg-border hover:bg-primary cursor-col-resize",
    ),
    (
      "empty.root", "w-full flex-col items-center justify-center gap-2 p-6 rounded-(--radius-card) border-(length:--border-w-control) border-border bg-card",
    ),
    ("empty.title", "text-sm font-semibold text-foreground"),
    ("empty.detail", "text-xs text-muted-foreground"),
    (
      "command.panel", "w-full max-w-[480px] flex-col gap-2 p-3 rounded-(--radius-card) corner-continuous bg-card [backdrop-filter:var(--surface-backdrop)] border-(length:--border-w-card) border-border shadow-(--shadow-card)",
    ),
    ("command.list", "w-full flex-col gap-0.5 max-h-[280px] overflow-y-auto"),
  ])
}

///|
fn kit_merged_default_parts() -> Map[String, String] {
  let parts = holt_kit_default_parts()
  kit_workbench_parts().each(fn(k, v) { parts[k] = v })
  parts
}

///|
let default_kit_parts_cache : Map[String, String] = kit_merged_default_parts()

///|
/// Overlay all upgraded UiKit part recipes onto any custom `DesignSystemSpec`
/// (ensuring base TailwindTokens defaults are upgraded to Signature-Style kit recipes).
pub fn with_kit_parts(spec : @tw.DesignSystemSpec) -> @tw.DesignSystemSpec {
  let merged : Map[String, String] = Map([])
  spec.parts.each(fn(k, v) { merged[k] = v })
  default_kit_parts_cache.each(fn(k, v) { merged[k] = v })
  spec.extend_spec(name=spec.name, parts_patch=merged)
}

///|
let kit_preset_default_cache : Ref[@tw.DesignSystemSpec?] = Ref(None)

///|
let kit_preset_shadcn_cache : Ref[@tw.DesignSystemSpec?] = Ref(None)

///|
let kit_preset_eightbit_cache : Ref[@tw.DesignSystemSpec?] = Ref(None)

///|
let kit_preset_cartridge_cache : Ref[@tw.DesignSystemSpec?] = Ref(None)

///|
let kit_preset_tokyo90s_cache : Ref[@tw.DesignSystemSpec?] = Ref(None)

///|
let kit_preset_material3_cache : Ref[@tw.DesignSystemSpec?] = Ref(None)

///|
let kit_preset_apple_hig_cache : Ref[@tw.DesignSystemSpec?] = Ref(None)

///|
let kit_preset_winui3_cache : Ref[@tw.DesignSystemSpec?] = Ref(None)

///|
fn build_kit_design_system(preset : KitPreset) -> @tw.DesignSystemSpec {
  match preset {
    Default =>
      @tw.default_design_system().extend_spec(
        name="@ui-kit/default",
        parts_patch=default_kit_parts_cache,
      )
    Shadcn => {
      let merged = kit_merged_default_parts()
      holt_kit_shadcn_parts().each(fn(k, v) { merged[k] = v })
      @tw.shadcn_design_system().extend_spec(
        name="@ui-kit/shadcn",
        parts_patch=merged,
      )
    }
    EightBit => {
      let merged = kit_merged_default_parts()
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
        parts_patch=default_kit_parts_cache,
      )
    Tokyo90s =>
      @tw.vaporwave_pixel_recipe()
      .semantic_design_system()
      .extend_spec(name="@ui-kit/tokyo90s", parts_patch=default_kit_parts_cache)
    Material3 =>
      @tw.material_tonal_recipe()
      .semantic_design_system()
      .extend_spec(
        name="@ui-kit/material3",
        parts_patch=default_kit_parts_cache,
      )
    AppleHig =>
      @tw.cupertino_glass_recipe()
      .semantic_design_system()
      .extend_spec(
        name="@ui-kit/apple-hig",
        parts_patch=default_kit_parts_cache,
      )
    WinUI3 =>
      @tw.fluent_mica_recipe()
      .semantic_design_system()
      .extend_spec(name="@ui-kit/winui3", parts_patch=default_kit_parts_cache)
  }
}

///|
/// Build or return the cached `DesignSystemSpec` for `preset` with all kit part recipes attached.
pub fn kit_design_system(preset : KitPreset) -> @tw.DesignSystemSpec {
  let slot = match preset {
    Default => kit_preset_default_cache
    Shadcn => kit_preset_shadcn_cache
    EightBit => kit_preset_eightbit_cache
    Cartridge => kit_preset_cartridge_cache
    Tokyo90s => kit_preset_tokyo90s_cache
    Material3 => kit_preset_material3_cache
    AppleHig => kit_preset_apple_hig_cache
    WinUI3 => kit_preset_winui3_cache
  }
  match slot.val {
    Some(cached) => cached
    None => {
      let built = build_kit_design_system(preset)
      slot.val = Some(built)
      built
    }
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
let part_merge_cache : Map[(String, String), String] = Map([])

///|
/// Resolve a component part's Tailwind class list from `design`, conflict-merging
/// any optional `extra` utility overrides via `TailwindMerge::cn_merge`.
pub fn part_class(
  design : @tw.DesignSystemSpec,
  part : String,
  extra~ : String = "",
) -> String {
  let raw = design.part_class(part)
  let base = if raw.is_empty() {
    default_kit_parts_cache.get(part).unwrap_or("")
  } else {
    raw
  }
  if extra.is_empty() {
    base
  } else if base.is_empty() {
    extra
  } else {
    let ck = (base, extra)
    match part_merge_cache.get(ck) {
      Some(hit) => hit
      None => {
        let merged = @tw_merge.cn_merge(base + " " + extra)
        if part_merge_cache.length() >= 1024 {
          part_merge_cache.clear()
        }
        part_merge_cache[ck] = merged
        merged
      }
    }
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
