# Changelog

## 0.1.0 (2026-12-09)

### Initial MVP
- **`UiKitBehaviors`**: Ported all 16 pure headless state controllers + tests from `holt/ui/base/state` (`native + js`, zero Holt deps).
- **`UiKitSpec`**: Added framework-agnostic `ComponentSpec`, `PropSpec`, `EventSpec`, `SlotSpec`, `ComponentMeta`, built-in core primitive specs, and `ui-sdk.dev`-inspired `AgentBridge` (`snapshot` / `act` / `query` / `ActionSource`).
- **`UiKitRecipes`**: Ported 236-key component part recipes SSOT from `holt/core/style/design_parts.mbt` and bound all 8 presets (`default`, `shadcn`, `8bit`, `cartridge`, `tokyo90s`, `material3`, `apple-hig`, `winui3`) + 4 HOLT families via `opraying/tailwind@0.5.0`.
- **`UiKit`**: Added unified entrypoint and first 6 portable `@Ui.ViewNode` components (`button`, `badge`, `card`, `switch_toggle`, `checkbox`, `tabs`) wired to `UiKitSpec` + `UiKitRecipes`.
- **`staging/holt-import/`**: Imported Holt `core/element`, `ui/base`, `ui/components`, `ui/icons`, and `guest/ui/default/src/kit` as reference baseline for incremental migration.
