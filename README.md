# opraying/ui-kit

Zero-FFI, dual-target (`native + js`) headless UI behaviors, `ui-sdk.dev`-inspired Primitive Spec & Agent Bridge, 236-key `DesignSystemSpec` part recipes & ambient theme context, headless `UiKitBase` primitives, and portable `UiKit` / `UiKitReactive` component kits shared by **Holt** (`verx/base`, `holt/ui/components`, `holt/core/style/theme`), **`opraying/ui-native`**, and **Design System Studio** (`opraying/design-studio`).

## Package Architecture

| Package | Responsibility |
| :--- | :--- |
| **`UiKitBehaviors`** | Ring-0 pure headless interaction state machines (`Combobox`, `Command`, `Date`, `Dock`, `MenuAim`, `ObjectModel`, `Otp`, `Select`, `Sidebar`, `Split`, `TableAxis`, `TableColumns`, `TableSelection`, `Tooltip`, `Tree`, `ColorModel`). |
| **`UiKitSpec`** | Framework-agnostic `ComponentSpec`, `PropSpec`, `EventSpec`, `SlotSpec`, `ComponentMeta` (`role`, `states`, `focusable`, `native_widget`), and `ui-sdk.dev`-inspired `AgentBridge` (`snapshot()` / `act()` / `query()` with `ActionSource::{User, Agent, Programmatic}`). |
| **`UiKitRecipes`** | 236-key component part recipes SSOT (`design_parts.mbt`) + `theme_context.mbt` (12-field `SemanticPalette`, ambient `active_design_system*`/`active_dark*`/`active_window_active*`, `resolve_kit_palette`) bound to `opraying/tailwind@0.5.9` (`Default`, `Shadcn`, `8-bit`, 5 Signature Styles, and 4 HOLT Families) — 100% semantic Tailwind classes, token-driven Signature Style `btn_common` physics, and valid `px` units. |
| **`UiKitBase`** | Headless accessible primitives migrated from retired `holt/ui/base` using canonical `"ui:*"` tags (`zero` FFI, `zero` host/ui-native/Holt dependencies). |
| **`UiKit`** | Unified public entrypoint (`version()`, preset re-exports) and stateless `@Ui.ViewNode` components (`button`, `badge`, `card`, `switch_toggle`, `checkbox`, `tabs`, …) emitting `data-slot`, `data-state`, ARIA roles, and token-driven lift/press physics (`UiKit/lib.mbt`). |
| **`UiKitReactive`** | Full portable `@Reactive.Signal` component library (22+ component modules migrated from Holt) using semantic Tailwind tokens (`text-foreground`, `bg-card`, `border-border`, `bg-primary`, `text-muted-foreground`) and `px` lengths. |
| **`UiKitCodegen`** | Recipe pack & codegen helpers. |

## Verification

```bash
moon fmt && moon info && ./scripts/check-version.sh UiKit/lib.mbt
moon test --target native
moon test --target js
```

`./scripts/ci.sh` is the full gate. Commands and invariants are in [`AGENTS.md`](AGENTS.md).

## Changelog

See [`CHANGELOG.md`](CHANGELOG.md).

## License

Apache-2.0 (see [LICENSE](LICENSE)).
