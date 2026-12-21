# opraying/ui-kit

Zero-FFI, dual-target (`native+js`) headless UI behaviors, 80 primitive specs & agent bridge, skin contract (`UiKitSkinCore`, `UiKitSkinBuiltin`, `UiKitSkinTesting`), component authoring (`UiKitAuthoring`), Styled-only component catalog (`UiKitComponents`, 79 facades, universal `Bind[T]`), and independent OS-native controls (`UiKitSystem` + 7 `UiKit<Os>` packages).

- **Supported targets**: `native+js`

## Packages

| Package | Role |
| --- | --- |
| `opraying/ui-kit/UiKitComponents` | Styled-only prefix-free facade (`button`, `switch`, `dialog`, `tabs`, `select`, `title_bar`, `split_view`, `dock_area`, `sidebar_shell`, …; universal `Bind[T]` + `initial~` + `testid~`) and catalog registry (`catalog_registry()`, `catalog_env(skin)`, `catalog_spec(name)`) |
| `opraying/ui-kit/UiKitAuthoring` | Component authoring (`define_component`, `define_component_with_key`, `define_bag_component`), `KitEnv`, `KitEnvRef`, `kit_env_share`, `ComponentRegistry`, `mount_component`, internal `comp_*` primitives |
| `opraying/ui-kit/UiKitBehaviors` | Pure interaction state machines (`ComboboxState`, `CommandPaletteState`, `TableColumns`, `TableSelectionState`, `OtpState`, `CalDate`, …) |
| `opraying/ui-kit/UiKitSpec` | 80 `ComponentSpec` definitions, `PropSpec`, `EventSpec`, `SlotSpec`, `Item`, `AgentRegistry`, `ActionSource` |
| `opraying/ui-kit/UiKitSkinCore` | `Skin`, `SkinPalette`, `SemanticPalette`, `base_parts`, `part_class`, `compile_part`, `palette_from_tokens` |
| `opraying/ui-kit/UiKitSkinBuiltin` | 8 lazy builtin skins (`default_skin`, `shadcn`, `material3`, `apple_hig`, `winui3`, `eightbit`, `cartridge`, `tokyo90s`, `find_skin`) |
| `opraying/ui-kit/UiKitSkinTesting` | `check_skin(skin)` skin admission checks (`UnknownPartKey`, `EmptyPart`, `UncompiledPart`, `UnitlessBracketLength`) |
| `opraying/ui-kit/UiKitSystem` | Independent portable OS-native controls (zero layout primitives, single-channel `Unit` callbacks + `Bind[T]` + `size?` + `testid?`) |
| `opraying/ui-kit/UiKitIcons`, `UiKitMacos`..`UiKitWatch`, `UiKitCodegen` | Icons (`icon_view`, `drawing_batch_canvas`), platform-specific controls/prop structs, and codegen helpers |

## Usage

Add to `moon.mod`:

```json
"import": {
  "opraying/ui-kit": "0.7.33"
}
```

Use `UiKitComponents` with an explicit `KitEnv` provided via `kit_env_share`:

```moonbit
let env_ref = @UiKitAuthoring.KitEnvRef::new(
  @UiKitComponents.catalog_env(@UiKitSkinBuiltin.shadcn()),
)

let app = @Ui.UiComp::make(
  "Demo",
  shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(env_ref) })],
  init=fn(ctx) { ctx.set(()) },
  update=fn(ctx, _) { ctx.set(()) },
  view=fn(_, _) {
    @UiKitComponents.card(
      title="Actions",
      children=[@UiKitComponents.button("Save", variant="primary")],
    )
  },
)
```

## Runtime Caveats

- There are no ambient theme globals: themed components read `KitEnv` (`skin`, `dark`, `window_active` signals) from `kit_env_share`.
- Builtin skins in `UiKitSkinBuiltin` are lazy; listing `builtin_skins()` constructs no `Skin` until `entry.skin()` is called.

## Changelog & License

See [CHANGELOG.md](CHANGELOG.md) and [LICENSE](LICENSE) (Apache-2.0).
